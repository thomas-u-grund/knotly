options(knotly.autosave = FALSE)
fx <- function(f) test_path("fixtures", f)

test_that("a drawing made by Stata's nwdraw is read", {
  g <- read_nwdraw(fx("map_example.nwdraw"))
  expect_s3_class(g, "igraph")
  expect_equal(igraph::vcount(g), 7)
  expect_false(igraph::is_directed(g))
  expect_true(igraph::graph_attr(g, "knotly_map"))
  expect_equal(igraph::graph_attr(g, "knotly_kinds"), c("support", "conflict"))
  expect_equal(igraph::graph_attr(g, "knotly_rings"), c("close", "medium", "distant"))
  expect_equal(igraph::V(g)$name[1:3], c("You", "Anna", "Ben"))
  expect_equal(igraph::V(g)$sector[2], "others")
  expect_equal(igraph::V(g)$ring[7], 3L)
  expect_equal(igraph::V(g)$shape[4], "circle")
  expect_true(all(c("support", "conflict") %in% igraph::E(g)$kind))
  s <- knotly_kind(g, "support")
  expect_true(all(igraph::E(s)$kind == "support"))
  expect_equal(igraph::vcount(s), 7)
  d <- read_nwdraw(fx("drawing_example.nwdraw"))
  expect_s3_class(d, "igraph")
  expect_gt(igraph::ecount(d), 0)
})

test_that("bad files are refused", {
  f <- tempfile(fileext = ".nwdraw")
  writeLines(c("hello", "world"), f)
  expect_error(read_nwdraw(f), "not a drawing")
  writeLines(c("nwdraw\t1\t0\t0", "A", "K", "R"), f)
  expect_error(read_nwdraw(f), "no node")
})

test_that("attributes, values and positions are parsed", {
  txt <- c("nwdraw\t1\t1\t0", "A\tage\tjob", "K", "R\t1\t2\t3",
           "N\tA\t2\t10.5\t20\t\t\t3\t\t31\tbaker",
           "N\tB\t1\t50\t60\t\t\t1\t\t\tcook",
           "T\t1\t2\t2.5\t0", "T\t2\t1\t1\t0", "T\t1\t1\t1\t0", "T\t1\t9\t1\t0")
  g <- knotly:::parse_nwdraw(txt)
  expect_true(igraph::is_directed(g))
  expect_equal(igraph::ecount(g), 2)                      # the loop and the unknown node are dropped
  expect_equal(igraph::V(g)$age, c(31, NA))
  expect_equal(igraph::V(g)$job, c("baker", "cook"))
  expect_equal(igraph::V(g)$shape, c("triangle", "circle"))
  expect_equal(igraph::V(g)$x, c(10.5, 50))
  expect_equal(igraph::E(g)$weight, c(2.5, 1))
  expect_true(all(is.na(igraph::E(g)$kind)))
})

test_that("the page carries the network", {
  g <- read_nwdraw(fx("map_example.nwdraw"))
  d <- knotly:::page_data(g, map = TRUE, rings = igraph::graph_attr(g, "knotly_rings"))
  expect_equal(length(d$nodes), 7)
  expect_equal(as.character(d$kinds), c("support", "conflict"))
  expect_equal(d$nodes[[2]]$x, -60)
  expect_equal(d$nodes[[2]]$y, 800 - 40)
  # plain canvas: the positions of a map are not used
  expect_null(knotly:::page_data(g, map = FALSE)$nodes[[2]]$x)
  f <- tempfile(fileext = ".html")
  knotly_page(f, g, map = TRUE)
  h <- paste(readLines(f), collapse = "\n")
  expect_match(h, "const DATA = {\"directed\":0,\"map\":1", fixed = TRUE)
  expect_false(grepl("/*NWDRAW_DATA*/", h, fixed = TRUE))
  # names cannot close the script
  g2 <- igraph::make_graph(~ a - b)
  igraph::V(g2)$name <- c("</script>", "b")
  h2 <- knotly:::fill_template(knotly:::page_data(g2))
  expect_false(grepl("</script>\",", h2, fixed = TRUE))
  expect_error(knotly:::page_data(igraph::make_full_graph(301)), "300 nodes")
})

