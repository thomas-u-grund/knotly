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
  assert.match(call(cl, "/join", {sid: B, pin: "1234"}).error, /Too many/);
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
