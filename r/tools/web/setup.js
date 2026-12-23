// knotly web: the setup form. It builds the same settings R and Stata build, then starts the class page.
"use strict";
(function (root) {

const TIE_COLORS = ["#a0a0a0", "#0000ff", "#008000", "#ff0000", "#cac27e", "#00ffff"];
const COLORS = ["#ff0000", "#0000ff", "#008000", "#ff7f00", "#00ffff", "#ff00ff"];
const lines = s => String(s || "").split(/\r?\n/).map(x => x.trim()).filter(x => x);
const unique = a => Array.from(new Set(a));

// names from a CSV file: the column "name" (or "student"), else the first one
function rosterFromCsv(text) {
  text = String(text).replace(/^﻿/, "");
  const first = text.split(/\r?\n/)[0] || "";
  const sep = [";", "\t", ","].find(x => first.includes(x)) || ",";
  const rows = [];
  let row = [], cell = "", quoted = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (quoted) { if (ch === '"') { if (text[i + 1] === '"') { cell += '"'; i++; } else quoted = false; } else cell += ch; }
    else if (ch === '"' && !cell) quoted = true;
    else if (ch === sep) { row.push(cell); cell = ""; }
    else if (ch === "\n" || ch === "\r") { if (ch === "\r" && text[i + 1] === "\n") i++; row.push(cell); rows.push(row); row = []; cell = ""; }
    else cell += ch;
  }
  if (cell || row.length) { row.push(cell); rows.push(row); }
  const head = (rows[0] || []).map(x => x.trim().toLowerCase());
  let k = head.findIndex(x => x === "name" || x === "student");
  if (k >= 0) rows.shift(); else k = 0;
  return rows.map(r => (r[k] || "").trim()).filter(x => x);
}

// f: what was typed; random(n): a number from 0 to n-1. Returns the settings, or throws what is wrong.
function knotlyConfig(f, random) {
  const fail = m => { throw new Error(m); };
  const pickFrom = (chars, n) => Array.from({length: n}, () => chars[random(chars.length)]).join("");
  const mode = f.type === "ego" ? "ego" : "shared", list = f.type === "roster";
  const roster = list ? unique(lines(f.roster).map(x => x.slice(0, 60))) : [];
  if (list && roster.length < 2) fail("The list of names needs at least two different names.");
  if (list && new Set(roster.map(n => n.toLowerCase())).size < roster.length) fail("Two names differ only in capital letters. Please make them different, for example Anna B and Anna K.");
  // attributes of the people they draw: "gender: female, male" has categories, "age" is free text
  const attrSpec = list ? [] : lines(f.attributes).map(line => {
    const i = line.indexOf(":"), name = (i < 0 ? line : line.slice(0, i)).trim().slice(0, 40).replace(/[\t\r\n]+/g, " ");
    return {name: name, choices: i < 0 ? [] : unique(line.slice(i + 1).split(/[,|]/).map(x => x.trim().slice(0, 40)).filter(x => x))};
  }).filter(a => a.name);
  if (attrSpec.some(a => a.choices.length === 1)) fail("Attributes: give two or more categories, or none for free text.");
  const attrNames = unique(attrSpec.map(a => a.name)).slice(0, 12);
  const attrChoices = {};
  attrSpec.forEach(a => { if (a.choices.length && attrNames.includes(a.name) && !attrChoices[a.name]) attrChoices[a.name] = a.choices; });
  const about = !list ? [] : lines(f.about).map(line => {
    const i = line.indexOf(":"), name = (i < 0 ? line : line.slice(0, i)).trim();
    const choices = i < 0 ? [] : unique(line.slice(i + 1).split(/[,|]/).map(x => x.trim()).filter(x => x));
    if (!/^[\p{L}_][\p{L}\p{N}_]{0,30}$/u.test(name) || ["name", "x", "y", "answered", "done", "group", "code", "number", "consented_at", "joined_at", "answered_at"].includes(name))
      fail('About the participants: "' + name + '" cannot be used as a name. Use one word, such as gender.');
    if (choices.length === 1) fail("About the participants: give two or more choices for " + name + ", or none for free text.");
    return {name: name, choices: choices};
  });
  if (unique(about.map(a => a.name)).length !== about.length) fail("About the participants: two questions have the same name.");
  const teams = !list ? [] : unique(String(f.teams || "").split(/[,\n|]/).map(x => x.trim()).filter(x => x));
  if (teams.length === 1) fail("Teams: give two or more names, for example Red, Blue.");
  if (teams.length) {
    if (about.some(a => a.name === "team")) fail('Teams makes the question "team"; the questions about the participants have one of that name already.');
    about.push({name: "team", choices: teams});
  }
  const language = f.language === "de" ? "de" : "en";
  const tieAbout = !list ? [] : lines(f.tieAbout).map(line => {
    const i = line.indexOf(":"), name = (i < 0 ? line : line.slice(0, i)).trim();
    const choices = i < 0 ? [] : unique(line.slice(i + 1).split(/[,|]/).map(x => x.trim()).filter(x => x));
    if (!/^[\p{L}_][\p{L}\p{N}_]{0,30}$/u.test(name) || ["from", "to", "kind", "by_sender", "by_receiver"].includes(name))
      fail('About the people they choose: "' + name + '" cannot be used as a name. Use one word, such as strength.');
    if (choices.length < 2) fail("About the people they choose: give two or more choices for " + name + ", for example strength: distant, close, very close.");
    return {name: name, choices: choices};
  });
  if (unique(tieAbout.map(a => a.name)).length !== tieAbout.length) fail("About the people they choose: two questions have the same name.");
  const rounds = !list ? [] : lines(f.rounds).map(line => {
    const i = line.indexOf(":");
    if (i < 1 || !line.slice(i + 1).trim()) fail('Several questions: write each as "advice: Whom do you ask for advice?"');
    return {name: line.slice(0, i).trim(), text: line.slice(i + 1).trim()};
  });
  if (rounds.length > 6 || unique(rounds.map(r => r.name)).length !== rounds.length) fail("At most 6 questions, each with its own name.");
  // several networks in one drawing (personal networks, common canvas): a kind of tie for each, such as advice and friends
  const kinds = list ? rounds.map(r => r.name) : unique(String(f.kinds || "").split(/[,\n|]/).map(x => x.trim().slice(0, 30)).filter(x => x));
  if (kinds.length > 6) fail("At most 6 kinds of ties.");
  // one button "Select" unless the organiser gives two texts (for example "I support", "supports me")
  const typed = [String(f.label1 || "").trim(), String(f.label2 || "").trim()].filter(x => x);
  const plainLabels = !typed.length;
  const labels = typed.length ? typed : ["Select"];
  const whole = x => { const n = Number(x); return x === "" || x === undefined || x === null ? 0 : Number.isInteger(n) && n >= 1 && n <= 200 ? n : NaN; };
  const pick = list && (f.pick === "type" || (f.pick !== "list" && labels.length === 1)) ? "type" : "list";
  let maxTies = list ? whole(f.maxTies) : 0, minTies = list ? whole(f.minTies) : 0;
  if (Number.isNaN(maxTies) || Number.isNaN(minTies)) fail("The number of people must be a whole number from 1 to 200.");
  const guests = list ? whole(f.guests) : 0;
  if (Number.isNaN(guests) || guests > 50) fail("The number of people each participant may add must be a whole number from 1 to 50.");
  if (guests && f.css) fail("Adding people cannot be combined with the drawing of the others' ties (css).");
  if (pick === "type" && !maxTies) maxTies = 5;
  if (minTies && maxTies && minTies > maxTies) fail("At least cannot be more than at most.");
  const css = list && ["full", "random", "alters"].includes(f.css) ? f.css : null;
  const title = String(f.title || "").trim() || (mode === "ego" ? "Draw your network" : "Draw our network");
  const question = String(f.question || "").trim() || null;
  const directed = list || !!f.directed, identify = mode === "shared" && f.identify !== false;
  const avatars = f.avatars === "repeat" ? "repeat" : f.avatars === "unique" || f.avatars === true ? "unique" : "";
  if (avatars && !(list || (mode === "shared" && identify))) fail("Avatars need a list of names, or a shared drawing where participants give their name.");
  const show = mode === "shared" && ["alias", "none"].includes(f.show) ? f.show : "names";
  const names = mode === "shared" && show !== "none";
  const by = x => x && (x === "grp" || x === "chosen" || about.some(a => a.name === x)) ? x : "";
  let codes = null;
  if (list && f.codes) {
    codes = {};
    const taken = new Set();
    roster.forEach(n => {
      let c = "";
      while (!c || taken.has(c)) c = pickFrom("ABCDEFGHJKMNPQRSTUVWXYZ23456789", 5);
      taken.add(c); codes[n] = c;
    });
  }
  const cssQuestion = rounds.length ? "" : plainLabels && labels.length === 1 ? "As you see it: " + question
    : labels.length === 2 && labels[0] === "I support" ? "Who supports whom, as you see it?"
    : 'As you see it: who would say "' + labels[0] + '" about whom?';
  const page = {directed: directed ? 1 : 0, map: mode === "ego" ? 1 : 0, rings: ["1", "2", "3"], sectors: ["family", "friends", "work", "others"],
    colors: COLORS, kinds: kinds, attrs: attrNames, attrChoices: attrChoices, nodes: [], ties: [], tieColors: TIE_COLORS};
  const askName = String(f.askName === undefined ? "first name and first letter of your surname, e.g. Anna B" : f.askName).trim() || false;
  const student = list
    ? {title: title, css: css, poll: 1500, question: question || (plainLabels && !rounds.length ? "Whom do you pick?" : null), tieColors: TIE_COLORS, cssQuestion: cssQuestion,
       rounds: rounds.length ? rounds.map(r => r.text) : null, about: about, labels: labels, kinds: kinds,
       maxTies: maxTies, minTies: minTies, guests: guests || 0, pick: pick, showAll: f.showAll !== false, avatars: avatars, tieAbout: tieAbout, language: language}
    : {language: language, mode: mode, askName: mode === "ego" && askName, question: question, poll: 1500, live: f.live ? Math.max(2, Math.min(200, Math.trunc(Number(f.livemax) || 30))) : 0, avatars: avatars, names: names, identify: identify};
  const screen = {language: language, tieWidth: tieAbout.length ? tieAbout[0].choices.length : 0, mode: mode, title: title, map: mode === "ego" ? 1 : 0, names: names, identify: identify, roster: list, show: show, css: !!css,
    kinds: kinds, about: about, colorBy: by(f.colorBy || (teams.length ? "team" : "")), shapeBy: "", sizeBy: by(f.sizeBy), tieColors: TIE_COLORS, directed: directed ? 1 : 0,
    colors: COLORS, saves: true, client: "web"};
  const consent = String(f.consent || "").trim() || null;
  return {consent: consent, id: pickFrom("abcdefghijklmnopqrstuvwxyz0123456789", 12), client: "web", relay: f.relay, mode: mode, roster: roster, labels: labels,
    kinds: kinds, directed: directed, attrs: attrNames, about: about, css: css, cssSize: Math.max(2, Number(f.cssSize) || 8),
    pin: f.pin ? pickFrom("0123456789", 4) : null, codes: codes, show: show, identify: identify, page: page, student: student, screen: screen};
}


// the same setup as commands: f is what setupNow() returns (the form values by id). Returns {stata, r, notes}.
function knotlySyntax(f) {
  const notes = [];
  const type = f.type === "ego" ? "ego" : f.type === "roster" ? "roster" : "canvas", list = type === "roster", mode = type === "ego" ? "ego" : "shared";
  const T = x => String(x === undefined || x === null ? "" : x).trim();
  const ls = x => lines(x);
  const rq = x => '"' + String(x).replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\n/g, "\\n") + '"';       // R string
  const sq = x => String(x).indexOf('"') < 0 ? '"' + x + '"' : "`\"" + x + "\"'";                                    // Stata string
  const pairs = text => ls(text).map(line => {
    const i = line.indexOf(":"), name = (i < 0 ? line : line.slice(0, i)).trim();
    return {name: name, choices: i < 0 ? [] : unique(line.slice(i + 1).split(/[,|]/).map(x => x.trim()).filter(x => x))};
  });
  const st = [], r = [];
  let underscored = false;
  const sChoices = a => a.name + (a.choices.length ? ": " + a.choices.map(c => { if (/\s/.test(c)) underscored = true; return c.replace(/\s+/g, "_"); }).join(" ") : "");
  const rList = a => "list(" + a.map(q => q.name + " = " + (q.choices.length ? "c(" + q.choices.map(rq).join(", ") + ")" : '""')).join(", ") + ")";
  // roster
  if (list) {
    const names = unique(ls(f.roster));
    st.push("roster(" + names.map(sq).join(" ") + ")");
    r.push("roster = c(" + names.map(rq).join(", ") + ")");
    if (names.length > 25) notes.push("Stata can also read the names from a variable: roster(varname).");
  }
  if (T(f.title)) { st.push("title(" + sq(T(f.title)) + ")"); r.push("title = " + rq(T(f.title))); }
  if (T(f.question)) { st.push("question(" + sq(T(f.question)) + ")"); r.push("question = " + rq(T(f.question))); }
  if (T(f.consent)) { st.push("consent(" + sq(T(f.consent)) + ")"); r.push("consent = " + rq(T(f.consent))); }
  if (mode === "ego") {
    if (T(f.askname)) { st.push("askname(" + sq(T(f.askname)) + ")"); r.push("ask_name = " + rq(T(f.askname))); }
    else r.push("ask_name = FALSE");
  }
  const kindList = !list ? unique(T(f.kinds).split(/[,\n|]/).map(x => x.trim()).filter(x => x)) : [];
  if (kindList.length) { st.push("kinds(" + kindList.map(sq).join(" ") + ")"); r.push("kinds = c(" + kindList.map(rq).join(", ") + ")"); }
  const attrs = !list ? pairs(f.attributes).filter(a => a.name) : [];
  if (attrs.length) {
    st.push("attributes(" + attrs.map(a => a.choices.length || !/^\w+$/.test(a.name) ? sq(sChoices(a)) : a.name).join(" ") + ")");
    r.push("attributes = " + (attrs.some(a => a.choices.length) ? rList(attrs) : "c(" + attrs.map(a => rq(a.name)).join(", ") + ")"));
    if (attrs.some(a => !/^[A-Za-z_][A-Za-z0-9_]*$/.test(a.name))) notes.push("Stata needs attribute names that are one word (letters, digits, underscore); the R command takes any text.");
  }
  if (list) {
    const labels = [T(f.label1), T(f.label2)].filter(x => x);
    if (labels.length) { st.push("labels(" + labels.map(sq).join(" ") + ")"); r.push("labels = c(" + labels.map(rq).join(", ") + ")"); }
    const rounds = ls(f.rounds).map(line => { const i = line.indexOf(":"); return i < 1 ? null : {name: line.slice(0, i).trim(), text: line.slice(i + 1).trim()}; }).filter(x => x);
    if (rounds.length) {
      st.push("rounds(" + rounds.map(x => sq(x.name + ": " + x.text)).join(" ") + ")");
      r.push("rounds = c(" + rounds.map(x => x.name + " = " + rq(x.text)).join(", ") + ")");
    }
    const about = pairs(f.about), teams = unique(T(f.teams).split(/[,\n|]/).map(x => x.trim()).filter(x => x));
    if (about.length) { st.push("about(" + about.map(a => sq(sChoices(a))).join(" ") + ")"); r.push("about = " + rList(about)); }
    if (teams.length) { st.push("teams(" + teams.join(" ") + ")"); r.push("teams = c(" + teams.map(rq).join(", ") + ")"); }
    const ta = pairs(f.tieabout);
    if (ta.length) { st.push("tieabout(" + ta.map(a => sq(sChoices(a))).join(" ") + ")"); r.push("tie_about = " + rList(ta)); }
    if (T(f.css)) { st.push("css(" + T(f.css) + ")"); r.push("css = " + rq(T(f.css))); }
    if (T(f.pick)) { st.push("pick(" + T(f.pick) + ")"); r.push("pick = " + rq(T(f.pick))); }
    [["maxties", "maxties", "max_ties"], ["minties", "minties", "min_ties"], ["guests", "guests", "guests"]].forEach(o => {
      if (T(f[o[0]])) { st.push(o[1] + "(" + T(f[o[0]]) + ")"); r.push(o[2] + " = " + T(f[o[0]])); }
    });
    if (f.showall === false) { st.push("noshowall"); r.push("show_all = FALSE"); }
    if (T(f.colorby) && T(f.colorby) !== "grp") { st.push("colorby(" + T(f.colorby) + ")"); r.push("color_by = " + rq(T(f.colorby))); }
    else if (T(f.colorby) === "grp") { st.push("colorby(groups)"); r.push('color_by = "groups"'); }
    if (f.chosen) { st.push("sizeby(chosen)"); r.push('size_by = "chosen"'); }
    if (f.codes) { st.push("codes"); r.push("codes = TRUE"); }
  } else {
    if (type === "canvas") {
      if (f.identify === false) { st.push("noidentify"); r.push("identify = FALSE"); }
      if (T(f.show) && T(f.show) !== "names") { st.push("show(" + T(f.show) + ")"); r.push("show = " + rq(T(f.show))); }
      if (f.live) {
        const n = Math.max(2, Math.min(200, Math.trunc(Number(f.livemax) || 30)));
        st.push("live" + (n !== 30 ? " livemax(" + n + ")" : "")); r.push("live = " + (n !== 30 ? n : "TRUE"));
      }
    }
    if (f.directed) { st.push("directed"); r.push("directed = TRUE"); }
  }
  if (T(f.avatars)) { st.push("avatars(" + T(f.avatars) + ")"); r.push("avatars = " + rq(T(f.avatars))); }
  if (T(f.language) && T(f.language) !== "en") { st.push("language(" + T(f.language) + ")"); r.push("language = " + rq(T(f.language))); }
  if (f.pin) { st.push("pin"); r.push("pin = TRUE"); }
  if (T(f.relay)) { st.push("relay(" + T(f.relay) + ")"); r.push("relay = " + rq(T(f.relay))); }
  if (underscored) notes.push("In Stata, choices are separated by spaces, so a space inside a choice is written as an underscore (very close becomes very_close).");
  const sub = mode === "ego" ? "ego" : "shared";
  const stata = "nwknotly " + sub + (st.length ? ", ///\n    " + st.join(" ///\n    ") : "");
  const rcode = "library(knotly)\ncl <- knotly_session(" + rq(mode) + (r.length ? ",\n  " + r.join(",\n  ") : "") + ")";
  return {stata: stata, r: rcode, notes: notes};
}

