// node tests/engine/test.js : the class engine of the browser follows the rules of the server in R
"use strict";
const test = require("node:test"), assert = require("node:assert");
const {createClass, louvain} = require("../../inst/www/engine.js");
let seed = 1;
const make = (cfg, saved) => createClass(cfg, saved, {now: () => 1000, random: () => (seed = seed * 48271 % 2147483647) / 2147483647});
const A = "aaaaaaaaaa", B = "bbbbbbbbbb";
const call = (cl, path, body) => cl.student(path, body).body;
const roster = extra => make(Object.assign({mode: "shared", roster: ["Ana", "Ben", "Cem"], labels: ["out", "in"]}, extra));

test("a name is held by one phone; what a phone sends is checked", () => {
  const cl = roster({kinds: ["advice", "friends"]});
  assert.strictEqual(call(cl, "/join", {sid: A, name: "Ana"}).me, "Ana");
  assert.match(call(cl, "/join", {sid: B, name: "Ana"}).error, /already taken/);
  assert.strictEqual(call(cl, "/join", {sid: A, name: "Ben"}).me, "Ana");
  call(cl, "/report", {sid: A, ties: [{other: "Ben", dir: "out", kind: 2}, {other: "Ana", dir: "out", kind: 1}, {other: "Zed", dir: "out", kind: 1},
    {other: "Cem", dir: "sideways", kind: 1}, {other: "Cem", dir: "out", kind: 7}], final: true});
  assert.deepStrictEqual(cl.screen({}).shared.ties.map(t => [t.a, t.b, t.kind, t.t]), [["p1", "p2", 2, 1]]);
  assert.strictEqual(call(cl, "/report", {sid: B, ties: []}).released, true);
  assert.strictEqual(cl.student("/sync", {sid: A}).status, 404);
  assert.strictEqual(cl.student("/join", {sid: "x"}).status, 400);
});

test("one label: only ties from the student", () => {
  const cl = roster({labels: ["ask"]});
  call(cl, "/join", {sid: A, name: "Ana"});
  call(cl, "/report", {sid: A, ties: [{other: "Ben", dir: "out", kind: 0}, {other: "Ben", dir: "in", kind: 0}]});
  assert.strictEqual(cl.screen({}).shared.ties.length, 1);
});

test("PIN, codes, wrong tries", () => {
  const cl = roster({pin: "1234", codes: {Ana: "abc", Ben: "DEF", Cem: "GHI"}});
  assert.strictEqual(call(cl, "/join", {sid: A}).pin, true);
  assert.strictEqual(call(cl, "/join", {sid: A, pin: "1234", name: "Ana", code: "zzz"}).code, true);
  assert.strictEqual(call(cl, "/join", {sid: A, name: "Ana", code: "ABC"}).me, "Ana");
  for (let i = 0; i < 40; i++) call(cl, "/join", {sid: B, pin: "0000"});
  assert.match(call(cl, "/join", {sid: B, pin: "0001"}).error, /Too many/);     // this phone is slowed down
  assert.notStrictEqual(call(cl, "/join", {sid: "cccccccccc", pin: "1234"}).pin, true);    // the right PIN is always taken, from any phone
  assert.notStrictEqual(call(cl, "/join", {sid: B, pin: "1234"}).pin, true);
});
test("one phone cannot lock out the others with wrong codes", () => {
  const cl = roster({codes: {Ana: "abc", Ben: "DEF", Cem: "GHI"}});
  for (let i = 0; i < 40; i++) call(cl, "/join", {sid: B, code: "x" + i});
  assert.strictEqual(call(cl, "/join", {sid: A, code: "ABC"}).me, "Ana");
});
test("what a phone sends is checked: odd values are dropped and never break the session", () => {
  const cl = make({mode: "shared", kinds: ["a", "b"]});
  const sync = (sid, ops) => cl.student("/sync", {sid: sid, ops: ops});
  sync("aaaaaaaa1", [{node: {id: "n1", name: "A"}}, {node: {id: "n2", name: "B"}}]);
  const bad = [[{tie: {id: "t1", a: "n1", b: "n2", kind: [1, 2]}}], [{tie: {id: "t1", a: "n1", b: "n2", kind: "x"}}],
    [{tie: {id: "t1", a: "n1", b: "n2", value: [1, 2]}}], [{tie: {id: "t1", a: 1, b: 2}}], [{tie: {id: "t1", a: ["n1"], b: "n2"}}],
    [{node: {id: "n3", name: ["a", "b"]}}], [{node: {id: "n3", name: "c", group: [1, 2], x: "abc", y: {a: 1}}}], [{node: {id: 5, name: "c"}}],
    [{node: {id: "", name: "c"}}], [{node: "x"}], ["x"], [5], [null], [{del: ["n1", "n2"]}], [{del: {a: 1}}], [{node: {id: "n3", name: "c", attrs: "zz"}}],
    {a: 1}, "x", 5];
  bad.forEach(ops => assert.strictEqual(sync("aaaaaaaa1", ops).status, 200));
  const out = sync("bbbbbbbb1", []);
  assert.strictEqual(out.status, 200);
  const nodes = Object.values(cl.screen({}).shared.nodes);
  assert.ok(nodes.every(v => typeof v.name === "string" && Number.isFinite(v.x) && Number.isFinite(v.y)));
  cl.screen({}).shared.ties.forEach(t => assert.ok(Number.isInteger(t.kind)));
  assert.doesNotThrow(() => JSON.stringify(cl.screen({})));
});
test("a drawing from a phone: a malformed view is dropped, and lines that are not part of the file format never reach the export", () => {
  const cl = make({mode: "ego"});
  const good = ["nwdraw\t1\t0\t0", "A", "K", "R", "N\ta\t1\t1\t1\t\t\t1\t", "T\t1\t1\t1\t0"].join("\n");
  ["hi", 5, null, {nodes: 5}, {me: ["a", "b"], nodes: [], ties: []}, {nodes: [[0, 1, 1, 0, 0, "x"]], ties: [[0, 7, 0]]}].forEach(v =>
    assert.strictEqual(cl.student("/draft", {sid: "aaaaaaaa1", text: good, view: v, final: true}).status, 200));
  const s = cl.screen({});
  assert.doesNotThrow(() => JSON.stringify(s));
  cl.student("/draft", {sid: "evil00000001", text: "N\tfake\t1\nE\t99\t1\nB\ta\tb\t0\t1\t1\nN\tinjected\t1", view: {me: "x\nE\t98\t1", nodes: [], ties: []}, final: true});
  cl.student("/draft", {sid: "evil00000002", text: ["x"], view: null, final: true});
  const out = cl.stata();
  assert.ok(!/^E\t99/m.test(out) && !/^E\t98/m.test(out) && !/^B\t/m.test(out));
  assert.strictEqual(out.split("\n").filter(l => /^E\t/.test(l)).length, 2);
});

