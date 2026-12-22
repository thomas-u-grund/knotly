// knotly: the class runs in this page. It opens a tunnel at the relay, answers the phones with engine.js, and shows
// your screen (teacher.html, unchanged) in a frame whose requests are answered here instead of by R.
"use strict";
(async function () {
  const cfg = HOST.config, store = "knotly:" + cfg.id;
  const say = text => { document.getElementById("msg").textContent = text; };
  const scripted = x => JSON.stringify(x).replace(/</g, "\\u003c");       // safe inside <script>
  const fill = (page, marker, text) => page.split("\n").map(line => line.includes(marker) ? text : line).join("\n");
  const bytes = s => Uint8Array.from(atob(s), ch => ch.charCodeAt(0));
  const b64 = a => { let s = ""; a.forEach(x => { s += String.fromCharCode(x); }); return btoa(s); };
  const utf = new TextEncoder();
  const concat = (...a) => { const out = new Uint8Array(a.reduce((n, x) => n + x.length, 0)); let i = 0; a.forEach(x => { out.set(x, i); i += x.length; }); return out; };

  if (navigator.locks && !await new Promise(done => navigator.locks.request(store, {ifAvailable: true}, lock => {
    done(!!lock);
    return lock ? new Promise(() => {}) : null;                // held while the page is open
  }))) { say("This session is already open in another tab. Go on there."); return; }
  Object.keys(localStorage).filter(k => k.startsWith("knotly:") && k !== store).forEach(k => {
    try { if (!(Date.now() - JSON.parse(localStorage.getItem(k)).time < 7 * 864e5)) localStorage.removeItem(k); } catch (e) { localStorage.removeItem(k); }
  });

  // ---- what was saved: a reloaded page goes on where it was
  let saved = null;
  try { saved = JSON.parse(localStorage.getItem(store)); } catch (e) { saved = null; }
  const engine = knotlyEngine.createClass(cfg, saved ? saved.state : HOST.restore);
  const avatarList = cfg.student && cfg.student.avatars ? {avatarList: engine.avatarList} : {};       // the list the phones choose from
  let tunnel = saved && saved.tunnel;
  const key = saved && saved.key ? bytes(saved.key) : crypto.getRandomValues(new Uint8Array(32));
  let timer = 0;
  const snapshot = () => JSON.stringify({time: Date.now(), state: engine.state(), tunnel: tunnel, key: b64(key)});
  const save = () => {
    clearTimeout(timer);
    timer = setTimeout(() => {
      try { localStorage.setItem(store, snapshot()); }
      catch (e) {
        console.warn("knotly: not saved", e);
        say("This browser cannot keep the session any more (its storage is full). Save the results now, with Exit on the screen.");
      }
    }, 500);
  };

  // ---- the encryption of R/seal.R, from the teacher's side: open "up", seal "down"
  const part = async (name, algorithm, use) => crypto.subtle.importKey("raw",
    await crypto.subtle.digest("SHA-256", concat(key, utf.encode(name))), algorithm, false, use);
  const enc = await part("enc", "AES-CBC", ["encrypt", "decrypt"]), mac = await part("mac", {name: "HMAC", hash: "SHA-256"}, ["sign", "verify"]);
  // the MAC covers the direction, the route, and for an answer the iv of the request it answers
  async function unseal(e, route) {
    try {
      const b = bytes(e), x = b.slice(0, -32);
      if (!await crypto.subtle.verify("HMAC", mac, b.slice(-32), concat(utf.encode("up\n" + route + "\n"), x))) return null;
      return {text: new TextDecoder().decode(await crypto.subtle.decrypt({name: "AES-CBC", iv: x.slice(0, 16)}, enc, x.slice(16))), iv: x.slice(0, 16)};
    } catch (err) { return null; }
  }
  async function seal(text, route, requestIv) {
    const iv = crypto.getRandomValues(new Uint8Array(16));
    const x = concat(iv, new Uint8Array(await crypto.subtle.encrypt({name: "AES-CBC", iv: iv}, enc, utf.encode(text))));
    return b64(concat(x, new Uint8Array(await crypto.subtle.sign("HMAC", mac, concat(utf.encode("down\n" + route + "\n"), requestIv, x)))));
  }

  // ---- the tunnel
  const relay = cfg.relay.replace(/\/+$/, "");
  const post = (path, body, withSecret) => fetch(relay + path, {method: "POST", cache: "no-store", body: body,
    headers: Object.assign({"Content-Type": "application/json"}, withSecret ? {"X-Tunnel-Code": tunnel.code, "X-Tunnel-Secret": tunnel.secret} : {})});
  async function open() {
    const r = await post("/_tunnel/open", "{}");
    if (!r.ok) throw new Error("the relay answered " + r.status);
    tunnel = await r.json();
    save();
  }
  if (tunnel) {                                              // still there?
    const r = await post("/_tunnel/poll?wait=0", '{"responses":[]}', true).catch(() => null);
    if (!r || !r.ok) tunnel = null;
  }
  try { if (!tunnel) await open(); }
  catch (e) { say("The relay " + relay + " cannot be reached: " + e.message); return; }

  // ---- the pages of the students
  const base64url = b64(key).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
  let studentPage = "";
  function pages() {
    const url = relay + "/c/" + tunnel.code + "#k=" + base64url;
    const shared = {code: tunnel.code, sealed: true};
    if (cfg.mode === "shared" && (cfg.roster || []).length) {
      const D = Object.assign({}, cfg.student, shared, avatarList);
      let page = fill(HOST.templates.roster, "/*SEAL_JS*/", HOST.templates.seal);
      studentPage = fill(page, "/*ROSTER_DATA*/", "const D = " + scripted(D) + ";");
    } else {
      const DATA = Object.assign({}, cfg.page, {classmode: Object.assign({}, cfg.student, shared, avatarList)});
      let page = fill(HOST.templates.draw, "/*NWDRAW_DATA*/", "const DATA = " + scripted(DATA) + ";");
      studentPage = fill(page, "/*NWDRAW_CLASS*/", HOST.templates.seal + "\n" + HOST.templates.classStudent);
    }
    return url;
  }
  let url = pages();

  async function handle(r) {
    const reply = (status, type, body) => ({id: r.id, status: status, type: type, body: body});
    const sp = "/c/" + tunnel.code;
    try {
      if (r.method === "GET" && r.path === sp) return reply(200, "text/html; charset=utf-8", studentPage);
      if (r.method !== "POST" || !r.path.startsWith(sp + "/")) return reply(404, "text/plain", "not found");
      const route = r.path.slice(sp.length);
      const opened = r.body.length <= 700 * 1024 ? await unseal(JSON.parse(r.body).e, route) : null;
      if (opened === null) return reply(400, "text/plain", "not sealed with the key of this session");
      const res = engine.student(route, JSON.parse(opened.text));
      save();
      if (res.status !== 200) return reply(res.status, "application/json", "{}");
      return reply(200, "application/json", JSON.stringify({e: await seal(JSON.stringify(res.body), route, opened.iv)}));
    } catch (e) { console.error(e); return reply(500, "text/plain", "error"); }
  }

  let outbox = [], stopped = false;
  async function poll() {
    if (stopped) return;
    const sent = outbox; outbox = [];
    try {
      const r = await post("/_tunnel/poll", JSON.stringify({responses: sent}), true);
      if (r.status === 404) {                                  // the relay closed it (computer asleep?): a new code
        await open(); url = pages(); show();
      } else if (!r.ok) throw new Error(r.status);
      else outbox = await Promise.all((await r.json()).requests.map(handle));
      poll();
    } catch (e) { outbox = sent.concat(outbox); setTimeout(poll, 2000); }
  }

  // ---- your screen: teacher.html in a frame, its requests answered here
  function download(name, text, type) {
    const a = document.createElement("a");
    a.href = URL.createObjectURL(new Blob([text], {type: type}));
    a.download = name; a.click();
    setTimeout(() => URL.revokeObjectURL(a.href), 1000);
  }
  window.knotlyFetch = async function (address, options) {
    const u = new URL(address, "http://knotly.invalid"), path = u.pathname.replace(/^\/t\/host/, "");
    const q = Object.fromEntries(u.searchParams), b = options && options.body ? JSON.parse(options.body) : {};
    const answer = (x, ok) => ({ok: ok !== false, status: ok === false ? 400 : 200, json: async () => x});
    if (path === "/state") return answer(JSON.parse(JSON.stringify(engine.screen(q))));
    if (path === "/reveal" || path === "/unreveal") { engine.setReveal(path === "/reveal"); save(); return answer({reveal: path === "/reveal"}); }
    if (path === "/close" || path === "/open") { engine.setOpen(path === "/open"); save(); return answer({open: path === "/open"}); }
    if (path === "/release" || path === "/restore") {
      const ok = path === "/release" ? engine.release(b.name, b.keep === true) : engine.restore(b.name);
      save(); return answer({ok: ok}, ok);
    }
    if (path === "/canvas-merge") { const ok = engine.canvasMerge(b.from, b.into); save(); return answer({ok: ok}, ok); }
    if (path === "/guest-merge") { const ok = engine.guestMerge(b.name, b.into === undefined ? null : b.into); save(); return answer({ok: ok}, ok); }
    if (path === "/full") return answer(engine.full({consenters: q.consenters === "1", pseudonyms: q.pseudonyms === "1"}));
    if (path === "/forget") { const n = engine.forget(); save(); return answer({ok: true, people: n}); }
    if (path === "/remove") { const ok = engine.remove(b.name); save(); return answer({ok: ok}, ok); }
    if (path === "/backup") {
      download("knotly-backup-" + cfg.id + ".json", JSON.stringify({knotly: 1, config: cfg, state: engine.state()}), "application/json");
      return answer({ok: true});
    }
    if (path === "/send" && cfg.client === "stata") {
      const name = "knotly-stata-" + cfg.id + ".nwdraw";
      download(name, engine.stata(), "text/plain");
      return answer({ok: true, note: "Saved " + name + " - in Stata type: nwknotly get"});
    }
    if (path === "/send") {
      const name = "knotly-result-" + cfg.id + ".json";
      download(name, JSON.stringify({knotly: 1, config: cfg, state: engine.state()}), "application/json");
      return answer({ok: true, note: "Saved " + name});
    }
    return answer({}, false);
  };
  function show() {
    const T = Object.assign({}, cfg.screen, {url: url, base: "/t/host", canMerge: true,
      qr: knotlyQR.svg(url)});
    const page = fill(HOST.templates.teacher, "/*TEACHER_DATA*/", HOST.templates.i18n + "\nwindow.fetch = parent.knotlyFetch;\nconst T = " + scripted(T) + ";\nknotlyI18n(T.language);");
    document.getElementById("screen").srcdoc = page;
    say("");
  }
  show();
  poll();
  const warn = ev => {
    try { localStorage.setItem(store, snapshot()); } catch (e) {}
    ev.preventDefault();
  };
  window.addEventListener("beforeunload", warn);
  // Exit on the screen: the class is kept, and the browser does not ask a second time
  const leave = () => {
    try { localStorage.setItem(store, snapshot()); } catch (e) {}
    window.removeEventListener("beforeunload", warn);
    location.reload();
  };
  window.knotlyHost = {url: () => url, engine: engine, leave: leave};
})();