root.knotlySetup = {config: knotlyConfig, rosterFromCsv: rosterFromCsv, syntax: knotlySyntax};
if (typeof module !== "undefined") module.exports = root.knotlySetup;

// ---------------------------------------------------------------- the form
if (typeof document === "undefined") return;
const $ = id => document.getElementById(id);
const LAST = "knotly-web:last";
const random = n => { const a = new Uint32Array(1); crypto.getRandomValues(a); return a[0] % n; };

function start(cfg) {
  try { localStorage.setItem(LAST, JSON.stringify({time: Date.now(), config: cfg})); } catch (e) {}
  HOST.config = cfg;
  $("setup").remove();
  $("class").style.display = "";
  if ($("ver")) $("ver").remove();                  // the screen fills the window: no page scrolling that would push its buttons out of sight
  document.documentElement.style.overflow = "hidden"; window.scrollTo(0, 0);
  const s = document.createElement("script");
  s.textContent = $("host").textContent;
  document.body.appendChild(s);
}
// a backup file holds settings and everything recorded: the class goes on from it, with a new code for the phones
$("backup").addEventListener("change", async ev => {
  let b = null;
  try { b = JSON.parse(await ev.target.files[0].text()); } catch (e) {}
  if (!b || b.knotly !== 1 || !b.config || !b.state || !b.config.screen) { $("error").textContent = "This is not a knotly backup."; return; }
  b.config.client = b.config.screen.client = "web";
  try { localStorage.removeItem("knotly:" + b.config.id); } catch (e) {}
  HOST.restore = b.state;
  start(b.config);
});
function forget(id) { try { localStorage.removeItem(LAST); localStorage.removeItem("knotly:" + id); } catch (e) {} }