chrome <- Sys.which(c("google-chrome", "chromium-browser", "chromium"))
chrome <- chrome[nzchar(chrome)][1]

test_that("a round trip through a real browser gives the same network", {
  skip_if(is.na(chrome), "no headless browser")
  skip_on_cran()
  g <- read_nwdraw(fx("map_example.nwdraw"))
  igraph::V(g)$age <- seq_len(igraph::vcount(g)) * 10
  profile <- tempfile("chrome")
  open_headless <- function(url) {
    system2(chrome, c("--headless=new", "--no-sandbox", "--disable-gpu", paste0("--user-data-dir=", profile),
                      "--window-size=1200,900", "--virtual-time-budget=4000", "--dump-dom", shQuote(url)),
            stdout = FALSE, stderr = FALSE, wait = FALSE)
  }
  h <- suppressMessages(knotly(g, map = TRUE, rings = igraph::graph_attr(g, "knotly_rings"), attributes = "age",
                               browse = open_headless, timeout = 60, .autosend = TRUE))
  expect_s3_class(h, "igraph")
  expect_equal(igraph::V(h)$name, igraph::V(g)$name)
  expect_equal(igraph::V(h)$age, igraph::V(g)$age)
  # the page sets ring and sector from where a node is (the example file was typed by hand, so compute them)
  x <- igraph::V(g)$x; y <- igraph::V(g)$y; k <- 3; sec <- c("family", "friends", "work", "others")
  expect_equal(igraph::V(h)$ring, as.integer(pmin(k + 1, floor(sqrt(x^2 + y^2) / (100 / k)) + 1)))
  a <- atan2(x, y) %% (2 * pi)
  expect_equal(igraph::V(h)$sector, sec[floor(a / (2 * pi / 4)) %% 4 + 1])
  expect_equal(igraph::V(h)$x, igraph::V(g)$x, tolerance = 0.2)
  expect_equal(igraph::V(h)$y, igraph::V(g)$y, tolerance = 0.2)
  key <- function(x) sort(apply(cbind(igraph::as_edgelist(x), igraph::E(x)$kind), 1, function(r) paste(sort(r[1:2]), r[3], collapse = " ")))
  expect_equal(key(h), key(g))
})

test_that("the address shown to students may be a public one, but a private one comes first", {
  pick <- knotly:::pick_ip
  expect_equal(pick(c("134.61.1.2", "192.168.0.5")), "192.168.0.5")
  expect_equal(pick("134.61.1.2"), "134.61.1.2")
  expect_true(is.na(pick(c("127.0.0.1", "169.254.3.4", "", "fe80::1"))))
})

test_that("roster class: one phone per name, reports by the claimed name, release sets aside", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben", "Lea"), labels = c("I support", "supports me"), host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  call <- function(what, ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    r <- cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, what), rook.input = list(read = function() body)))
    jsonlite::fromJSON(r$body, simplifyVector = FALSE)
  }
  a <- "aaaaaaaaaa"; b <- "bbbbbbbbbb"
  expect_equal(call("/join", sid = a, name = "Mia")$me, "Mia")
  expect_match(call("/join", sid = b, name = "Mia")$error, "already taken")
  expect_equal(call("/join", sid = a, name = "Ben")$me, "Mia")          # a phone keeps its name
  expect_true(call("/report", sid = b, ties = list())$released)          # no name, no report
  call("/join", sid = b, name = "Ben")
  call("/report", sid = a, ties = list(list(other = "Ben", dir = "out", kind = 0), list(other = "Mia", dir = "out", kind = 0)))
  call("/report", sid = b, ties = list(list(other = "Mia", dir = "in", kind = 0), list(other = "Lea", dir = "in", kind = 0)))
  g <- knotly_collect(cl)
  expect_true(igraph::is_directed(g))
  e <- igraph::as_data_frame(g)
  expect_equal(nrow(e), 2)
  expect_true(e$by_sender[e$from == "Mia"] && e$by_receiver[e$from == "Mia"])
  expect_equal(e$to[e$from == "Lea"], "Ben")
  knotly_release(cl, "Ben")
  expect_equal(igraph::ecount(knotly_collect(cl)), 1)
  expect_true(call("/report", sid = b, ties = list())$released)
  knotly_restore(cl, "Ben")
  expect_equal(igraph::ecount(knotly_collect(cl)), 2)
  knotly_close(cl)
  expect_false(call("/report", sid = a, ties = list())$open)
  expect_equal(igraph::ecount(knotly_collect(cl)), 2)
})