test("release, restore, closing", () => {
  const cl = roster();
  call(cl, "/join", {sid: A, name: "Ana"});
  call(cl, "/report", {sid: A, ties: [{other: "Ben", dir: "out", kind: 0}]});
  assert.ok(cl.release("Ana", false));
  assert.strictEqual(cl.screen({}).shared.ties.length, 0);
  assert.ok(cl.restore("Ana"));
  assert.strictEqual(cl.screen({}).shared.ties.length, 1);
  cl.setOpen(false);
  assert.strictEqual(call(cl, "/join", {sid: B, name: "Ben"}).open, false);
});

test("css: only about those asked, consensus and accuracy", () => {
  const cl = roster({css: "full", about: [{name: "gender", choices: ["f", "m"]}, {name: "town", choices: []}]});
  call(cl, "/join", {sid: A, name: "Ana"});
  call(cl, "/report", {sid: A, final: true, ties: [{other: "Ben", dir: "out", kind: 0}],
    css: [{from: "Ben", to: "Cem", kind: 0}, {from: "Ana", to: "Cem", kind: 0}], about: {gender: "nonsense", town: "Bonn"}});
  assert.deepStrictEqual(cl.screen({view: "consensus"}).shared.ties.map(t => [t.a, t.b, t.kind]), [["p2", "p3", 4]]);
  assert.deepStrictEqual(cl.screen({}).shared.nodes[0].about, {town: "Bonn"});
  assert.deepStrictEqual(cl.css(true).accuracy[0], {name: "Ana", pairs: 2, hits: 0, false_alarms: 1, misses: 0, correct: .5});
});

test("aliases: no names, no free text, other ids", () => {
  const cl = roster({show: "alias", about: [{name: "town", choices: []}]});
  call(cl, "/join", {sid: A, name: "Ana"});
  call(cl, "/report", {sid: A, ties: [{other: "Ben", dir: "out", kind: 0}], about: {town: "Bonn"}});
  const text = JSON.stringify(cl.screen({}).shared);
  assert.doesNotMatch(text, /Ana|Ben|Bonn|"p1"/);
  assert.match(JSON.stringify(cl.screen({real: "1"}).shared), /Ana/);
});

