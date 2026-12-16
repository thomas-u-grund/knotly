# knotly web

`index.html` is the whole application: a setup form and the class page. `survey.html` makes a network question
for survey tools and turns the exported answers into a network. Open it in a browser, or put it on any
static web server. Build it with `node tools/web/build_web.js`; test the form's logic with
`node --test tests/engine/web.js`.
