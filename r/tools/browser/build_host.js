// node tools/browser/build_host.js : puts everything a class needs into one page, inst/www/host.html.
// R or Stata only replaces the line with /*KNOTLY_CONFIG*/ and opens the page.
"use strict";
const fs = require("fs"), path = require("path");
const www = path.join(__dirname, "..", "..", "inst", "www");
const read = f => fs.readFileSync(path.join(www, f), "utf8");
const inline = x => JSON.stringify(x).replace(/</g, "\\u003c");
const templates = {teacher: read("teacher.html"), roster: read("roster_student.html"), draw: read("knotly.html"),
                   seal: read("seal.js") + "\n" + read("i18n.js"), i18n: read("i18n.js"), classStudent: read("class_student.js")};
const script = s => "<script>\n" + s.replace(/<\/script/gi, "<\\/script") + "\n</script>";
const page = `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>knotly</title>
<style>html, body { margin: 0; height: 100%; font: 16px sans-serif; } iframe { border: 0; width: 100%; height: 100%; display: block; }
#msg { position: absolute; margin: 40px; }</style></head>
<body><div id="msg">Starting the session…</div><iframe id="screen" title="your screen"></iframe>
<script>
"use strict";
const HOST = {config: null, templates: null};
HOST.config = /*KNOTLY_CONFIG*/null;
</script>
${script("HOST.templates = " + inline(templates) + ";")}
${script(read("engine.js"))}
${script(read("qr.js"))}
${script(read("host.js"))}
</body></html>
`;
fs.writeFileSync(path.join(www, "host.html"), page);
console.log("inst/www/host.html", page.length, "bytes");
