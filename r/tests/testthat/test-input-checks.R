# What a phone sends is checked: odd values never break a session, and one phone cannot lock out the others.
mk_session <- function(...) suppressWarnings(suppressMessages(knotly_session(host = "127.0.0.1", browse = FALSE, autosave = FALSE, relay = FALSE, ...)))
send <- function(cl, what, body) {
  body <- charToRaw(enc2utf8(body))
  cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, what), QUERY_STRING = "",
                   rook.input = list(read = function(...) body)))
}
screen_state <- function(cl)
  cl$app$call(list(REQUEST_METHOD = "GET", PATH_INFO = paste0(sub("^http://[^/]+", "", cl$teacher), "/state"), QUERY_STRING = ""))

test_that("odd operations on a shared drawing are dropped and the session keeps working", {
  bad <- c('[{"tie":{"id":"t1","a":"n1","b":"n2","kind":[1,2]}}]', '[{"tie":{"id":"t1","a":"n1","b":"n2","kind":"x"}}]',
    '[{"tie":{"id":"t1","a":"n1","b":"n2","value":[1,2]}}]', '[{"tie":{"id":"t1","a":1,"b":2}}]', '[{"tie":{"id":"t1","a":["n1"],"b":"n2"}}]',
    '[{"node":{"id":"n3","name":["a","b"]}}]', '[{"node":{"id":"n3","name":"c","group":[1,2],"x":"abc"}}]', '[{"node":{"id":5,"name":"c"}}]',
    '["x"]', '[5]', '[{"del":["n1","n2"]}]', '[{"node":{"id":"n3","name":"c","attrs":"zz"}}]', '{"a":{"node":{"id":"n3","name":"c"}}}')
  for (b in bad) {
    cl <- mk_session(mode = "shared", identify = FALSE)
    send(cl, "/sync", '{"sid":"aaaaaaaa1","ops":[{"node":{"id":"n1","name":"A"}},{"node":{"id":"n2","name":"B"}}]}')
    expect_equal(send(cl, "/sync", paste0('{"sid":"aaaaaaaa1","ops":', b, '}'))$status, 200L, info = b)
    expect_equal(send(cl, "/sync", '{"sid":"bbbbbbbb1","ops":[]}')$status, 200L, info = b)
    expect_equal(screen_state(cl)$status, 200L, info = b)
    expect_s3_class(knotly_collect(cl), "igraph")
    knotly_stop(cl)
  }
  cl <- mk_session(mode = "shared", identify = FALSE)
  for (b in c('"x"', "5", "a\\u0000b")) expect_true(send(cl, "/sync", b)$status %in% c(200L, 400L))
  knotly_stop(cl)
})

test_that("a malformed drawing or view does not break the results, and cannot add lines to them", {
  good <- paste(c("nwdraw\t1\t0\t0", "A", "K", "R", "N\ta\t1\t1\t1\t\t\t1\t", "N\tb\t1\t1\t1\t\t\t1\t", "T\t1\t2\t1\t0"), collapse = "\n")
  J <- function(...) as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE))
  for (b in c(J(sid = "aaaaaaaa1", text = good, view = "hi"), J(sid = "aaaaaaaa1", text = good, view = list(me = c("a", "b"))),
              '{"sid":"aaaaaaaa1","text":["x","y"]}', '{"sid":"aaaaaaaa1","text":5}')) {
    cl <- mk_session(mode = "ego")
    expect_true(send(cl, "/draft", b)$status %in% c(200L, 400L))
    expect_no_error(knotly_collect(cl))
    expect_equal(screen_state(cl)$status, 200L)
    knotly_stop(cl)
  }
  expect_equal(drawing_text("N\tx\nE\t9\t1\nB\ta\tb\nT\t1\t1"), "N\tx\nT\t1\t1\n")
})

test_that("one phone cannot lock out the others, but is slowed down itself", {
  cl <- mk_session(mode = "shared", roster = c("A", "B"), pin = "1234")
  for (i in 1:35) send(cl, "/join", paste0('{"sid":"prankster001","pin":"x', i, '"}'))
  expect_false(grepl("pin\":true", send(cl, "/join", '{"sid":"honest000001","pin":"1234"}')$body))
  expect_match(send(cl, "/join", '{"sid":"prankster001","pin":"zzz"}')$body, "Too many")
  knotly_stop(cl)
  cl <- mk_session(mode = "shared", roster = c("A", "B"), codes = TRUE)
  for (i in 1:35) send(cl, "/join", paste0('{"sid":"prankster001","code":"x', i, '"}'))
  expect_match(send(cl, "/join", paste0('{"sid":"honest000001","code":"', knotly_codes(cl)$code[1], '"}'))$body, '"me"')
  knotly_stop(cl)
  expect_error(mk_session(mode = "shared", roster = c("A", "B"), pin = NA), "pin")
})

