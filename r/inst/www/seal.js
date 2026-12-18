// end-to-end encryption through a relay (see R/seal.R): the key is after "#" in the address and is never sent
function sealer(wanted) {
  const same = x => Promise.resolve(x);
  if (!wanted) return {seal: same, open: same, problem: ""};
  const k = new URLSearchParams(location.hash.slice(1)).get("k");
  const problem = !k ? "Please open the class with the QR code or the complete link."
    : !(window.crypto && crypto.subtle) ? "This browser cannot encrypt. Please use a current one." : "";
  if (problem) return {seal: () => Promise.reject(new Error(problem)), open: same, problem: problem};
  const bytes = s => Uint8Array.from(atob(s), c => c.charCodeAt(0));
  const text = new TextEncoder();
  const join = (...a) => { const out = new Uint8Array(a.reduce((n, x) => n + x.length, 0)); let i = 0; a.forEach(x => { out.set(x, i); i += x.length; }); return out; };
  const key = bytes(k.replace(/-/g, "+").replace(/_/g, "/"));
  const part = async (name, algorithm, use) => crypto.subtle.importKey("raw", await crypto.subtle.digest("SHA-256", join(key, text.encode(name))), algorithm, false, use);
  const keys = Promise.all([part("enc", "AES-CBC", ["encrypt", "decrypt"]), part("mac", {name: "HMAC", hash: "SHA-256"}, ["sign", "verify"])]);
  return {
    problem: "",
    // the MAC covers the direction, the route and, for an answer, the iv of the request it answers (see R/seal.R)
    async seal(obj, route) {
      const [enc, mac] = await keys, iv = crypto.getRandomValues(new Uint8Array(16));
      const x = join(iv, new Uint8Array(await crypto.subtle.encrypt({name: "AES-CBC", iv: iv}, enc, text.encode(JSON.stringify(obj)))));
      const all = join(x, new Uint8Array(await crypto.subtle.sign("HMAC", mac, join(text.encode("up\n" + route + "\n"), x))));
      let s = ""; all.forEach(b => { s += String.fromCharCode(b); });
      return {e: btoa(s)};
    },
    async open(answer, sent, route) {
      const [enc, mac] = await keys, b = bytes(answer.e), x = b.slice(0, -32), iv = bytes(sent.e).slice(0, 16);
      if (!await crypto.subtle.verify("HMAC", mac, b.slice(-32), join(text.encode("down\n" + route + "\n"), iv, x))) throw new Error("changed on the way");
      return JSON.parse(new TextDecoder().decode(await crypto.subtle.decrypt({name: "AES-CBC", iv: x.slice(0, 16)}, enc, x.slice(16))));
    }
  };
}
// consent: nothing is recorded before the person agrees; the server says when it wants it
function consentGate(send) {
  let agreed = false, waiting = null;
  function ask(text) {
    return waiting || (waiting = new Promise((yes, no) => {
      const box = document.createElement("div");
      box.id = "consent";
      box.style.cssText = "position:fixed;inset:0;z-index:20;background:#fff;color:#1d2733;overflow:auto;padding:22px;font:16px/1.5 sans-serif";
      const say = document.createElement("p");
      say.style.whiteSpace = "pre-wrap";
      say.textContent = text;
      box.appendChild(say);
      const button = (label, style, then) => {
        const b = document.createElement("button");
        b.type = "button"; b.textContent = label;
        b.style.cssText = "font:inherit;display:block;width:100%;margin-top:10px;padding:12px;border-radius:8px;border:1px solid #c3ccd5;" + style;
        b.addEventListener("click", then);
        box.appendChild(b);
      };
      button("I agree to take part", "background:#1f6feb;color:#fff", () => { agreed = true; box.remove(); yes(); });
      button("I do not agree", "background:#fff", () => { box.textContent = "Thank you. Nothing was recorded. You can close this page."; no(new Error("no consent")); });
      document.body.appendChild(box);
    }));
  }
  const attempt = body => send(Object.assign(agreed ? {consent: true} : {}, body))
    .then(r => r.consent && !agreed ? ask(r.consent).then(() => attempt(body)) : r);
  return attempt;
}