test("canvas: say who you are first; the same tie once; saved and restored", () => {
  const cl = make({mode: "shared"});
  call(cl, "/sync", {sid: A, ops: [{node: {id: "n1", name: "x"}}]});
  assert.strictEqual(cl.screen({}).shared.nodes.length, 0);
  call(cl, "/join", {sid: A, name: "Ana"});
  call(cl, "/join", {sid: B, name: "Ben"});
  const [a, b] = cl.screen({}).shared.nodes.map(v => v.id);
  call(cl, "/sync", {sid: A, ops: [{tie: {id: "t1", a: a, b: b}}, {tie: {id: "t2", a: b, b: a}}, {del: a}]});
  assert.strictEqual(cl.screen({}).shared.ties.length, 1);
  assert.strictEqual(cl.screen({}).shared.nodes.length, 2);
  const again = make({mode: "shared"}, JSON.parse(JSON.stringify(cl.state())));
  assert.deepStrictEqual(again.screen({}).shared, cl.screen({}).shared);
});

test("ego drafts and groups", () => {
  const cl = make({mode: "ego"});
  call(cl, "/draft", {sid: A, text: "nwdraw", view: {nodes: []}, final: true});
  assert.strictEqual(cl.screen({}).students[0].final, true);
  const m = louvain(6, [[0, 1], [1, 2], [2, 0], [3, 4], [4, 5], [5, 3], [2, 3]]);
  assert.strictEqual(new Set(m).size, 2);
  assert.strictEqual(m[0], m[2]); assert.strictEqual(m[3], m[5]);
});

test("the result for Stata is a drawing with extra lines", () => {
  const e = createClass({mode: "shared", roster: ["Anna", "Ben", "Carla"], kinds: ["advice", "friends"], css: "alters",
    about: [{name: "gender", choices: ["f", "m"]}], labels: ["x"]});
  e.student("/join", {sid: "phone0001", name: "Anna"});
  e.student("/report", {sid: "phone0001", final: true, about: {gender: "f"}, css: [{from: "Ben", to: "Carla", kind: 1}],
    ties: [{other: "Ben", dir: "out", kind: 1}, {other: "Carla", dir: "out", kind: 2}]});
  const lines = e.stata().trim().split("\n").map(l => l.split("\t"));
  assert.deepEqual(lines.slice(0, 3), [["nwdraw", "1", "1", "0"], ["A", "gender", "answered", "done", "consented_at", "joined_at", "answered_at"], ["K", "advice", "friends"]]);
  const nodes = lines.filter(l => l[0] === "N");
  assert.equal(nodes.length, 3);
  assert.deepEqual(nodes[0].slice(9, 12), ["f", "1", "1"]);
  assert.deepEqual(nodes[1].slice(9, 12), ["", "0", "0"]);
  assert.deepEqual(lines.filter(l => l[0] === "T").map(l => l.slice(1)), [["1", "2", "1", "1"], ["1", "3", "1", "2"]]);
  assert.ok(lines.some(l => l.join() === "B,Anna,Ben,1,1,0"));
  assert.ok(lines.some(l => l.join() === "C,Anna,Ben,Carla,1"));
  assert.ok(lines.some(l => l[0] === "S" && l[1] === "2" && l[2] === "3"));
});

test("consent comes first; codes hide the list; everything can be exported", () => {
  const cl = roster({consent: "Do you agree?", codes: {Ana: "AAA", Ben: "BBB", Cem: "CCC"}, about: [{name: "g", choices: []}]});
  let r = call(cl, "/join", {sid: A});
  assert.equal(r.consent, "Do you agree?");
  assert.equal(r.roster, undefined);
  r = call(cl, "/join", {sid: A, consent: true});
  assert.equal(r.code, true);
  assert.equal(r.roster, undefined);
  r = call(cl, "/join", {sid: A, code: "bbb"});
  assert.equal(r.me, "Ben");
  call(cl, "/report", {sid: A, final: true, about: {g: "x"}, ties: [{other: "Ana", dir: "out", kind: 0}]});
  const full = cl.full(), ben = full.respondents.find(p => p.name === "Ben");
  assert.equal(ben.code, "BBB");
  assert.equal(ben.g, "x");
  assert.match(ben.consented_at, /^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ$/);
  assert.ok(ben.joined_at && ben.answered_at);
  assert.deepEqual(full.ties, [{from: "Ben", to: "Ana", kind: "", by_sender: 1, by_receiver: 0}]);
});

