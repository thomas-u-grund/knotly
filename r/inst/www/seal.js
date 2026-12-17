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