test_that("odd input to the functions is refused or tolerated, not half accepted", {
  expect_error(mk_session(mode = "shared", roster = c("A", "B"), rounds = list(a = "x", a = "y")), "own name")
  expect_error(mk_session(mode = "shared", roster = c("A", "B"), poll = 0), "poll")
  expect_error(mk_session(mode = "shared", roster = c("A", "B"), codes = c(A = "X1", B = "X1")), "code")
  cl <- mk_session(mode = "shared", roster = c("A", NA, "B"))
  expect_equal(length(cl$nodes), 2L); knotly_stop(cl)
  cl <- mk_session(mode = "shared", roster = c("A", "B"), consent = c("Hello", NA))
  expect_equal(cl$consent, "Hello"); knotly_stop(cl)
  g <- igraph::make_empty_graph(2, directed = FALSE); igraph::V(g)$name <- c("a", "b")
  expect_equal(network::network.size(knotly_network(g)), 2)
})

test_that("one odd survey answer does not spoil the others", {
  a <- c('{"knotly":1,"me":"A","at":5,"ties":[]}', '{"knotly":1,"me":"B","ties":"x"}', '{"knotly":1,"me":"C","ties":[["advice","A","out"],"x",[1,2,3]]}',
         '{"knotly":[1],"me":"D"}', '{"knotly":1,"me":"E","ties":[["advice","E","out"]]}', "not json", NA)
  g <- suppressWarnings(knotly_survey_read(a))
  expect_s3_class(g, "igraph")
  expect_equal(igraph::ecount(g), 1L)
})

test_that("a person needs a name, no tie to oneself, a tie kind must exist", {
  cl <- mk_session(mode = "shared", identify = FALSE, kinds = c("a", "b"))
  send(cl, "/sync", '{"sid":"aaaaaaaa1","ops":[{"node":{"id":"n1","name":"A"}},{"node":{"id":"n2","name":"B"}},{"node":{"id":"n3","name":[]}},{"node":{"id":"n4","name":"  "}},
    {"tie":{"id":"t1","a":"n1","b":"n1"}},{"tie":{"id":"t2","a":"n1","b":"n2","kind":99}},{"tie":{"id":"t3","a":"n1","b":"n2","kind":"x"}},{"tie":{"id":"t4","a":"n1","b":"n2","kind":2}}]}')
  g <- knotly_collect(cl)
  expect_equal(igraph::vcount(g), 2L); expect_equal(igraph::ecount(g), 1L)
  knotly_stop(cl)
  expect_error(suppressMessages(knotly_session(mode = "shared", host = "127.0.0.1", browse = FALSE, relay = FALSE, autosave = file.path(tempdir(), "nofolder", "x.rds"))), "does not exist")
})

test_that("a quiet phone gets no state back, a normal one does", {
  cl <- mk_session(mode = "shared", identify = FALSE)
  body <- send(cl, "/sync", '{"sid":"aaaaaaaa1","since":-1,"quiet":true,"ops":[{"node":{"id":"n1","name":"A"}}]}')$body
  expect_null(jsonlite::fromJSON(body)$state)
  expect_false(is.null(jsonlite::fromJSON(send(cl, "/sync", '{"sid":"aaaaaaaa1","since":-1,"ops":[]}')$body)$state))
  knotly_stop(cl)
})

test_that("the live view is for the first phones only", {
  cl <- mk_session(mode = "shared", identify = FALSE, live = 2)
  live <- function(n) jsonlite::fromJSON(send(cl, "/sync", paste0('{"sid":"aaaaaaaa', n, '","since":-1,"ops":[]}'))$body)$live
  expect_equal(c(live(1), live(2), live(3)), c(TRUE, TRUE, FALSE))
  knotly_stop(cl)
  cl <- mk_session(mode = "shared", identify = FALSE)
  expect_null(jsonlite::fromJSON(send(cl, "/sync", '{"sid":"aaaaaaaa1","since":-1,"ops":[]}')$body)$live)
  knotly_stop(cl)
})

test_that("max_ties and pick are checked and limit what a phone can send", {
  expect_error(mk_session("shared", roster = c("A", "B", "C"), max_ties = 0), "max_ties")
  expect_error(mk_session("shared", roster = c("A", "B", "C"), max_ties = 2, min_ties = 3), "min_ties")
  expect_error(mk_session("shared", max_ties = 2), "roster")
  cl <- mk_session("shared", roster = c("Ana", "Ben", "Cem", "Dia"), labels = "I ask", max_ties = 2)
  send(cl, "/join", '{"sid":"aaaaaaaa1","name":"Ana"}')
  send(cl, "/report", '{"sid":"aaaaaaaa1","final":true,"ties":[{"other":"Ben","dir":"out","kind":0},{"other":"Cem","dir":"out","kind":0},{"other":"Dia","dir":"out","kind":0}]}')
  expect_equal(length(cl$reports[[1]]$ties), 2L)
  knotly_stop(cl)
  cl <- mk_session("shared", roster = c("Ana", "Ben"), pick = "type")
  expect_equal(cl$max_ties, 5L)
  knotly_stop(cl)
})

