"""Personal networks: merge, combine two people by hand, undo, and keep the combination after a reload.
Usage: python3 combine_test.py   (needs Playwright; starts its own relay and R session; exits 1 on a failure)"""
import os, socket, subprocess, sys, tempfile, time
from playwright.sync_api import sync_playwright

HERE = os.path.dirname(os.path.abspath(__file__)); PKG = os.path.abspath(os.path.join(HERE, "..", ".."))
tmp = tempfile.mkdtemp()
s = socket.socket(); s.bind(("127.0.0.1", 0)); port = s.getsockname()[1]; s.close(); relay = f"http://127.0.0.1:{port}"
rp = subprocess.Popen([sys.executable, os.path.join(PKG, "inst", "relay", "relay.py"), "--host", "127.0.0.1", "--port", str(port)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
open(os.path.join(tmp, "serve.R"), "w").write(f'''suppressMessages(devtools::load_all("{PKG}", quiet = TRUE)); options(knotly.autosave = FALSE)
cl <- suppressMessages(knotly_session("ego", map = FALSE, relay = "{relay}", browse = FALSE))
writeLines(c(cl$url, cl$teacher), "{tmp}/urls.txt")
while (!file.exists("{tmp}/stop")) {{ later::run_now(0.1); httpuv::service(20) }}
knotly_stop(cl)''')
time.sleep(1); r = subprocess.Popen(["Rscript", os.path.join(tmp, "serve.R")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
for _ in range(90):
    if os.path.exists(os.path.join(tmp, "urls.txt")): break
    time.sleep(1)
url, teacher = open(os.path.join(tmp, "urls.txt")).read().split("\n")[:2]
fails = []
def check(ok, what):
    print(("ok   " if ok else "FAIL ") + what)
    if not ok: fails.append(what)
try:
    with sync_playwright() as p:
        b = p.chromium.launch()
        def student(others):
            pg = b.new_context(viewport={"width": 390, "height": 760}).new_page(); pg.on("dialog", lambda d: d.accept())
            pg.add_init_script("Object.defineProperty(document,'hidden',{get:()=>false})"); pg.goto(url)
            pg.wait_for_selector("#namegate input", timeout=10000); pg.fill("#namegate input", "Anna B" if not others[0].startswith("T.") else "Ben E"); pg.click("#namegate button"); time.sleep(2)
            for i, n in enumerate(others):
                pg.mouse.click(110 + i * 90, 300 + (i % 2) * 120); pg.keyboard.press("ControlOrMeta+A"); pg.keyboard.type(n); pg.keyboard.press("Enter"); time.sleep(.5)
            time.sleep(4)
        student(["Thomas Grund", "Carla D"]); student(["T. Grund", "Carla D"])
        t = b.new_context(viewport={"width": 1400, "height": 900}).new_page(); t.on("dialog", lambda d: d.accept()); t.goto(teacher); time.sleep(4)
        stats = lambda: t.inner_text("#stats")
        t.click("#gear"); t.get_by_role("button", name="Merge the networks").click(); time.sleep(2)
        t.click("#gear"); t.click("#names"); time.sleep(1)
        check(stats().startswith("5 nodes"), "merged: 5 nodes (" + stats()[:12] + ")")
        def click_name(name):
            box = t.evaluate("""(n)=>{const x=[...document.querySelectorAll('#big svg text')].filter(e=>e.textContent.trim()===n)[0];if(!x)return null;const r=x.getBoundingClientRect();return [r.x+r.width/2,r.y-14];}""", name)
            t.mouse.move(box[0], box[1]); t.mouse.down(); t.mouse.up(); time.sleep(.8)
        t.click("#gear"); t.get_by_role("button", name="Combine two people").click(); time.sleep(1)
        click_name("T. Grund"); click_name("Thomas Grund")
        t.get_by_role("button", name="Thomas Grund").last.click(); time.sleep(2)
        check(stats().startswith("4 nodes"), "combined: 4 nodes (" + stats()[:12] + ")")
        t.reload(); time.sleep(4); t.click("#gear"); t.get_by_role("button", name="Merge the networks").click(); time.sleep(2)
        check(stats().startswith("4 nodes"), "after a reload the combination is kept (" + stats()[:12] + ")")
        t.click("#gear"); t.get_by_role("button", name="Combine two people").click(); time.sleep(1)
        t.get_by_role("button", name="Undo").click(); time.sleep(2)
        check(stats().startswith("5 nodes"), "undone: 5 nodes (" + stats()[:12] + ")")
        b.close()
finally:
    open(os.path.join(tmp, "stop"), "w").write("x"); time.sleep(2); r.kill(); rp.terminate()
sys.exit(1 if fails else 0)
