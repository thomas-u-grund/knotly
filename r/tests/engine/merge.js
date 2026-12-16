// node --test tests/engine/merge.js : merging the drawings of an ego class (the code is part of the teacher's screen)
"use strict";
const test = require("node:test"), assert = require("node:assert"), fs = require("fs"), path = require("path");
const page = fs.readFileSync(path.join(__dirname, "../../inst/www/teacher.html"), "utf8");
const {mergeEgos, similarNames, nameKey} = new Function(page.split("// MERGE-BEGIN")[1].split("// MERGE-END")[0] + "return {mergeEgos, similarNames, nameKey};")();
const drawing = (number, me, names, ties) => ({number: number, view: {me: me, nodes: names.map(n => [0, 0, 1, 1, 0, n]), ties: ties || []}});

test("the same name is one person; words like Mum and names given by the page are not", () => {
  const m = mergeEgos([drawing(1, "Anna", ["Zoë Ross", "Mum", "n3"], [[0, 1, 0]]), drawing(2, "", ["zoe  ross", "Mum", "n3", "anna"])], {});
  assert.equal(nameKey("Zoë  Ross."), "zoe ross");
  assert.equal(m.nodes.filter(v => v.key === "zoe ross").length, 1);
  assert.equal(m.nodes.filter(v => v.name === "Mum").length, 2);
  assert.equal(m.nodes.filter(v => v.name === "n3").length, 2);
  assert.equal(m.shared, 2);                                  // Zoë, and Anna who took part
  assert.equal(m.nodes.filter(v => v.student).length, 2);
  assert.equal(new Set(m.ties.map(t => [t.a, t.b].sort().join("|"))).size, m.ties.length);
});
test("similar names are only suggested, and accepted ones are joined", () => {
  assert.deepEqual(similarNames(["t grund", "thomas grund", "maria", "marie", "bo", "li", "anna lee"]), [["t grund", "thomas grund"], ["maria", "marie"]]);
  const d = [drawing(1, "", ["Thomas Grund"]), drawing(2, "", ["T. Grund"])];
  assert.equal(mergeEgos(d, {}).shared, 0);
  assert.equal(mergeEgos(d, {"t grund": "thomas grund"}).shared, 1);
});
test("in a map the participant is tied only to those tied to \"you\"", () => {
  const m = mergeEgos([{number: 1, view: {map: 1, me: "Anna B", nodes: [[0, 0, 1, 1, 1, "Ben"], [0, 0, 1, 1, 0, "Carla"]], ties: []}}], {});
  assert.equal(m.ties.length, 1);
});
test("an instruction asking for the first letter of the surname is checked", () => {
  const code = fs.readFileSync(path.join(__dirname, "../../inst/www/class_student.js"), "utf8");
  const problem = new Function(code.split("// NAME-BEGIN")[1].split("// NAME-END")[0] + "return nameProblem;")();
  const how = "first name and first letter of your surname, e.g. Anna B";
  ["Anna B", "anna b.", "Zoë Ö", "Jean-Luc P", "Mary Ann K"].forEach(n => assert.equal(problem(n, how), "", n));
  ["", "Anna", "Anna Berg", "A B", "AnnaB", "Anna 1"].forEach(n => assert.notEqual(problem(n, how), "", n));
  assert.equal(problem("Anna Berg", "your full name"), "");
});
