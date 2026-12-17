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
import argparse, json, os, re, secrets, ssl, threading, time, string
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

MAX_BODY = 512 * 1024        # bytes of one student request
MAX_ANSWERS = 32 * 1024 * 1024   # bytes of one poll of R: many pages at once when a class starts
MAX_TUNNELS = 200            # classes at the same time
MAX_WAITING = 600            # student requests waiting for one class
MAX_QUEUED = 32 * 1024 * 1024    # bytes of student requests waiting for one class
MAX_CONNECTIONS = 1000       # open connections (one thread each)
MAX_OPENS = 60               # classes opened a minute
SOCKET_TIMEOUT = 30          # seconds a client may take to send its request
ANSWER_WAIT = 25             # seconds a student request waits for R
POLL_WAIT = 15               # seconds a poll of R waits for student requests
BATCH = 0.5                  # seconds the first request waits for others, so that R asks less often
EXPIRE = 60                  # seconds without a poll after which a class is closed
CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"    # no I, O, 0, 1

WEB = {}                     # path -> page, filled by --web; nothing else on disk is ever served
lock = threading.Lock()
tunnels = {}                 # code -> Tunnel
opens = []                   # times of recent classes opened
connections = [0]
stats = {"pages": 0, "student_requests": 0, "host_polls": 0, "quick_polls": 0}      # counted since the start; shown by /_health
CTYPE = re.compile(r"^[A-Za-z0-9!#$&^_.+/;=,\- ]{1,100}$")     # what a content type may look like: no line breaks, nothing else


class Bad(Exception):
    def __init__(self, status, text):
        self.status, self.text = status, text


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
        self.queued = 0                     # bytes in queue and waiting
        self.waiting = {}                   # rid -> Pending (handed to R, not yet answered)
        self.cond = threading.Condition(lock)
        self.last_poll = time.time()
        self.gen = 0                        # number of the newest poll: an older one that is still waiting steps aside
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
    t.queued = 0
    for p in t.queue + list(t.waiting.values()):
        p.answer = (503, "text/plain; charset=utf-8", "The class has ended.")
        p.done.set()
    t.queue, t.waiting = [], {}
    tunnels.pop(t.code, None)
    t.cond.notify_all()