test_that("PIN and personal codes keep others out, and wrong tries are limited", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben"), pin = "4711", codes = TRUE, host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  call <- function(...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    r <- cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, "/join"), rook.input = list(read = function() body)))
    jsonlite::fromJSON(r$body, simplifyVector = FALSE)
  }
  page <- cl$app$call(list(REQUEST_METHOD = "GET", PATH_INFO = paste0("/c/", cl$code)))$body
  expect_false(grepl("Mia", page))                              # no names before the PIN
  a <- "aaaaaaaaaa"
  expect_true(call(sid = a)$pin)
  expect_null(call(sid = a)$roster)
  r <- call(sid = a, pin = "4711")
  expect_null(r$roster)                                         # with codes, no list without a code
  expect_true(r$code)
  code <- knotly_codes(cl)
  expect_true(call(sid = a, name = "Mia")$code)
  expect_true(call(sid = a, name = "Mia", code = code$code[2])$code)
  expect_equal(call(sid = a, name = "Mia", code = tolower(code$code[1]))$me, "Mia")
  expect_equal(call(sid = "dddddddddd", pin = "4711", code = code$code[2])$me, "Ben")     # the code alone says who it is
  for (i in 1:30) call(sid = "bbbbbbbbbb", pin = "0000")
  expect_match(call(sid = "bbbbbbbbbb", pin = "0001")$error, "Too many")         # that phone is slowed down
  expect_null(call(sid = "cccccccccc", pin = "4711")$error)                     # the others are not locked out
})

test_that("by default a class goes through the relay, unless an address is given", {
  expect_match(knotly:::RELAY, "^https://")
  old <- options(knotly.relay = FALSE, knotly.listen = "127.0.0.1"); on.exit(options(old))
  cl <- suppressWarnings(suppressMessages(knotly_session("ego", browse = FALSE)))
  on.exit(knotly_stop(cl), add = TRUE)
  expect_null(cl$relay)
})