test("only consenters, IDs for names, and removing a person", () => {
  const cfg = {consent: "Ok?", css: "full", about: [{name: "note", choices: []}], codes: {Ana: "AAA", Ben: "BBB", Cem: "CCC"}};
  const cl = roster(cfg);
  [[A, "AAA", "Ben"], [B, "BBB", "Ana"]].forEach(([sid, code, other]) => {
    call(cl, "/join", {sid: sid, code: code, consent: true});
    call(cl, "/report", {sid: sid, final: true, about: {note: "x" + code}, css: [{from: "Cem", to: other, kind: 0}],
      ties: [{other: other, dir: "out", kind: 0}, {other: "Cem", dir: "out", kind: 0}]});
  });
  assert.equal(cl.full({consenters: true}).respondents.length, 2);
  assert.equal(cl.full({consenters: true}).ties.length, 2);
  const p = cl.full({pseudonyms: true}), tables = JSON.stringify([p.respondents, p.ties, p.css]);
  assert.ok(!/Ana|Ben|Cem|AAA|BBB|_at/.test(tables), tables);
  assert.equal(p.key.length, 3);
  assert.ok(cl.remove("Ben"));
  assert.ok(!cl.remove("Ben"));
  const rest = JSON.stringify([cl.full(), cl.state(), cl.codes(), cl.stata()]);
  assert.ok(!/Ben|BBB/.test(rest), rest);
  assert.equal(cl.full().ties.length, 1);
  assert.equal(cl.screen({}).shared.nodes.length, 2);
});
test("a cut never splits an emoji", () => {
  const cl = make({mode: "shared", kinds: ["a"], identify: false});
  cl.student("/sync", {sid: "aaaaaaaa1", ops: [{node: {id: "n1", name: "😀".repeat(100)}}]});
  const name = Object.values(cl.screen({}).shared.nodes)[0].name;
  assert.strictEqual(Array.from(name).length, 80);
  assert.ok(!/[\ud800-\udbff]$/.test(name));
});
test("a quiet phone gets no state back", () => {
  const cl = make({mode: "shared", kinds: ["a"], identify: false});
  const r = cl.student("/sync", {sid: "aaaaaaaa1", since: -1, ops: [{node: {id: "n1", name: "A"}}], quiet: true}).body;
  assert.strictEqual(r.state, undefined);
  assert.ok(cl.student("/sync", {sid: "aaaaaaaa1", since: -1, ops: []}).body.state);
});
test("the live view is for the first phones only", () => {
  const cl = make({mode: "shared", identify: false, kinds: ["a"], student: {live: 2}});
  const live = n => cl.student("/sync", {sid: "aaaaaaaa" + n, since: -1, ops: []}).body.live;
  assert.deepStrictEqual([1, 2, 3].map(live), [true, true, false]);
});
test("max_ties keeps the first people per question and direction", () => {
  const cl = roster({roster: ["Ana", "Ben", "Cem", "Dia"], student: {maxTies: 2}});
  call(cl, "/join", {sid: A, name: "Ana"});
  call(cl, "/report", {sid: A, final: true, ties: [{other: "Ben", dir: "out", kind: 0}, {other: "Cem", dir: "out", kind: 0}, {other: "Dia", dir: "out", kind: 0}, {other: "Dia", dir: "in", kind: 0}]});
  const ties = cl.screen({}).shared.ties.map(t => [t.a, t.b]);
  assert.strictEqual(ties.length, 3);                         // two "out" ties and one "in" tie
  assert.ok(!ties.some(t => t[1] === "p4" && t[0] === "p1"));
});

test("avatars: unique, rings when repeated, only the list, freed on release", () => {
  const cl = roster({roster: ["Ana", "Ben", "Cem"], student: {avatars: "unique"}});
  ["Ana", "Ben", "Cem"].forEach((n, i) => call(cl, "/join", {sid: "aaaaaaaa" + i, name: n}));
  const pick = (i, a) => call(cl, "/avatar", {sid: "aaaaaaaa" + i, avatar: a});
  const fox = cl.avatarList[0], panda = cl.avatarList[1];
  assert.strictEqual(pick(0, fox).ok, true);
  const r = pick(1, fox); assert.match(r.error, /taken/); assert.ok(r.avatarsTaken.includes(fox));
  assert.match(pick(1, "x").error, /Please choose/);
  assert.strictEqual(pick(1, panda).ok, true);
  assert.strictEqual(call(cl, "/join", {sid: "aaaaaaaa0"}).avatar, fox);
  assert.deepStrictEqual(cl.screen({}).shared.nodes.map(v => v.avatar).slice(0, 2), [fox, panda]);
  cl.release("Ana");
  assert.strictEqual(pick(2, fox).ok, true);
  const many = roster({roster: ["Ana", "Ben", "Cem"], student: {avatars: "repeat"}});
  ["Ana", "Ben", "Cem"].forEach((n, i) => call(many, "/join", {sid: "aaaaaaaa" + i, name: n}));
  const ks = [0, 1, 2].map(i => call(many, "/avatar", {sid: "aaaaaaaa" + i, avatar: fox}).avatarColour);
  assert.deepStrictEqual(ks, [0, 1, 2]);
  assert.strictEqual(roster({}).student("/avatar", {sid: "aaaaaaaa0", avatar: fox}).status, 404);      // not used: no such route
});

