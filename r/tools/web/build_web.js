// node tools/web/build_web.js : knotly web, one self-contained page (docs/web/index.html): a setup form and the class page.
"use strict";
const fs = require("fs"), path = require("path");
const root = path.join(__dirname, "..", ".."), www = path.join(root, "inst", "www");
const read = f => fs.readFileSync(path.join(www, f), "utf8");
const version = fs.readFileSync(path.join(__dirname, "..", "..", "..", "VERSION"), "utf8").trim();
const inline = x => JSON.stringify(x).replace(/</g, "\\u003c");
const safe = s => s.replace(/<\/script/gi, "<\\/script");
const script = s => "<script>\n" + safe(s) + "\n</script>";
const logo = "data:image/png;base64," + fs.readFileSync(path.join(root, "..", "brand", "knotly-web.png")).toString("base64");
const templates = {teacher: read("teacher.html"), roster: read("roster_student.html"), draw: read("knotly.html"),
                   seal: read("seal.js") + "\n" + read("i18n.js"), i18n: read("i18n.js"), classStudent: read("class_student.js")};
const page = `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>knotly web</title>
<style>
html, body { margin: 0; height: 100%; font: 16px/1.45 -apple-system, "Segoe UI", Helvetica, Arial, sans-serif; color: #3e4046; }
#class { height: 100%; } iframe { border: 0; width: 100%; height: 100%; display: block; } #msg { position: absolute; margin: 40px; }
#setup { max-width: 640px; margin: 0 auto; padding: 24px 18px 60px; }
#setup img { height: 74px; } h2 { font-size: 17px; margin: 28px 0 6px; }
label { display: block; margin: 12px 0 2px; } label.inline { display: flex; gap: 8px; align-items: baseline; margin: 6px 0; }
input[type=text], textarea, select { width: 100%; box-sizing: border-box; font: inherit; padding: 8px; border: 1px solid #c6ccd4; border-radius: 8px; }
textarea { min-height: 70px; } #roster { min-height: 150px; }
small { color: #6b7380; display: block; }
button { font: inherit; padding: 10px 16px; border-radius: 8px; border: 1px solid #c6ccd4; background: #fff; cursor: pointer; margin: 6px 8px 0 0; }
button.main, #secrets button:last-child { background: #ff8f00; border-color: #ff8f00; color: #fff; font-weight: 600; }
#error { color: #b3261e; margin-top: 10px; } #again { background: #fff4e3; border-radius: 10px; padding: 12px 14px; margin-top: 16px; }
td { padding: 2px 16px 2px 0; } summary { cursor: pointer; margin-top: 22px; font-weight: 600; }
.saved { display: flex; gap: 8px; margin: 6px 0; } .saved select, .saved input { flex: 1; min-width: 0; margin: 0; } .saved button { font: inherit; padding: 6px 14px; white-space: nowrap; cursor: pointer; }
.link { background: none; border: 0; padding: 0; font: inherit; color: #1f6feb; text-decoration: underline; cursor: pointer; display: inline; margin: 0; }
.tip { position: relative; display: inline-block; margin-left: 6px; width: 18px; height: 18px; line-height: 18px; text-align: center; border-radius: 50%; background: #1f6feb; color: #fff; font: 700 12px/18px sans-serif; cursor: help; vertical-align: middle; }
.tip .tipbox { display: none; position: absolute; left: 26px; top: -6px; z-index: 30; width: 300px; padding: 10px 12px; background: #1d2733; color: #fff; border-radius: 8px; font: 400 13px/1.45 sans-serif; text-align: left; box-shadow: 0 6px 22px rgba(0,0,0,.3); }
.tip:hover .tipbox, .tip:focus .tipbox { display: block; }
.tip code { color: #9fd0ff; }
.tip.flip .tipbox { left: auto; right: -6px; top: 26px; }
@media (max-width: 560px) { .tip .tipbox { left: -120px; top: 24px; } }
</style></head>
<body>
<div id="setup">
<img src="${logo}" alt="knotly web">
<p>Your group builds a network together on their phones, and it grows on your screen.
Collecting network data with a survey instead? <a href="survey.html">knotly as a survey question</a>.</p>
<div id="again" style="display:none">A session is saved in this browser: <b id="again-title"></b><br>
<button id="resume" type="button">Continue it</button><button id="forget" type="button">Delete it</button></div>
<form id="form">
<h2>Saved setups</h2>
<div class="saved"><select id="setups" aria-label="Saved setups"></select><button type="button" id="setupdelete">Delete</button></div>
<div class="saved"><input type="text" id="setupname" placeholder="Name, e.g. Monday team" aria-label="Name of this setup"><button type="button" id="setupsave">Save this setup</button></div>
<small>Your settings and list of names, kept in this browser until you delete them. <button type="button" class="link" id="setupexport">Save as a file</button> · <button type="button" class="link" id="setupload">Load a file</button><input type="file" id="setupfile" accept=".json" hidden> <span id="setupsaid" role="status"></span></small>
<h2>What kind of session?</h2>
<label class="inline"><input type="radio" name="type" value="roster" checked> Participants pick their name and mark their ties</label>
<label class="inline"><input type="radio" name="type" value="canvas"> Everyone draws one network together</label>
<label class="inline"><input type="radio" name="type" value="ego"> Everyone draws their own personal network</label>
<label for="title">Title</label><input type="text" id="title" placeholder="Who helps whom in this group?">
<label for="consent">Consent text (for research; participants must agree before anything is recorded)</label>
<textarea id="consent" placeholder="Who runs this study, what is collected, what it is used for, how long it is kept, that taking part is voluntary, and whom to contact."></textarea>
<h2>Question</h2>
<label for="question">What are participants asked? (may stay empty)</label><input type="text" id="question" placeholder="Whom do you ask for advice?">
<div data-for="ego">
  <label for="askname">What participants write as their own name (empty: they are not asked)</label>
  <input type="text" id="askname" value="first name and first letter of your surname, e.g. Anna B">
</div>
<div data-for="ego canvas">
  <label for="kinds">Several networks in one drawing: the kinds of ties, separated by commas (empty: one network). Participants choose the kind before they draw a tie; each kind has its own colour.<span class="tip" tabindex="0" aria-label="Example">?<span class="tipbox">Draw more than one network in the same drawing, for example <code>advice, friends</code> (up to six, separated by commas). Before drawing a tie, a participant picks its kind; each kind has its own colour, and the result keeps the kinds apart as separate networks. Empty: one network.</span></span></label>
  <input type="text" id="kinds" placeholder="advice, friends">
  <label for="attributes">Attributes of the people they draw (one per line; empty: none). Write the categories after a colon, for example gender: female, male; without a colon participants type text. The first attribute with categories colours the people.<span class="tip" tabindex="0" aria-label="How to write categories">?<span class="tipbox">What participants fill in for each person they draw, one attribute per line.<br><code>gender: female, male, other</code><br>After a colon come the categories, separated by commas: participants tap one instead of typing, so everybody uses the same words, and the first attribute with categories colours the people automatically (grey until chosen).<br><code>age</code><br>Without a colon participants type text.<br>Give two or more categories; the first six get their own colour. The answers become node variables.</span></span></label>
  <textarea id="attributes" placeholder="gender: female, male, other&#10;age&#10;close to you: a little, quite, very"></textarea>
  <details style="margin:4px 0 10px"><summary style="margin-top:6px;font-weight:400;color:#1f6feb">How do I write categories?</summary>
    <small>One attribute per line. After a colon, list the categories with commas; participants then tap one instead of typing, and the first attribute with categories colours the people (grey until chosen).
    A line without a colon is free text.<br>
    <code>gender: female, male, other</code> &rarr; three buttons, three colours<br>
    <code>age</code> &rarr; a text box<br>
    <code>close to you: a little, quite, very</code> &rarr; three buttons<br>
    Two or more categories each; the first six get their own colour. In Stata an attribute name must be one word and a space inside a category becomes an underscore; the commands below the form do this for you.</small>
  </details>
</div>
<div data-for="roster">
  <h2>List of names</h2>
  <textarea id="roster" placeholder="One name per line"></textarea>
  <small id="count"></small>
  <label for="file">or upload a CSV file (the column “name”, or the first column)</label><input type="file" id="file" accept=".csv,.txt">
  <label for="label1">Button beside each name (empty: chosen for you)</label><input type="text" id="label1" placeholder="Select">
  <label for="label2">Second button, for the other direction</label><input type="text" id="label2">
  <small>Empty: one button “Select”. For both directions give two texts, for example “I support” and “supports me”.</small>
</div>
<details>
  <summary>More options</summary>
  <div data-for="roster">
    <label for="avatars">Avatars</label>
    <select id="avatars"><option value="">No avatars</option><option value="unique">Participants choose an avatar, each one different</option><option value="repeat">Participants choose an avatar; the same one can be taken, told apart by a coloured ring</option></select>
    <label for="pick">How participants choose people</label>
    <select id="pick"><option value="">They type a few letters and tap the name (with two directions: the whole list)</option><option value="list">From the whole list</option><option value="type">Always type, also with two directions</option></select>
    <label for="maxties">At most this many people per question (empty: no limit; typing: 5 if empty)</label><input type="number" id="maxties" min="1" max="200">
    <label for="minties">At least this many people before going on (empty: none)</label><input type="number" id="minties" min="1" max="200">
    <label for="guests">People who are not on the list: each participant may add up to this many (empty: none)</label><input type="number" id="guests" min="1" max="50">
    <label class="inline"><input type="checkbox" id="showall" checked> A link "Show everyone" when they type</label>
    <label for="rounds">Several questions in turn</label><textarea id="rounds" placeholder="advice: Whom do you ask for advice?&#10;friends: Who are your friends?"></textarea>
    <label for="tieabout">Questions about each person they choose (one per line: name: choices)</label><textarea id="tieabout" placeholder="strength: distant, close, very close&#10;known: family, work, friends"></textarea>
    <label for="about">Questions about the participants</label><textarea id="about" placeholder="gender: female, male&#10;hometown"></textarea>
    <small>One per line. Without choices, participants type their answer.</small>
    <label for="language">Language of the phones and of your screen</label><select id="language"><option value="en">English</option><option value="de">Deutsch</option></select>
    <label for="teams">Teams (names, separated by commas; participants choose theirs and the colours show it)</label><input type="text" id="teams" placeholder="Red, Blue, Green">
    <label for="colorby">Colour the nodes by (a name from above)</label><input type="text" id="colorby">
    <label class="inline"><input type="checkbox" id="chosen"> Bigger nodes for people who are chosen more often</label>
    <label for="css">Do participants also say who is tied among others?</label>
    <select id="css"><option value="">No</option><option value="alters">Yes, among those they marked</option><option value="random">Yes, among some people picked at random</option><option value="full">Yes, among the whole group</option></select>
    <label class="inline"><input type="checkbox" id="codes"> A personal code for every participant</label>
  </div>
  <div data-for="canvas">
    <label class="inline"><input type="checkbox" id="directed"> Ties have a direction</label>
    <label class="inline"><input type="checkbox" id="identify" checked> Participants give their name</label>
    <label class="inline"><input type="checkbox" id="live"> Phones show what the others draw, live, for the first <input type="number" id="livemax" value="30" min="2" max="200" style="width:4em"> phones (many more requests to the relay; your screen always shows everybody)</label>
  </div>
  <div data-for="roster canvas">
    <label for="show">Names on your screen</label>
    <select id="show"><option value="names">Show names</option><option value="alias">Stand-ins such as P07</option><option value="none">No names</option></select>
  </div>
  <label class="inline"><input type="checkbox" id="pin"> Participants type a PIN that you say aloud</label>
  <label for="relay">Relay</label><input type="text" id="relay" placeholder="https://relay.knotly.workers.dev">
</details>
<div id="error" role="alert"></div>
<button class="main" type="submit">Start the session</button>
<p><button type="button" class="link" id="showsyntax">Show this setup as R and Stata commands</button></p>
<div id="syntax" style="display:none"></div>
<label for="backup">or continue from a backup file</label><input type="file" id="backup" accept=".json">
<h2>Where the data are</h2>
<small>This browser runs the session and keeps it for up to 7 days, until you delete it. Save your results before then. Phones and this browser talk through a relay; what they say is encrypted
with a key that is in the QR code and never reaches the relay. The relay sees session codes, IP addresses, times and message sizes, and whoever controls it could
alter the page it delivers. Tell participants what you collect and why. Save results with the Export button.</small>
</form>
<div id="secrets"></div>
</div>
<div id="class" style="display:none"><div id="msg">Starting the session…</div><iframe id="screen" title="your screen"></iframe></div>
${script("const HOST = {config: null, templates: " + inline(templates) + "};")}
${script(read("engine.js"))}
${script(read("qr.js"))}
<script type="text/plain" id="host">
${safe(read("host.js"))}
</script>
${script(fs.readFileSync(path.join(__dirname, "setup.js"), "utf8"))}
<p id="ver" style="color:#6b7785;font:12px sans-serif;margin:24px 14px">knotly ${version}</p>
</body></html>
`;
fs.writeFileSync(path.join(root, "..", "docs", "web", "index.html"), page);
console.log("docs/web/index.html", page.length, "bytes");