// avatars on the phones (shared by both phone pages): a small button at the top right shows one's own avatar and opens a
// grid to choose one from. D: the page's settings (D.avatars: "unique" | "repeat" | "", D.avatarList); send(body) asks the
// organiser's computer; changed() lets the page draw again.
const AVATAR_RING = ["", "#ff8f00", "#1e66f5", "#2ea043", "#a855f7", "#e11d48", "#0891b2", "#854d0e"];
function avatarUI(D, send, changed) {
  if (!D.avatars) return {update() {}, text: () => "", opened() {}};
  const state = {avatar: null, colour: 0, taken: []};
  let panel = null, said = "", asked = false;
  const el = (tag, css, parent, text) => { const e = document.createElement(tag); e.style.cssText = css || ""; if (text) e.textContent = text; if (parent) parent.appendChild(e); return e; };
  const badge = (parent, size) => {
    const b = el("span", "display:inline-block;line-height:1;border-radius:50%;padding:3px;font-size:" + size + "px;" +
      (state.colour > 0 ? "border:3px solid " + AVATAR_RING[state.colour % 8] + ";" : "border:3px solid transparent;"), parent, state.avatar || "\u{1F642}");
    if (state.avatar && state.colour > 0) el("sup", "font-size:" + Math.round(size / 2.4) + "px;margin-left:2px;color:" + AVATAR_RING[state.colour % 8], b.parentNode || parent, String(state.colour + 1));
    return b;
  };
  const button = el("button", "position:fixed;top:6px;right:8px;z-index:12;background:#fff;border:1px solid #c3ccd5;border-radius:24px;padding:2px 8px;font:inherit;display:none");
  button.setAttribute("aria-label", "Choose an avatar");
  const draw = () => {
    button.textContent = "";
    badge(button, 24);
    button.style.display = api.me ? "" : "none";
    const head = document.querySelector("header");                       // the title must not run under the button
    if (head) head.style.paddingRight = api.me ? "64px" : "";
    if (panel) fill();
  };
  const fill = () => {
    panel.textContent = "";
    el("h2", "margin:0 0 6px", panel, state.avatar ? "Your avatar" : "Choose your avatar");
    el("p", "margin:0 0 10px;color:#5b6876", panel, D.avatars === "unique" ? "Everybody has a different one." : "If somebody has the same, a coloured ring tells you apart.");
    const grid = el("div", "display:grid;grid-template-columns:repeat(5,1fr);gap:8px;max-width:420px", panel);
    D.avatarList.forEach(a => {
      const gone = state.taken.includes(a) && a !== state.avatar;
      const b = el("button", "font-size:30px;line-height:1;padding:6px 0;border-radius:12px;border:2px solid " + (a === state.avatar ? "#1e66f5" : "#d5dbe1") + ";background:" + (gone ? "#eceff2" : "#fff") + ";opacity:" + (gone ? ".35" : "1"), grid, a);
      b.disabled = gone;
      b.onclick = () => send({avatar: a}).then(r => { said = r.error || ""; api.update(r); }).catch(() => { said = "No connection; try again."; draw(); });
    });
    if (said) el("p", "color:#c53030;font-weight:600", panel, said);
    const close = el("button", "margin-top:14px;font:inherit;padding:9px 22px", panel, state.avatar ? "Done" : "Later");
    close.onclick = () => { panel.remove(); panel = null; };
  };
  const open = () => {
    if (panel) return;
    panel = el("div", "position:fixed;inset:0;z-index:20;background:#fff;color:#1d2733;overflow:auto;padding:22px;font:17px/1.5 sans-serif", document.body);
    fill();
  };
  button.onclick = open;
  document.body.appendChild(button);
  const api = {
    me: false,
    // the answer of a request: the avatar, the colour of the ring and the avatars that cannot be chosen
    update(r) {
      if (r.me) api.me = true;
      if ("avatarsTaken" in r) { state.taken = r.avatarsTaken || []; state.avatar = r.avatar || null; state.colour = r.avatarColour || 0; }
      if (api.me && !state.avatar && !asked) { asked = true; open(); }
      if (panel && state.avatar && r.ok) { panel.remove(); panel = null; }
      draw(); changed();
    },
    text: () => state.avatar ? state.avatar + (state.colour > 0 ? " (" + (state.colour + 1) + ")" : "") + " " : "",
  };
  return api;
}