test("avatars are in the file for Stata and in the research table", () => {
  const cl = roster({roster: ["Ana", "Ben"], student: {avatars: "repeat"}});
  ["Ana", "Ben"].forEach((n, i) => { call(cl, "/join", {sid: "aaaaaaaa" + i, name: n}); call(cl, "/avatar", {sid: "aaaaaaaa" + i, avatar: cl.avatarList[3]}); });
  const lines = cl.stata().split("\n");
  assert.ok(lines.find(l => /^A\t/.test(l)).endsWith("avatar\tavatar_colour"));
  assert.deepStrictEqual(lines.filter(l => /^N\t/.test(l)).map(l => l.split("\t").slice(-2)), [[cl.avatarList[3], "0"], [cl.avatarList[3], "1"]]);
  assert.deepStrictEqual(cl.full({}).respondents.map(r => [r.avatar, r.avatar_colour]), [[cl.avatarList[3], 0], [cl.avatarList[3], 1]]);
});

test("questions about each person chosen: answers kept, checked, and in the exports", () => {
  const cl = roster({roster: ["Ana", "Ben"], student: {tieAbout: [{name: "strength", choices: ["weak", "strong"]}]}});
  call(cl, "/join", {sid: "aaaaaaaa0", name: "Ana"});
  call(cl, "/report", {sid: "aaaaaaaa0", final: true, ties: [{other: "Ben", dir: "out", kind: 0, tq: {strength: "strong", other: "x"}}]});
  assert.deepStrictEqual(call(cl, "/join", {sid: "aaaaaaaa0"}).ties[0].tq, {strength: "strong"});
  call(cl, "/report", {sid: "aaaaaaaa0", final: true, ties: [{other: "Ben", dir: "out", kind: 0, tq: {strength: "huge"}}]});
  assert.deepStrictEqual(call(cl, "/join", {sid: "aaaaaaaa0"}).ties[0].tq, undefined);
  call(cl, "/report", {sid: "aaaaaaaa0", final: true, ties: [{other: "Ben", dir: "out", kind: 0, tq: {strength: "weak"}}]});
  const lines = cl.stata().split("\n");
  assert.ok(lines.includes("H\tstrength"));
  assert.ok(lines.find(l => /^B\t/.test(l)).endsWith("\t1"));
  assert.deepStrictEqual(cl.full({}).ties.map(t => [t.strength, t.strength_n]), [["weak", 1]]);
});

test("the result on the phones: nothing until the teacher shows it, then the picture without names if the screen has none", () => {
  const cl = roster({roster: ["Ana", "Ben", "Cem"], show: "alias"});
  call(cl, "/join", {sid: "aaaaaaaa0", name: "Ana"});
  call(cl, "/report", {sid: "aaaaaaaa0", final: true, ties: [{other: "Ben", dir: "out", kind: 0}]});
  assert.strictEqual(call(cl, "/view", {sid: "aaaaaaaa0"}).wait, true);
  cl.setReveal(true);
  const v = call(cl, "/view", {sid: "aaaaaaaa0"});
  assert.strictEqual(v.wait, false);
  assert.strictEqual(v.nodes.length, 3);
  assert.deepStrictEqual(v.nodes.map(n => n.name), ["", "", ""]);
  assert.strictEqual(v.nodes.filter(n => n.me).length, 1);
  assert.strictEqual(v.ties.length, 1);
  assert.strictEqual(call(cl, "/view", {sid: "zzzzzzzz9"}).wait, true);
});

test("teams from the web form are a question called team that colours the screen", () => {
  const setup = require("../../tools/web/setup.js");
  const make = f => setup.config(Object.assign({type: "roster", roster: "Ana\nBen\nCem", labels: "", question: ""}, f), n => 0);
  const c = make({teams: "Red, Blue"});
  const about = (c.student || c.config.student).about;
  assert.deepStrictEqual(about.find(a => a.name === "team").choices, ["Red", "Blue"]);
  assert.throws(() => make({teams: "Red"}), /two or more/);
});

test("language de: the setup carries it to phones and screen", () => {
  const setup = require("../../tools/web/setup.js");
  const c = setup.config({type: "roster", roster: "Ana\nBen", language: "de"}, n => 0);
  assert.strictEqual(c.student.language, "de");
  assert.strictEqual(c.screen.language, "de");
  assert.strictEqual(setup.config({type: "roster", roster: "Ana\nBen"}, n => 0).student.language, "en");
});