// ---- the survey builder
const pieces = {code: read("survey.js"), limesurvey: read("survey_limesurvey.txt"), qualtrics: read("survey_qualtrics.txt"), html: read("survey_html.txt")};
const style = page.slice(page.indexOf("<style>"), page.indexOf("</style>") + 8);
const survey = `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>knotly in your survey</title>
${style}
<style>#code { min-height: 180px; font: 12px/1.4 ui-monospace, Menlo, monospace; white-space: pre; }
#preview { border: 1px dashed #c6ccd4; border-radius: 10px; padding: 14px; } #preview textarea { display: none; }
#stored { font: 12px ui-monospace, Menlo, monospace; word-break: break-all; color: #6b7380; }</style></head>
<body><div id="setup">
<img src="${logo}" alt="knotly web">
<p>A network question inside your survey. The answer is saved with the rest of the survey, on your survey server.
No relay and no live session is involved. <a href="index.html">Running a live session instead?</a></p>
<h2>1. The question</h2>
<label for="roster">The names to choose from (one per line; empty: people type names themselves)</label><textarea id="roster">Anna
Ben
Carla</textarea>
<small>The names are part of the survey page: whoever can open the survey can see them.</small>
<label for="questions">Questions (one per line, as “advice: Whom do you ask for advice?”)</label><textarea id="questions">advice: Whom do you ask for advice?</textarea>
<label for="label1">Button beside each name</label><input type="text" id="label1" value="Select">
<label for="label2">Second button, for the other direction (usually empty)</label><input type="text" id="label2">
<label class="inline"><input type="checkbox" id="askwho" checked> Respondents say who they are (untick if your survey already knows)</label>
<label for="consent">Consent text (empty if your survey asks for consent elsewhere)</label><textarea id="consent"></textarea>
<div id="error" role="alert"></div>
<h2>2. Try it</h2>
<div id="preview"></div>
<small>What the survey would store:</small><div id="stored"></div>
<h2>3. Put it into your survey</h2>
<label for="tool">Survey tool</label><select id="tool"><option value="limesurvey">LimeSurvey</option><option value="qualtrics">Qualtrics</option><option value="sosci">SoSci Survey</option><option value="html">Other (HTML)</option></select>
<div><label for="field">id of the text field that is stored</label><input type="text" id="field"></div>
<p id="how"></p>
<textarea id="code" readonly></textarea><button id="copy" type="button">Copy</button>
<small>Test with a few made-up answers, export them, and check step 4 before you collect real data.</small>
<h2>4. From the survey export to a network</h2>
<label for="export">The export of your survey as a CSV file (it stays on your computer)</label><input type="file" id="export" accept=".csv,.tsv,.txt">
<label for="answers">Column with the answers of this question</label><select id="answers"></select>
<label for="ids">Column that says who answered</label><select id="ids"></select>
<label class="inline"><input type="checkbox" id="consenters"> Only people who answered, and the ties among them</label>
<label class="inline"><input type="checkbox" id="pseudonyms"> IDs instead of names (the list linking them is a file of its own: keep it apart)</label>
<p id="result"></p>
<div id="downloads" style="display:none"><button id="dl-ties" type="button">Ties (CSV)</button><button id="dl-people" type="button">People (CSV)</button><button id="dl-nwdraw" type="button">For Stata (.nwdraw)</button><button id="dl-key" type="button" style="display:none">Names and IDs (CSV)</button></div>
<small>In R: <code>knotly_survey_read()</code> reads the answer column directly.</small>
</div>
${script(read("survey.js"))}
${script("const PIECES = " + inline(pieces) + ";")}
${script(fs.readFileSync(path.join(__dirname, "survey_tools.js"), "utf8"))}
</body></html>
`;
fs.writeFileSync(path.join(root, "..", "docs", "web", "survey.html"), survey);
console.log("docs/web/survey.html", survey.length, "bytes");
