#' Draw networks with a whole class
#'
#' Starts a small web server on this computer. The instructor's screen shows a QR code and a live view;
#' students scan the code and draw on their phones or laptops, all at the same time.
#'
#' \describe{
#'   \item{\code{mode = "ego"}}{every student draws their own network (by default a network map with "you" in
#'     the middle). The live view shows one small tile per student, without names unless the instructor turns
#'     them on. Students press Send when they are done; drafts arrive before that.}
#'   \item{\code{mode = "shared"}}{the whole class draws one network together; changes appear on every screen
#'     within a few seconds.}
#' }
#'
#' On the instructor's screen: \strong{Hide live view} (only the code and the counts stay),
#' \strong{Freeze} (hold the picture while you discuss it; drawing goes on), \strong{Names}, and
#' \strong{Close entries} (nobody can change anything; it can be reopened).
#'
#' Phones must be able to reach this computer: the same Wi-Fi, without "client isolation" (common in
#' university and guest networks), or a hotspot of this computer. Where that does not work, a tunnel or a
#' relay gives a public address, passed as \code{url}.
#'
#' The server runs in the background: R stays usable while students draw (in an interactive session).
#' Use \code{nwdraw_collect()} at any time to get the drawings, and \code{nwdraw_stop()} at the end.
#'
#' @param mode \code{"ego"} or \code{"shared"}
#' @param title the heading of the instructor's screen
#' @inheritParams nwdraw
#' @param names show names on the instructor's screen at the start (it can be switched there)
#' @param identify shared mode: every student first says who they are and becomes a person of the network;
#'   the ties a student draws are recorded as theirs (edge attribute \code{added_by})
#' @param roster shared mode with \code{identify}: the names students choose from (otherwise they type their name)
#' @param port the port; by default a free one
#' @param host the address of this computer in the local network; found by itself if \code{NULL}
#' @param url the address students open, if not \code{http://host:port} (for example a tunnel of your own)
#' @param relay the address of an nwdraw relay (see \code{system.file("relay", package = "nwdraw")}), for
#'   rooms where phones cannot reach this computer. R connects out to the relay, so no network settings are
#'   needed here; students open the relay's address. Drawings pass through the relay but are not stored there.
#'   R must stay idle (not busy computing) while students draw.
#' @param poll how often (seconds) the pages talk to the server
#' @return an object of class \code{nwdraw_class}; print it for the addresses and counts
#' @examples
#' \dontrun{
#' cl <- nwdraw_class("ego", map = TRUE, sectors = c("family", "friends", "study", "others"))
#' # ... students draw ...
#' maps <- nwdraw_collect(cl)               # a list of igraph objects, one per student
#' nwdraw_stop(cl)
#'
#' cl <- nwdraw_class("shared", title = "Who knows whom in this class?")
#' g <- nwdraw_collect(cl)                  # one igraph object; node attribute added_by
#' }
#' @export
nwdraw_class <- function(mode = c("ego", "shared"), title = NULL, map = (mode == "ego"), rings = 3,
                         sectors = c("family", "friends", "work", "others"), kinds = NULL, attributes = NULL,
                         directed = FALSE, colors = NULL, names = (mode == "shared"), identify = (mode == "shared"),
                         roster = NULL, port = NULL, host = NULL,
                         url = NULL, relay = NULL, browse = interactive(), poll = 1.5) {
  mode <- match.arg(mode)
  if (mode == "shared" && isTRUE(map)) stop("a shared network is drawn on a plain canvas: use map = FALSE", call. = FALSE)
  if (is.null(title)) title <- if (mode == "ego") "Draw your network" else "Draw our network"
  data <- page_data(NULL, directed, map, rings, sectors, kinds, attributes, colors)
  code <- paste(sample(c(LETTERS[-c(9, 15)], 2:9), 6, replace = TRUE), collapse = "")   # no I, O, 0, 1
  tt <- paste(sample(c(letters, 0:9), 24, replace = TRUE), collapse = "")
  tun <- NULL
  if (!is.null(relay)) {
    relay <- sub("/+$", "", relay)
    tun <- relay_open(relay)
    code <- tun$code
    url <- relay
  }
  listen <- if (is.null(relay)) "0.0.0.0" else "127.0.0.1"
  if (is.null(port)) port <- httpuv::randomPort(host = listen)
  if (is.null(url)) {
    if (is.null(host)) host <- lan_ip()
    url <- paste0("http://", host, ":", port, "/c/", code)
  } else url <- paste0(sub("/+$", "", url), "/c/", code)
  identify <- mode == "shared" && isTRUE(identify)
  if (!is.null(roster)) {
    roster <- unique(trimws(as.character(roster))); roster <- roster[nzchar(roster)]
    if (!identify) stop("roster needs mode = \"shared\" and identify = TRUE", call. = FALSE)
  }
  data$classmode <- list(mode = mode, code = code, poll = round(poll * 1000), names = isTRUE(names),
                         identify = identify, roster = if (length(roster)) I(roster) else NULL)
  student_page <- fill_template(data)

  cl <- new.env()
  cl$mode <- mode; cl$identify <- identify; cl$code <- code; cl$url <- url; cl$open <- TRUE; cl$started <- Sys.time()
  cl$students <- list()            # by student id: number, text, view, final, time
  cl$nodes <- list(); cl$ties <- list(); cl$v <- 0
  cl$kinds <- as.character(data$kinds); cl$directed <- isTRUE(as.logical(data$directed))
  cl$attrs <- as.character(data$attrs)
  cl$claimed <- list()              # node id -> student id (identify)

  teacher <- www_file("teacher.html")
  i <- grep("/*TEACHER_DATA*/", teacher, fixed = TRUE)
  td <- list(mode = mode, title = title, url = url, base = paste0("/t/", tt), map = as.integer(isTRUE(map)),
             names = isTRUE(names), identify = identify, directed = as.integer(cl$directed), colors = data$colors, qr = qr_svg(url))
  teacher[i] <- paste0("const T = ", script_json(td), ";")
  teacher_page <- paste(teacher, collapse = "\n")

  reply <- function(status, body = "", type = "application/json; charset=utf-8")
    list(status = status, headers = list("Content-Type" = type, "Cache-Control" = "no-store"), body = body)
  json <- function(x) reply(200L, as.character(jsonlite::toJSON(x, auto_unbox = TRUE, digits = NA, null = "null")))
  read_body <- function(req) {
    b <- req$rook.input$read()
    if (length(b) > 512 * 1024) return(NULL)
    s <- rawToChar(b); Encoding(s) <- "UTF-8"
    tryCatch(jsonlite::fromJSON(s, simplifyVector = FALSE), error = function(e) NULL)
  }
  student <- function(sid) {
    if (!is.character(sid) || length(sid) != 1 || !grepl("^[a-z0-9]{8,40}$", sid)) return(NULL)
    if (is.null(cl$students[[sid]])) {
      if (length(cl$students) >= 500) return(NULL)
      cl$students[[sid]] <- list(number = length(cl$students) + 1L, text = NULL, view = NULL, final = FALSE, time = Sys.time(),
                                 me = NULL, node = NULL)
    }
    cl$students[[sid]]
  }
  shared_state <- function() list(nodes = unname(lapply(cl$nodes, function(v) { v$student <- !is.null(cl$claimed[[v$id]]); v })),
                                   ties = unname(cl$ties))
  # a student says who they are: an existing person of that name (not yet taken) or a new one
  join <- function(sid, s, name) {
    name <- substr(trimws(gsub("[\t\r\n]+", " ", name)), 1, 60)
    if (!nzchar(name)) return(list(error = "Please give your name."))
    if (length(roster) && !(name %in% roster)) return(list(error = "Please choose your name from the list."))
    ids <- names(cl$nodes)
    hit <- ids[vapply(cl$nodes, function(v) tolower(v$name) == tolower(name), TRUE)]
    hit <- hit[!vapply(hit, function(i) !is.null(cl$claimed[[i]]) && cl$claimed[[i]] != sid, TRUE)]
    taken <- any(vapply(cl$nodes, function(v) tolower(v$name) == tolower(name), TRUE)) && !length(hit)
    if (taken) return(list(error = paste0(name, " is already taken. Add an initial, for example ", name, " K.")))
    if (length(hit)) id <- hit[1]
    else {
      if (length(cl$nodes) >= 2000) return(list(error = "The network is full."))
      id <- paste(sample(c(letters, 0:9), 10, replace = TRUE), collapse = "")
      a <- stats::runif(1, 0, 2 * pi); r <- 120 + stats::runif(1, 0, 160)
      cl$nodes[[id]] <- list(id = id, name = name, group = 1L, shape = 1L, x = 450 + r * cos(a), y = 400 + r * sin(a),
                             attrs = list(), by = s$number)
    }
    if (!is.null(s$node) && !identical(s$node, id)) cl$claimed[[s$node]] <- NULL
    cl$claimed[[id]] <- sid
    s$me <- cl$nodes[[id]]$name; s$node <- id; cl$students[[sid]] <- s
    cl$v <- cl$v + 1
    list(number = s$number, open = cl$open, me = s$me)
  }
  apply_op <- function(op, by) {
    if (!is.null(op$del)) {
      id <- as.character(op$del)
      if (!is.null(cl$claimed[[id]])) return()
      if (identical(op$what, "tie")) cl$ties[[id]] <- NULL
      else {
        cl$nodes[[id]] <- NULL
        drop <- vapply(cl$ties, function(t) identical(t$a, id) || identical(t$b, id), TRUE)
        if (length(drop)) cl$ties <- cl$ties[!drop]
      }
    } else if (!is.null(op$node)) {
      r <- op$node
      if (!is.character(r$id) || length(cl$nodes) >= 2000) return()
      old <- cl$nodes[[r$id]]
      name <- if (!is.null(cl$claimed[[r$id]]) && !is.null(old)) old$name else substr(as.character(r$name %||% ""), 1, 80)
      cl$nodes[[r$id]] <- list(id = r$id, name = name,
                               group = as.integer(r$group %||% 1), shape = as.integer(r$shape %||% 1),
                               x = as.numeric(r$x %||% 0), y = as.numeric(r$y %||% 0),
                               attrs = if (is.list(r$attrs)) r$attrs[names(r$attrs) %in% cl$attrs] else list(),
                               by = if (is.null(old)) by else old$by)
    } else if (!is.null(op$tie)) {
      r <- op$tie
      if (!is.character(r$id) || is.null(cl$nodes[[r$a %||% ""]]) || is.null(cl$nodes[[r$b %||% ""]]) || length(cl$ties) >= 10000) return()
      old <- cl$ties[[r$id]]
      kind <- as.integer(r$kind %||% 0)
      # two students drawing the same tie (same kind; in an undirected network in either direction): keep one
      same <- vapply(cl$ties, function(t) !identical(t$id, r$id) && t$kind == kind &&
                       ((t$a == r$a && t$b == r$b) || (!cl$directed && t$a == r$b && t$b == r$a)), TRUE)
      if (any(same)) return()
      cl$ties[[r$id]] <- list(id = r$id, a = r$a, b = r$b, value = as.numeric(r$value %||% 1), kind = as.integer(r$kind %||% 0),
                              by = if (is.null(old)) by else old$by)
    }
  }

  app <- list(call = function(req) {
    p <- req$PATH_INFO; m <- req$REQUEST_METHOD
    sp <- paste0("/c/", code); tp <- paste0("/t/", tt)
    if (m == "GET" && p == sp) return(reply(200L, student_page, "text/html; charset=utf-8"))
    if (m == "GET" && p == tp) return(reply(200L, teacher_page, "text/html; charset=utf-8"))
    if (m == "POST" && p == paste0(sp, "/draft") && mode == "ego") {
      b <- read_body(req); s <- student(b$sid)
      if (is.null(s)) return(reply(400L, "{}"))
      if (!is.null(b$text) && cl$open) {
        s$text <- as.character(b$text); s$view <- b$view; s$final <- isTRUE(b$final); s$time <- Sys.time()
        cl$students[[b$sid]] <- s
      }
      return(json(list(number = s$number, open = cl$open)))
    }
    if (m == "POST" && p == paste0(sp, "/join") && identify) {
      b <- read_body(req); s <- student(b$sid)
      if (is.null(s)) return(reply(400L, "{}"))
      if (is.null(b$name)) return(json(list(number = s$number, open = cl$open, me = s$me)))
      if (!cl$open) return(json(list(error = "Entries are closed.", open = FALSE)))
      return(json(join(b$sid, s, as.character(b$name))))
    }
    if (m == "POST" && p == paste0(sp, "/sync") && mode == "shared") {
      b <- read_body(req); s <- student(b$sid)
      if (is.null(s)) return(reply(400L, "{}"))
      if (cl$open && length(b$ops)) {
        for (op in b$ops) apply_op(op, s$number)
        cl$v <- cl$v + 1
        s$time <- Sys.time(); cl$students[[b$sid]] <- s
      }
      if (identify && is.null(s$me)) return(json(list(number = s$number, open = cl$open)))
      out <- list(number = s$number, open = cl$open, v = cl$v, me = s$me)
      if (!identical(as.numeric(b$since), cl$v)) out$state <- shared_state()
      return(json(out))
    }
    if (m == "GET" && p == paste0(tp, "/state")) {
      st <- lapply(unname(cl$students), function(s) list(number = s$number, final = s$final, view = s$view))
      return(json(list(open = cl$open, students = st, shared = shared_state())))
    }
    if (m == "POST" && p %in% paste0(tp, c("/close", "/open"))) {
      cl$open <- endsWith(p, "/open")
      return(json(list(open = cl$open)))
    }
    reply(404L, "{}")
  })
  cl$server <- httpuv::startServer(listen, port, app)
  if (!is.null(tun)) relay_start(cl, app, relay, tun)
  cl$teacher <- paste0("http://127.0.0.1:", port, "/t/", tt)
  class(cl) <- "nwdraw_class"
  if (is.function(browse)) browse(cl$teacher) else if (isTRUE(browse)) utils::browseURL(cl$teacher)
  print(cl)
  invisible(cl)
}