test("tie strength reaches the screen as the value of the tie", () => {
  const cl = roster({roster: ["Ana", "Ben"], student: {tieAbout: [{name: "strength", choices: ["weak", "mid", "strong"]}]}});
  call(cl, "/join", {sid: "aaaaaaaa0", name: "Ana"});
  call(cl, "/report", {sid: "aaaaaaaa0", final: true, ties: [{other: "Ben", dir: "out", kind: 0, tq: {strength: "strong"}}]});
  assert.deepStrictEqual(cl.screen({}).shared.ties.map(t => t.value), [3]);
});

test("forget: names become stand-ins, ties and exports keep working", () => {
  const cl = roster({});
  call(cl, "/join", {sid: A, name: "Ana"});
  call(cl, "/report", {sid: A, ties: [{other: "Ben", dir: "out", kind: 0}], final: true});
  assert.strictEqual(cl.forget(), 3);
  const f = cl.full({});
  const names = new Set(f.ties.flatMap(t => [t.from, t.to]).concat(f.respondents.map(r => r.name)));
  [...names].forEach(n => assert.match(n, /^P\d\d$/));
  assert.strictEqual(f.ties.length, 1);
  assert.ok(![...names].some(n => ["Ana", "Ben", "Cem"].includes(n)));
});

test("guests: a person who is not on the roster can be added, picked, joined with someone on the roster, or removed", () => {
  const cl = roster({student: {guests: 2}});
  call(cl, "/join", {sid: A, name: "Ana"});
  call(cl, "/join", {sid: B, name: "Ben"});
  // not before the phone has said who it is, and not when the session does not allow it
  assert.match(call(cl, "/guest", {sid: "cccccccccc", name: "Dora"}).error, /Say who you are first/);
  assert.strictEqual(roster({}).student("/guest", {sid: A, name: "Dora"}).status, 404);
  assert.match(call(cl, "/guest", {sid: A, name: "  "}).error, /type a name/);
  // adding: the name is tidied, the answer lists the guests and what is left
  const r = call(cl, "/guest", {sid: A, name: "  Dóra   Kis "});
  assert.strictEqual(r.name, "Dóra Kis");
  assert.deepStrictEqual(r.guests, ["Dóra Kis"]);
  assert.strictEqual(r.guestsLeft, 1);
  // the same name (also written without accents or in other case) is the same person; a roster name is not added again
  assert.strictEqual(call(cl, "/guest", {sid: B, name: "dora kis"}).existing, "Dóra Kis");
  assert.strictEqual(call(cl, "/guest", {sid: B, name: "ben"}).existing, "Ben");
  assert.strictEqual(call(cl, "/guest", {sid: B, name: "dora kis"}).guestsLeft, 2);
  // the limit is for each person
  assert.strictEqual(call(cl, "/guest", {sid: A, name: "Emil"}).guestsLeft, 0);
  assert.match(call(cl, "/guest", {sid: A, name: "Fay"}).error, /as many people as you can/);
  assert.strictEqual(call(cl, "/guest", {sid: B, name: "Fay"}).guestsLeft, 1);
  // guests are not names to claim, and everybody sees them as people to pick
  const st = call(cl, "/join", {sid: A});
  assert.deepStrictEqual(st.roster, ["Ana", "Ben", "Cem"]);
  assert.deepStrictEqual(st.guests, ["Dóra Kis", "Emil", "Fay"]);
  assert.match(call(cl, "/join", {sid: "dddddddddd", name: "Emil"}).error, /choose your name/);
  // ties to guests count like the others; the screen knows who added whom
  call(cl, "/report", {sid: A, ties: [{other: "Dóra Kis", dir: "out", kind: 0}, {other: "Emil", dir: "out", kind: 0}, {other: "Ben", dir: "out", kind: 0}], final: true});
  call(cl, "/report", {sid: B, ties: [{other: "Dóra Kis", dir: "out", kind: 0}, {other: "Fay", dir: "out", kind: 0}], final: true});
  const scr = cl.screen({});
  assert.strictEqual(scr.shared.nodes.length, 6);
  assert.deepStrictEqual(scr.guests.map(g => [g.name, g.by, g.ties]), [["Dóra Kis", "Ana", 2], ["Emil", "Ana", 1], ["Fay", "Ben", 1]]);
  assert.strictEqual(scr.roster.length, 3);                       // the list of who joined stays the list of the roster
  // the file for Stata marks guests
  const lines = cl.stata().split("\n");
  const cols = lines.find(l => /^A\t/.test(l)).split("\t");
  assert.ok(cols.includes("guest") && cols.includes("added_by"));
  const rows = lines.filter(l => /^N\t/.test(l)).map(l => l.split("\t"));
  const gi = cols.indexOf("guest") + 8, ai = cols.indexOf("added_by") + 8;      // node columns after the 9 fixed ones; "A" is the first cell of the header
  assert.deepStrictEqual(rows.map(r => r[gi]), ["0", "0", "0", "1", "1", "1"]);
  assert.strictEqual(rows[3][ai], "Ana");
  assert.deepStrictEqual(cl.full({}).respondents.map(r => r.guest), [0, 0, 0, 1, 1, 1]);
  // join a guest with a roster person: the ties follow, doubles and ties to oneself vanish
  assert.strictEqual(cl.guestMerge("Dóra Kis", "Cem"), true);
  assert.strictEqual(cl.screen({}).shared.nodes.length, 5);
  const named = t => { const n = Object.fromEntries(cl.screen({}).shared.nodes.map(v => [v.id, v.name])); return [n[t.a], n[t.b]]; };
  assert.deepStrictEqual(cl.screen({}).shared.ties.map(named).filter(t => t[1] === "Cem").map(t => t[0]).sort(), ["Ana", "Ben"]);
  // a guest joined with the person who named them: no tie to oneself
  call(cl, "/report", {sid: A, ties: [{other: "Emil", dir: "out", kind: 0}], final: true});
  assert.strictEqual(cl.guestMerge("Emil", "Ana"), true);
  assert.strictEqual(cl.screen({}).shared.ties.filter(t => t.a === t.b).length, 0);
  assert.strictEqual(cl.screen({}).shared.ties.filter(t => named(t)[0] === "Ana" && named(t)[1] === "Ana").length, 0);
  // not a roster person, not a missing person, not itself; removing drops the ties
  assert.strictEqual(cl.guestMerge("Ben", "Cem"), false);
  assert.strictEqual(cl.guestMerge("Fay", "Fay"), false);
  assert.strictEqual(cl.guestMerge("Nobody", "Cem"), false);
  assert.strictEqual(cl.guestMerge("Fay"), true);
  assert.strictEqual(cl.screen({}).guests.length, 0);
  assert.ok(!cl.screen({}).shared.ties.some(t => named(t).includes("Fay")));
  // the person who left their list can be asked again, and entries are closed for guests too
  cl.setOpen(false);
  assert.match(call(cl, "/guest", {sid: B, name: "Gus"}).error, /closed/);
});

