# Simulated class: real browser pages on phone-sized screens that tap, type and drag.
# python3 students.py <mode> <outdir>
import sys, time, random, math, pathlib
from playwright.sync_api import sync_playwright

mode, out = sys.argv[1], pathlib.Path(sys.argv[2])
teacher, student = out.joinpath(f"urls_{mode}.txt").read_text().split()
random.seed(3)
FIRST = ["Mia", "Ben", "Lea", "Tom", "Ida", "Max", "Zoe", "Ali", "Eva", "Jan", "Kim", "Noa"]
R = 14

def add_node(p, x, y, name):
    p.mouse.click(x, y)
    p.keyboard.press("ControlOrMeta+A"); p.keyboard.type(name); p.keyboard.press("Enter")

def tie(p, a, b):
    p.mouse.move(a[0] + R, a[1] - R); p.mouse.down()
    p.mouse.move((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, steps=4); p.mouse.move(b[0], b[1], steps=4); p.mouse.up()

with sync_playwright() as pw:
    br = pw.chromium.launch()
    tctx = br.new_context(viewport={"width": 1440, "height": 900})
    tp = tctx.new_page(); tp.goto(teacher)
    tp.on("dialog", lambda d: d.accept())
    phones = []
    n = 8 if mode == "ego" else 4
    for i in range(n):
        ctx = br.new_context(viewport={"width": 390, "height": 844}, device_scale_factor=2, is_mobile=True, has_touch=True)
        p = ctx.new_page(); p.goto(student); phones.append(p)
    time.sleep(2)
    W, H = 390, int(844 * 0.6)
    cx, cy, r = W / 2, H / 2, min(W, H) / 2 - 30
    pos = {}
    if mode == "ego":
        # each student draws 3 to 7 people on the map, ties among some, ties to "you" for most
        for k, p in enumerate(phones):
            m = random.randint(3, 7); pts = []
            for j in range(m):
                ring = random.choice([0.2, 0.5, 0.5, 0.8]); ang = random.uniform(0, 2 * math.pi)
                x, y = cx + r * ring * math.sin(ang), cy - r * ring * math.cos(ang)
                add_node(p, x, y, random.choice(FIRST) + str(j)); pts.append((x, y))
            for j in range(m):
                if random.random() < 0.75: tie(p, pts[j], (cx, cy))
            for _ in range(random.randint(1, m)):
                a, b = random.sample(range(m), 2); tie(p, pts[a], pts[b])
            pos[k] = pts
            if k == 2: time.sleep(2.5); tp.screenshot(path=str(out / "teacher_ego_early.png"))
        time.sleep(1)
        for k in (0, 1, 3, 4, 6):
            phones[k].click("#send")
        time.sleep(3.5)
        tp.screenshot(path=str(out / "teacher_ego.png"))
        phones[0].screenshot(path=str(out / "phone_ego.png"))
        # names on, freeze, then a student keeps drawing: the frozen wall must not change
        tp.click("#gear"); tp.click("#names"); time.sleep(0.5); tp.screenshot(path=str(out / "teacher_ego_names.png")); tp.click("#gear"); tp.click("#names")
        tp.click("#freeze"); before = tp.inner_html("#wall")
        add_node(phones[7], cx + 40, cy + 40, "Late"); time.sleep(4)
        assert tp.inner_html("#wall") == before, "frozen wall changed"
        tp.click("#freeze"); time.sleep(2.5)
        assert tp.inner_html("#wall") != before, "wall did not update after unfreezing"
        tp.click("#gear"); tp.click("#hide"); time.sleep(0.3); tp.screenshot(path=str(out / "teacher_ego_hidden.png")); tp.click("#gear"); tp.click("#hide")
        tp.click(".tile >> nth=1"); time.sleep(0.5); tp.screenshot(path=str(out / "teacher_ego_zoom.png")); tp.click("#mclose")
        # close entries: a later change must not arrive
        tp.click("#close"); time.sleep(1)
        add_node(phones[5], cx - 40, cy + 40, "TooLate"); time.sleep(6)          # a phone learns it when it next sends
        phones[5].screenshot(path=str(out / "phone_ego_closed.png"))
        print("closed bar:", phones[5].inner_text("#classbar"))
    else:
        # everybody says who they are (the page makes them a person of the network), at the same time
        names = ["Mia", "Ben", "Lea", "Tom"]
        for k, p in enumerate(phones):
            p.wait_for_selector("text=Who are you?")
            p.fill("div >> input[type=text] >> nth=-1", names[k]); p.click("text=Start")
        # a fifth phone tries a name that is taken
        ctx = br.new_context(viewport={"width": 390, "height": 844}, is_mobile=True, has_touch=True)
        p5 = ctx.new_page(); p5.goto(student); p5.wait_for_selector("text=Who are you?")
        p5.fill("div >> input[type=text] >> nth=-1", "mia"); p5.click("text=Start"); time.sleep(2)
        print("taken:", p5.inner_text("div >> p.help >> nth=-1"))
        time.sleep(3.5)
        # Mia adds someone outside the class
        cx0, cy0 = 195, 120
        add_node(phones[0], cx0, cy0, "Prof"); time.sleep(3)
        for k, p in enumerate(phones):
            loc = p.evaluate("nodes.map(v => [v.name, v.x * view.k + view.tx, v.y * view.k + view.ty])")
            d = {nm: (x, y) for nm, x, y in loc}
            print("phone", k, "sees", sorted(d), "bar:", p.inner_text("#classbar")[:20])
            for j in (1, 2):
                other = names[(k + j) % 4]
                if other in d and names[k] in d: tie(p, d[names[k]], d[other])
        if "Prof" in d: tie(phones[1], *[(x, y) for nm, x, y in phones[1].evaluate("nodes.map(v => [v.name, v.x * view.k + view.tx, v.y * view.k + view.ty])") if nm in ("Ben", "Prof")])
        time.sleep(4)
        counts = [p.evaluate("[nodes.length, ties.length]") for p in phones]
        print("phones (nodes, ties):", counts)
        tp.screenshot(path=str(out / "teacher_shared.png"))
        phones[0].screenshot(path=str(out / "phone_shared.png"))
    out.joinpath(f"stop_{mode}").write_text("x")
    br.close()
