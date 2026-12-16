// node --test tests/engine/survey.js : the survey question's code and the way back to a network
"use strict";
const test = require("node:test"), assert = require("node:assert"), fs = require("fs"), path = require("path"), vm = require("vm");
const S = require("../../tools/web/survey_tools.js");
const www = f => fs.readFileSync(path.join(__dirname, "../../inst/www", f), "utf8");
const pieces = {code: www("survey.js"), limesurvey: www("survey_limesurvey.txt"), qualtrics: www("survey_qualtrics.txt"), html: www("survey_html.txt")};

test("the code for LimeSurvey has no braces that would be read as expressions", () => {
  const cfg = S.config({roster: "Anna {x}\nBen", questions: "advice: Whom {TOKEN} do you ask?\nWho else?", consent: "Yes {a}?"});
  for (const tool of ["limesurvey", "qualtrics", "html"]) {
    const code = S.snippet(pieces, tool, cfg, "f1");
    assert.deepEqual(code.replace(/\{QID\}/g, "").match(/\{(?!\s)[^\n]{0,30}|[^\s]\}/g), null, tool);
    assert.ok(!code.includes("/*KNOTLY_"), tool);
    new vm.Script(code.replace(/<div[^>]*><\/div>|<\/?script[^>]*>/g, "").replace(/\{QID\}/g, "1"));      // it parses
  }
});
test("answers become a network", () => {
  const a = (me, ties, extra) => JSON.stringify(Object.assign({knotly: 1, me: me, ties: ties, started: "2026-01-01T10:00:00Z", at: "2026-01-01T10:01:00Z"}, extra));
  const net = S.network([a("Anna", [["advice", "Ben", "out"]]), a("Ben", [["advice", "Anna", "in"]]), "", a("Anna", [["advice", "Ben", "out"], ["friend", "Carla", "out"]])]);
  assert.equal(net.twice, 1);
  assert.equal(net.empty, 1);
  assert.deepEqual(net.ties.find(t => t.to === "Ben"), {from: "Anna", to: "Ben", kind: "advice", by_sender: 1, by_receiver: 1});
  assert.equal(net.people.length, 3);
  const free = S.network([a("", [["t", "Tom", "out"]], {free: 1}), a("", [["t", "Tom", "out"]], {free: 1})], ["P1", "P2"]);
  assert.equal(free.people.length, 4);
  assert.match(S.nwdraw(net), /^nwdraw\t1\t1\t0\n/);
  assert.deepEqual(S.parseCsv('id,a\n1,"{""knotly"":1}"\n')[1], ["1", '{"knotly":1}']);
});
test("survey answers: only who answered, and IDs for names", () => {
  const a = (me, to) => JSON.stringify({knotly: 1, me: me, ties: [["t", to, "out"]], at: "2026-01-01T10:00:00Z"});
  const net = S.protect(S.network([a("Anna", "Ben"), a("Ben", "Carla")]), {consenters: true, pseudonyms: true});
  assert.equal(net.people.length, 2);
  assert.equal(net.ties.length, 1);
  assert.ok(!/Anna|Ben|Carla/.test(JSON.stringify([net.people, net.ties])));
  assert.equal(net.key.length, 2);
});
