// Class mode of the drawing page: a student's phone or laptop. Inserted into nwdraw.html by nwdraw_class().
// DATA.classmode = {mode: "ego" | "shared", code, poll (ms)}; all requests go to the same origin.
// ego:    the student draws an own network; the page sends it (as a draft every few seconds, and when Send is pressed).
// shared: everyone edits one network; changes go to the server as records, the server's state comes back.
function startClass() {
  const C = DATA.classmode;
  document.body.classList.add("classmode");
  const bar = document.getElementById("classbar");
  const sendBtn = document.getElementById("send");
  const status = document.getElementById("status");
  sendBtn.removeEventListener("click", send);
  let sid = null;
  try { sid = localStorage.getItem("nwdraw_sid_" + C.code); } catch (e) { sid = null; }
  if (!sid || !/^[a-z0-9]{8,40}$/.test(sid)) {
    sid = rid() + rid();
    try { localStorage.setItem("nwdraw_sid_" + C.code, sid); } catch (e) { /* private window: a new id on reload */ }
  }
  let number = null, open = true, busy = false, changes = 1, sentAt = -1, wantFinal = false, lost = 0;
  const post = (path, body) => fetch("/c/" + C.code + path, {method: "POST", cache: "no-store",
    headers: {"Content-Type": "application/json"}, body: JSON.stringify(body)})
    .then(r => { if (!r.ok) throw new Error(r.status); return r.json(); });
  function info() {
    const who = number ? "You are <b>#" + number + "</b>. " : "";
    if (!open) { bar.innerHTML = who + "<b>Entries are closed.</b> Thank you!"; return; }
    if (lost > 2) { bar.innerHTML = who + "<b>No connection</b> to the teacher's computer; trying again…"; return; }
    bar.innerHTML = who + (C.mode === "ego"
      ? "Draw your network. The teacher's screen shows it small and <b>without names</b>" + (C.names ? " (unless the teacher turns names on)" : "") + ". Press <b>Send</b> when you are done; you can change it and send again."
      : "Everyone draws <b>one network together</b>. What you add appears on all screens within a few seconds.");
  }
  function lock() {
    if (open) return;
    svg.style.pointerEvents = "none";
    document.getElementById("side").querySelectorAll("input, button").forEach(b => { b.disabled = true; });
  }
  function done(r) {
    lost = 0;
    if (r.number) number = r.number;
    open = !!r.open;
    info(); lock();
  }
  function fail() { lost++; info(); }

  // a small description of the drawing for the teacher's live view: positions upwards, a map from -100 to 100
  function view() {
    const c = centre();
    const px = v => +(isMap ? (v.x - c.x) / c.r * 100 : v.x).toFixed(1);
    const py = v => +(isMap ? (c.y - v.y) / c.r * 100 : 800 - v.y).toFixed(1);
    return {map: isMap ? 1 : 0, rings: rings.length, sectors: isMap ? sectors : [], directed: directed ? 1 : 0,
      nodes: nodes.map(v => [px(v), py(v), v.group, v.shape, v.ego ? 1 : 0, clean(v.name)]),
      ties: ties.map(t => [nodes.indexOf(t.a), nodes.indexOf(t.b), t.kind])};
  }

  if (C.mode === "ego") {
    sendBtn.textContent = "Send";
    sendBtn.addEventListener("click", () => {
      const names = nodes.map(v => clean(v.name));
      if (!nodes.length) { status.textContent = "Draw at least one person first."; return; }
      if (names.some(n => !n) || new Set(names).size !== names.length) { status.textContent = "Every person needs their own name."; return; }
      wantFinal = true; changes++; push();
    });
    function push() {
      if (busy || !open) return;
      if (changes === sentAt) return;
      busy = true;
      const now = changes, fin = wantFinal;
      post("/draft", {sid: sid, text: serialize(), view: view(), final: fin})
        .then(r => {
          sentAt = now; done(r);
          if (fin && now === changes) { status.textContent = "Sent ✓ — you can still change it and send again."; sendBtn.textContent = "Sent ✓"; }
          else if (!fin) sendBtn.textContent = "Send";
        })
        .catch(fail)
        .finally(() => { busy = false; });
    }
    touch = () => { changes++; if (wantFinal) { wantFinal = false; sendBtn.textContent = "Send"; status.textContent = "Changed since you sent it: press Send again."; } };
    setInterval(push, C.poll);
    // closed by the teacher? (also when nothing changes)
    setInterval(() => { if (!busy && open) post("/draft", {sid: sid}).then(done).catch(fail); }, 5000);
    push();
    info();
    return;
  }

  // ------------------------------------------------------------ shared: one network for everybody
  sendBtn.style.display = "none";
  let v = -1, pending = [], first = true;
  const rec = x => x.a
    ? {id: x.id, a: x.a.id, b: x.b.id, value: x.value, kind: x.kind}
    : {id: x.id, name: clean(x.name), group: x.group, shape: x.shape, x: +x.x.toFixed(1), y: +x.y.toFixed(1), attrs: x.attrs};
  touch = x => {
    if (!x) return;
    if (x.deleted) pending.push({del: x.deleted.id, what: x.deleted.a ? "tie" : "node"});
    else pending.push(x.a ? {tie: rec(x)} : {node: rec(x)});
  };
  function applyOp(op) {
    if (op.del) {
      if (op.what === "tie") ties = ties.filter(t => t.id !== op.del);
      else { ties = ties.filter(t => t.a.id !== op.del && t.b.id !== op.del); nodes = nodes.filter(n => n.id !== op.del); }
    } else if (op.node) {
      let n = nodes.find(m => m.id === op.node.id);
      if (!n) { n = {id: op.node.id, ego: false, attrs: {}}; nodes.push(n); }
      Object.assign(n, op.node);
    } else if (op.tie) {
      const a = nodes.find(m => m.id === op.tie.a), b = nodes.find(m => m.id === op.tie.b);
      if (!a || !b) return;
      let t = ties.find(u => u.id === op.tie.id);
      if (!t) { t = {id: op.tie.id}; ties.push(t); }
      Object.assign(t, {a: a, b: b, value: op.tie.value, kind: op.tie.kind});
    }
  }
  function applyState(st) {
    const byId = new Map(nodes.map(n => [n.id, n]));
    nodes = st.nodes.map(r => {
      const n = byId.get(r.id) || {id: r.id, ego: false, attrs: {}};
      const moving = drag && drag.node === n;
      const keep = moving ? {x: n.x, y: n.y} : {};
      Object.assign(n, r, keep);
      return n;
    });
    const nid = new Map(nodes.map(n => [n.id, n])), tid = new Map(ties.map(t => [t.id, t]));
    ties = st.ties.filter(r => nid.has(r.a) && nid.has(r.b)).map(r => {
      const t = tid.get(r.id) || {id: r.id};
      return Object.assign(t, {a: nid.get(r.a), b: nid.get(r.b), value: r.value, kind: r.kind});
    });
    pending.forEach(applyOp);                     // changes made while the request was on its way
    const selGone = sel && !nodes.includes(sel) && !ties.includes(sel);
    if (selGone) sel = null;
    draw();
    // the panel is rebuilt only when needed, so that typing a name is not interrupted
    if (selGone) panel();
    if (first && nodes.length) fit();
    first = false;
  }
  function sync() {
    if (busy) return;
    busy = true;
    const ops = pending.splice(0);
    post("/sync", {sid: sid, since: v, ops: ops})
      .then(r => { done(r); if (r.state) { v = r.v; applyState(r.state); } })
      .catch(() => { pending = ops.concat(pending); fail(); })
      .finally(() => { busy = false; });
  }
  setInterval(sync, C.poll);
  sync();
  info();
}
