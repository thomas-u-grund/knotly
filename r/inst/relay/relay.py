#!/usr/bin/env python3
"""knotly relay: lets students reach an knotly class running in R on a laptop that phones cannot reach directly
(university Wi-Fi often keeps devices apart). Python 3.8+, standard library only.

How it works: R opens a tunnel (POST /_tunnel/open) and gets a class code. Students open /c/<code>. Each of their
requests waits here until R, which polls this relay (POST /_tunnel/poll, a long poll), has fetched it and sent back
the answer with its next poll. The relay keeps nothing on disk and knows nothing about drawings: all logic stays in R.

    python3 relay.py --port 8080            # behind an HTTPS reverse proxy (Caddy, nginx) for a public address
    python3 relay.py --web .                # also serves the knotly web pages in this folder
    python3 relay.py --host 0.0.0.0 --port 443 --cert fullchain.pem --key privkey.pem    # HTTPS by itself

Phones encrypt what they send, and browsers allow that only over HTTPS (or on this computer itself).
"""
import argparse, json, os, secrets, ssl, threading, time, string
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

MAX_BODY = 512 * 1024        # bytes of one student request
MAX_ANSWERS = 32 * 1024 * 1024   # bytes of one poll of R: many pages at once when a class starts
MAX_TUNNELS = 200            # classes at the same time
MAX_WAITING = 600            # student requests waiting for one class
ANSWER_WAIT = 25             # seconds a student request waits for R
POLL_WAIT = 15               # seconds a poll of R waits for student requests
EXPIRE = 60                  # seconds without a poll after which a class is closed
CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"    # no I, O, 0, 1

WEB = {}                     # path -> page, filled by --web; nothing else on disk is ever served
lock = threading.Lock()
tunnels = {}                 # code -> Tunnel


class Pending:
    def __init__(self, rid, method, path, query, ctype, body):
        self.rid, self.method, self.path, self.query, self.ctype, self.body = rid, method, path, query, ctype, body
        self.done = threading.Event()
        self.answer = None
        self.taken = False


class Tunnel:
    def __init__(self, code):
        self.code = code
        self.secret = secrets.token_urlsafe(24)
        self.queue = []                     # Pending, in order
        self.waiting = {}                   # rid -> Pending (handed to R, not yet answered)
        self.cond = threading.Condition(lock)
        self.last_poll = time.time()
        self.closed = False


def new_code():
    while True:
        c = "".join(secrets.choice(CODE_CHARS) for _ in range(6))
        if c not in tunnels:
            return c


def reaper():
    while True:
        time.sleep(10)
        with lock:
            for code, t in list(tunnels.items()):
                if time.time() - t.last_poll > EXPIRE:
                    close_tunnel(t)


def close_tunnel(t):          # with lock held
    t.closed = True
    for p in t.queue + list(t.waiting.values()):
        p.answer = (503, "text/plain; charset=utf-8", "The class has ended.")
        p.done.set()
    t.queue, t.waiting = [], {}
    tunnels.pop(t.code, None)
    t.cond.notify_all()


