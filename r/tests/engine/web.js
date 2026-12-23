// node --test tests/engine/web.js : the settings made by the setup form of knotly web
"use strict";
const test = require("node:test"), assert = require("node:assert");
const {config, rosterFromCsv} = require("../../tools/web/setup.js");
const {createClass} = require("../../inst/www/engine.js");
let n = 0;
const random = k => (n = (n * 31 + 7) % 1000003) % k;
const form = extra => Object.assign({type: "roster", roster: "Anna\nBen\n\nBen\nCarla", identify: true, relay: "https://x"}, extra);

test("names from a CSV file", () => {
  assert.deepEqual(rosterFromCsv('﻿id;name\r\n1;"Lee, Anna"\r\n2;Ben\r\n'), ["Lee, Anna", "Ben"]);
  assert.deepEqual(rosterFromCsv("Anna\nBen\n"), ["Anna", "Ben"]);
});
test("the form becomes settings the engine runs", () => {
  const c = config(form({about: "gender: f, m\ntown", rounds: "advice: Whom do you ask?", css: "alters", codes: true, pin: true, colorBy: "gender"}), random);
  assert.deepEqual(c.roster, ["Anna", "Ben", "Carla"]);
  assert.deepEqual(c.about, [{name: "gender", choices: ["f", "m"]}, {name: "town", choices: []}]);
  assert.deepEqual(c.kinds, ["advice"]);
  assert.equal(c.screen.colorBy, "gender");
  assert.equal(c.screen.client, "web");
  assert.match(c.pin, /^\d{4}$/);
  assert.equal(new Set(Object.values(c.codes)).size, 3);
  const e = createClass(c);
  e.student("/join", {sid: "phone0001", pin: c.pin, name: "Anna", code: c.codes.Anna});
  e.student("/report", {sid: "phone0001", pin: c.pin, final: true, ties: [{other: "Ben", dir: "out", kind: 1}]});
  assert.equal(e.screen({}).shared.ties.length, 1);
});
test("what is wrong is said", () => {
  assert.throws(() => config(form({roster: "Anna"}), random), /two different names/);
  assert.throws(() => config(form({about: "gender: f"}), random), /two or more/);
  assert.throws(() => config(form({about: "name: a, b"}), random), /cannot be used/);
  assert.throws(() => config(form({rounds: "advice"}), random), /advice:/);
  assert.equal(config(form({type: "ego"}), random).mode, "ego");
});

test("the setup as Stata and R commands", () => {
  const {syntax} = require("../../tools/web/setup.js");
  const e = syntax({type: "roster", roster: "Anna B\nBen\nCem", title: "Who helps whom", about: "gender: female, male\nhometown", tieabout: "strength: distant, very close", pin: true, maxties: "3", pick: "type", relay: ""});
  assert.match(e.stata, /^nwknotly shared,/);
  assert.match(e.stata, /roster\("Anna B" "Ben" "Cem"\)/);
  assert.match(e.stata, /about\("gender: female male" "hometown"\)/);
  assert.match(e.stata, /tieabout\("strength: distant very_close"\)/);
  assert.match(e.stata, /maxties\(3\)/);
  assert.match(e.r, /knotly_session\("shared"/);
  assert.match(e.r, /about = list\(gender = c\("female", "male"\), hometown = ""\)/);
  assert.match(e.r, /pin = TRUE/);
  assert.ok(e.notes.length === 1);
  const g = syntax({type: "ego", attributes: "age\ngender", askname: "", title: "My network"});
  assert.match(g.stata, /^nwknotly ego,/);
  assert.match(g.stata, /attributes\(age gender\)/);
  assert.match(g.r, /attributes = c\("age", "gender"\)/);
  assert.match(g.r, /ask_name = FALSE/);
});

test("attribute categories and kinds of ties in the setup and in the commands", () => {
  const {syntax} = require("../../tools/web/setup.js");
  const c = config({type: "ego", attributes: "gender: female, male\nage", kinds: "advice, friends"}, n => 0);
  assert.deepEqual(c.page.attrs, ["gender", "age"]);
  assert.deepEqual(c.page.attrChoices, {gender: ["female", "male"]});
  assert.deepEqual(c.page.kinds, ["advice", "friends"]);
  assert.throws(() => config({type: "ego", attributes: "gender: female"}, n => 0), /two or more/);
  const g = syntax({type: "ego", attributes: "gender: female, male\nage", kinds: "advice, friends"});
  assert.match(g.stata, /kinds\("advice" "friends"\)/);
  assert.match(g.stata, /attributes\("gender: female male" age\)/);
  assert.match(g.r, /attributes = list\(gender = c\("female", "male"\), age = ""\)/);
  assert.match(g.r, /kinds = c\("advice", "friends"\)/);
});