test_that("Send to R also hands over the merged personal networks", {
  cl <- mk_session("ego", map = FALSE)
  tp <- sub("^http://[^/]+", "", cl$teacher)
  body <- charToRaw('{"merged":{"directed":false,"nodes":[{"name":"Anna","student":true},{"name":"Thomas Grund","student":false},{"name":"Thomas Grund","student":false}],"ties":[{"a":1,"b":2,"kind":0},{"a":1,"b":3,"kind":0},{"a":1,"b":1},{"a":9,"b":1}]}}')
  r <- cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0(tp, "/send"), QUERY_STRING = "", rook.input = list(read = function(...) body)))
  expect_true(jsonlite::fromJSON(r$body)$ok)
  g <- get(paste0(cl$result, "_merged"), envir = cl$workspace)
  expect_equal(igraph::vcount(g), 3L)
  expect_equal(igraph::ecount(g), 2L)                  # no tie to oneself, none to a missing person
  expect_equal(igraph::V(g)$name, c("Anna", "Thomas Grund", "Thomas Grund_1"))
  expect_equal(igraph::V(g)$student, c(TRUE, FALSE, FALSE))
  knotly_stop(cl)
})

test_that("avatars: unique, with ring colours when repeated, only the list, freed on release", {
  nm <- c("Ana", "Ben", "Cem", "Dia")
  expect_error(mk_session("ego", avatars = TRUE), "avatars need")
  cl <- mk_session("shared", roster = nm, avatars = TRUE)
  for (i in 1:3) send(cl, "/join", sprintf('{"sid":"aaaaaaaa%d","name":"%s"}', i, nm[i]))
  pick <- function(i, a) jsonlite::fromJSON(send(cl, "/avatar", sprintf('{"sid":"aaaaaaaa%d","avatar":"%s"}', i, a))$body)
  fox <- AVATARS[1]; panda <- AVATARS[2]
  expect_true(pick(1, fox)$ok)
  r <- pick(2, fox); expect_match(r$error, "taken"); expect_true(fox %in% r$avatarsTaken)
  expect_match(pick(2, "x")$error, "Please choose")
  expect_true(pick(2, panda)$ok)
  expect_equal(jsonlite::fromJSON(send(cl, "/join", '{"sid":"aaaaaaaa1"}')$body)$avatar, fox)
  g <- knotly_collect(cl)
  expect_equal(igraph::V(g)$avatar[1:2], c(fox, panda))
  knotly_release(cl, "Ana")
  expect_true(pick(3, fox)$ok)
  knotly_stop(cl)
  cl <- mk_session("shared", roster = nm, avatars = "repeat")
  for (i in 1:3) send(cl, "/join", sprintf('{"sid":"aaaaaaaa%d","name":"%s"}', i, nm[i]))
  pick <- function(i, a) jsonlite::fromJSON(send(cl, "/avatar", sprintf('{"sid":"aaaaaaaa%d","avatar":"%s"}', i, a))$body)
  expect_equal(c(pick(1, fox)$avatarColour, pick(2, fox)$avatarColour, pick(3, fox)$avatarColour), c(0L, 1L, 2L))
  expect_equal(igraph::V(knotly_collect(cl))$avatar_colour[1:3], 0:2)
  knotly_stop(cl)
})

test_that("the avatar list is the same in the browser engine", {
  skip_if(Sys.which("node") == "")
  js <- system2("node", c("-e", shQuote(paste0("const e=require(", dQuote(system.file("www/engine.js", package = "knotly"), FALSE),
    ");process.stdout.write(JSON.stringify(e.createClass({mode:'shared',roster:['a','b']},null,{now:()=>1,random:()=>.5}).avatarList))"))), stdout = TRUE)
  expect_equal(jsonlite::fromJSON(js), AVATARS)
})