test("guests: not with css, hidden names place them at random, forget gives them stand-ins", () => {
  assert.strictEqual(roster({css: "full", student: {guests: 3}}).student("/guest", {sid: A, name: "x"}).status, 404);
  const cl = roster({show: "alias", student: {guests: 1}});
  call(cl, "/join", {sid: A, name: "Ana"});
  assert.strictEqual(call(cl, "/guest", {sid: A, name: "Dora"}).name, "Dora");
  assert.strictEqual(cl.forget(), 4);
  const f = cl.full({});
  assert.ok(f.respondents.every(r => /^P\d\d$/.test(r.name)));
  assert.strictEqual(f.respondents.filter(r => r.guest === 1).length, 1);
});

test("common canvas: the teacher joins two people who are one; phones that still talk about the old one are redirected", () => {
  const cl = make({mode: "shared", directed: false, kinds: []});
  const sync = (sid, ops, name) => cl.student("/sync", {sid: sid, ops: ops}).body;
  call(cl, "/join", {sid: A, name: "Ana"});
  call(cl, "/join", {sid: B, name: "Anna"});                       // the same person, written twice
  const ids = () => Object.fromEntries(cl.screen({}).shared.nodes.map(v => [v.name, v.id]));
  const c0 = "cccccccccc";
  sync(A, [{node: {id: "n1", name: "Cem", x: 1, y: 1}}, {node: {id: "n2", name: "Dia", x: 2, y: 2}}]);
  const id = ids();
  sync(A, [{tie: {id: "t1", a: id.Ana, b: id.Cem}}]);
  sync(B, [{tie: {id: "t2", a: id.Anna, b: id.Cem}}, {tie: {id: "t3", a: id.Anna, b: id.Dia}}, {tie: {id: "t4", a: id.Anna, b: id.Ana}}]);
  assert.strictEqual(cl.screen({}).shared.ties.length, 4);
  // two phones cannot be one person
  assert.strictEqual(cl.canvasMerge(id.Anna, id.Ana), false);
  // release the phone of "Anna" first: then it can go
  cl.release && cl.release("Anna");
  call(cl, "/join", {sid: B, name: "Anna"});
  assert.strictEqual(cl.canvasMerge("nope", id.Ana), false);
  assert.strictEqual(cl.canvasMerge(id.Ana, id.Ana), false);
  // an unclaimed person joins a claimed one
  const e = make({mode: "shared", directed: false, kinds: []});
  e.student("/join", {sid: A, name: "Ana"});
  e.student("/sync", {sid: A, ops: [{node: {id: "m1", name: "Ana K", x: 1, y: 1}}, {node: {id: "m2", name: "Cem", x: 1, y: 2}}]});
  e.student("/sync", {sid: A, ops: [{tie: {id: "u1", a: "m1", b: "m2"}}]});
  const nodes = () => Object.fromEntries(e.screen({}).shared.nodes.map(v => [v.name, v.id]));
  const nm = nodes();
  e.student("/sync", {sid: A, ops: [{tie: {id: "u2", a: nm.Ana, b: nm.Cem}}]});
  assert.strictEqual(e.screen({}).shared.ties.length, 2);
  assert.strictEqual(e.canvasMerge(nm["Ana K"], nm.Ana), true);
  assert.strictEqual(e.screen({}).shared.nodes.length, 2);
  assert.strictEqual(e.screen({}).shared.ties.length, 1);              // the double tie is one now
  // a phone that has not heard of it yet still draws on the old id: it lands on the person that stayed, a node op for the old one is ignored
  const before = e.screen({}).shared.nodes.length;
  e.student("/sync", {sid: A, ops: [{node: {id: "m1", name: "Ana K", x: 9, y: 9}}, {tie: {id: "u3", a: "m1", b: nm.Cem, kind: 0}}]});
  assert.strictEqual(e.screen({}).shared.nodes.length, before);
  assert.ok(e.screen({}).shared.ties.every(t => t.a !== "m1" && t.b !== "m1"));
  // the claimed person: the phone that held the old one goes on as the one that stays
  const f = make({mode: "shared", directed: false, kinds: []});
  f.student("/join", {sid: B, name: "Ben"});
  f.student("/sync", {sid: A, ops: []});
  const nb = Object.fromEntries(f.screen({}).shared.nodes.map(v => [v.name, v.id]));
  f.student("/sync", {sid: B, ops: [{node: {id: "k1", name: "Benno", x: 3, y: 3}}]});
  assert.strictEqual(f.canvasMerge(nb.Ben, "k1"), true);
  assert.strictEqual(f.student("/join", {sid: B}).body.me, "Benno");
  assert.strictEqual(f.screen({}).shared.nodes.length, 1);
  // state survives saving and loading: the old id still redirects
  const g = createClass({mode: "shared", directed: false, kinds: []}, JSON.parse(JSON.stringify(f.state())), {now: () => 1000});
  g.student("/sync", {sid: B, ops: [{node: {id: nb.Ben, name: "Ben", x: 0, y: 0}}]});
  assert.strictEqual(g.screen({}).shared.nodes.length, 1);
  // not in a session with a roster
  assert.strictEqual(roster({}).canvasMerge("p1", "p2"), false);
});