`%||%` <- function(a, b) if (is.null(a)) b else a

#' @export
print.nwdraw_class <- function(x, ...) {
  n <- length(x$students)
  cat("nwdraw class (", x$mode, "), ", if (x$open) "open" else "closed", "\n", sep = "")
  cat("  students open:   ", x$url, "\n", sep = "")
  cat("  your screen:     ", x$teacher, "\n", sep = "")
  if (x$mode == "ego") cat("  ", n, " drawing, ", sum(vapply(x$students, function(s) isTRUE(s$final), TRUE)), " sent\n", sep = "")
  else cat("  ", n, " drawing; ", length(x$nodes), " nodes, ", length(x$ties), " ties\n", sep = "")
  invisible(x)
}

#' Get the drawings of a class
#'
#' @param cl the object returned by \code{nwdraw_class()}
#' @param sent_only ego mode: only the drawings that were sent (otherwise also the drafts)
#' @return ego mode: a named list of igraph objects (names \code{"#1"}, \code{"#2"}, ...; graph attribute
#'   \code{sent}). Shared mode: one igraph object; node attribute \code{added_by} (the number of the student).
#' @export
nwdraw_collect <- function(cl, sent_only = FALSE) {
  stopifnot(inherits(cl, "nwdraw_class"))
  if (cl$mode == "ego") {
    s <- cl$students[vapply(cl$students, function(s) !is.null(s$text) && (!sent_only || isTRUE(s$final)), TRUE)]
    s <- s[order(vapply(s, function(z) z$number, 1L))]
    out <- lapply(s, function(z) {
      g <- tryCatch(parse_nwdraw(strsplit(z$text, "\n", fixed = TRUE)[[1]]), error = function(e) NULL)
      if (!is.null(g)) { igraph::graph_attr(g, "sent") <- isTRUE(z$final); igraph::graph_attr(g, "student") <- z$number }
      g
    })
    names(out) <- paste0("#", vapply(s, function(z) z$number, 1L))
    return(Filter(Negate(is.null), out))
  }
  nd <- unname(cl$nodes); td <- unname(cl$ties)
  nm <- vapply(nd, function(v) if (nzchar(v$name)) v$name else v$id, "")
  nm <- make.unique(nm, sep = "_")
  ids <- vapply(nd, function(v) v$id, "")
  vert <- data.frame(name = nm, group = vapply(nd, function(v) v$group, 1L),
                     shape = SHAPES[pmin(pmax(vapply(nd, function(v) v$shape, 1L), 1L), 4L)],
                     x = vapply(nd, function(v) v$x, 1), y = 800 - vapply(nd, function(v) v$y, 1),
                     added_by = vapply(nd, function(v) as.integer(v$by %||% NA), 1L), stringsAsFactors = FALSE)
  if (isTRUE(cl$identify)) {
    vert$student <- ids %in% names(cl$claimed)
    who <- vapply(cl$students, function(s) s$me %||% NA_character_, "")
    num <- vapply(cl$students, function(s) s$number, 1L)
    vert$added_by <- unname(who[match(vert$added_by, num)])
  }
  for (a in cl$attrs) vert[[a]] <- vapply(nd, function(v) as.character(v$attrs[[a]] %||% NA), "")
  ed <- data.frame(from = nm[match(vapply(td, function(t) t$a, ""), ids)], to = nm[match(vapply(td, function(t) t$b, ""), ids)],
                   weight = vapply(td, function(t) t$value, 1),
                   kind = vapply(td, function(t) if (t$kind > 0 && t$kind <= length(cl$kinds)) cl$kinds[t$kind] else NA_character_, ""),
                   added_by = vapply(td, function(t) as.integer(t$by %||% NA), 1L), stringsAsFactors = FALSE)
  if (isTRUE(cl$identify)) ed$added_by <- unname(who[match(ed$added_by, num)])
  if (!nrow(vert)) vert <- data.frame(name = character(0))
  igraph::graph_from_data_frame(ed, directed = cl$directed, vertices = vert)
}