test_that("aliases: your screen gets no names unless asked, and exports can be anonymous", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  people <- c("Mia", "Ben", "Lea")
  cl <- suppressMessages(knotly_session("shared", roster = people, show = "alias", host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  call <- function(path, q = "", ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    cl$app$call(list(REQUEST_METHOD = if (length(list(...))) "POST" else "GET", PATH_INFO = path, QUERY_STRING = q,
                     rook.input = list(read = function() body)))$body
  }
  sp <- paste0("/c/", cl$code); tp <- sub("^http://[^/]+", "", cl$teacher)
  call(paste0(sp, "/join"), sid = "aaaaaaaaaa", name = "Mia")
  call(paste0(sp, "/report"), sid = "aaaaaaaaaa", ties = list(list(other = "Ben", dir = "out", kind = 0)))
  st <- call(paste0(tp, "/state"))
  expect_false(any(vapply(people, grepl, TRUE, st)))
  expect_false(grepl('"p[0-9]', st))
  expect_true(grepl("Mia", call(paste0(tp, "/state"), "?real=1")))
  g <- knotly_collect(cl, anonymous = TRUE)
  expect_true(all(grepl("^P[0-9]+$", igraph::V(g)$name)) && !anyDuplicated(igraph::V(g)$name))
  expect_equal(igraph::ecount(g), 1)
  expect_setequal(igraph::V(knotly_collect(cl))$name, people)
})

test_that("behind a relay only sealed requests are read, and nothing readable comes back", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben"), host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  cl$key <- openssl::rand_bytes(32)
  send <- function(text) cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, "/join"),
                                          rook.input = list(read = function(...) charToRaw(text))))
  msg <- '{"sid":"aaaaaaaaaa","name":"Mia"}'
  expect_equal(send(msg)$status, 400L)                                   # not sealed
  e <- knotly:::seal(cl$key, msg, "up", "/join")
  expect_equal(send(paste0('{"e":"', knotly:::seal(cl$key, msg, "up", "/report"), '"}'))$status, 400L)     # made for another route
  res <- send(paste0('{"e":"', e, '"}'))
  expect_equal(res$status, 200L)
  expect_false(grepl("Mia|Ben", res$body))
  expect_match(knotly:::unseal(cl$key, jsonlite::fromJSON(res$body)$e, "down", "/join", knotly:::seal_iv(e)), "Mia")
  expect_null(knotly:::unseal(cl$key, jsonlite::fromJSON(res$body)$e, "down", "/join", knotly:::seal_iv(knotly:::seal(cl$key, msg, "up", "/join"))))   # the answer to another request
  b <- openssl::base64_decode(e); b[20] <- xor(b[20], as.raw(1))
  expect_null(knotly:::unseal(cl$key, openssl::base64_encode(b), "up", "/join"))     # changed on the way
  expect_null(knotly:::unseal(cl$key, e, "down", "/join"))                           # sent back to the sender
})

test_that("css: who is asked about, what is accepted, and consensus and accuracy", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  people <- c("Ana", "Ben", "Cem", "Dia")
  start <- function(css, ...) suppressMessages(knotly_session("shared", roster = people, css = css, host = "127.0.0.1", browse = FALSE, ...))
  call <- function(cl, what, ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    jsonlite::fromJSON(cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, what),
                                        rook.input = list(read = function(...) body)))$body, simplifyVector = FALSE)
  }
  out <- function(x) list(other = x, dir = "out", kind = 0); arc <- function(a, b) list(from = a, to = b, kind = 0)

  cl <- start("alters"); on.exit(knotly_stop(cl), add = TRUE)
  for (i in 1:2) call(cl, "/join", sid = strrep(letters[i], 10), name = people[i])
  # Ana names Ben and Cem; about others she may only say something on those two
  call(cl, "/report", sid = strrep("a", 10), ties = list(out("Ben"), out("Cem")), final = TRUE,
       css = list(arc("Ben", "Cem"), arc("Cem", "Ben"), arc("Dia", "Ben"), arc("Ana", "Ben")))
  call(cl, "/report", sid = strrep("b", 10), ties = list(out("Cem")), final = TRUE)
  r <- knotly_css(cl)
  expect_equal(r$accuracy[r$accuracy$name == "Ana", c("pairs", "hits", "false_alarms", "misses")],
               data.frame(pairs = 2L, hits = 1L, false_alarms = 1L, misses = 0L), ignore_attr = TRUE)
  expect_equal(igraph::ecount(r$perceived$Ana), 4)
  expect_equal(igraph::ecount(r$consensus), 2)

  cl2 <- start("random", css_size = 2); on.exit(knotly_stop(cl2), add = TRUE)
  j <- call(cl2, "/join", sid = strrep("a", 10), name = "Ana")
  expect_length(j$subset, 2); expect_false("Ana" %in% unlist(j$subset))
  expect_equal(call(cl2, "/join", sid = strrep("a", 10))$subset, j$subset)          # the same after a reload

  cl3 <- start("full"); on.exit(knotly_stop(cl3), add = TRUE)
  call(cl3, "/join", sid = strrep("a", 10), name = "Ana")
  call(cl3, "/report", sid = strrep("a", 10), ties = list(out("Ben")), final = TRUE, css = list(arc("Cem", "Dia")), unsure = list("Ben"))
  r <- knotly_css(cl3)
  expect_equal(r$accuracy$pairs, 2L)                                                 # Cem and Dia only, both directions
  expect_equal(igraph::ecount(r$perceived$Ana), 2)
  expect_error(suppressMessages(knotly_session("shared", css = "full", host = "127.0.0.1", browse = FALSE)), "roster")
})