class Handler(BaseHTTPRequestHandler):
    server_version = "knotly-relay/1"
    protocol_version = "HTTP/1.1"
    timeout = SOCKET_TIMEOUT                # a slow or silent client does not hold a thread

    def log_message(self, fmt, *args):      # no access log: student requests are nobody's business
        pass

    def send(self, status, ctype, body, extra=None):
        data = body.encode("utf-8") if isinstance(body, str) else body
        if status < 200 or status in (204, 304):
            data = b""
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
        try:
            self.end_headers()
            self.wfile.write(data)
        except (BrokenPipeError, ConnectionResetError):       # the client left: nothing to tell
            self.close_connection = True
            return False
        return True

    def body(self, limit=MAX_BODY):
        raw = (self.headers.get("Content-Length") or "0").strip()
        if not re.fullmatch(r"[0-9]{1,10}", raw):
            raise Bad(400, "bad length")
        n = int(raw)
        if n > limit:
            return None
        return self.rfile.read(n).decode("utf-8", "replace") if n else ""

    def tunnel_of(self):
        code = self.headers.get("X-Tunnel-Code", "")
        with lock:
            t = tunnels.get(code)
        given = self.headers.get("X-Tunnel-Secret", "").encode("utf-8", "replace")
        if not t or not secrets.compare_digest(t.secret.encode(), given):
            return None
        return t

    def do_OPTIONS(self):
        if not self.path.startswith("/_tunnel/"):
            return self.send(404, "text/plain; charset=utf-8", "not found")
        self.send(204, "text/plain", "", {"Access-Control-Allow-Methods": "POST",
                  "Access-Control-Allow-Headers": "Content-Type, X-Tunnel-Code, X-Tunnel-Secret", "Access-Control-Max-Age": "86400"})

    def do_GET(self):
        self.guarded("GET")

    def do_POST(self):
        self.guarded("POST")

    def guarded(self, method):
        # nothing that could leave a body unread (it would be taken for the next request), and no page may
        # register a service worker on this address
        try:
            if self.headers.get("Transfer-Encoding") is not None:
                raise Bad(501, "chunked bodies are not supported")
            if method == "GET" and (self.headers.get("Content-Length") or "0").strip() not in ("0", ""):
                raise Bad(400, "a GET has no body")
            if self.headers.get("Service-Worker") is not None:
                raise Bad(403, "no service workers")
            self.route(method)
        except Bad as e:
            self.close_connection = True
            self.send(e.status, "text/plain; charset=utf-8", e.text)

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
            return self.send(200, "application/json", json.dumps({"ok": True, "classes": n, **stats}))
        if path == "/_tunnel/open" and method == "POST":
            if self.body() is None:
                self.close_connection = True
                return self.send(413, "text/plain", "too large")
            with lock:
                now = time.time()
                opens[:] = [x for x in opens if x > now - 60]
                if len(opens) >= MAX_OPENS:
                    return self.send(429, "application/json", json.dumps({"error": "too many classes opened, wait a minute"}))
                opens.append(now)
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
        stats["quick_polls" if "wait=0" in self.path else "host_polls"] += 1
        raw = self.body(MAX_ANSWERS if t else MAX_BODY)
        if raw is None:
            self.close_connection = True
            return self.send(413, "application/json", json.dumps({"error": "too large"}))
        if t is None:
            return self.send(404, "application/json", json.dumps({"error": "no such class"}))
        try:
            answers = json.loads(raw or "{}").get("responses", [])
        except (ValueError, AttributeError):
            answers = []
        if not isinstance(answers, list):
            answers = []
        with lock:
            t.last_poll = time.time()
            for a in answers:
                if not isinstance(a, dict):
                    continue
                p = t.waiting.pop(str(a.get("id")), None)
                if p:
                    t.queued -= len(p.body)
                    st = a.get("status", 200)
                    st = st if isinstance(st, int) and not isinstance(st, bool) and 200 <= st <= 599 else 502
                    ty = a.get("type", "text/plain; charset=utf-8")
                    ty = ty if isinstance(ty, str) and CTYPE.match(ty) else "text/plain; charset=utf-8"
                    p.answer = (st, ty, str(a.get("body", "")))
                    p.done.set()
            out = []
            if "wait=0" not in self.path:             # wait=0 only looks whether the class is there and takes no request
                t.gen += 1
                mine = t.gen
                t.cond.notify_all()                   # an older poll, for example of a page that was reloaded, returns empty
                end = time.time() + POLL_WAIT
                while not t.queue and not t.closed and t.gen == mine and time.time() < end:
                    t.cond.wait(end - time.time())
                if t.queue and t.gen == mine and not t.closed:
                    t.cond.wait(BATCH)                    # more requests are probably on their way: one poll for all of them
                if t.gen == mine:
                    for p in t.queue:
                        t.waiting[p.rid] = p
                        out.append({"id": p.rid, "method": p.method, "path": p.path, "query": p.query, "type": p.ctype, "body": p.body})
                    t.queue = []
            t.last_poll = time.time()
        if self.send(200, "application/json", json.dumps({"requests": out})) is False and out:
            with lock:                                # the poller left before it got them: they go back in the queue
                for r in reversed(out):
                    p = t.waiting.pop(r["id"], None)
                    if p:
                        t.queue.insert(0, p)
                t.cond.notify_all()

    def forward(self, method, path, query):
        code = path.split("/")[2] if len(path.split("/")) > 2 else ""
        asked = (self.headers.get("Content-Length") or "0").strip()
        with lock:
            t0 = tunnels.get(code)
            if t0 and method == "POST" and asked.isdigit() and int(asked) <= MAX_BODY and t0.queued + int(asked) > MAX_QUEUED:
                self.close_connection = True
                return self.send(503, "text/plain", "busy, try again")
        stats["student_requests" if method == "POST" else "pages"] += 1
        body = self.body() if method == "POST" else ""
        if body is None:
            self.close_connection = True      # what is left of the body must not be read as the next request
            return self.send(413, "text/plain", "too large")
        with lock:
            t = tunnels.get(code)
            if not t:
                return self.send(404, "text/html; charset=utf-8",
                                 "<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'>"
                                 "<p style='font:18px sans-serif;margin:40px'>This class is not running (any more). "
                                 "Check the address your teacher shows.</p>")
            if len(t.queue) + len(t.waiting) >= MAX_WAITING or t.queued + len(body) > MAX_QUEUED:
                return self.send(503, "text/plain", "busy, try again")
            p = Pending(secrets.token_hex(8), method, path, query, self.headers.get("Content-Type", ""), body)
            t.queued += len(body)
            t.queue.append(p)
            t.cond.notify_all()
        if not p.done.wait(ANSWER_WAIT):
            with lock:
                if p in t.queue:
                    t.queue.remove(p)
                    t.queued -= len(p.body)
                elif t.waiting.pop(p.rid, None):
                    t.queued -= len(p.body)
            return self.send(504, "text/plain; charset=utf-8", "The teacher's computer did not answer.")
        status, ctype, text = p.answer
        self.send(status, ctype, text)


class Capped(ThreadingHTTPServer):
    request_queue_size = 128

    def process_request(self, request, client_address):
        with lock:
            full = connections[0] >= MAX_CONNECTIONS
            if not full:
                connections[0] += 1
        if full:                              # better to refuse than to run out of threads
            self.shutdown_request(request)
            return
        super().process_request(request, client_address)

    def process_request_thread(self, request, client_address):
        try:
            super().process_request_thread(request, client_address)
        finally:
            with lock:
                connections[0] -= 1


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
    srv = Capped((a.host, a.port), Handler)
    srv.daemon_threads = True
    if a.cert:
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        ctx.load_cert_chain(a.cert, a.key)
        srv.socket = ctx.wrap_socket(srv.socket, server_side=True, do_handshake_on_connect=False)
    print(f"knotly relay on {'https' if a.cert else 'http'}://{a.host}:{a.port}", flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    main()