#' @rdname nwdraw_collect
#' @export
nwdraw_close <- function(cl) { cl$open <- FALSE; invisible(cl) }

#' @rdname nwdraw_collect
#' @export
nwdraw_reopen <- function(cl) { cl$open <- TRUE; invisible(cl) }

#' @rdname nwdraw_collect
#' @export
nwdraw_stop <- function(cl) {
  if (!is.null(cl$server)) { httpuv::stopServer(cl$server); cl$server <- NULL }
  if (!is.null(cl$tunnel)) relay_close(cl$tunnel)
  invisible(cl)
}

# the address of this computer in the local network
lan_ip <- function() {
  try_cmd <- function(cmd, args) tryCatch(suppressWarnings(system2(cmd, args, stdout = TRUE, stderr = FALSE)), error = function(e) character(0))
  ok <- function(x) x[grepl("^(10|172\\.(1[6-9]|2[0-9]|3[01])|192\\.168)\\.", x)]
  sys <- Sys.info()[["sysname"]]
  ip <- character(0)
  if (sys == "Darwin") for (i in c("en0", "en1", "en2")) { ip <- ok(try_cmd("ipconfig", c("getifaddr", i))); if (length(ip)) break }
  else if (sys == "Windows") {
    out <- try_cmd("ipconfig", character(0))
    ip <- ok(trimws(sub(".*:", "", out[grepl("IPv4", out)])))
  } else ip <- ok(strsplit(paste(try_cmd("hostname", "-I"), collapse = " "), " +")[[1]])
  if (!length(ip)) {
    warning("the address of this computer in the local network was not found; give it as host = ", call. = FALSE)
    return("127.0.0.1")
  }
  ip[1]
}