test_that("one label: one direction only", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben"), labels = "I ask them", host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  call <- function(what, ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, what), rook.input = list(read = function(...) body)))$body
  }
  call("/join", sid = "aaaaaaaaaa", name = "Mia")
  call("/report", sid = "aaaaaaaaaa", ties = list(list(other = "Ben", dir = "out", kind = 0), list(other = "Ben", dir = "in", kind = 0)))
  e <- igraph::as_data_frame(knotly_collect(cl))
  expect_equal(c(e$from, e$to), c("Mia", "Ben"))
  expect_match(cl$app$call(list(REQUEST_METHOD = "GET", PATH_INFO = paste0("/c/", cl$code)))$body, '"labels":["I ask them"]', fixed = TRUE)
})

test_that("Send to R puts the result where the class was started", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben"), css = "full", result = "my_class", host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  path <- paste0(sub("^http://[^/]+", "", cl$teacher), "/send")
  res <- suppressMessages(cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = path, rook.input = list(read = function(...) raw(0)))))
  expect_true(jsonlite::fromJSON(res$body)$ok)
  expect_true(igraph::is_igraph(my_class))
  expect_named(my_class_css, c("perceived", "consensus", "accuracy"))
})

test_that("questions about people, rounds, groups, consensus, replay order and autosave", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  file <- tempfile(fileext = ".rds")
  cl <- suppressMessages(knotly_session("shared", roster = c("Ana", "Ben", "Cem"), css = "full", autosave = file,
                                      rounds = c(advice = "Whom do you ask?", friends = "Who are your friends?"),
                                      about = list(gender = c("f", "m"), town = ""), host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  expect_equal(cl$kinds, c("advice", "friends"))
  call <- function(path, q = "", ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    jsonlite::fromJSON(cl$app$call(list(REQUEST_METHOD = if (length(list(...))) "POST" else "GET", PATH_INFO = path,
      QUERY_STRING = q, rook.input = list(read = function(...) body)))$body, simplifyVector = FALSE)
  }
  sp <- paste0("/c/", cl$code); tp <- sub("^http://[^/]+", "", cl$teacher)
  call(paste0(sp, "/join"), sid = "aaaaaaaaaa", name = "Ana")
  call(paste0(sp, "/report"), sid = "aaaaaaaaaa", final = TRUE, ties = list(list(other = "Ben", dir = "out", kind = 2)),
       css = list(list(from = "Ben", to = "Cem", kind = 1)), about = list(gender = "f", town = "Bonn", other = "x"))
  call(paste0(sp, "/report"), sid = "aaaaaaaaaa", final = TRUE,
       ties = list(list(other = "Ben", dir = "out", kind = 2), list(other = "Cem", dir = "out", kind = 1)),
       css = list(list(from = "Ben", to = "Cem", kind = 1)), about = list(gender = "nonsense", town = "Bonn"))
  g <- knotly_collect(cl)
  expect_equal(igraph::V(g)$town[1], "Bonn")
  expect_true(is.na(igraph::V(g)$gender[1]))
  st <- call(paste0(tp, "/state"), "?groups=1")$shared
  expect_equal(sort(vapply(st$ties, function(t) as.numeric(t$t), 1)), c(1, 2))
  expect_equal(st$nodes[[1]]$grp, 1)
  co <- call(paste0(tp, "/state"), "?view=consensus")$shared$ties
  expect_equal(length(co), 1); expect_equal(co[[1]]$kind, 4)
  Sys.sleep(1.2); while (later::run_now()) {}
  expect_true(file.exists(file))
  again <- knotly_load(file)
  expect_equal(igraph::ecount(knotly_collect(again)), 2)
  expect_false(again$open)
})

test_that("the example class loads and converts for statnet", {
  cl <- knotly_load(system.file("extdata", "example-class.rds", package = "knotly"))
  g <- knotly_collect(cl)
  expect_equal(igraph::vcount(g), 14)
  expect_gt(nrow(knotly_css(cl)$accuracy), 0)
  skip_if_not_installed("network")
  n <- knotly_network(cl)
  expect_equal(network::network.size(n), 14)
  expect_equal(network::network.edgecount(n), igraph::ecount(g))
  expect_equal(network::network.vertex.names(n), igraph::V(g)$name)
  expect_equal(network::network.edgecount(knotly_network(cl, kind = "advice")), igraph::ecount(knotly_kind(g, "advice")))
  expect_length(knotly_network(list(a = g, b = g)), 2)
  expect_error(knotly_network(1), "igraph")
})

test_that("with consent, nothing is recorded before somebody agrees, and times are kept", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben"), consent = c("A study.", "Do you agree?"), host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  call <- function(path, ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    r <- cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, path), rook.input = list(read = function() body)))
    jsonlite::fromJSON(r$body, simplifyVector = FALSE)
  }
  a <- "aaaaaaaaaa"
  r <- call("/join", sid = a, name = "Mia")
  expect_equal(r$consent, "A study.\nDo you agree?")
  expect_null(r$roster)
  expect_length(cl$claimed, 0)
  expect_equal(call("/join", sid = a, name = "Mia", consent = TRUE)$me, "Mia")
  call("/report", sid = a, final = TRUE, ties = list(list(other = "Ben", dir = "out", kind = 0)))
  v <- igraph::as_data_frame(knotly_collect(cl), "vertices")
  expect_match(v$consented_at[1], "^\\d{4}-\\d\\d-\\d\\dT\\d\\d:\\d\\d:\\d\\dZ$")
  expect_false(anyNA(v[1, c("joined_at", "answered_at")]))
  expect_true(all(is.na(v[2, c("consented_at", "joined_at", "answered_at")])))
})