let last = null;
try { last = JSON.parse(localStorage.getItem(LAST)); } catch (e) {}
if (last && !(Date.now() - last.time < 7 * 864e5)) { forget(last.config.id); last = null; }
if (last) {
  $("again").style.display = "";
  $("again-title").textContent = last.config.screen.title + " (" + new Date(last.time).toLocaleString() + ")";
  $("resume").addEventListener("click", () => start(last.config));
  $("forget").addEventListener("click", () => {
    if (confirm("Delete this session from this browser? Export anything you still need first.")) { forget(last.config.id); $("again").style.display = "none"; }
  });
}

const type = () => document.querySelector("input[name=type]:checked").value;
function shown() {
  document.querySelectorAll("[data-for]").forEach(e => { e.style.display = e.dataset.for.split(" ").includes(type()) ? "" : "none"; });
}
document.querySelectorAll("input[name=type]").forEach(e => e.addEventListener("change", shown));
shown();
const count = () => { const n = unique(lines($("roster").value)).length; $("count").textContent = n ? n + " names" : ""; };
$("roster").addEventListener("input", count);
$("file").addEventListener("change", async ev => {
  const file = ev.target.files[0];
  if (!file) return;
  $("roster").value = rosterFromCsv(await file.text()).join("\n"); count();
});