# the QR code of the address as SVG
qr_svg <- function(url) {
  q <- qrcode::qr_code(url, ecl = "M")
  m <- unclass(q); n <- nrow(m); b <- 4
  cells <- which(m, arr.ind = TRUE)
  d <- paste0("M", cells[, 2] - 1 + b, ",", cells[, 1] - 1 + b, "h1v1h-1z", collapse = "")
  sprintf('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" shape-rendering="crispEdges"><rect width="100%%" height="100%%" fill="#fff"/><path d="%s" fill="#000"/></svg>', n + 2 * b, n + 2 * b, d)
}

# ---------------------------------------------------------------- the relay: R polls it for student requests
relay_post <- function(url, body, headers = list(), timeout = 15) {
  h <- curl::new_handle()
  curl::handle_setopt(h, post = TRUE, postfields = body, timeout = timeout, connecttimeout = 10)
  do.call(curl::handle_setheaders, c(list(h, "Content-Type" = "application/json"), headers))
  curl::curl_fetch_memory(url, handle = h)
}

relay_open <- function(relay) {
  r <- tryCatch(relay_post(paste0(relay, "/_tunnel/open"), "{}"), error = function(e) stop("the relay ", relay, " cannot be reached: ", conditionMessage(e), call. = FALSE))
  if (r$status_code != 200) stop("the relay ", relay, " answered ", r$status_code, call. = FALSE)
  jsonlite::fromJSON(rawToChar(r$content))
}

