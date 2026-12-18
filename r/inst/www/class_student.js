// Class mode of the drawing page: a student's phone or laptop. Inserted into knotly.html by knotly_session().
// DATA.classmode = {mode: "ego" | "shared", code, poll (ms)}; all requests go to the same origin.
// ego:    the student draws an own network; the page sends it (as a draft every few seconds, and when Send is pressed).
// shared: everyone edits one network; changes go to the server as records, the server's state comes back.
function startClass() {
  const C = DATA.classmode;
  knotlyI18n(C.language);
  document.body.classList.add("classmode");
  const bar = document.getElementById("classbar");
  const sendBtn = document.getElementById("send");
  const status = document.getElementById("status");
  sendBtn.removeEventListener("click", send);
  let sid = null;
  try { sid = localStorage.getItem("knotly_sid_" + C.code); } catch (e) { sid = null; }
  if (!sid || !/^[a-z0-9]{8,40}$/.test(sid)) {
    sid = rid() + rid();
    try { localStorage.setItem("knotly_sid_" + C.code, sid); } catch (e) { /* private window: a new id on reload */ }
  }
  let budget = false, me = null, number = null, open = true, busy = false, changes = 1, sentAt = -1, wantFinal = false, lost = 0, gone = false, misses = 0;
  // Requests cost money on a relay, so the page asks only when there is a reason to. Times are multiples of C.poll.
  if (!kinds.length) document.getElementById("kinds").closest("section").style.display = "none";
  // relative to the page, so that it works the same directly and through a relay
  const here = location.pathname.replace(/\/+$/, "");
  // with a PIN: R says when it wants it; asked once and remembered
  let pin = "", noPin = false;
  try { pin = localStorage.getItem("knotly_pin_" + C.code) || ""; } catch (e) { pin = ""; }
  function withPin(send) {
    const used = pin;
    return send(used).then(r => {
      if (!r.pin) return r;
      if (used === pin) {                               // not yet asked again by another request
        if (/Too many/.test(r.error || "")) throw new Error("wait");      // no new prompt at once: the page tries again later
        const typed = noPin ? null : prompt((r.error ? r.error + " " : "") + "PIN (the organiser says it):");
        if (typed === null) { noPin = true; throw new Error("no PIN"); }
        pin = typed.trim();
        try { localStorage.setItem("knotly_pin_" + C.code, pin); } catch (e) { /* private window */ }
      }
      return withPin(send);
    });
  }
  const wire = sealer(C.sealed);
  const sendTo = path => body => withPin(p => wire.seal(Object.assign({pin: p}, body), path).then(sent => fetch(here + path, {method: "POST", cache: "no-store",
    headers: {"Content-Type": "application/json"}, body: JSON.stringify(sent)})
    .then(r => { misses = r.status === 404 ? misses + 1 : 0; budget = r.status === 429; if (misses > 1) gone = true; if (!r.ok) throw new Error(r.status); return r.json(); }).then(a => wire.open(a, sent, path))));
  const routes = {"/join": consentGate(sendTo("/join")), "/draft": consentGate(sendTo("/draft")), "/sync": consentGate(sendTo("/sync")), "/avatar": consentGate(sendTo("/avatar"))};
  const post = (path, body) => routes[path](body);
  const avatar = avatarUI(C, body => post("/avatar", Object.assign({sid: sid}, body)), () => info());
  const esc = t => String(t).replace(/[&<>"']/g, c => ({"&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"}[c]));
  const HOW = "<b>Tap</b> empty space to add a person and type the name. <b>Drag</b> from the small circle to another person" +
    " to tie them. <b>Tap a line twice</b> to remove it. Drag a person to move them." + (isMap ? " Everybody you add is tied to <b>you</b>." : "") + (C.askName ? " Write names the same way as your own." : "");
  function info() {
    if (wire.problem) { bar.innerHTML = "<b>" + wire.problem + "</b>"; return; }
    const who = me ? "You are <b>" + esc(avatar.text() + me) + "</b>. " : number ? "You are <b>#" + number + "</b>. " : "";
    if (gone) { bar.innerHTML = who + "<b>This session has ended.</b> Thank you!"; return; }
    if (!open) { bar.innerHTML = who + "<b>Entries are closed.</b> Thank you!"; return; }
    if (noPin) { bar.innerHTML = who + "<b>A PIN is needed.</b> <a href=\"#\" onclick=\"location.reload();return false\">Tap here to enter it</a>."; return; }
    if (budget && lost) { bar.innerHTML = who + "<b>This class has used up its share of the free relay.</b> Please tell your teacher."; return; }
    if (lost > 2) { bar.innerHTML = who + "<b>No connection</b> to the organiser's computer; trying again…"; return; }
    bar.innerHTML = (C.question ? "<b style=\"font-size:15px\">" + esc(C.question) + "</b><br>" : "") + who + HOW + "<br>" + (C.mode === "ego"
      ? "Your screen shows your drawing small and <b>without names</b>" + (C.names ? " (unless the organiser turns names on)" : "") + ", and may link everybody's drawings by the names in them. Press <b>Send</b> when you are done; you can still change it."
      : C.live && liveOk ? "Everyone draws <b>one network together</b>; what you add appears on all screens."
      : "What you draw is sent to the organiser's screen, where <b>everybody's network</b> is shown together.");
  }
  function lock() {
    if (open) return;
    svg.style.pointerEvents = "none";
    document.getElementById("side").querySelectorAll("input, button").forEach(b => { b.disabled = true; });
  }
  function done(r) {
    lost = 0;
    if (r.number) number = r.number;
    if (r.me) me = r.me;
    open = !!r.open;
    avatar.update(r);
    info(); lock();
  }
  function fail() { lost++; info(); }

  // the drawing area changes size when fields appear around it: the rings, "you" and the people must move with it
  if (window.ResizeObserver) new ResizeObserver(() => window.dispatchEvent(new Event("resize"))).observe(svg);

  // ego class: who drew this, asked before anything is drawn (C.askName says how to write it); used to link
  // the drawings on your screen
  let own = "";
  // NAME-BEGIN
  // what is wrong with a name, or "". An instruction that asks for "first letter of your surname" is checked
  const nameProblem = (text, instruction) => {
    const name = String(text).trim();
    if (!/first letter of your surname/i.test(instruction)) return name.length >= 2 ? "" : "Please write your name.";
    return /^\p{L}[\p{L}\p{M}'’-]+( [\p{L}\p{M}'’-]+)* \p{L}\p{M}*\.?$/u.test(name.replace(/\s+/g, " ")) ? ""
      : "Write your first name, a space, and only the first letter of your surname, like Anna B";
  };
  // NAME-END
  const named = () => !C.askName || !nameProblem(own, C.askName);
  if (C.mode === "ego" && C.askName) {
    try { own = localStorage.getItem("knotly_own_" + C.code) || ""; } catch (e) { own = ""; }
    const keep = () => { try { localStorage.setItem("knotly_own_" + C.code, own); } catch (e) { /* private window */ } };
    const make = (tag, parent, text, style) => {
      const e = parent.appendChild(document.createElement(tag));
      if (text) e.textContent = text;
      e.style.cssText = style || "";
      return e;
    };
    const row = make("label", document.createDocumentFragment(), "Your name", "display:block;padding:8px 14px 2px");
    const field = make("input", row, "", "font:inherit;width:100%;box-sizing:border-box");
    field.type = "text"; field.maxLength = 60; field.value = own;
    field.addEventListener("input", () => { own = field.value; keep(); touch(); });
    row.id = "ownname";
    bar.before(row);
    if (!named()) {
      const gate = make("form", document.body, "", "position:fixed;inset:0;z-index:15;background:#fff;color:#1d2733;overflow:auto;padding:26px;font:17px/1.5 sans-serif");
      gate.id = "namegate";
      make("h2", gate, "Who are you?");
      make("p", gate, "Please write: " + C.askName);
      const first = make("input", gate, "", "font:inherit;width:100%;max-width:420px;box-sizing:border-box;padding:8px");
      first.type = "text"; first.maxLength = 60;
      make("p", gate, "Your name is used to link your network with those of others. Write the people you add in the same way.", "color:#5b6876;font-size:15px");
      make("button", gate, "Start", "font:inherit;padding:9px 22px").type = "submit";
      const wrong = make("p", gate, "", "color:#c53030;font-weight:600");
      wrong.id = "namewrong";
      gate.addEventListener("submit", ev => {
        ev.preventDefault();
        wrong.textContent = nameProblem(first.value, C.askName);
        if (wrong.textContent) { first.focus(); return; }
        own = field.value = first.value.trim(); keep(); gate.remove(); touch();
      });
    }
  }

  // a small description of the drawing for the teacher's live view: positions upwards, a map from -100 to 100
  function view() {
    const c = centre();
    const px = v => +(isMap ? (v.x - c.x) / c.r * 100 : v.x).toFixed(1);
    const py = v => +(isMap ? (c.y - v.y) / c.r * 100 : 800 - v.y).toFixed(1);
    return {me: clean(own), map: isMap ? 1 : 0, rings: rings.length, sectors: isMap ? sectors : [], directed: directed ? 1 : 0,
      nodes: nodes.map(v => [px(v), py(v), v.group, v.shape, v.ego ? 1 : 0, clean(v.name)]),
      ties: ties.map(t => [nodes.indexOf(t.a), nodes.indexOf(t.b), t.kind])};
  }

  if (C.mode === "ego") {
    sendBtn.textContent = "Send";
    sendBtn.addEventListener("click", () => {
      const names = nodes.map(v => clean(v.name));
      if (!named()) { status.textContent = nameProblem(own, C.askName); return; }
      if (!nodes.length) { status.textContent = "Draw at least one person first."; return; }
      if (names.some(n => !n) || new Set(names).size !== names.length) { status.textContent = "Every person needs their own name."; return; }
      wantFinal = true; changes++; push();
    });
    let asked = 0;                                   // time of the last request
    function push() {
      if (busy || gone) return;
      if (changes === sentAt) return;
      busy = true; asked = Date.now();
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
    // only a changed drawing is sent, at most every 3 polls (Send at once). A phone that is not drawing asks
    // nothing: it learns that entries are closed when it next sends; R refuses late changes anyway.
    setInterval(() => {
      if (busy || gone || document.hidden || changes === sentAt) return;
      if ((wantFinal && !lost) || Date.now() - asked >= 3 * C.poll) push();
    }, C.poll);
    // screen locked or tab left: send what is there; back again: look at once
    document.addEventListener("visibilitychange", () => { if (document.hidden) push(); });
    push();
    info();
    return;
  }

  // ------------------------------------------------------------ shared: one network for everybody
  sendBtn.style.display = "none";
  let v = -1, pending = [], first = true, wait = 2, next = 0, restored = false, liveOk = true;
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
    const before = nodes.length;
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
    if (nodes.length && (first || (nodes.length > before && !drag))) fit();     // newcomers stay in view
    first = false;
  }
  function sync() {
    if (busy || gone) return;
    busy = true;
    const ops = pending.splice(0);
    // without live view the phone gets its own drawing once (after a reload) and then only sends: it never asks "anything new?"
    const quiet = C.mode === "shared" && !(C.live && liveOk), onlyMine = quiet && !restored;
    post("/sync", {sid: sid, since: v, ops: ops, quiet: quiet && restored})
      .then(r => {
        done(r);
        if (typeof r.live === "boolean" && r.live !== liveOk) { liveOk = r.live; info(); }      // the live view is for the first phones only
        if (r.state) {
          v = r.v;
          const mine = st => ({nodes: st.nodes.filter(n => n.by === number), ties: st.ties.filter(t => t.by === number)});
          applyState(onlyMine ? mine(r.state) : r.state);
        }
        if (quiet && (r.state || r.number)) restored = true;
        // others are drawing: every 2 polls; nothing new: more rarely, up to every 8 (a relay is paid by the request)
        wait = !open ? 40 : (r.state || ops.length) ? 2 : Math.min(8, wait * 1.5);
        next = quiet && restored ? Infinity : Date.now() + wait * C.poll;
      })
      .catch(() => { pending = ops.concat(pending); fail(); next = Date.now() + Math.min(20, 2 * lost) * C.poll; })
      .finally(() => { busy = false; });
  }
  // with identify: every student is a person of the network; ties a student draws are recorded as theirs
  function ask() {
    const box = html("div", {}, document.body);
    box.style.cssText = "position:fixed;inset:0;background:rgba(20,28,38,.55);display:flex;align-items:center;justify-content:center;z-index:9";
    const card = html("div", {}, box);
    card.style.cssText = "background:#fff;border-radius:12px;padding:18px;width:min(92vw,420px);display:flex;flex-direction:column;gap:10px";
    html("h1", {textContent: "Who are you?"}, card);
    html("p", {className: "help", textContent: C.roster ? "Choose your name." : "Type your name as the others know you. You appear in the network under this name."}, card);
    let input;
    if (C.roster) {
      input = html("select", {}, card);
      input.style.cssText = "font:inherit;padding:7px";
      html("option", {value: "", textContent: "…"}, input);
      C.roster.forEach(n => html("option", {value: n, textContent: n}, input));
    } else input = html("input", {type: "text"}, card);
    const msg = html("p", {className: "help"}, card);
    const go = html("button", {className: "primary", textContent: "Start"}, card);
    const join = () => {
      const name = clean(input.value);
      if (!name) { msg.textContent = "Please give your name."; return; }
      post("/join", {sid: sid, name: name}).then(r => {
        if (r.error) { msg.textContent = r.error; return; }
        done(r); box.remove(); v = -1; sync();
      }).catch(() => { msg.textContent = "No connection to the organiser's computer; try again."; });
    };
    go.addEventListener("click", join);
    input.addEventListener("keydown", ev => { if (ev.key === "Enter") join(); });
    if (input.focus) input.focus();
  }
  setInterval(() => {                               // own changes go out at the next tick
    if ((C.identify && !me) || (document.hidden && !pending.length)) return;
    if ((pending.length && !lost) || Date.now() >= next) sync();
  }, C.poll);
  document.addEventListener("visibilitychange", () => { if (!document.hidden) next = 0; });
  if (C.identify) post("/join", {sid: sid}).then(r => { done(r); if (!me) ask(); else sync(); }).catch(() => { fail(); ask(); });
  else sync();
  info();
}