test_that("survey question: code for the tools, and answers to a network", {
  expect_match(knotly_survey_question(c("Anna", "Ben"), tool = "sosci"), "#AB01_01", fixed = TRUE)
  for (tool in c("limesurvey", "qualtrics", "sosci", "html")) {
    code <- knotly_survey_question(c("Anna {x}", "Ben"), c(advice = "Whom do you ask?"), tool = tool, field = "f1")
    expect_false(grepl("/*KNOTLY_", code, fixed = TRUE))
    expect_false(grepl("\\{(?!\\s|QID\\})", code, perl = TRUE))
  }
  a <- function(me, to, dir = "out") sprintf('{"knotly":1,"me":"%s","ties":[["advice","%s","%s"]],"at":"2026-01-01T10:00:00Z"}', me, to, dir)
  g <- knotly_survey_read(c(a("Anna", "Ben"), "", a("Ben", "Anna", "in"), NA))
  expect_equal(igraph::ecount(g), 1)
  e <- igraph::as_data_frame(g)
  expect_true(e$by_sender && e$by_receiver)
  expect_warning(knotly_survey_read(c(a("Anna", "Ben"), a("Anna", "Ben"))), "replaced")
  expect_equal(igraph::V(knotly_survey_read(a("", "Ben"), respondent = "R7"))$name, c("R7", "Ben"))
})