test("people with the same name become one after a few seconds, not while it is typed", () => {
  let clock = 1000;
  const cl = createClass({mode: "shared", kinds: ["a"], identify: false}, undefined, {now: () => clock, random: () => 0.5});
  const send = (sid, ops) => cl.student("/sync", {sid: sid, since: -1, ops: ops}).body;
  send("aaaaaaaa1", [{node: {id: "n1aaaaaaaa", name: "Anna", x: 1, y: 1}}]);
  send("bbbbbbbb2", [{node: {id: "n2bbbbbbbb", name: "anna ", x: 2, y: 2}}, {node: {id: "n3bbbbbbbb", name: "Ben", x: 3, y: 3}}]);
  send("bbbbbbbb2", [{tie: {id: "t1bbbbbbbb", a: "n2bbbbbbbb", b: "n3bbbbbbbb", kind: 0}}]);
  assert.equal(cl.screen({}).shared.nodes.length, 3, "still being typed: not joined yet");
  clock += 5;
  const sh = cl.screen({}).shared;
  assert.equal(sh.nodes.length, 2);
  assert.equal(sh.nodes.filter(v => v.name.trim().toLowerCase() === "anna").length, 1);
  assert.equal(sh.ties.length, 1);
  const anna = sh.nodes.find(v => v.name.trim().toLowerCase() === "anna");
  assert.ok(sh.ties.some(x => x.a === anna.id || x.b === anna.id), "the tie goes to the person that stays");
});
test("the names n1, n2 given first are not joined, and two phones of one name are not forced together", () => {
  let clock = 1000;
  const cl = createClass({mode: "shared", kinds: ["a"], identify: false}, undefined, {now: () => clock, random: () => 0.5});
  cl.student("/sync", {sid: "aaaaaaaa1", since: -1, ops: [{node: {id: "n1aaaaaaaa", name: "n1"}}]});
  cl.student("/sync", {sid: "bbbbbbbb2", since: -1, ops: [{node: {id: "n1bbbbbbbb", name: "n1"}}]});
  clock += 10;
  assert.equal(cl.screen({}).shared.nodes.length, 2);
});
