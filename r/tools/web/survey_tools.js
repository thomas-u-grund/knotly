// knotly survey builder: the code to paste into a survey tool, and the way back from a survey export to a network.
"use strict";
(function (root) {
const lines = s => String(s || "").split(/\r?\n/).map(x => x.trim()).filter(x => x);
const plain = s => String(s).replace(/[{}<>]/g, "").trim();            // braces and tags would confuse survey tools

function surveyConfig(f) {
  const roster = Array.from(new Set(lines(f.roster).map(x => plain(x).slice(0, 60)).filter(x => x)));
  const questions = lines(f.questions).map((line, i) => {
    const k = line.indexOf(":");
    return k > 0 && !/\s/.test(line.slice(0, k)) ? {name: plain(line.slice(0, k)), text: plain(line.slice(k + 1))}
      : {name: "q" + (i + 1), text: plain(line)};
  });
  if (!questions.length) questions.push({name: "tie", text: ""});
  if (new Set(questions.map(q => q.name)).size !== questions.length) throw new Error("Two questions have the same name.");
  if (roster.length === 1) throw new Error("Give at least two names, or none so that people type names themselves.");
  const labels = [plain(f.label1 || "") || "Select", plain(f.label2 || "")].filter((x, i) => i === 0 || x);
  return {roster: roster, questions: questions, labels: roster.length ? labels : ["Select"], askWho: f.askWho !== false && roster.length > 0,
    consent: String(f.consent || "").replace(/[{}<>]/g, "").trim()};
}

// the pieces (code, one template for each tool) are those of the R package
function snippet(pieces, tool, cfg, field) {
  let out = pieces[tool];
  const put = (mark, text) => { out = out.split(mark).join(text); };
  put("/*KNOTLY_CODE*/", pieces.code.trim());
  put("/*KNOTLY_FIELD*/", String(field || "").replace(/[^A-Za-z0-9_-]/g, "") || "YOUR_FIELD_ID");
  put("/*KNOTLY_CONFIG*/", JSON.stringify(cfg, null, 1));
  return out;
}

function parseCsv(text) {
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
  return rows.filter(r => r.some(x => x.trim()));
}
const parsed = x => { try { const a = JSON.parse(x); return a && a.knotly === 1 ? a : null; } catch (e) { return null; } };

// answers: one text for each respondent; ids: who they are (optional). People who typed names themselves
// name their own contacts: "Ben" of one respondent is not "Ben" of another.
function network(answers, ids) {
  const people = new Map(), ties = new Map(), kinds = [], seen = new Map();
  let empty = 0, twice = 0;
  const person = name => { if (!people.has(name)) people.set(name, {name: name, answered: 0, consented_at: "", started_at: "", answered_at: ""}); return people.get(name); };
  answers.forEach((text, row) => {
    const a = parsed(text);
    if (!a) { empty++; return; }
    const me = String((ids && ids[row]) || a.me || "respondent " + (row + 1)).trim();
    if (seen.has(me)) twice++;                              // the later answer of the same person counts
    seen.set(me, a);
  });
  seen.forEach((a, me) => Object.assign(person(me), {answered: 1, consented_at: a.consent || "", started_at: a.started || "", answered_at: a.at || ""}));
  const wellFormed = (t, me) => Array.isArray(t) && t.length >= 3 && typeof t[0] === "string" && typeof t[1] === "string" && t[1] !== "" &&
    t[1] !== me && (t[2] === "in" || t[2] === "out");        // one odd tie does not spoil the others
  seen.forEach((a, me) => (Array.isArray(a.ties) ? a.ties : []).filter(t => wellFormed(t, me)).forEach(t => {
    const q = String(t[0]), other = a.free ? me + " / " + t[1] : String(t[1]);
    if (!kinds.includes(q)) kinds.push(q);
    person(other);
    const from = t[2] === "in" ? other : me, to = t[2] === "in" ? me : other, key = JSON.stringify([from, to, q]);
    const r = ties.get(key) || {from: from, to: to, kind: q, by_sender: 0, by_receiver: 0};
    if (t[2] === "in") r.by_receiver = 1; else r.by_sender = 1;
    ties.set(key, r);
  }));
  return {people: Array.from(people.values()), ties: Array.from(ties.values()), kinds: kinds, empty: empty, twice: twice};
}

// data protection: only those who answered and the ties among them; IDs instead of names, with the list that links them
function protect(net, opts) {
  let people = net.people, ties = net.ties, key = null;
  if (opts.consenters) {
    const took = new Set(people.filter(p => p.answered).map(p => p.name));
    people = people.filter(p => took.has(p.name));
    ties = ties.filter(t => took.has(t.from) && took.has(t.to));
  }
  if (opts.pseudonyms) {
    const random = opts.random || Math.random, ids = people.map((p, i) => "ID" + String(i + 1).padStart(4, "0"));
    for (let i = ids.length - 1; i > 0; i--) { const j = Math.floor(random() * (i + 1)); [ids[i], ids[j]] = [ids[j], ids[i]]; }
    const id = new Map(people.map((p, i) => [p.name, ids[i]]));
    key = people.map(p => ({id: id.get(p.name), name: p.name})).sort((a, b) => a.id < b.id ? -1 : 1);
    people = people.map(p => ({name: id.get(p.name), answered: p.answered, consented_at: "", started_at: "", answered_at: ""})).sort((a, b) => a.name < b.name ? -1 : 1);
    ties = ties.map(t => Object.assign({}, t, {from: id.get(t.from), to: id.get(t.to)}));
  }
  return Object.assign({}, net, {people: people, ties: ties, key: key});
}

function csv(rows) {
  if (!rows.length) return "";
  const columns = Object.keys(rows[0]);
  const cell = x => { x = String(x); if (/^[=+\-@]/.test(x)) x = "'" + x; return /[",\n]/.test(x) ? '"' + x.replace(/"/g, '""') + '"' : x; };
  return "﻿" + [columns].concat(rows.map(r => columns.map(k => r[k]))).map(r => r.map(cell).join(",")).join("\r\n") + "\r\n";
}
function nwdraw(net) {
  const clean = x => String(x).replace(/[\t\r\n]+/g, " ");
  const at = new Map(net.people.map((p, i) => [p.name, i + 1]));
  const columns = ["answered", "consented_at", "started_at", "answered_at"];
  const out = [["nwdraw", 1, 1, 0].join("\t"), ["A"].concat(columns).join("\t"), ["K"].concat(net.kinds.slice(0, 6).map(clean)).join("\t"), "R"];
  const n = net.people.length, radius = Math.max(150, 14 * n);
  net.people.forEach((p, i) => out.push(["N", clean(p.name), 1, Math.round(450 + radius * Math.sin(2 * Math.PI * i / n)), Math.round(400 + radius * Math.cos(2 * Math.PI * i / n)),
    "", "", 1, ""].concat(columns.map(k => clean(p[k]))).join("\t")));
  net.ties.forEach(t => out.push(["T", at.get(t.from), at.get(t.to), 1, net.kinds.indexOf(t.kind) < 6 ? net.kinds.indexOf(t.kind) + 1 : 0].join("\t")));
  return out.join("\n") + "\n";
}
root.knotlySurvey = {config: surveyConfig, snippet: snippet, parseCsv: parseCsv, network: network, protect: protect, csv: csv, nwdraw: nwdraw, parsed: parsed};
if (typeof module !== "undefined") module.exports = root.knotlySurvey;

// ---------------------------------------------------------------- the page
if (typeof document === "undefined") return;
const $ = id => document.getElementById(id);
function save(name, text) {
  const a = document.createElement("a");
  a.href = URL.createObjectURL(new Blob([text], {type: "text/plain;charset=utf-8"}));
  a.download = name; a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 1000);
}
const HOW = {
  limesurvey: "LimeSurvey: add a question of type “Long free text”. Open the source view of the question text and paste. Your account needs the right to use scripts.",
  qualtrics: "Qualtrics: add a “Text entry” question (essay box), choose “JavaScript” in the question menu, replace what is there with this.",
  sosci: "SoSci Survey (not yet tried on a real installation): create an “Internal variables” element with one item, put it on the page, and paste this code into a text element on the same page. Give the item ID below. Switch off the back button there.",
  html: "Other tools (formr, your own page): add an HTML element with this code, and give the id of the text field whose value the tool stores."};
function build() {
  const f = {roster: $("roster").value, questions: $("questions").value, label1: $("label1").value, label2: $("label2").value, askWho: $("askwho").checked, consent: $("consent").value};
  let cfg;
  try { cfg = surveyConfig(f); $("error").textContent = ""; }
  catch (e) { $("error").textContent = e.message; return; }
  const tool = $("tool").value;
  $("field").parentElement.style.display = tool === "html" || tool === "sosci" ? "" : "none";
  $("how").textContent = HOW[tool];
  $("code").value = snippet(PIECES, tool === "sosci" ? "html" : tool, cfg, $("field").value || (tool === "sosci" ? "AB01_01" : ""));
  const box = document.createElement("div"), answer = document.createElement("textarea");
  $("preview").textContent = ""; $("preview").appendChild(box); $("preview").appendChild(answer);
  answer.addEventListener("input", () => { $("stored").textContent = answer.value || "(nothing yet)"; });
  $("stored").textContent = "(nothing yet)";
  knotlyQuestion(box, answer, cfg);
}
["roster", "questions", "label1", "label2", "askwho", "consent", "tool", "field"].forEach(id => $(id).addEventListener("change", build));
$("copy").addEventListener("click", () => { $("code").select(); navigator.clipboard.writeText($("code").value).then(() => { $("copy").textContent = "Copied"; }, () => document.execCommand("copy")); });
build();

let table = [];
$("export").addEventListener("change", async ev => {
  table = parseCsv(await ev.target.files[0].text());
  const head = table[0] || [];
  [$("answers"), $("ids")].forEach((menu, k) => {
    menu.textContent = "";
    if (k) menu.add(new Option("(the name given in the question)", ""));
    head.forEach((h, i) => menu.add(new Option(h || "column " + (i + 1), i)));
  });
  const found = head.findIndex((h, i) => table.slice(1).some(r => parsed(r[i])));
  if (found >= 0) $("answers").value = found;
  convert();
});
function convert() {
  const k = Number($("answers").value), id = $("ids").value;
  const all = network(table.slice(1).map(r => r[k] || ""), id === "" ? null : table.slice(1).map(r => r[Number(id)] || ""));
  const net = protect(all, {consenters: $("consenters").checked, pseudonyms: $("pseudonyms").checked});
  $("dl-key").style.display = net.key ? "" : "none";
  $("dl-key").onclick = () => save("knotly-key-keep-apart.csv", csv(net.key));
  $("result").textContent = net.people.length + " people, " + net.ties.length + " ties" + (net.kinds.length ? " (" + net.kinds.join(", ") + ")" : "") +
    ". Rows without an answer: " + net.empty + (net.twice ? ". Answered more than once: " + net.twice + " (the last one counts)" : "") + ".";
  $("downloads").style.display = net.people.length ? "" : "none";
  $("dl-ties").onclick = () => save("knotly-ties.csv", csv(net.ties));
  $("dl-people").onclick = () => save("knotly-people.csv", csv(net.people));
  $("dl-nwdraw").onclick = () => save("knotly-survey.nwdraw", nwdraw(net));
}
["answers", "ids", "consenters", "pseudonyms"].forEach(id => $(id).addEventListener("change", convert));
})(typeof globalThis !== "undefined" ? globalThis : this);