test_that("only consenters, IDs instead of names, and removing a person", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  file <- tempfile(fileext = ".rds")
  cl <- suppressMessages(knotly_session("shared", roster = c("Mia", "Ben", "Lea"), consent = "Ok?", codes = TRUE, autosave = file,
                                      about = list(note = ""), css = "full", host = "127.0.0.1", browse = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  code <- knotly_codes(cl)
  call <- function(path, ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = paste0("/c/", cl$code, path), rook.input = list(read = function() body)))$body
  }
  for (p in 1:2) {
    sid <- strrep(letters[p], 10)
    call("/join", sid = sid, code = code$code[p], consent = TRUE)
    call("/report", sid = sid, final = TRUE, about = list(note = paste("text", p)),
         ties = list(list(other = code$name[3 - p], dir = "out", kind = 0), list(other = "Lea", dir = "out", kind = 0)),
         css = list(list(from = "Lea", to = code$name[3 - p], kind = 0)))
  }
  g <- knotly_collect(cl)
  k <- knotly_consenters(g)
  expect_equal(sort(igraph::V(k)$name), c("Ben", "Mia"))
  expect_equal(igraph::ecount(k), 2)
  expect_equal(names(knotly_consenters(knotly_css(cl)$perceived, from = g)), c("Mia", "Ben"))
  key <- tempfile(fileext = ".csv")
  a <- knotly_pseudonymise(g, key)
  expect_false(any(c("Mia", "Ben", "Lea") %in% c(igraph::V(a)$name, unlist(igraph::as_data_frame(a)))))
  expect_false(any(c("note", "x", "consented_at") %in% igraph::vertex_attr_names(a)))
  b <- knotly_pseudonymise(k, key)                                  # the same IDs again
  expect_true(all(igraph::V(b)$name %in% igraph::V(a)$name))
  expect_equal(nrow(utils::read.csv(key)), 3)
  expect_equal(igraph::vcount(knotly_remove(g, "Lea")), 2)
  expect_error(knotly_remove(g, "Nobody"), "not in")
  knotly_stop(cl)
  again <- knotly_load(file)
  suppressMessages(knotly_remove(again, "Ben"))
  saved <- knotly_load(file)
  expect_equal(sort(igraph::V(knotly_collect(saved))$name), c("Lea", "Mia"))
  expect_false("Ben" %in% knotly_codes(saved)$name)
  expect_false("Ben" %in% c(unlist(igraph::as_data_frame(knotly_collect(saved))), igraph::V(knotly_css(saved)$perceived$Mia)$name))
})

test_that("an ego class without drawings gives an empty list", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  cl <- suppressMessages(knotly_session("ego", relay = FALSE, host = "127.0.0.1", browse = FALSE, autosave = FALSE))
  on.exit(knotly_stop(cl), add = TRUE)
  expect_length(knotly_collect(cl), 0)
})

