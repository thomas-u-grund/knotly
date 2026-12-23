// knotly: the class itself, run by the teacher's browser. It answers the same requests as the server in R
// (R/class.R, R/roster.R, R/css.R, R/extras.R), with the same rules: what a phone may do is decided here, never
// by the phone. No page, no network in this file, so that it can be tested on its own.
"use strict";
(function (root) {

function createClass(cfg, saved, opts) {
  const now = (opts && opts.now) || (() => Date.now() / 1000);
  const random = (opts && opts.random) || (() => {
    const a = new Uint32Array(1); root.crypto.getRandomValues(a); return a[0] / 4294967296;
  });
  const pick = (chars, n) => Array.from({length: n}, () => chars[Math.floor(random() * chars.length)]).join("");
  const shuffle = a => { for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
  const has = (o, k) => Object.prototype.hasOwnProperty.call(o, k);
  const dict = () => Object.create(null);                       // ids and names come from phones
  const revive = o => Object.assign(dict(), o || {});
  const list = x => Array.isArray(x) ? x : [];
  const str = x => typeof x === "string" ? x : "";

  const kinds = list(cfg.kinds), about = list(cfg.about), attrs = list(cfg.attrs);
  const roster = list(cfg.roster), listMode = cfg.mode === "shared" && roster.length > 0;
  const identify = cfg.mode === "shared" && cfg.identify !== false;
  const directed = listMode || !!cfg.directed;
  const css = listMode && cfg.css || null, cssSize = Math.max(2, cfg.cssSize || 8);
  const oneWay = listMode && list(cfg.labels).length === 1;
  // guests: people who are not on the roster, added by a participant (at most this many each; 0 = not allowed). Not with css, which needs a fixed roster
  const guestMax = listMode && !css && cfg.student && Number(cfg.student.guests) > 0 ? Math.min(50, Math.floor(Number(cfg.student.guests))) : 0;
  const show = cfg.show || "names";
  // avatars: an emoji of this list stands for a person on the screen (the same list as in the R package); the same one
  // can be held by AVATAR_RINGS people, told apart by the colour of a ring
  const AVATARS = ["\u{1F98A}", "\u{1F43C}", "\u{1F428}", "\u{1F981}", "\u{1F42F}", "\u{1F438}", "\u{1F435}", "\u{1F427}",
    "\u{1F989}", "\u{1F984}", "\u{1F419}", "\u{1F98B}", "\u{1F422}", "\u{1F42C}", "\u{1F992}", "\u{1F993}",
    "\u{1F418}", "\u{1F994}", "\u{1F41D}", "\u{1F41E}", "\u{1F980}", "\u{1F433}", "\u{1F99C}", "\u{1F9A9}",
    "\u{1F430}", "\u{1F43B}", "\u{1F436}", "\u{1F431}", "\u{1F42D}", "\u{1F439}", "\u{1F437}", "\u{1F42E}",
    "\u{1F414}", "\u{1F986}", "\u{1F985}", "\u{1F43A}", "\u{1F99D}", "\u{1F40C}", "\u{1F420}", "\u{1F335}"];
  const AVATAR_RINGS = 8;
  const avatarMode = cfg.student && (cfg.student.avatars === "unique" || cfg.student.avatars === "repeat") && (listMode || identify) ? cfg.student.avatars : "";

  // ---------------------------------------------------------------- the state
  const c = saved ? JSON.parse(JSON.stringify(saved)) : {
    open: true, students: {}, nodes: {}, ties: {}, claimed: {}, reports: {}, aside: {}, subset: {}, first: {},
    alias: {}, gone: {}, passed: [], wrong: {}, consented: {}, joined: {}, avatars: {}, v: 0, codes: null};
  ["students", "nodes", "ties", "claimed", "reports", "aside", "subset", "first", "alias", "gone", "consented", "joined", "avatars"].forEach(k => { c[k] = revive(c[k]); });

  if (!saved && listMode) {
    const n = roster.length;
    let places = roster.map((name, i) => {
      if (n <= 30) { const a = 2 * Math.PI * i / n, r = Math.max(150, 14 * n); return [450 + r * Math.sin(a), 400 - r * Math.cos(a)]; }
      const k = Math.ceil(Math.sqrt(n)); return [100 + 80 * (i % k), 100 + 80 * Math.floor(i / k)];
    });
    if (show !== "names") places = shuffle(places);             // places must not give names away
    roster.forEach((name, i) => { c.nodes["p" + (i + 1)] = {id: "p" + (i + 1), name: name, group: 1, shape: 1, x: places[i][0], y: places[i][1]}; });
    if (cfg.codes) {
      c.codes = dict();
      const taken = new Set();
      roster.forEach(name => {
        let x = cfg.codes === true ? null : str(cfg.codes[name]).trim().toUpperCase();
        while (x === null || cfg.codes === true && taken.has(x)) x = pick("ABCDEFGHJKMNPQRSTUVWXYZ23456789", 5);
        taken.add(x); c.codes[name] = x;
      });
    }
  }
  if (c.codes) c.codes = revive(c.codes);

  const rosterId = name => Object.keys(c.nodes).find(i => c.nodes[i].name === name) || null;
  const heldBy = sid => Object.keys(c.claimed).find(i => c.claimed[i] === sid) || null;
  // what a phone needs to know: its own avatar and the ones it cannot choose
  function avatarInfo(sid) {
    if (!avatarMode) return {};
    const id = heldBy(sid), mine = id && c.avatars[id], held = Object.keys(c.avatars).filter(i => i !== id).map(i => c.avatars[i].a);
    const gone = avatarMode === "unique" ? Array.from(new Set(held)) : AVATARS.filter(a => held.filter(h => h === a).length >= AVATAR_RINGS);
    return {avatar: mine ? mine.a : undefined, avatarColour: mine ? mine.k : undefined, avatarsTaken: gone};
  }
  function avatarChoose(sid, emoji) {
    const id = heldBy(sid);
    if (!avatarMode) return {error: "Avatars are not used in this session."};
    if (!id) return {error: "Say who you are first."};
    if (!c.open) return {error: "Entries are closed."};
    if (typeof emoji !== "string" || !AVATARS.includes(emoji)) return {error: "Please choose one of the avatars."};
    const others = Object.keys(c.avatars).filter(i => i !== id).map(i => c.avatars[i]).filter(a => a.a === emoji);
    if ((avatarMode === "unique" && others.length) || others.length >= AVATAR_RINGS) return Object.assign({error: "That avatar is taken. Please choose another."}, avatarInfo(sid));
    const used = new Set(others.map(a => a.k));
    let k = 0; while (used.has(k)) k++;
    c.avatars[id] = {a: emoji, k: k};
    c.v++;
    return Object.assign({ok: true}, avatarInfo(sid));
  }
  const nameOf = id => c.nodes[id].name;

  // all reported ties: one per from, to and kind, with who reported it
  function rosterTies() {
    const rows = new Map();
    Object.keys(c.reports).forEach(id => c.reports[id].ties.forEach(t => {
      const out = t.dir === "out", from = out ? id : t.other, to = out ? t.other : id, key = from + " " + to + " " + t.kind;
      const r = rows.get(key) || {a: from, b: to, kind: t.kind, by_sender: false, by_receiver: false};
      if (out) {
        r.by_sender = true; if (t.tq) r.tq = t.tq;
        if (tieAbout.length && t.tq && t.tq[tieAbout[0].name]) r.value = tieAbout[0].choices.indexOf(t.tq[tieAbout[0].name]) + 1;   // the width of the line, and the weight
      } else r.by_receiver = true;
      rows.set(key, r);
    }));
    return Array.from(rows.values());
  }

  // ---------------------------------------------------------------- who may ask
  // at most 30 wrong tries a minute for each phone, and 300 for all of them (a phone can have any number of ids).
  // The right PIN or code is always accepted: one phone cannot lock out the others.
  const recent = a => (Array.isArray(a) ? a : []).filter(t => t > now() - 60);
  const tooMany = sid => {
    if (Array.isArray(c.wrong)) c.wrong = {};                       // an older save
    const all = recent(c.wrong["*"]); c.wrong["*"] = all;
    const mine = recent(c.wrong[sid]); c.wrong[sid] = mine;
    return mine.length >= 30 || all.length >= 300;
  };
  const wrongTry = sid => { tooMany(sid); c.wrong[sid].push(now()); c.wrong["*"].push(now()); };
  function pinCheck(sid, pin) {
    if (typeof sid !== "string") return {pin: true};
    if (c.passed.includes(sid)) return null;
    const given = str(pin).trim().toUpperCase();
    if (given && given === String(cfg.pin).toUpperCase()) { c.passed.push(sid); return null; }
    if (tooMany(sid)) return {pin: true, error: "Too many wrong tries. Wait a minute."};
    if (given) wrongTry(sid);
    return given ? {pin: true, error: "That PIN is not right."} : {pin: true};
  }
  // what a phone sends is checked field by field: one value of the right kind, or nothing
  const cut = (s, n) => { const a = Array.from(s); return a.length > n ? a.slice(0, n).join("") : s; };      // never in the middle of an emoji
  const text = (x, n) => typeof x === "string" ? cut(x, n) : "";
  const num = (x, d) => typeof x === "number" && isFinite(x) ? x : d;
  const whole = (x, d) => typeof x === "number" && isFinite(x) ? Math.trunc(x) : d;
  const id = x => typeof x === "string" && x.length > 0 && x.length <= 80 ? x : null;
  // the small description of a drawing for the teacher's screen; anything else is dropped
  function cleanView(v) {
    if (!v || typeof v !== "object" || Array.isArray(v)) return null;
    const pt = n => Array.isArray(n) && n.length >= 6 && [0, 1, 2, 3, 4].every(i => typeof n[i] === "number" && isFinite(n[i])) && typeof n[5] === "string";
    if (!Array.isArray(v.nodes) || v.nodes.length > 2000 || !v.nodes.every(pt)) return null;
    const nodes = v.nodes.map(n => [n[0], n[1], n[2], n[3], n[4], cut(n[5], 80)]);
    if (!Array.isArray(v.ties) || v.ties.length > 10000) return null;
    const ties = v.ties.filter(t => Array.isArray(t) && Number.isInteger(t[0]) && Number.isInteger(t[1]) && t[0] >= 0 && t[1] >= 0 &&
      t[0] < nodes.length && t[1] < nodes.length).map(t => [t[0], t[1], whole(t[2], 0)]);
    return {me: text(v.me, 80), map: v.map ? 1 : 0, rings: Math.max(1, Math.min(10, whole(v.rings, 1))), directed: v.directed ? 1 : 0,
      sectors: Array.isArray(v.sectors) ? v.sectors.slice(0, 12).map(x => text(x, 40)) : [], nodes: nodes, ties: ties};
  }
  // the drawing as text: only the lines of the file format, so that nothing else can be written into the export
  const drawingText = s => s.slice(0, 512 * 1024).split("\n").filter(l => /^(nwdraw|A|K|R|N|T)(\t|$)/.test(l)).join("\n") + "\n";
  function student(sid) {
    if (typeof sid !== "string" || !/^[a-z0-9]{8,40}$/.test(sid)) return null;
    if (!has(c.students, sid)) {
      if (Object.keys(c.students).length >= 2000) return null;
      c.students[sid] = {number: Object.keys(c.students).length + 1, text: null, view: null, final: false, me: null, node: null};
    }
    return c.students[sid];
  }

  // ---------------------------------------------------------------- a class with a roster
  function cssSubset(id) {
    if (!c.subset[id]) {
      const others = Object.keys(c.nodes).filter(i => i !== id), used = dict();
      Object.values(c.subset).forEach(s => s.forEach(i => { used[i] = (used[i] || 0) + 1; }));
      c.subset[id] = shuffle(others).sort((a, b) => (used[a] || 0) - (used[b] || 0)).slice(0, cssSize);
    }
    return c.subset[id];
  }
  const cssSet = (id, ties) => css === "full" ? Object.keys(c.nodes).filter(i => i !== id)
    : css === "random" ? cssSubset(id) : Array.from(new Set(ties.map(t => t.other)));
  const kindOf = k => { const v = k === undefined || k === null ? 0 : Number(k); return Number.isInteger(v) && v >= 0 && v <= kinds.length ? v : null; };
  const unique = a => Array.from(new Map(a.map(x => [JSON.stringify(x), x])).values());

  function join(sid, name, code) {
    const everyone = Object.values(c.nodes).filter(v => !v.guest).map(v => v.name);      // only now, after the PIN; guests are not names to claim
    const mine = heldBy(sid);
    // with personal codes nobody sees the list without one
    const hide = x => c.codes ? Object.assign(x, {roster: undefined, taken: undefined, code: true}) : x;
    const taken = () => Object.keys(c.claimed).filter(i => i !== heldBy(sid)).map(nameOf);
    const state = id => {
      const r = c.reports[id] || {ties: []};
      return {open: c.open, roster: everyone, me: nameOf(id), done: !!r.done, about: r.about,
        ties: r.ties.map(t => Object.assign({other: nameOf(t.other), dir: t.dir, kind: t.kind}, t.tq && Object.keys(t.tq).length ? {tq: t.tq} : {})),
        css: list(r.css).map(t => ({from: nameOf(t.from), to: nameOf(t.to), kind: t.kind})),
        unsure: list(r.unsure).map(nameOf),
        subset: css === "random" ? cssSubset(id).map(nameOf) : undefined, ...avatarInfo(sid), ...guestInfo(id)};
    };
    if (mine) return state(mine);                                  // one phone, one name, until you release it
    const given = str(code).trim().toUpperCase();
    const asked = name !== undefined && name !== null;
    if (!asked && !(c.codes && given)) return hide({open: c.open, roster: everyone, taken: taken()});
    if (!c.open) return hide({open: false, error: "Entries are closed.", taken: taken()});
    let id = asked ? rosterId(String(name)) : null;
    if (c.codes) {                                                  // the code says who it is
      const owner = given ? Object.keys(c.codes).find(n => c.codes[n] === given) : undefined;
      if (!owner && tooMany(sid)) return hide({open: c.open, error: "Too many wrong tries. Wait a minute."});
      if (!owner || asked && owner !== String(name)) {
        if (given) wrongTry(sid);
        return hide({open: c.open, error: given ? "That code is not right." : undefined});
      }
      id = rosterId(owner);
    }
    if (id && c.nodes[id].guest) id = null;                         // an added person is not a name to claim
    if (!id) return {open: c.open, error: "Please choose your name from the list.", taken: taken()};
    if (c.claimed[id]) return hide({open: c.open, error: nameOf(id) + " is already taken. If that is you, tell the organiser.", taken: taken()});
    c.claimed[id] = sid;
    c.joined[id] = now();
    return state(id);
  }

  const tieAbout = list(cfg.student && cfg.student.tieAbout);
  function cleanTq(tq) {
    const out = {};
    tieAbout.forEach(a => { const v = tq && has(tq, a.name) ? String(tq[a.name]).trim().slice(0, 60) : ""; if (v && a.choices.includes(v)) out[a.name] = v; });
    return out;
  }
  // the picture of the whole network for a phone, once, on request, when the teacher has shown the result
  function rosterView(sid) {
    const id = heldBy(sid);
    if (!id || !c.reveal) return {wait: true};
    const nodes = Object.keys(c.nodes).map(i => withAvatar(Object.assign({id: i}, c.nodes[i])))
      .sort((p, q) => (p.x - q.x) || (p.y - q.y));
    const at = new Map(nodes.map((v, i) => [v.id, i]));
    return {wait: false,
      nodes: nodes.map(v => Object.assign({x: v.x, y: v.y, name: show === "names" ? v.name : "", me: v.id === id}, v.avatar ? {avatar: v.avatar, avatar_colour: v.avatar_colour} : {})),
      ties: rosterTies().map(t => ({a: at.get(t.a), b: at.get(t.b)}))};
  }
  // a phone sends all its ties each time, so a lost or repeated request does no harm
  function report(sid, b) {
    const id = heldBy(sid);
    if (!id) return {open: c.open, released: true};
    if (!c.open) return {open: false};
    const dirs = oneWay && css !== "full" ? ["out"] : ["out", "in"];
    const ties = unique(list(b.ties).slice(0, 4000).map(t => {
      const other = rosterId(str(t && t.other)), kind = t ? kindOf(t.kind) : null;
      if (!other || other === id || !dirs.includes(t.dir) || kind === null) return null;
      return {other: other, dir: t.dir, kind: kind, tq: t.dir === "out" ? cleanTq(t.tq) : undefined};
    }).filter(x => x));
    const most = cfg.student && Number(cfg.student.maxTies) > 0 ? Number(cfg.student.maxTies) : 0, seen = {};
    const kept = most ? ties.filter(t => { const k = t.kind + " " + t.dir; seen[k] = (seen[k] || 0) + 1; return seen[k] <= most; }) : ties;
    const r = {ties: kept, done: b.final === true, at: now()};
    if (css) {
      const set = new Set(cssSet(id, kept));
      r.css = unique(list(b.css).slice(0, 20000).map(t => {
        const from = rosterId(str(t && t.from)), to = rosterId(str(t && t.to)), kind = t ? kindOf(t.kind) : null;
        if (!from || !to || from === to || !set.has(from) || !set.has(to) || kind === null) return null;
        return {from: from, to: to, kind: kind};
      }).filter(x => x));
      r.unsure = list(b.unsure).slice(0, 2000).map(n => rosterId(str(n))).filter(x => x);
    }
    if (about.length) {
      r.about = {};
      about.forEach(a => {
        const given = b.about && has(b.about, a.name) ? String(b.about[a.name]).trim().slice(0, 60) : "";
        if (given && (!a.choices.length || a.choices.includes(given))) r.about[a.name] = given;
      });
    }
    c.reports[id] = r;
    return Object.assign({open: c.open}, guestInfo(id));
  }

  // ---------------------------------------------------------------- people who are not on the roster
  const fold = x => String(x).normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
  const guestIds = () => Object.keys(c.nodes).filter(i => c.nodes[i].guest);
  function guestInfo(id) {
    if (!guestMax) return {};
    const mine = guestIds().filter(i => c.nodes[i].by === id).length;
    return {guests: guestIds().map(i => c.nodes[i].name), guestsLeft: Math.max(0, guestMax - mine)};
  }
  function guestAdd(sid, name) {
    const id = heldBy(sid);
    if (!guestMax) return {error: "Adding people is not used in this session."};
    if (!id) return {error: "Say who you are first."};
    if (!c.open) return {error: "Entries are closed."};
    const nm = cut(String(name === undefined || name === null ? "" : name).replace(/[\u0000-\u001f\u007f]+/g, " ").replace(/\s+/g, " ").trim(), 60);
    if (!nm) return {error: "Please type a name."};
    const same = Object.keys(c.nodes).find(i => fold(c.nodes[i].name) === fold(nm));
    if (same) return Object.assign({ok: true, existing: c.nodes[same].name}, guestInfo(id));
    if (guestIds().length >= 500) return Object.assign({error: "No more people can be added."}, guestInfo(id));
    if (guestInfo(id).guestsLeft < 1) return Object.assign({error: "You have added as many people as you can (" + guestMax + ")."}, guestInfo(id));
    let n = 1; while (c.nodes["g" + n]) n++;
    const all = Object.values(c.nodes), xs = all.map(v => v.x), ys = all.map(v => v.y), me = c.nodes[id];
    let x, y;
    if (show === "names") { const a = random() * 2 * Math.PI; x = me.x + 60 * Math.cos(a); y = me.y + 60 * Math.sin(a); }       // next to who added them
    else { x = Math.min.apply(null, xs) + random() * (Math.max.apply(null, xs) - Math.min.apply(null, xs) + 1); y = Math.min.apply(null, ys) + random() * (Math.max.apply(null, ys) - Math.min.apply(null, ys) + 1); }   // a place must not say who added them
    c.nodes["g" + n] = {id: "g" + n, name: nm, group: 1, shape: 1, x: x, y: y, guest: true, by: id};
    c.v++;
    return Object.assign({ok: true, name: nm}, guestInfo(id));
  }
  // the teacher joins a guest to another person (or drops the guest with the ties): what was said about the guest is said about the other
  function guestMerge(fromName, toName) {
    const f = rosterId(fromName), t = toName === null || toName === undefined ? null : rosterId(toName);
    if (!f || !c.nodes[f].guest || (toName !== null && toName !== undefined && (!t || t === f))) return false;
    const fix = (r, owner) => {
      const seen = new Set();
      r.ties = r.ties.map(x => x.other === f ? Object.assign({}, x, {other: t}) : x).filter(x => x.other && x.other !== owner)
        .filter(x => { const k = x.other + " " + x.dir + " " + x.kind; if (seen.has(k)) return false; seen.add(k); return true; });
    };
    Object.keys(c.reports).forEach(id => fix(c.reports[id], id));
    Object.keys(c.aside).forEach(name => { const id = rosterId(name); (c.aside[name] || []).forEach(r => fix(r, id)); });
    Object.keys(c.nodes).forEach(i => { if (c.nodes[i].by === f) c.nodes[i].by = t || c.nodes[i].by; });
    delete c.nodes[f];
    c.v++;
    return true;
  }
  const guestRows = () => guestIds().map(i => ({name: c.nodes[i].name, by: c.nodes[c.nodes[i].by] ? c.nodes[c.nodes[i].by].name : "",
    ties: Object.keys(c.reports).reduce((s, id) => s + c.reports[id].ties.filter(x => x.other === i).length, 0)}));
  const rosterStatus = () => Object.values(c.nodes).filter(v => !v.guest).map(v =>
    ({name: v.name, claimed: !!c.claimed[v.id], done: !!(c.reports[v.id] && c.reports[v.id].done), aside: !!(c.aside[v.name] || []).length}));
  function release(name, keep) {
    const id = rosterId(name);
    if (!id) return false;
    delete c.claimed[id];
    delete c.joined[id];
    delete c.avatars[id];
    if (!keep && c.reports[id]) { (c.aside[name] = c.aside[name] || []).push(c.reports[id]); delete c.reports[id]; }
    return true;
  }
  function restore(name) {
    const id = rosterId(name), aside = id && c.aside[name];
    if (!aside || !aside.length) return false;
    const back = aside.pop();
    if (c.reports[id]) aside.push(c.reports[id]);
    c.reports[id] = back;
    return true;
  }

  // ---------------------------------------------------------------- one network drawn together on a canvas
  const withAvatar = v => c.avatars[v.id] ? Object.assign(v, {avatar: c.avatars[v.id].a, avatar_colour: c.avatars[v.id].k}) : v;
  const sharedState = () => ({nodes: Object.values(c.nodes).map(v => withAvatar(Object.assign({student: !!c.claimed[v.id]}, v))),
                              ties: Object.values(c.ties)});
  function canvasJoin(sid, s, name) {
    name = cut(String(name).replace(/[\t\r\n]+/g, " ").trim(), 60);
    if (!name) return {error: "Please give your name."};
    const same = Object.keys(c.nodes).filter(i => c.nodes[i].name.toLowerCase() === name.toLowerCase());
    const free = same.filter(i => !c.claimed[i] || c.claimed[i] === sid);
    if (same.length && !free.length) return {error: name + " is already taken. Add an initial, for example " + name + " K."};
    let id = free[0];
    if (!id) {
      const k = Object.keys(c.nodes).length;
      if (k >= 2000) return {error: "The network is full."};
      id = pick("abcdefghijklmnopqrstuvwxyz0123456789", 10);
      const a = k * 2.399963, r = 70 * Math.sqrt(k + .6);           // a sunflower: nobody on top of another
      c.nodes[id] = {id: id, name: name, group: 1, shape: 1, x: 450 + r * Math.cos(a), y: 400 + r * Math.sin(a), attrs: {}, by: s.number};
    }
    if (s.node && s.node !== id) delete c.claimed[s.node];
    c.claimed[id] = sid; s.me = c.nodes[id].name; s.node = id; c.v++;
    return Object.assign({number: s.number, open: c.open, me: s.me}, avatarInfo(sid));
  }
  // two people who are one: the teacher joins them on the common canvas (what a phone still says about the one that went goes to the other)
  const toId = x => { let k = 0; while (typeof x === "string" && has(c.gone, x) && k++ < 50) x = c.gone[x]; return x; };
  function canvasMerge(dropId, keepId) {
    const f = c.nodes[dropId], t = c.nodes[keepId];
    if (listMode || cfg.mode !== "shared" || !f || !t || dropId === keepId) return false;
    if (c.claimed[dropId] && c.claimed[keepId]) return false;                      // two phones: they cannot be one person
    if (c.claimed[dropId]) {                                                        // the phone goes on as the person that stays
      const sid = c.claimed[dropId], s = c.students[sid];
      delete c.claimed[dropId]; c.claimed[keepId] = sid;
      if (s) { s.node = keepId; s.me = t.name; }
      if (c.avatars[dropId] && !c.avatars[keepId]) c.avatars[keepId] = c.avatars[dropId];
    }
    delete c.avatars[dropId];
    const seen = new Set(), ties = Object.values(c.ties);
    ties.forEach(tie => delete c.ties[tie.id]);
    ties.forEach(tie => {
      const a = tie.a === dropId ? keepId : tie.a, b = tie.b === dropId ? keepId : tie.b;
      if (a === b) return;
      const k = JSON.stringify(directed || a < b ? [a, b, tie.kind] : [b, a, tie.kind]);
      if (seen.has(k)) return;
      seen.add(k);
      c.ties[tie.id] = Object.assign({}, tie, {a: a, b: b});
    });
    t.attrs = Object.assign({}, f.attrs, t.attrs);
    Object.keys(c.nodes).forEach(i => { if (c.gone[i] === dropId) c.gone[i] = keepId; });
    c.gone[dropId] = keepId;
    delete c.nodes[dropId];
    c.v++;
    return true;
  }
  // people with the same name are one person: when two people on the common canvas have had the same name for a few seconds
  // (not while it is still being typed), they are joined; the phone of one stays with the person. Not for the names n1, n2, ... that are given first.
  const touched = {};
  const nameKey = n => String(n).normalize("NFKD").replace(/[\u0300-\u036f]/g, "").replace(/\s+/g, " ").trim().toLowerCase();
  function mergeSame() {
    if (listMode || cfg.mode !== "shared" || cfg.sameName === false) return;
    const t = now(), groups = {};
    Object.values(c.nodes).forEach(v => { const k = nameKey(v.name); if (k && !/^n\d+$/.test(k)) (groups[k] = groups[k] || []).push(v); });
    Object.keys(groups).forEach(k => {
      const g = groups[k];
      if (g.length < 2 || g.some(v => t - (touched[v.id] || 0) < 4)) return;
      const keep = g.find(v => c.claimed[v.id]) || g[0];
      g.forEach(v => { if (v !== keep && !(c.claimed[v.id] && c.claimed[keep.id])) canvasMerge(v.id, keep.id); });
    });
  }
  function applyOp(op, by) {
    if (!op || typeof op !== "object") return;
    if (op.del !== undefined && op.del !== null) {
      if (typeof op.del !== "string") return;
      const id = op.del;
      if (c.claimed[id]) return;
      if (op.what === "tie") delete c.ties[id];
      else {
        delete c.nodes[id];
        Object.keys(c.ties).forEach(k => { if (c.ties[k].a === id || c.ties[k].b === id) delete c.ties[k]; });
      }
    } else if (op.node) {
      const r = op.node;
      if (!r || typeof r !== "object" || !id(r.id) || has(c.gone, r.id) || Object.keys(c.nodes).length >= 2000) return;
      const old = c.nodes[r.id], kept = {};
      if (!(c.claimed[r.id] && old) && !(typeof r.name === "string" && r.name.trim())) return;      // a person needs a name
      attrs.forEach(a => { if (r.attrs && typeof r.attrs === "object" && has(r.attrs, a)) kept[a] = typeof r.attrs[a] === "number" ? r.attrs[a] : text(r.attrs[a], 80); });
      touched[r.id] = now();
      c.nodes[r.id] = {id: r.id, name: c.claimed[r.id] && old ? old.name : text(r.name, 80),
        group: whole(r.group, 1) || 1, shape: whole(r.shape, 1) || 1, x: num(r.x, 0), y: num(r.y, 0),
        attrs: kept, by: old ? old.by : by};
    } else if (op.tie) {
      const r = op.tie && typeof op.tie === "object" ? Object.assign({}, op.tie, {a: toId(op.tie.a), b: toId(op.tie.b)}) : op.tie;
      if (!r || typeof r !== "object" || !id(r.id) || typeof r.a !== "string" || typeof r.b !== "string" || r.a === r.b || !c.nodes[r.a] || !c.nodes[r.b] ||
          Object.keys(c.ties).length >= 10000) return;
      const old = c.ties[r.id], kind = r.kind === undefined || r.kind === null ? 0 : whole(r.kind, -1);
      if (kind < 0 || kind > kinds.length) return;                    // a kind that does not exist: no tie
      // two students drawing the same tie (same kind; in an undirected network in either direction): keep one
      if (Object.values(c.ties).some(t => t.id !== r.id && t.kind === kind &&
          (t.a === r.a && t.b === r.b || !directed && t.a === r.b && t.b === r.a))) return;
      c.ties[r.id] = {id: r.id, a: r.a, b: r.b, value: num(r.value, 1), kind: kind, by: old ? old.by : by};
    }
  }

  // ---------------------------------------------------------------- what students think about the ties among others
  function cssViews(doneOnly) {
    const self = new Set(rosterTies().map(t => t.a + " " + t.b));
    const judged = new Map(), yes = new Map(), accuracy = [];
    Object.keys(c.nodes).filter(i => c.reports[i] && (!doneOnly || c.reports[i].done)).forEach(i => {
      const r = c.reports[i], unsure = new Set(list(r.unsure));
      const set = cssSet(i, r.ties).filter(x => x !== i && !unsure.has(x));
      const said = new Set(list(r.css).map(t => t.from + " " + t.to));
      let pairs = 0, hits = 0, falseAlarms = 0, misses = 0, right = 0;
      set.forEach(a => set.forEach(b => {
        if (a === b) return;
        const k = a + " " + b, s = said.has(k), t = self.has(k);
        pairs++; if (s && t) hits++; if (s && !t) falseAlarms++; if (!s && t) misses++; if (s === t) right++;
        judged.set(k, (judged.get(k) || 0) + 1); if (s) yes.set(k, (yes.get(k) || 0) + 1);
      }));
      accuracy.push({name: nameOf(i), pairs: pairs, hits: hits, false_alarms: falseAlarms, misses: misses, correct: pairs ? right / pairs : null});
    });
    return {judged: judged, yes: yes, accuracy: accuracy};
  }
  function consensusTies(threshold) {
    const v = cssViews(true), said = new Set(rosterTies().map(t => t.a + " " + t.b));
    return Array.from(v.yes.keys()).filter(k => v.yes.get(k) >= (threshold || .5) * v.judged.get(k))
      .map(k => { const [a, b] = k.split(" "); return {a: a, b: b, kind: said.has(k) ? 1 : 4}; });
  }

  // ---------------------------------------------------------------- what your screen gets
  const tieKey = t => t.a + " " + t.b + " " + t.kind;
  function stamp() {
    (listMode ? rosterTies() : Object.values(c.ties)).forEach(t => { if (!c.first[tieKey(t)]) c.first[tieKey(t)] = Object.keys(c.first).length + 1; });
  }
  function decorate(shared, groups) {
    if (about.length) shared.nodes.forEach(v => { v.about = c.reports[v.id] && c.reports[v.id].about; });
    if (groups && shared.nodes.length) {
      const at = new Map(shared.nodes.map((v, i) => [v.id, i]));
      const member = louvain(shared.nodes.length, shared.ties.filter(t => at.has(t.a) && at.has(t.b)).map(t => [at.get(t.a), at.get(t.b)]));
      const size = dict();
      member.forEach(m => { size[m] = (size[m] || 0) + 1; });
      const rank = dict();
      Object.keys(size).filter(m => size[m] > 1).sort((a, b) => size[b] - size[a]).forEach((m, i) => { rank[m] = i + 1; });
      shared.nodes.forEach((v, i) => { v.grp = rank[member[i]] || 0; });
    }
    shared.ties = shared.ties.map(t => Object.assign({}, t, {t: c.first[tieKey(t)] || 0}));
    return shared;
  }
  // random stand-ins for people, given when first needed
  function aliases(ids) {
    const fresh = ids.filter(i => !c.alias[i]);
    if (fresh.length) {
      const used = new Set(Object.values(c.alias));
      const free = [];
      for (let n = 1; n <= Math.max(Object.keys(c.nodes).length, 99); n++) { const a = "P" + String(n).padStart(2, "0"); if (!used.has(a)) free.push(a); }
      shuffle(free);
      fresh.forEach((id, i) => { c.alias[id] = free[i]; });
    }
    return ids.map(i => c.alias[i]);
  }
  function masked(shared) {                             // no names, and ids and order say nothing either
    const ids = shared.nodes.map(v => v.id), a = aliases(ids), of = new Map(ids.map((id, i) => [id, a[i]]));
    const open = new Set(about.filter(x => !x.choices.length).map(x => x.name));       // free text could give names away
    const nodes = shared.nodes.map((v, i) => {
      const out = {id: a[i], name: show === "none" ? "" : a[i]};
      ["group", "shape", "x", "y", "student", "grp", "avatar", "avatar_colour"].forEach(k => { if (v[k] !== undefined) out[k] = v[k]; });
      if (v.about) { out.about = {}; Object.keys(v.about).forEach(k => { if (!open.has(k)) out.about[k] = v.about[k]; }); }
      return out;
    }).sort((x, y) => x.id < y.id ? -1 : 1);
    return {nodes: nodes, ties: shared.ties.map(t => ({a: of.get(t.a), b: of.get(t.b), kind: t.kind, t: t.t, value: t.value}))};
  }
  function screenState(q) {
    mergeSame();
    const students = Object.values(c.students).map(s => ({number: s.number, final: s.final, view: s.view}));
    let shared = listMode ? {nodes: sharedState().nodes, ties: rosterTies()} : sharedState();
    if (css && q.view === "consensus") shared.ties = consensusTies();
    if (cfg.mode === "shared") shared = decorate(shared, q.groups === "1");
    if (show === "none" || show === "alias" && q.real !== "1") shared = masked(shared);
    const out = {open: c.open, reveal: !!c.reveal, students: students, shared: shared};
    if (listMode && (show === "names" || q.people === "1")) out.roster = rosterStatus();
    if (guestMax && (show === "names" || q.people === "1")) out.guests = guestRows();
    return out;
  }

  // ---------------------------------------------------------------- requests of students (through the relay)
  function answer(path, b) {
    const ok = x => ({status: 200, body: x}), bad = {status: 400, body: {}}, none = {status: 404, body: {}};
    if (!b || typeof b !== "object") return bad;
    if (cfg.pin) { const asked = pinCheck(b.sid, b.pin); if (asked) return ok(asked); }
    const known = path === "/draft" && cfg.mode === "ego" || listMode && (path === "/join" || path === "/report" || path === "/view") || guestMax && path === "/guest" || avatarMode && path === "/avatar" ||
                  !listMode && path === "/join" && identify || !listMode && path === "/sync" && cfg.mode === "shared";
    if (!known) return none;
    mergeSame();
    const s = student(b.sid);
    if (!s) return bad;
    if (cfg.consent && !c.consented[b.sid]) {                       // nothing is recorded before they agree
      if (b.consent !== true) return ok({open: c.open, consent: cfg.consent});
      c.consented[b.sid] = now();
    }
    if (path === "/avatar") return ok(avatarChoose(b.sid, b.avatar));
    if (path === "/view") return ok(rosterView(b.sid));
    if (path === "/guest") return ok(Object.assign({open: c.open}, guestAdd(b.sid, b.name)));
    if (path === "/draft") {
      if (typeof b.text === "string" && c.open) { s.text = drawingText(b.text); s.view = cleanView(b.view); s.final = b.final === true; }
      return ok({number: s.number, open: c.open});
    }
    if (listMode) return ok(path === "/join" ? join(b.sid, b.name, b.code) : report(b.sid, b));
    if (path === "/join") {
      if (b.name === undefined || b.name === null) return ok(Object.assign({number: s.number, open: c.open, me: s.me}, avatarInfo(b.sid)));
      if (!c.open) return ok({error: "Entries are closed.", open: false});
      return ok(canvasJoin(b.sid, s, b.name));
    }
    if (c.open && list(b.ops).length && (!identify || s.me)) {            // say who you are first
      list(b.ops).forEach(op => applyOp(op, s.number));
      c.v++;
    }
    if (identify && !s.me) return ok({number: s.number, open: c.open});
    const out = Object.assign({number: s.number, open: c.open, v: c.v, me: s.me}, avatarInfo(b.sid));
    const liveMax = cfg.student && Number(cfg.student.live) > 0 ? Number(cfg.student.live) : 0;
    if (liveMax) out.live = s.number <= liveMax;                    // a live view for the first phones only
    if (b.quiet !== true && (Number(b.since) !== c.v || b.since === undefined || b.since === null)) out.state = sharedState();
    return ok(out);
  }

  // ---------------------------------------------------------------- the result as Stata reads it
  // The network in the file format of nwdraw (which ignores lines it does not know), then for Stata:
  //   B from to kind by_sender by_receiver          who reported a tie (class with a roster)
  //   C who from to kind                            the ties as this student sees them (css; those who finished)
  //   S from to share judges                        the consensus (css)
  // An ego class gives one drawing per student, each after a line "E number sent".
  function stata() {
    const clean = x => String(x === undefined || x === null ? "" : x).replace(/[\u0000-\u001f\u007f]+/g, " ").trim();
    const line = a => a.join("\t");
    if (cfg.mode === "ego") {
      return Object.values(c.students).filter(s => typeof s.text === "string").sort((a, b) => a.number - b.number)
        .map(s => {                                 // who drew it travels as a node variable: it links the drawings
          const who = clean(s.view && s.view.me) || "#" + s.number;
          const text = s.text.replace(/\n*$/, "").split("\n").map(l => /^A(\t|$)/.test(l) ? l + "\tparticipant" : /^N\t/.test(l) ? l + "\t" + who : l).join("\n");
          return line(["E", s.number, s.final ? 1 : 0]) + "\n" + text + "\n";
        }).join("") +
        line(["V", Math.round(now() * 1000)]) + "\n";
    }
    const nodes = Object.values(c.nodes), taken = new Set(), label = new Map(), at = new Map();
    nodes.forEach((v, i) => {                                       // every person needs a name of their own
      const name = clean(v.name) || v.id;
      let unique = name;
      for (let k = 2; taken.has(unique); k++) unique = name + "_" + k;
      taken.add(unique); label.set(v.id, unique); at.set(v.id, i + 1);
    });
    const who = dict();
    Object.values(c.students).forEach(s => { if (s.me) who[s.number] = s.me; });
    const answers = about.map(a => a.name);
    const more = avatarMode ? ["avatar", "avatar_colour"] : [];
    const columns = (listMode ? answers.concat(["answered", "done", "consented_at", "joined_at", "answered_at"], guestMax ? ["guest", "added_by"] : []) : attrs.concat(identify ? ["added_by"] : [])).concat(more);
    const value = (v, k) => {
      if (k === "avatar" || k === "avatar_colour") return c.avatars[v.id] ? (k === "avatar" ? c.avatars[v.id].a : c.avatars[v.id].k) : "";
      if (listMode && k === "guest") return v.guest ? 1 : 0;
      if (listMode && k === "added_by") return v.guest && c.nodes[v.by] ? c.nodes[v.by].name : "";
      if (!listMode) return k === "added_by" ? who[v.by] : v.attrs && v.attrs[k];
      const r = c.reports[v.id];
      if (k === "answered") return r ? 1 : 0;
      if (k === "done") return r && r.done ? 1 : 0;
      if (k === "consented_at" || k === "joined_at" || k === "answered_at") return respondent(v.id)[k];
      return r && r.about && r.about[k];
    };
    const ties = (listMode ? rosterTies() : Object.values(c.ties)).filter(t => at.has(t.a) && at.has(t.b));
    const out = [line(["nwdraw", 1, directed ? 1 : 0, 0]), line(["A"].concat(columns)), line(["K"].concat(kinds.map(clean))), "R"];
    nodes.forEach(v => out.push(line(["N", label.get(v.id), v.group || 1, Math.round(v.x || 0), Math.round(800 - (v.y || 0)), "", "", v.shape || 1, ""]
      .concat(columns.map(k => clean(value(v, k)))))));
    ties.forEach(t => out.push(line(["T", at.get(t.a), at.get(t.b), t.value === undefined ? 1 : t.value, t.kind || 0])));
    if (listMode && tieAbout.length) out.push(line(["H"].concat(tieAbout.map(a => clean(a.name)))));
    if (listMode) ties.forEach(t => out.push(line(["B", label.get(t.a), label.get(t.b), t.kind || 0, t.by_sender ? 1 : 0, t.by_receiver ? 1 : 0]
      .concat(tieAbout.map(a => clean(t.tq && t.tq[a.name] ? a.choices.indexOf(t.tq[a.name]) + 1 : ""))))));
    if (css) {
      Object.keys(c.nodes).filter(i => c.reports[i] && c.reports[i].done).forEach(i => {
        const r = c.reports[i];
        r.ties.map(t => t.dir === "out" ? {from: i, to: t.other, kind: t.kind} : {from: t.other, to: i, kind: t.kind}).concat(list(r.css))
          .forEach(t => out.push(line(["C", label.get(i), label.get(t.from), label.get(t.to), t.kind])));
      });
      const v = cssViews(true);
      v.yes.forEach((n, k) => {
        const [a, b] = k.split(" ");
        if (n >= .5 * v.judged.get(k)) out.push(line(["S", at.get(a), at.get(b), n / v.judged.get(k), v.judged.get(k)]));
      });
    }
    out.push(line(["V", Math.round(now() * 1000)]));          // when it was saved
    return out.join("\n") + "\n";
  }

  // ---------------------------------------------------------------- everything, as tables
  const when = t => t ? new Date(t * 1000).toISOString().replace(/\.\d+Z$/, "Z") : "";
  const avatarColumns = id => c.avatars[id] ? {avatar: c.avatars[id].a, avatar_colour: c.avatars[id].k} : {avatar: "", avatar_colour: ""};
  function respondent(id) {                              // times of the person who holds this name now
    const sid = c.claimed[id], r = c.reports[id];
    return {consented_at: when(sid && c.consented[sid]), joined_at: when(c.joined[id]), answered_at: when(r && r.at)};
  }
  // consenters: only those who took part (answered, or agreed), and the ties among them
  // pseudonyms: IDs instead of names, no free text, and the list that links the two as "key"
  function full(opts) {
    const consenters = opts && opts.consenters, pseudonyms = opts && opts.pseudonyms;
    const took = id => !!c.reports[id] || !!respondent(id).consented_at;
    const inside = id => !consenters || !listMode || took(id);
    const ids = Object.keys(c.nodes).filter(inside), code = new Map();
    if (pseudonyms) aliases(ids).forEach((a, i) => code.set(ids[i], a));
    const label = id => c.nodes[id] ? pseudonyms ? code.get(id) : c.nodes[id].name : "", kind = k => kinds[k - 1] || "";
    const open = new Set(pseudonyms ? about.filter(x => !x.choices.length).map(x => x.name) : []);
    let respondents;
    if (listMode) respondents = ids.map(id => {
      const r = c.reports[id], out = Object.assign({name: label(id)}, c.codes && !pseudonyms ? {code: c.codes[nameOf(id)]} : {}, pseudonyms ? {} : respondent(id),
        {answered: r ? 1 : 0, done: r && r.done ? 1 : 0}, guestMax ? {guest: c.nodes[id].guest ? 1 : 0, added_by: !pseudonyms && c.nodes[id].guest && c.nodes[c.nodes[id].by] ? c.nodes[c.nodes[id].by].name : ""} : {}, avatarMode && !pseudonyms ? avatarColumns(id) : {});
      about.forEach(a => { if (!open.has(a.name)) out[a.name] = r && r.about && r.about[a.name] || ""; });
      return out;
    });
    else respondents = Object.keys(c.students).map(sid => { const s = c.students[sid];
      return pseudonyms ? {number: s.number, name: label(s.node)} : Object.assign({number: s.number, name: s.me || "", consented_at: when(c.consented[sid])}, avatarMode && s.node ? avatarColumns(s.node) : {}); });
    const reports = (listMode ? rosterTies() : Object.values(c.ties)).filter(t => inside(t.a) && inside(t.b)).map(t => Object.assign({from: label(t.a), to: label(t.b), kind: kind(t.kind)},
      listMode ? Object.assign({by_sender: t.by_sender ? 1 : 0, by_receiver: t.by_receiver ? 1 : 0},
        ...tieAbout.map(a => ({[a.name]: t.tq && t.tq[a.name] || "", [a.name + "_n"]: t.tq && t.tq[a.name] ? a.choices.indexOf(t.tq[a.name]) + 1 : ""}))) : {}));
    const seen = [];
    if (css) ids.filter(i => c.reports[i] && c.reports[i].done).forEach(i => {
      const r = c.reports[i];
      r.ties.map(t => t.dir === "out" ? {from: i, to: t.other, kind: t.kind} : {from: t.other, to: i, kind: t.kind}).concat(list(r.css))
        .filter(t => inside(t.from) && inside(t.to)).forEach(t => seen.push({perceiver: label(i), from: label(t.from), to: label(t.to), kind: kind(t.kind)}));
    });
    const out = {respondents: respondents, ties: reports, css: seen};
    if (pseudonyms) {
      respondents.sort((a, b) => a.name < b.name ? -1 : 1);                  // the order must not give names away
      out.key = ids.map(id => ({id: code.get(id), name: nameOf(id)})).sort((a, b) => a.id < b.id ? -1 : 1);
    }
    return out;
  }

  // a person and every tie that names them: for somebody who withdraws
  function remove(name) {
    const gone = Object.keys(c.nodes).filter(i => c.nodes[i].name === name);
    if (!gone.length) return false;
    const not = t => !gone.includes(t.a) && !gone.includes(t.b);
    gone.forEach(id => {
      const sid = c.claimed[id];
      if (sid) {
        delete c.consented[sid];
        if (c.students[sid]) Object.assign(c.students[sid], {me: null, node: null, text: null, view: null});
      }
      [c.nodes, c.claimed, c.joined, c.reports, c.subset, c.alias].forEach(o => { delete o[id]; });
      Object.keys(c.first).forEach(k => { if (k.split(" ").includes(id)) delete c.first[k]; });
    });
    Object.keys(c.ties).forEach(k => { if (!not(c.ties[k])) delete c.ties[k]; });
    const clean = r => {                                    // what others said about this person
      r.ties = r.ties.filter(t => !gone.includes(t.other));
      if (r.css) r.css = r.css.filter(t => !gone.includes(t.from) && !gone.includes(t.to));
      if (r.unsure) r.unsure = r.unsure.filter(i => !gone.includes(i));
    };
    Object.values(c.reports).forEach(clean);
    delete c.aside[name];
    Object.values(c.aside).forEach(a => a.forEach(clean));
    Object.keys(c.subset).forEach(k => { c.subset[k] = c.subset[k].filter(i => !gone.includes(i)); });
    if (c.codes) delete c.codes[name];
    if (Array.isArray(cfg.roster)) { const i = cfg.roster.indexOf(name); if (i >= 0) cfg.roster.splice(i, 1); }   // and from the settings that are saved
    if (cfg.codes && typeof cfg.codes === "object") delete cfg.codes[name];
    c.v++;
    return true;
  }

  // the end of a study: every name becomes its stand-in (P01, P02, ...), codes and free text are dropped. The names are gone
  // from this session; save the key ("IDs, not names" export) before, because nothing links the two afterwards
  function forget() {
    const ids = Object.keys(c.nodes), a = aliases(ids), of = {};
    ids.forEach((id, i) => { of[c.nodes[id].name] = a[i]; });
    const open = new Set(about.filter(x => !x.choices.length).map(x => x.name));
    ids.forEach((id, i) => { c.nodes[id].name = a[i]; });
    Object.values(c.students).forEach(s => { s.me = s.node && c.nodes[s.node] ? c.nodes[s.node].name : null; s.text = null; });
    Object.values(c.reports).forEach(r => { if (r.about) open.forEach(k => { delete r.about[k]; }); });
    Object.keys(c.aside).forEach(k => { if (of[k]) c.aside[of[k]] = c.aside[k]; delete c.aside[k]; });
    c.codes = null;
    if (Array.isArray(cfg.roster)) cfg.roster = cfg.roster.map(n => of[n] || n);
    delete cfg.codes;
    c.v++;
    return ids.length;
  }

  return {
    avatarList: AVATARS,
    full: full,
    remove: remove,
    forget: forget,
    stata: stata,
    student(path, body) {
      const res = answer(path, body);
      if (cfg.mode === "shared") stamp();
      return res;
    },
    screen: screenState,
    setOpen(x) { c.open = !!x; },
    setReveal(x) { c.reveal = !!x; },
    release: release,
    guestMerge: guestMerge,
    canvasMerge: canvasMerge,
    restore: restore,
    css: cssViews,
    codes: () => c.codes,
    state: () => c,                                     // everything, for saving
    counts: () => ({students: Object.keys(c.students).length, joined: Object.keys(c.claimed).length})
  };
}

// communities (Louvain): a number for every node
function louvain(n, edges) {
  let w = Array.from({length: n}, () => new Map());
  edges.forEach(([a, b]) => { if (a !== b) { w[a].set(b, 1); w[b].set(a, 1); } });
  let member = Array.from({length: n}, (_, i) => i), size = n;
  for (;;) {
    const degree = w.map(m => Array.from(m.values()).reduce((s, x) => s + x, 0)), total = degree.reduce((s, x) => s + x, 0);
    if (!total) return member;
    const group = degree.map((_, i) => i), weight = degree.slice();
    let moved = true, any = false;
    for (let round = 0; moved && round < 100; round++) {
      moved = false;
      for (let i = 0; i < size; i++) {
        const to = new Map();
        w[i].forEach((x, j) => { if (j !== i) to.set(group[j], (to.get(group[j]) || 0) + x); });
        const old = group[i];
        weight[old] -= degree[i];
        let best = old, gain = (to.get(old) || 0) - weight[old] * degree[i] / total;
        to.forEach((x, g) => { const d = x - weight[g] * degree[i] / total; if (d > gain + 1e-12) { gain = d; best = g; } });
        weight[best] += degree[i];
        if (best !== old) { group[i] = best; moved = any = true; }
      }
    }
    const names = new Map();
    group.forEach(g => { if (!names.has(g)) names.set(g, names.size); });
    member = member.map(m => names.get(group[m]));
    if (!any || names.size === size) return member;
    const next = Array.from({length: names.size}, () => new Map());
    w.forEach((m, i) => m.forEach((x, j) => {
      const a = names.get(group[i]), b = names.get(group[j]);
      next[a].set(b, (next[a].get(b) || 0) + x);
    }));
    w = next; size = names.size;
  }
}

root.knotlyEngine = {createClass: createClass, louvain: louvain};
if (typeof module !== "undefined") module.exports = root.knotlyEngine;
})(typeof globalThis !== "undefined" ? globalThis : this);