class Handler(BaseHTTPRequestHandler):
    server_version = "knotly-relay/1"
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):      # no access log: student requests are nobody's business
        pass

    def send(self, status, ctype, body, extra=None):
        data = body.encode("utf-8") if isinstance(body, str) else body
        self.send_response(status)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "no-referrer")
        if self.path.startswith("/_tunnel/"):     # a class run from a page on the teacher's computer
            self.send_header("Access-Control-Allow-Origin", "*")
        for k, v in (extra or {}).items():
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(data)

    def body(self, limit=MAX_BODY):
        n = int(self.headers.get("Content-Length") or 0)
        if n > limit:
            return None
        return self.rfile.read(n).decode("utf-8", "replace") if n else ""

    def tunnel_of(self):
        code = self.headers.get("X-Tunnel-Code", "")
        with lock:
            t = tunnels.get(code)
        if not t or not secrets.compare_digest(t.secret, self.headers.get("X-Tunnel-Secret", "")):
            return None
        return t

    def do_OPTIONS(self):
        if not self.path.startswith("/_tunnel/"):
            return self.send(404, "text/plain; charset=utf-8", "not found")
        self.send(204, "text/plain", "", {"Access-Control-Allow-Methods": "POST",
                  "Access-Control-Allow-Headers": "Content-Type, X-Tunnel-Code, X-Tunnel-Secret", "Access-Control-Max-Age": "86400"})

    def do_GET(self):
        self.route("GET")

    def do_POST(self):
        self.route("POST")

    def route(self, method):
        path, _, query = self.path.partition("?")
        if path in WEB and method == "GET":
            return self.send(200, "text/html; charset=utf-8", WEB[path])
        if path == "/":
            return self.send(200, "text/html; charset=utf-8",
                             "<!doctype html><meta charset=utf-8><title>knotly relay</title>"
                             "<p style='font:16px sans-serif;margin:40px'>knotly relay. Open the address your teacher shows.</p>")
        if path == "/_health":
            with lock:
                n = len(tunnels)
            return self.send(200, "application/json", json.dumps({"ok": True, "classes": n}))
        if path == "/_tunnel/open" and method == "POST":
            if self.body() is None:
                return self.send(413, "text/plain", "too large")
            with lock:
                if len(tunnels) >= MAX_TUNNELS:
                    return self.send(503, "application/json", json.dumps({"error": "the relay is full"}))
                t = Tunnel(new_code())
                tunnels[t.code] = t
            return self.send(200, "application/json", json.dumps({"code": t.code, "secret": t.secret}))
        if path == "/_tunnel/poll" and method == "POST":
            return self.poll()
        if path == "/_tunnel/close" and method == "POST":
            t = self.tunnel_of()
            if t:
                with lock:
                    close_tunnel(t)
            return self.send(200, "application/json", "{}")
        if path.startswith("/c/"):
            return self.forward(method, path, query)
        self.send(404, "text/plain; charset=utf-8", "not found")

    def poll(self):
        t = self.tunnel_of()
        raw = self.body(MAX_ANSWERS if t else MAX_BODY)
        if raw is None:
            self.close_connection = True
            return self.send(413, "application/json", json.dumps({"error": "too large"}))
        if t is None:
            return self.send(404, "application/json", json.dumps({"error": "no such class"}))
        try:
            answers = json.loads(raw or "{}").get("responses", [])
        except ValueError:
            answers = []
        with lock:
            t.last_poll = time.time()
            for a in answers:
                p = t.waiting.pop(str(a.get("id")), None)
                if p:
                    p.answer = (int(a.get("status", 200)), str(a.get("type", "text/plain; charset=utf-8")), str(a.get("body", "")))
                    p.done.set()
            end = time.time() + POLL_WAIT
            while not t.queue and not t.closed and time.time() < end:
                t.cond.wait(end - time.time())
            out = []
            for p in t.queue:
                t.waiting[p.rid] = p
                out.append({"id": p.rid, "method": p.method, "path": p.path, "query": p.query, "type": p.ctype, "body": p.body})
            t.queue = []
            t.last_poll = time.time()
        self.send(200, "application/json", json.dumps({"requests": out}))

    def forward(self, method, path, query):
        code = path.split("/")[2] if len(path.split("/")) > 2 else ""
        body = self.body() if method == "POST" else ""
        if body is None:
            return self.send(413, "text/plain", "too large")
        with lock:
            t = tunnels.get(code)
            if not t:
                return self.send(404, "text/html; charset=utf-8",
                                 "<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'>"
                                 "<p style='font:18px sans-serif;margin:40px'>This class is not running (any more). "
                                 "Check the address your teacher shows.</p>")
            if len(t.queue) + len(t.waiting) >= MAX_WAITING:
                return self.send(503, "text/plain", "busy, try again")
            p = Pending(secrets.token_hex(8), method, path, query, self.headers.get("Content-Type", ""), body)
            t.queue.append(p)
            t.cond.notify_all()
        if not p.done.wait(ANSWER_WAIT):
            with lock:
                if p in t.queue:
                    t.queue.remove(p)
                t.waiting.pop(p.rid, None)
            return self.send(504, "text/plain; charset=utf-8", "The teacher's computer did not answer.")
        status, ctype, text = p.answer
        self.send(status, ctype, text)


def main():
    ap = argparse.ArgumentParser(description="knotly relay")
    ap.add_argument("--host", default="127.0.0.1", help="address to listen on (127.0.0.1 behind a reverse proxy)")
    ap.add_argument("--port", type=int, default=8080)
    ap.add_argument("--web", help="folder with the knotly web pages (index.html, survey.html)")
    ap.add_argument("--cert", help="certificate file (PEM), to serve HTTPS")
    ap.add_argument("--key", help="key file of the certificate")
    a = ap.parse_args()
    if a.web:
        for name in ("index.html", "survey.html"):
            with open(os.path.join(a.web, name), encoding="utf-8") as f:
                page = f.read()
            if name == "index.html":      # classes started on this page use this server as their relay
                page = page.replace("<head>", "<head><script>window.KNOTLY_OWN_RELAY = true;</script>", 1)
            WEB["/" + name] = page
        WEB["/"] = WEB["/index.html"]
    threading.Thread(target=reaper, daemon=True).start()
    srv = ThreadingHTTPServer((a.host, a.port), Handler)
    srv.daemon_threads = True
    if a.cert:
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        ctx.load_cert_chain(a.cert, a.key)
        srv.socket = ctx.wrap_socket(srv.socket, server_side=True, do_handshake_on_connect=False)
    print(f"knotly relay on {'https' if a.cert else 'http'}://{a.host}:{a.port}", flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    main()