// ---- setups: the settings and the class list, without any answers, in this browser or in a file
const SETUPS = "knotly-setups";
const fields = () => Array.from(document.querySelectorAll("#form input[id], #form select[id], #form textarea[id]"))
  .filter(e => e.type !== "file" && !e.id.startsWith("setup"));
const setups = () => { try { return JSON.parse(localStorage.getItem(SETUPS)) || {}; } catch (e) { return {}; } };
const said = text => { $("setupsaid").textContent = text; };
const setupNow = () => {
  const values = {type: type()};
  fields().forEach(e => { values[e.id] = e.type === "checkbox" ? e.checked : e.value; });
  return values;
};
function use(values) {
  const kind = document.querySelector('input[name=type][value="' + String(values.type).replace(/\W/g, "") + '"]');
  if (kind) kind.checked = true;
  fields().forEach(e => {
    if (!(e.id in values)) return;
    if (e.type === "checkbox") e.checked = !!values[e.id]; else e.value = String(values[e.id]);
  });
  shown(); count();
}
function listSetups(chosen) {
  const menu = $("setups"), names = Object.keys(setups()).sort((a, b) => a.localeCompare(b));
  menu.textContent = "";
  menu.add(new Option(names.length ? "Choose a saved setup…" : "None saved yet", ""));
  names.forEach(n => menu.add(new Option(n, n)));
  menu.value = chosen || ""; menu.disabled = !names.length; $("setupdelete").disabled = !menu.value;
}
function keep(all) {
  try { localStorage.setItem(SETUPS, JSON.stringify(all)); return true; }
  catch (e) { said("This browser does not let the page keep it: save it as a file."); return false; }
}
$("setups").addEventListener("change", () => {
  const name = $("setups").value, all = setups();
  $("setupdelete").disabled = !name;
  if (!name) return;
  use(all[name]); $("setupname").value = name; said("Loaded.");
});
$("setupsave").addEventListener("click", () => {
  const name = $("setupname").value.trim() || $("title").value.trim(), all = setups();
  if (!name) return said("Give the setup a name first.");
  all[name] = setupNow();
  if (keep(all)) { listSetups(name); $("setupname").value = name; said("Saved."); }
});
$("setupdelete").addEventListener("click", () => {
  const name = $("setups").value, all = setups();
  if (!name || !confirm('Delete the saved setup "' + name + '"?')) return;
  delete all[name];
  if (keep(all)) { listSetups(); $("setupname").value = ""; said("Deleted."); }
});
$("setupexport").addEventListener("click", () => {
  const a = document.createElement("a"), name = $("setupname").value.trim() || "setup";
  a.href = URL.createObjectURL(new Blob([JSON.stringify({knotlySetup: 1, name: name, values: setupNow()}, null, 1)], {type: "application/json"}));
  a.download = "knotly-" + name.replace(/[^\p{L}\p{N}_-]+/gu, "-") + ".json"; a.click();
});
$("setupload").addEventListener("click", () => $("setupfile").click());      // a button: it can be reached with the keyboard
$("setupfile").addEventListener("change", async ev => {
  const file = ev.target.files[0];
  if (!file) return;
  let f;
  try { f = JSON.parse(await file.text()); } catch (e) { f = null; }
  ev.target.value = "";
  if (!f || f.knotlySetup !== 1 || !f.values) return said("This is not a saved setup.");
  use(f.values); $("setupname").value = String(f.name || ""); said("Loaded. Press Save this setup to keep it here.");
});
listSetups();