relay_start <- function(cl, app, relay, tun) {
  rl <- new.env()
  rl$base <- relay; rl$code <- tun$code; rl$secret <- tun$secret; rl$outbox <- list(); rl$stop <- FALSE
  rl$pool <- curl::new_pool(); rl$fails <- 0
  cl$tunnel <- rl
  hdr <- list("X-Tunnel-Code" = tun$code, "X-Tunnel-Secret" = tun$secret)
  handle <- function(r) {
    body <- if (is.null(r$body)) "" else enc2utf8(as.character(r$body))
    req <- list(REQUEST_METHOD = r$method, PATH_INFO = r$path, QUERY_STRING = r$query %||% "",
                rook.input = list(read = function(...) charToRaw(body)))
    res <- tryCatch(app$call(req), error = function(e) list(status = 500L, headers = list("Content-Type" = "text/plain"), body = "error"))
    list(id = r$id, status = res$status, type = res$headers[["Content-Type"]] %||% "text/plain", body = paste(res$body, collapse = ""))
  }
  poll <- function() {
    if (rl$stop) return()
    sent <- rl$outbox; rl$outbox <- list()
    h <- curl::new_handle()
    curl::handle_setopt(h, post = TRUE, timeout = 40, connecttimeout = 10,
                        postfields = as.character(jsonlite::toJSON(list(responses = sent), auto_unbox = TRUE, null = "null")))
    do.call(curl::handle_setheaders, c(list(h, "Content-Type" = "application/json"), hdr))
    curl::curl_fetch_multi(paste0(rl$base, "/_tunnel/poll"), pool = rl$pool, handle = h,
      done = function(res) {
        if (res$status_code == 404) { rl$stop <- TRUE; warning("the relay closed the class (R was busy for too long?)", call. = FALSE); return() }
        if (res$status_code != 200) { rl$outbox <- c(sent, rl$outbox); rl$fails <- rl$fails + 1; later::later(poll, 2); return() }
        rl$fails <- 0
        rq <- jsonlite::fromJSON(rawToChar(res$content), simplifyVector = FALSE)$requests
        for (r in rq) rl$outbox[[length(rl$outbox) + 1]] <- handle(r)
        later::later(poll, 0)
      },
      fail = function(msg) { rl$outbox <- c(sent, rl$outbox); rl$fails <- rl$fails + 1; later::later(poll, 2) })
  }
  pump <- function() {
    if (rl$stop) return()
    curl::multi_run(timeout = 0, poll = TRUE, pool = rl$pool)
    later::later(pump, 0.03)
  }
  poll(); pump()
  invisible(rl)
}

relay_close <- function(rl) {
  rl$stop <- TRUE
  try(relay_post(paste0(rl$base, "/_tunnel/close"), "{}", list("X-Tunnel-Code" = rl$code, "X-Tunnel-Secret" = rl$secret), timeout = 5), silent = TRUE)
}
