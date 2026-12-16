/* knotly: a network question inside a survey. The answer is written as text into the field the survey stores.
   Keep a space or line break inside every pair of curly braces: LimeSurvey reads a word in braces as an expression. */
function knotlyQuestion(box, target, cfg) {
  if (typeof box === "string") {
    box = document.querySelector(box);
  }
  if (typeof target === "string") {
    target = document.querySelector(target);
  }
  if (!box) {
    return;
  }
  if (!target) {
    box.textContent = "knotly: the answer field was not found.";
    return;
  }
  if (box.getAttribute("data-knotly")) {
    return;
  }
  box.setAttribute("data-knotly", "1");
  target.style.display = "none";
  var roster = cfg.roster || [];
  var free = !roster.length;
  var labels = cfg.labels && cfg.labels.length ? cfg.labels : [ "Select" ];
  var questions = cfg.questions && cfg.questions.length ? cfg.questions : [ { name: "tie", text: "" } ];
  var stamp = function () {
    return new Date().toISOString().split(".")[0] + "Z";
  };
  var answer = { knotly: 1, free: free ? 1 : 0, me: cfg.me || "", ties: [], none: [], consent: "", started: "", at: "" };
  try {
    var old = JSON.parse(target.value);
    if (old && old.knotly === 1) {
      answer = old;
    }
  } catch (e) {
    /* nothing stored yet */
  }
  var make = function (tag, parent, text, style) {
    var e = document.createElement(tag);
    if (text !== undefined && text !== null) {
      e.textContent = text;
    }
    if (style) {
      e.style.cssText = style;
    }
    if (parent) {
      parent.appendChild(e);
    }
    return e;
  };
  var button = function (parent, text, on, then) {
    var b = make("button", parent, text, "font:inherit;margin:2px 4px 2px 0;padding:6px 12px;border-radius:8px;cursor:pointer;border:1px solid #c3ccd5;" +
      (on ? "background:#1f6feb;color:#fff;" : "background:#fff;color:#1d2733;"));
    b.type = "button";
    b.setAttribute("aria-pressed", on ? "true" : "false");
    b.addEventListener("click", then);
    return b;
  };
  var store = function () {
    var any = answer.ties.length || answer.none.length || answer.me || answer.consent;
    if (any && !answer.started) {
      answer.started = stamp();
    }
    answer.at = any ? stamp() : "";
    target.value = any && (!cfg.consent || answer.consent) ? JSON.stringify(answer) : "";
    [ "input", "change", "keyup" ].forEach(function (name) {
      target.dispatchEvent(new Event(name, { bubbles: true }));
    });
  };
  var has = function (q, other, dir) {
    return answer.ties.findIndex(function (t) {
      return t[0] === q && t[1] === other && t[2] === dir;
    });
  };
  var toggle = function (q, other, dir) {
    var i = has(q, other, dir);
    if (i < 0) {
      answer.ties.push([ q, other, dir ]);
      answer.none = answer.none.filter(function (n) {
        return n !== q;
      });
    } else {
      answer.ties.splice(i, 1);
    }
  };
  var people = function (q, list, filter) {
    list.textContent = "";
    roster.filter(function (n) {
      return n !== answer.me && n.toLowerCase().indexOf(filter) >= 0;
    }).forEach(function (n) {
      var row = make("div", list, null, "display:flex;flex-wrap:wrap;align-items:center;gap:6px;padding:3px 0;border-bottom:1px solid #eef0f3;");
      make("span", row, n, "flex:1;min-width:130px;");
      labels.forEach(function (label, i) {
        var dir = i ? "in" : "out";
        var b = button(row, label, has(q.name, n, dir) >= 0, function () {
          toggle(q.name, n, dir);
          store();
          draw();
        });
        b.setAttribute("data-person", n);
      });
    });
  };
  var named = function (q, part) {
    var list = make("div", part);
    answer.ties.filter(function (t) {
      return t[0] === q.name;
    }).forEach(function (t) {
      button(list, t[1] + "  ✕", true, function () {
        toggle(q.name, t[1], "out");
        store();
        draw();
      });
    });
    var row = make("div", part, null, "display:flex;gap:6px;margin-top:4px;");
    var field = make("input", row, null, "font:inherit;flex:1;padding:6px;border:1px solid #c3ccd5;border-radius:8px;");
    field.type = "text";
    field.placeholder = "A name";
    var add = function () {
      var n = field.value.replace(/[\s]+/g, " ").trim().slice(0, 60);
      if (n && has(q.name, n, "out") < 0) {
        toggle(q.name, n, "out");
        store();
        draw();
      }
    };
    field.addEventListener("keydown", function (ev) {
      if (ev.key === "Enter") {
        ev.preventDefault();
        add();
      }
    });
    button(row, "Add", false, add);
  };
  var draw = function () {
    box.textContent = "";
    if (cfg.consent) {
      make("p", box, cfg.consent, "white-space:pre-wrap;");
      var agree = make("label", box, null, "display:block;margin-bottom:10px;font-weight:600;");
      var tick = make("input", agree);
      tick.type = "checkbox";
      tick.checked = !!answer.consent;
      agree.appendChild(document.createTextNode(" I agree to take part"));
      tick.addEventListener("change", function () {
        answer.consent = tick.checked ? stamp() : "";
        if (!tick.checked) {
          answer.ties = [];
          answer.none = [];
          answer.me = cfg.me || "";
        }
        store();
        draw();
      });
      if (!answer.consent) {
        return;
      }
    }
    if (!free && cfg.askWho && !cfg.me) {
      var who = make("label", box, "Who are you? ", "display:block;margin-bottom:10px;font-weight:600;");
      var menu = make("select", who, null, "font:inherit;padding:5px;");
      [ "" ].concat(roster).forEach(function (n) {
        var o = make("option", menu, n || "…");
        o.value = n;
      });
      menu.value = answer.me;
      menu.addEventListener("change", function () {
        answer.me = menu.value;
        answer.ties = answer.ties.filter(function (t) {
          return t[1] !== answer.me;
        });
        store();
        draw();
      });
      if (!answer.me) {
        return;
      }
    }
    questions.forEach(function (q) {
      var part = make("div", box, null, "margin-bottom:18px;");
      if (q.text) {
        make("div", part, q.text, "font-weight:600;margin-bottom:6px;");
      }
      if (free) {
        named(q, part);
      } else {
        var search = null;
        if (roster.length > 8) {
          search = make("input", part, null, "font:inherit;width:100%;box-sizing:border-box;padding:6px;border:1px solid #c3ccd5;border-radius:8px;");
          search.type = "search";
          search.placeholder = "Search a name";
        }
        var list = make("div", part, null, "max-height:340px;overflow:auto;");
        people(q, list, "");
        if (search) {
          search.addEventListener("input", function () {
            people(q, list, search.value.trim().toLowerCase());
          });
          search.addEventListener("keydown", function (ev) {
            if (ev.key === "Enter") {
              ev.preventDefault();
            }
          });
        }
      }
      var nobody = answer.none.indexOf(q.name) >= 0;
      button(part, "Nobody", nobody, function () {
        answer.ties = answer.ties.filter(function (t) {
          return t[0] !== q.name;
        });
        answer.none = answer.none.filter(function (n) {
          return n !== q.name;
        });
        if (!nobody) {
          answer.none.push(q.name);
        }
        store();
        draw();
      });
    });
  };
  draw();
}