test_that("tie_about: answers about each chosen person become edge attributes", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  expect_error(knotly_session("shared", tie_about = list(a = c("x", "y")), host = "127.0.0.1", browse = FALSE), "roster")
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben"), tie_about = list(strength = c("weak", "strong")), host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  call <- function(what, ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    r <- cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, what), rook.input = list(read = function() body)))
    jsonlite::fromJSON(r$body, simplifyVector = FALSE)
  }
  call("/join", sid = "aaaaaaaa1", name = "Mia")
  call("/report", sid = "aaaaaaaa1", final = TRUE, ties = list(list(other = "Ben", dir = "out", kind = 0, tq = list(strength = "strong", junk = "x"))))
  g <- knotly_collect(cl)
  e <- igraph::as_data_frame(g)
  expect_equal(e$strength, "strong"); expect_equal(e$strength_n, 2L)
  call("/report", sid = "aaaaaaaa1", final = TRUE, ties = list(list(other = "Ben", dir = "out", kind = 0, tq = list(strength = "enormous"))))
  expect_true(is.na(igraph::as_data_frame(knotly_collect(cl))$strength))
})


test_that("the result on the phones: only after the teacher shows it, names as on the screen", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben", "Lea"), show = "alias", host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  call <- function(what, ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    r <- cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, what), rook.input = list(read = function() body)))
    jsonlite::fromJSON(r$body, simplifyVector = FALSE)
  }
  call("/join", sid = "aaaaaaaa1", name = "Mia")
  call("/report", sid = "aaaaaaaa1", final = TRUE, ties = list(list(other = "Ben", dir = "out", kind = 0)))
  expect_true(call("/view", sid = "aaaaaaaa1")$wait)
  cl$reveal <- TRUE
  v <- call("/view", sid = "aaaaaaaa1")
  expect_false(v$wait)
  expect_equal(length(v$nodes), 3); expect_equal(length(v$ties), 1)
  expect_equal(unlist(lapply(v$nodes, `[[`, "name")), c("", "", ""))
  expect_equal(sum(unlist(lapply(v$nodes, `[[`, "me"))), 1)
})

test_that("teams are a question called team, and colour the screen", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  expect_error(knotly_session("shared", roster = c("A", "B"), teams = "Red", host = "127.0.0.1", browse = FALSE), "two or more")
  expect_error(knotly_session("shared", teams = c("Red", "Blue"), host = "127.0.0.1", browse = FALSE), "roster")
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben"), teams = c("Red", "Blue"), host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  expect_equal(cl$about$team, c("Red", "Blue"))
})

test_that("language: English or German, and the German pages carry the translator", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  expect_error(knotly_session("shared", roster = c("A", "B"), language = "fr", host = "127.0.0.1", browse = FALSE))
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben"), language = "de", host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  get <- function(path) cl$app$call(list(REQUEST_METHOD = "GET", PATH_INFO = path, QUERY_STRING = "", rook.input = list(read = function() raw(0))))$body
  expect_match(get(paste0("/c/", cl$code)), "\"language\":\"de\"", fixed = TRUE)
  expect_match(get(paste0("/c/", cl$code)), "function knotlyI18n", fixed = TRUE)
})

test_that("tie strength is the value of the tie on the screen", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben"), tie_about = list(strength = c("weak", "mid", "strong")), host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  call <- function(what, ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    r <- cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, what), rook.input = list(read = function() body)))
    jsonlite::fromJSON(r$body, simplifyVector = FALSE)
  }
  call("/join", sid = "aaaaaaaa1", name = "Mia")
  call("/report", sid = "aaaaaaaa1", final = TRUE, ties = list(list(other = "Ben", dir = "out", kind = 0, tq = list(strength = "strong"))))
  expect_equal(roster_ties(cl)[[1]]$value, 3L)
})

test_that("knotly_forget_names: names become stand-ins, the ties stay", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben", "Lea"), host = "127.0.0.1", browse = FALSE, autosave = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  call <- function(what, ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    r <- cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, what), rook.input = list(read = function() body)))
    jsonlite::fromJSON(r$body, simplifyVector = FALSE)
  }
  call("/join", sid = "aaaaaaaa1", name = "Mia")
  call("/report", sid = "aaaaaaaa1", final = TRUE, ties = list(list(other = "Ben", dir = "out", kind = 0)))
  expect_error(knotly_forget_names(1), "running session")
  suppressMessages(knotly_forget_names(cl))
  g <- knotly_collect(cl)
  expect_equal(igraph::ecount(g), 1L)
  expect_false(any(c("Mia", "Ben", "Lea") %in% igraph::V(g)$name))
  expect_true(all(grepl("^P[0-9]{2}$", igraph::V(g)$name)))
})

test_that("guests are checked: a roster, a whole number, no css, the browser", {
  expect_error(mk_session("shared", roster = c("A", "B", "C"), guests = 0, run_in = "browser"), "guests")
  expect_error(mk_session("shared", roster = c("A", "B", "C"), guests = 51, run_in = "browser"), "guests")
  expect_error(mk_session("shared", guests = 2, run_in = "browser"), "roster")
  expect_error(mk_session("shared", roster = c("A", "B", "C"), guests = 2), "run_in")
})