$("form").addEventListener("submit", ev => {
  ev.preventDefault();
  const v = id => $(id).value;
  let cfg;
  try {
    cfg = knotlyConfig({type: type(), title: v("title"), roster: v("roster"), question: v("question"), askName: v("askname"), label1: v("label1"), label2: v("label2"),
      rounds: v("rounds"), about: v("about"), attributes: v("attributes"), kinds: v("kinds"), css: v("css"), pin: $("pin").checked, codes: $("codes").checked, show: v("show"), live: $("live").checked, avatars: $("avatars").value, tieAbout: v("tieabout"), teams: v("teams"), language: v("language"), pick: $("pick").value, maxTies: $("maxties").value, minTies: $("minties").value, guests: $("guests").value, showAll: $("showall").checked, livemax: $("livemax").value,
      consent: v("consent"), colorBy: v("colorby").trim(), sizeBy: $("chosen").checked ? "chosen" : "", directed: $("directed").checked,
      identify: $("identify").checked, relay: $("relay").value.trim() || (window.KNOTLY_OWN_RELAY ? location.origin : "https://relay.knotly.workers.dev")}, random);
  } catch (e) { $("error").textContent = e.message; return; }
  $("error").textContent = "";
  if (!cfg.pin && !cfg.codes) return start(cfg);
  // hand out before the screen is projected
  const box = $("secrets");
  box.textContent = "";
  const add = (tag, text) => { const e = document.createElement(tag); e.textContent = text; box.appendChild(e); return e; };
  add("h2", "Before you project the screen");
  if (cfg.pin) add("p", "PIN to say aloud: " + cfg.pin);
  if (cfg.codes) {
    add("p", "A personal code for every participant:");
    const table = add("table", "");
    Object.keys(cfg.codes).forEach(n => { const r = table.insertRow(); r.insertCell().textContent = n; r.insertCell().textContent = cfg.codes[n]; });
    const cell = x => { x = String(x); if (/^[=+\-@]/.test(x)) x = "'" + x; return /[",\n]/.test(x) ? '"' + x.replace(/"/g, '""') + '"' : x; };
    add("button", "Download the codes (CSV)").addEventListener("click", () => {
      const a = document.createElement("a");
      a.href = URL.createObjectURL(new Blob(["﻿name,code\r\n" + Object.keys(cfg.codes).map(n => cell(n) + "," + cfg.codes[n]).join("\r\n") + "\r\n"], {type: "text/csv"}));
      a.download = "knotly-codes.csv"; a.click();
    });
  }
  add("button", "Open the session").addEventListener("click", () => start(cfg));
  $("form").style.display = "none"; $("again").style.display = "none";
  window.scrollTo(0, 0);
});

// a small ? beside every setting, with what it does as a tooltip (also by keyboard focus)
const TIPS = {
  title: "The heading that participants see at the top of their phone, and that you see on your screen. Example: <code>Who helps whom in our class?</code> If you leave it empty, knotly uses a plain default title.",
  consent: "For research. This text is shown to every participant first, and they have to agree before anything they enter is recorded. Say who runs the study, what is collected, what it is used for, how long it is kept, that taking part is voluntary, and whom to contact. The time of each consent is saved with the data.",
  question: "The question participants answer, shown above the drawing or the list on their phone. Example: <code>Whom do you ask for advice?</code> It may stay empty if you explain the task aloud.",
  askname: "Personal networks only. Each participant first types their own name, so that you can tell the drawings apart on your screen; it also becomes the name of that network in the result. Change the text to tell them how to write it, or empty it if nobody should be asked (then the drawings are anonymous).",
  file: "Instead of typing the names, upload a CSV or text file. knotly reads the column called <code>name</code> (or <code>student</code>), or the first column if there is no such column, one person per row.",
  label1: "The button next to each name on the phone. Empty: a single button <code>Select</code>, and participants just mark the people they mean. With two texts, for example <code>I support</code> and <code>supports me</code> (this one and the next field), every name gets two buttons and the network is directed in both ways.",
  label2: "The second button next to each name, for the tie in the other direction (from that person to the participant). Example: first button <code>I support</code>, second <code>supports me</code>. Fill in the first button too.",
  avatars: "Lets participants choose an emoji that stands for them, on your screen and on their phone. <i>Each one different</i>: an avatar can be taken by only one person. <i>The same one can be taken</i>: up to 8 people can pick the same emoji and are told apart by a ring in their own colour. Useful when names should not be shown on the big screen.",
  pick: "How participants find the people they want to mark. <i>Type</i>: empty places where they type a few letters and tap the matching name (good for long lists). <i>List</i>: every name is shown at once. By default knotly types when there is one button and shows the list when there are two directions.",
  maxties: "The most people one participant may choose for one question (and direction). Example: <code>5</code> for your five closest friends. The limit is also enforced by the server. Empty: no limit (with typing, 5 is used).",
  minties: "A participant has to choose at least this many people before they can go on. Example: <code>1</code> so nobody skips the question. Empty: no minimum.",
  guests: "For lists that are not complete. Each participant may add up to this many people who are not on your list, for example friends from outside the class. Added people appear in the lists of the others. Behind <i>Who joined</i> on your screen you can join an added person with someone on the list, or remove them. Not possible together with the question about ties among others.",
  showall: "When participants type a few letters to find a name, this keeps a link <i>Show everyone</i> that lists all names, for people who cannot recall how a name starts.",
  rounds: "Ask several questions one after another, each about a different kind of tie. One per line, written as <code>name: question</code>, for example <code>advice: Whom do you ask for advice?</code> and <code>friends: Who are your friends?</code> Each name becomes a kind of tie in the result, so you get one network per question. At most 6.",
  tieabout: "After a participant chooses a person, they also answer a question about that tie, for example how close they are. One per line: <code>strength: distant, close, very close</code>. Give two or more choices. The answers become tie variables, and the first question also sets the width of the lines on your screen.",
  about: "Questions about the participants themselves, one per line. With choices after a colon, participants tap one: <code>gender: female, male</code>. Without choices they type text: <code>hometown</code>. The answers become node variables, and you can colour people by them.",
  language: "The language of the phones and of your screen (English or German). Texts you write yourself, such as the question and the names, stay exactly as you wrote them.",
  teams: "Splits the group into teams, for example <code>Red, Blue, Green</code>. After participants say who they are, they choose their team. It works like a question called <code>team</code>, and the colours on your screen show the teams unless you colour by something else.",
  colorby: "Colours the people on your screen by the answers to one of your questions. Write the name of the question, for example <code>gender</code>, or <code>team</code> when you use teams. Empty: colours show the groups found in the network.",
  chosen: "Makes the circles bigger for people whom more participants choose, so popular people stand out on your screen.",
  css: "Adds a second task: after marking their own ties, participants also say who is tied to whom among other people, so you can compare their view of the network with what people reported themselves. <i>Among those they marked</i>: only the people they chose. <i>At random</i>: a few people picked at random. <i>The whole group</i>: everybody (long for big groups).",
  codes: "Every participant gets a personal code that they type to take part. This stops people from entering as somebody else. You see the codes, and can download them as a file, before you project the screen.",
  directed: "Ties have a direction: a tie from Ann to Ben is not a tie from Ben to Ann, and it is drawn with an arrow. Leave it off when ties are mutual, such as friendship that both sides confirm.",
  identify: "Everybody first types their own name and becomes a person of the network, and the ties they draw are recorded as theirs (you can see who added which tie). Switch it off for anonymous drawing, where nobody says who they are.",
  live: "Phones see what the others draw, as it happens, for the first phones that joined; later phones see only their own drawing. Without it each phone shows only its own drawing, while your screen always shows everybody. Live view needs many requests to the relay, so use it for small groups.",
  show: "What your screen shows for people. <i>Names</i>: the real names. <i>Stand-ins such as P07</i>: random labels, and the real names are not sent to your screen at all (you can switch to them there). <i>No names</i>: nothing. Phones always show names to the participants themselves.",
  pin: "A four-digit PIN that you see before the session starts and say aloud. Participants must type it to take part, so people who only get the link or QR code cannot join from outside the room.",
  relay: "The relay passes messages between the phones and this browser; what it carries is encrypted with a key that is in the QR code, so the relay cannot read it. Empty: the public relay of knotly. For sensitive data run your own relay (see the self-host folder)."
};
{
  const h = Array.from(document.querySelectorAll("#form h2")).find(x => x.textContent.trim() === "What kind of session?");
  if (h) {
    const tip = document.createElement("span"); tip.className = "tip"; tip.tabIndex = 0; tip.textContent = "?";
    const box = document.createElement("span"); box.className = "tipbox";
    box.innerHTML = "<b>Pick their name</b>: you give a list of names; each participant finds their name on their phone and marks the people they are tied to. Best for classes and groups you know.<br><b>Draw together</b>: everybody adds people and ties to one shared drawing that grows on your screen. Quick and informal.<br><b>Personal network</b>: every participant draws their own network around themselves (an ego network), which you can compare or save one by one.";
    tip.appendChild(box); h.appendChild(tip);
  }
}
Object.keys(TIPS).forEach(id => {
  const el = $(id); if (!el) return;
  const label = document.querySelector('label[for="' + id + '"]') || el.closest("label");
  if (!label || label.querySelector(".tip")) return;
  const tip = document.createElement("span");
  tip.className = "tip"; tip.tabIndex = 0; tip.setAttribute("aria-label", "What is this?"); tip.textContent = "?";
  const box = document.createElement("span"); box.className = "tipbox"; box.innerHTML = TIPS[id]; tip.appendChild(box);
  const place = () => { tip.classList.toggle("flip", tip.getBoundingClientRect().left + 330 > window.innerWidth); };
  tip.addEventListener("mouseenter", place); tip.addEventListener("focus", place);
  tip.addEventListener("click", ev => ev.preventDefault());
  label.appendChild(tip);
});
document.querySelectorAll(".tip").forEach(tip => { const place = () => { tip.classList.toggle("flip", tip.getBoundingClientRect().left + 330 > window.innerWidth); }; tip.addEventListener("mouseenter", place); tip.addEventListener("focus", place); });

// the same setup as commands for R and Stata
$("showsyntax").addEventListener("click", () => {
  const box = $("syntax"), out = knotlySyntax(setupNow());
  box.textContent = ""; box.style.display = "";
  const add = (tag, text, parent) => { const e = document.createElement(tag); e.textContent = text; (parent || box).appendChild(e); return e; };
  const block = (title, code) => {
    add("h3", title);
    const pre = add("pre", code); pre.style.cssText = "background:#f4f6f8;border:1px solid #d5dbe1;border-radius:6px;padding:10px;overflow:auto;font-size:13px;white-space:pre";
    const b = add("button", "Copy"); b.type = "button";
    b.addEventListener("click", () => { (navigator.clipboard ? navigator.clipboard.writeText(code) : Promise.reject()).then(() => { b.textContent = "Copied"; }, () => { const r = document.createRange(); r.selectNodeContents(pre); const sel = getSelection(); sel.removeAllRanges(); sel.addRange(r); b.textContent = "Selected: press Ctrl+C"; }); });
  };
  add("h2", "The same setup as commands");
  add("p", "These start the same session from Stata (nwknotly) or R (the knotly package). The names list, questions and options are the ones in the form above.");
  block("Stata", out.stata);
  block("R", out.r);
  out.notes.forEach(n => add("p", "Note: " + n));
  box.scrollIntoView({behavior: "smooth", block: "nearest"});
});
})(typeof globalThis !== "undefined" ? globalThis : this);
