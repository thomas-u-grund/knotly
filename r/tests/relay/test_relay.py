"""python3 tests/relay/test_relay.py : the relay refuses what it should (starts its own copy on a free port)."""
import json, os, socket, subprocess, sys, threading, time, unittest, urllib.request, urllib.error

HERE = os.path.dirname(os.path.abspath(__file__))
RELAY = os.path.join(HERE, "../../inst/relay/relay.py")


def free_port():
    s = socket.socket(); s.bind(("127.0.0.1", 0)); p = s.getsockname()[1]; s.close(); return p


class RelayTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.port = free_port()
        cls.proc = subprocess.Popen([sys.executable, RELAY, "--host", "127.0.0.1", "--port", str(cls.port)], stdout=subprocess.DEVNULL)
        for _ in range(50):
            try:
                socket.create_connection(("127.0.0.1", cls.port), 0.2).close(); break
            except OSError:
                time.sleep(0.1)

    @classmethod
    def tearDownClass(cls):
        cls.proc.terminate(); cls.proc.wait()

    def raw(self, data, t=3):
        s = socket.create_connection(("127.0.0.1", self.port)); s.settimeout(t); out = b""
        try: s.sendall(data)
        except OSError: pass            # the relay may close before it has read it all
        try:
            while True:
                c = s.recv(65536)
                if not c: break
                out += c
        except socket.timeout:
            out += b"<<timeout>>"
        except ConnectionResetError:
            pass                        # closed with unread data: the answer may be lost, which is fine
        s.close(); return out

    def post(self, path, body=b"{}", hdr=None, timeout=30):
        r = urllib.request.Request(f"http://127.0.0.1:{self.port}{path}", data=body, headers=hdr or {}, method="POST")
        try:
            with urllib.request.urlopen(r, timeout=timeout) as x: return x.status, dict(x.headers), x.read()
        except urllib.error.HTTPError as e: return e.code, dict(e.headers), e.read()

    def tunnel(self):
        t = json.loads(self.post("/_tunnel/open")[2])
        return t, {"X-Tunnel-Code": t["code"], "X-Tunnel-Secret": t["secret"]}

    def student(self, code, out):
        out.append(self.raw(f"GET /c/{code}/x HTTP/1.1\r\nHost: x\r\nConnection: close\r\n\r\n".encode(), 20))

    def answer(self, status, ctype, body="x"):
        t, h = self.tunnel(); out = []
        th = threading.Thread(target=self.student, args=(t["code"], out)); th.start()
        rid = json.loads(self.post("/_tunnel/poll", b"{}", h)[2])["requests"][0]["id"]
        self.post("/_tunnel/poll", json.dumps({"responses": [{"id": rid, "status": status, "type": ctype, "body": body}]}).encode(), h)
        th.join(); self.post("/_tunnel/close", b"{}", h); return out[0]

    def test_negative_and_odd_lengths(self):
        t, h = self.tunnel()
        for n in ("-1", "abc", "1e3", "9999999999"):
            r = self.raw(f"POST /c/{t['code']}/draft HTTP/1.1\r\nHost: x\r\nContent-Length: {n}\r\n\r\nAAAA".encode())
            self.assertIn(b" 400 ", r.split(b"\r\n")[0] + b" ", n) if n != "9999999999" else self.assertIn(b" 413 ", r.split(b"\r\n")[0] + b" ")
        poll = json.loads(self.post("/_tunnel/poll", b"{}", h)[2])
        self.assertEqual(poll["requests"], [])
        self.assertEqual(self.post("/_tunnel/poll", b"{}", {"X-Tunnel-Code": t["code"], "X-Tunnel-Secret": "é"})[0], 404)

    def test_no_header_injection(self):
        r = self.answer(200, "text/html\r\nSet-Cookie: pwn=1\r\nService-Worker-Allowed: /")
        self.assertNotIn(b"Set-Cookie", r); self.assertNotIn(b"Service-Worker-Allowed", r)
        self.assertIn(b"200", r.split(b"\r\n")[0])

    def test_odd_status_does_not_crash(self):
        for st in (999, 42, -1, "abc", None):
            self.assertIn(b" 502 ", self.answer(st, "text/plain").split(b"\r\n")[0] + b" ", st)
        self.assertTrue(self.answer(204, "text/plain", "body").endswith(b"\r\n\r\n"))

    def test_no_desync_after_413(self):
        t, _ = self.tunnel()
        smug = b"GET /_health HTTP/1.1\r\nHost: x\r\n\r\n"
        body = smug + b"B" * (512 * 1024 + 1 - len(smug))
        r = self.raw(f"POST /c/{t['code']}/draft HTTP/1.1\r\nHost: x\r\nContent-Length: {len(body)}\r\n\r\n".encode() + body, 2)
        self.assertLessEqual(r.count(b"HTTP/1.1"), 1)      # never a second answer for the smuggled request

    def test_chunked_and_get_with_body_refused(self):
        t, _ = self.tunnel()
        r = self.raw(f"POST /c/{t['code']}/draft HTTP/1.1\r\nHost: x\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n0\r\n\r\n".encode())
        self.assertIn(b" 501 ", r.split(b"\r\n")[0] + b" "); self.assertEqual(r.count(b"HTTP/1.1"), 1)
        r = self.raw(f"GET /c/{t['code']}/x HTTP/1.1\r\nHost: x\r\nContent-Length: 40\r\n\r\nGET /_health HTTP/1.1\r\nHost: x\r\n\r\n".encode())
        self.assertEqual(r.count(b"HTTP/1.1"), 1)

    def test_service_worker_refused(self):
        t, _ = self.tunnel()
        r = self.raw(f"GET /c/{t['code']}/sw.js HTTP/1.1\r\nHost: x\r\nService-Worker: script\r\nConnection: close\r\n\r\n".encode())
        self.assertIn(b" 403 ", r.split(b"\r\n")[0] + b" ")

    def test_quick_poll_takes_nothing(self):
        t, h = self.tunnel(); out = []
        th = threading.Thread(target=self.student, args=(t["code"], out)); th.start(); time.sleep(0.5)
        self.assertEqual(json.loads(self.post("/_tunnel/poll?wait=0", b"{}", h)[2])["requests"], [])      # only looks
        got = json.loads(self.post("/_tunnel/poll", b"{}", h)[2])["requests"]
        self.assertEqual(len(got), 1)                                                                       # still there for the real poll
        self.post("/_tunnel/poll", json.dumps({"responses": [{"id": got[0]["id"], "status": 200, "type": "text/plain", "body": "ok"}]}).encode(), h)
        th.join(); self.assertIn(b"ok", out[0])

    def test_newer_poll_takes_over(self):
        t, h = self.tunnel(); first, second, out = [], [], []
        poll = lambda into: into.append(json.loads(self.post("/_tunnel/poll", b"{}", h)[2])["requests"])
        old = threading.Thread(target=poll, args=(first,)); old.start(); time.sleep(0.5)
        new = threading.Thread(target=poll, args=(second,)); new.start(); time.sleep(0.5)
        t0 = time.time()
        old.join(); self.assertEqual(first[0], [])                 # the older poll returned empty, at once
        self.assertLess(time.time() - t0, 3)
        threading.Thread(target=self.student, args=(t["code"], out)).start()
        new.join(); self.assertEqual(len(second[0]), 1)            # the request went to the newer poll

    def test_silent_client_is_dropped(self):
        s = socket.create_connection(("127.0.0.1", self.port)); s.sendall(b"GET / HTTP/1.1\r\nHost: x\r\n"); s.settimeout(40)
        t0 = time.time()
        try: s.recv(10)
        except socket.timeout: pass
        self.assertLess(time.time() - t0, 35)
        s.close()


if __name__ == "__main__":
    unittest.main()
