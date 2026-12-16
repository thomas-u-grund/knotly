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
    async seal(obj) {
      const [enc, mac] = await keys, iv = crypto.getRandomValues(new Uint8Array(16));
      const x = join(iv, new Uint8Array(await crypto.subtle.encrypt({name: "AES-CBC", iv: iv}, enc, text.encode(JSON.stringify(obj)))));
      const all = join(x, new Uint8Array(await crypto.subtle.sign("HMAC", mac, join(text.encode("up"), x))));
      let s = ""; all.forEach(b => { s += String.fromCharCode(b); });
      return {e: btoa(s)};
    },
    async open(answer) {
      const [enc, mac] = await keys, b = bytes(answer.e), x = b.slice(0, -32);
      if (!await crypto.subtle.verify("HMAC", mac, b.slice(-32), join(text.encode("down"), x))) throw new Error("changed on the way");
      return JSON.parse(new TextDecoder().decode(await crypto.subtle.decrypt({name: "AES-CBC", iv: x.slice(0, 16)}, enc, x.slice(16))));
    }
  };
}