test_that("R sessions: people added by participants, the teacher joins them, and the common canvas can join two people", {
  old <- options(knotly.listen = "127.0.0.1"); on.exit(options(old))
  mk <- function(...) suppressMessages(knotly_session("shared", host = "127.0.0.1", browse = FALSE, relay = FALSE, autosave = FALSE, ...))
  req <- function(cl, path, ...) {
    body <- charToRaw(as.character(jsonlite::toJSON(list(...), auto_unbox = TRUE)))
    r <- cl$app$call(list(REQUEST_METHOD = "POST", PATH_INFO = path, rook.input = list(read = function() body)))
    list(status = r$status, body = if (nzchar(r$body)) jsonlite::fromJSON(r$body, simplifyVector = FALSE))
  }
  a <- "aaaaaaaaaa"; b <- "bbbbbbbbbb"
  cl <- mk(roster = c("Mia", "Ben"), guests = 2, show = "names")
  on.exit(knotly_stop(cl), add = TRUE)
  p <- function(w) paste0("/c/", cl$code, w)
  expect_equal(req(cl, p("/join"), sid = a, name = "Mia")$body$guestsLeft, 2)
  g1 <- req(cl, p("/guest"), sid = a, name = "  Zoë   Kim ")$body
  expect_equal(g1$name, "Zoë Kim"); expect_equal(g1$guestsLeft, 1)
  expect_equal(req(cl, p("/guest"), sid = a, name = "zoe kim")$body$existing, "Zoë Kim")      # accents and case do not make a new person
  expect_equal(req(cl, p("/guest"), sid = a, name = "ben")$body$existing, "Ben")
  expect_equal(req(cl, p("/guest"), sid = a, name = "Dan")$body$guestsLeft, 0)
  expect_match(req(cl, p("/guest"), sid = a, name = "Eve")$body$error, "as many")
  expect_match(req(cl, p("/guest"), sid = b, name = "Eve")$body$error, "who you are")
  expect_equal(length(req(cl, p("/join"), sid = b, name = "Ben")$body$guests), 2)             # others see them
  expect_match(req(cl, p("/join"), sid = "cccccccccc", name = "Dan")$body$error, "choose your name")   # not a name to claim
  req(cl, p("/report"), sid = a, ties = list(list(other = "Zoë Kim", dir = "out", kind = 0), list(other = "Dan", dir = "out", kind = 0), list(other = "Ben", dir = "out", kind = 0)))
  req(cl, p("/report"), sid = b, ties = list(list(other = "Dan", dir = "out", kind = 0)))
  v <- igraph::as_data_frame(knotly_collect(cl), "vertices")
  expect_equal(sum(v$guest), 2); expect_equal(v$added_by[v$name == "Dan"], "Mia")
  expect_true(roster_guest_merge(cl, "Dan", "Ben"))
  e <- igraph::as_data_frame(knotly_collect(cl))
  expect_false("Dan" %in% c(e$from, e$to))
  expect_false(roster_guest_merge(cl, "Ben", "Mia"))                                         # only added people
  expect_true(roster_guest_merge(cl, "Zoë Kim", NULL))
  expect_equal(igraph::vcount(knotly_collect(cl)), 2)
  expect_equal(igraph::ecount(knotly_collect(cl)), 1)

  cs <- mk()
  on.exit(knotly_stop(cs), add = TRUE)
  q <- function(w) paste0("/c/", cs$code, w)
  req(cs, q("/join"), sid = a, name = "Ana"); req(cs, q("/join"), sid = b, name = "Anna")
  req(cs, q("/sync"), sid = a, ops = list(list(node = list(id = "n1", name = "Cem", x = 1, y = 1))))
  ids <- vapply(cs$nodes, function(v) v$name, ""); idof <- function(n) names(ids)[ids == n]
  req(cs, q("/sync"), sid = a, ops = list(list(tie = list(id = "t1", a = idof("Ana"), b = "n1"))))
  req(cs, q("/sync"), sid = b, ops = list(list(tie = list(id = "t2", a = idof("Anna"), b = "n1")), list(tie = list(id = "t3", a = idof("Anna"), b = idof("Ana")))))
  expect_equal(length(cs$ties), 3)
  expect_false(canvas_merge(cs, idof("Anna"), idof("Ana")))                                  # two phones
  call_stu <- function(w, ...) req(cs, q(w), ...)$body
  an <- idof("Anna")
  cs$claimed[[an]] <- NULL; cs$students[[b]]$node <- NULL                                  # the phone of Anna is released
  expect_true(canvas_merge(cs, an, idof("Ana")))
  expect_equal(length(cs$nodes), 2); expect_equal(length(cs$ties), 1)
  req(cs, q("/sync"), sid = a, ops = list(list(tie = list(id = "t9", a = an, b = "n1")), list(node = list(id = an, name = "Anna"))))
  expect_equal(length(cs$nodes), 2); expect_true(all(vapply(cs$ties, function(x) x$a != an && x$b != an, TRUE)))
})
