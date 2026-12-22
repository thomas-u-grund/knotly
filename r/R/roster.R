# Session mode with a roster: everybody on the list is a node from the start; a participant picks their name and marks,
# for each person, a tie from them ("out") and a tie to them ("in"). Phones ask for nothing: they send when
# something was marked. R decides who reports: the name claimed by the phone, never what the phone says.

roster_setup <- function(cl, roster, shuffle = FALSE) {
  n <- length(roster)
  if (n <= 30) {                                      # a circle; a grid for larger sessions
    a <- 2 * pi * (seq_len(n) - 1) / n; r <- max(150, 14 * n)
    x <- 450 + r * sin(a); y <- 400 - r * cos(a)
  } else {
    k <- ceiling(sqrt(n)); i <- seq_len(n) - 1
    x <- 100 + 80 * (i %% k); y <- 100 + 80 * (i %/% k)
  }
  if (shuffle) { s <- sample.int(n); x <- x[s]; y <- y[s] }     # places must not give names away
  ids <- paste0("p", seq_len(n))
  cl$nodes <- stats::setNames(lapply(seq_len(n), function(i)
    list(id = ids[i], name = roster[i], group = 1L, shape = 1L, x = x[i], y = y[i])), ids)
  cl$reports <- list()             # by node id: ties (other, dir, kind) and done
  cl$aside <- list()               # reports taken away by a release, by name; never deleted
}

roster_id <- function(cl, name) {
  i <- which(vapply(cl$nodes, function(v) identical(v$name, name), TRUE))
  if (length(i)) names(cl$nodes)[i[1]] else NULL
}
held_by <- function(cl, sid) {
  i <- which(vapply(cl$claimed, identical, TRUE, sid))
  if (length(i)) names(cl$claimed)[i[1]] else NULL
}

# a time in UTC, as text; NA if there is none
iso <- function(t) if (length(t)) format(as.POSIXct(t, origin = "1970-01-01", tz = "UTC"), "%Y-%m-%dT%H:%M:%SZ") else NA_character_

# all reported ties: one row per from, to and kind, with who reported it
roster_ties <- function(cl) {
  rows <- list()
  for (id in names(cl$reports)) for (t in cl$reports[[id]]$ties) {
    out <- t$dir == "out"
    from <- if (out) id else t$other; to <- if (out) t$other else id
    key <- paste(from, to, t$kind)
    r <- rows[[key]] %||% list(a = from, b = to, kind = t$kind, by_sender = FALSE, by_receiver = FALSE)
    if (out) {
      r$by_sender <- TRUE; r$tq <- t$tq
      if (length(cl$tie_about)) {            # the first question gives the width of the line on your screen, and the weight
        v <- match(t$tq[[names(cl$tie_about)[1]]] %||% NA_character_, cl$tie_about[[1]])
        if (!is.na(v)) r$value <- v
      }
    } else r$by_receiver <- TRUE
    rows[[key]] <- r
  }
  unname(rows)
}

# personal codes: made here (no letters that look alike), or given by the instructor
make_codes <- function(codes, roster) {
  if (isTRUE(codes)) {
    chars <- c(LETTERS[-c(9, 12, 15)], 2:9)
    repeat { x <- vapply(roster, function(n) rand_chars(5L, chars), ""); if (!anyDuplicated(x)) break }
  } else {
    if (is.null(names(codes)) || !all(roster %in% names(codes))) stop("codes must give a code for every name of the roster (name = code)", call. = FALSE)
    x <- toupper(trimws(as.character(codes[roster])))
    if (anyNA(x) || any(!nzchar(x)) || anyDuplicated(x)) stop("every name needs its own code, not empty", call. = FALSE)
  }
  stats::setNames(x, roster)
}

#' The personal codes of a session
#'
#' @param cl the object returned by \code{knotly_session(..., codes = TRUE)}
#' @return a data frame with the columns \code{name} and \code{code}, to hand out to the participants
#' @export
knotly_codes <- function(cl) {
  stopifnot(inherits(cl, "knotly_session"), !is.null(cl$codes))
  data.frame(name = names(cl$codes), code = unname(cl$codes))
}

# ---- people who are not on the roster, added by a participant (guests)
fold <- function(x) chartr("àáâãäåçèéêëìíîïñòóôõöùúûüýÿāăąćĉċčďēĕėęěĝğġģĥĩīĭįĵķĺļľńņňōŏőŕŗřśŝşšţťũūŭůűųŵŷźżž", "aaaaaaceeeeiiiinooooouuuuyyaaaccccdeeeeegggghiiiijklllnnnooorrrssssttuuuuuuwyzzz", tolower(x))
guest_ids <- function(cl) names(cl$nodes)[vapply(cl$nodes, function(v) isTRUE(v$guest), TRUE)]
guest_info <- function(cl, id) {
  if (!isTRUE(cl$guests > 0L)) return(NULL)
  gi <- guest_ids(cl)
  mine <- sum(vapply(cl$nodes[gi], function(v) identical(v$by, id), TRUE))
  list(guests = I(unname(vapply(cl$nodes[gi], function(v) v$name, ""))), guestsLeft = max(0L, cl$guests - as.integer(mine)))
}
roster_guest <- function(cl, sid, name) {
  err <- function(m, id = NULL) c(list(open = cl$open, error = m), if (!is.null(id)) guest_info(cl, id))
  id <- held_by(cl, sid)
  if (!isTRUE(cl$guests > 0L)) return(err("Adding people is not used in this session."))
  if (is.null(id)) return(err("Say who you are first."))
  if (!cl$open) return(err("Entries are closed."))
  nm <- if (is.character(name) && length(name) == 1L && !is.na(name)) substr(trimws(gsub("\\s+", " ", gsub("[[:cntrl:]]+", " ", name))), 1L, 60L) else ""
  if (!nzchar(nm)) return(err("Please type a name."))
  same <- which(vapply(cl$nodes, function(v) identical(fold(v$name), fold(nm)), TRUE))
  if (length(same)) return(c(list(open = cl$open, ok = TRUE, existing = cl$nodes[[same[1]]]$name), guest_info(cl, id)))
  if (length(guest_ids(cl)) >= 500L) return(err("No more people can be added.", id))
  if (guest_info(cl, id)$guestsLeft < 1L) return(err(paste0("You have added as many people as you can (", cl$guests, ")."), id))
  n <- 1L
  while (!is.null(cl$nodes[[paste0("g", n)]])) n <- n + 1L
  gid <- paste0("g", n)
  me <- cl$nodes[[id]]
  xs <- vapply(cl$nodes, function(v) v$x, 1); ys <- vapply(cl$nodes, function(v) v$y, 1)
  if (identical(cl$show, "names")) { a <- stats::runif(1) * 2 * pi; x <- me$x + 60 * cos(a); y <- me$y + 60 * sin(a) }       # next to who added them
  else { x <- min(xs) + stats::runif(1) * (max(xs) - min(xs) + 1); y <- min(ys) + stats::runif(1) * (max(ys) - min(ys) + 1) }   # a place must not say who added them
  cl$nodes[[gid]] <- list(id = gid, name = nm, group = 1L, shape = 1L, x = x, y = y, guest = TRUE, by = id)
  cl$v <- cl$v + 1
  c(list(open = cl$open, ok = TRUE, name = nm), guest_info(cl, id))
}
# the teacher joins a guest to another person (into = NULL: drops the guest and the ties to them)
roster_guest_merge <- function(cl, name, into = NULL) {
  f <- roster_id(cl, name)
  t <- if (is.null(into)) NULL else roster_id(cl, into)
  if (is.null(f) || !isTRUE(cl$nodes[[f]]$guest) || (!is.null(into) && (is.null(t) || identical(t, f)))) return(FALSE)
  fix <- function(r, owner) {
    seen <- character(); ties <- list()
    for (x in r$ties) {
      if (identical(x$other, f)) { if (is.null(t)) next; x$other <- t }
      if (identical(x$other, owner)) next
      k <- paste(x$other, x$dir, x$kind)
      if (k %in% seen) next
      seen <- c(seen, k); ties[[length(ties) + 1L]] <- x
    }
    r$ties <- ties
    r
  }
  for (id in names(cl$reports)) cl$reports[[id]] <- fix(cl$reports[[id]], id)
  for (nm in names(cl$aside)) { oid <- roster_id(cl, nm); cl$aside[[nm]] <- lapply(cl$aside[[nm]], fix, owner = oid) }
  if (!is.null(t)) for (g in guest_ids(cl)) if (identical(cl$nodes[[g]]$by, f)) cl$nodes[[g]]$by <- t
  cl$nodes[[f]] <- NULL
  cl$v <- cl$v + 1
  TRUE
}
guest_rows <- function(cl) lapply(guest_ids(cl), function(i) {
  by <- cl$nodes[[cl$nodes[[i]]$by]]
  list(name = cl$nodes[[i]]$name, by = if (is.null(by)) "" else by$name,
       ties = sum(vapply(cl$reports, function(r) sum(vapply(r$ties, function(x) identical(x$other, i), TRUE)), 1L)))
})

roster_join <- function(cl, sid, name, code = NULL) {
  everyone <- I(unname(vapply(cl$nodes[setdiff(names(cl$nodes), guest_ids(cl))], function(v) v$name, "")))       # only now, after the PIN; guests are not names to claim
  id <- held_by(cl, sid)
  taken <- function() I(unname(vapply(cl$nodes[setdiff(names(cl$claimed), held_by(cl, sid))], function(v) v$name, "")))
  state <- function(id) {
    r <- cl$reports[[id]]
    nm <- function(i) cl$nodes[[i]]$name
    c(list(open = cl$open, roster = everyone, me = nm(id), done = isTRUE(r$done), about = r$about,
         ties = lapply(r$ties, function(t) c(list(other = nm(t$other), dir = t$dir, kind = t$kind), if (length(t$tq)) list(tq = t$tq))),
         css = lapply(r$css, function(t) list(from = nm(t$from), to = nm(t$to), kind = t$kind)),
         unsure = I(unname(vapply(r$unsure, nm, ""))),
         subset = if (identical(cl$css, "random")) I(unname(vapply(css_subset(cl, id), nm, "")))),
      if (has_avatars(cl)) avatar_info(cl, sid), guest_info(cl, id))
  }
  if (!is.null(id)) return(state(id))                 # one phone, one name, until you release it
  # with personal codes nobody sees the list without one
  hide <- function(x) { if (!is.null(cl$codes)) { x$roster <- NULL; x$taken <- NULL; x$code <- TRUE }; x }
  given <- toupper(trimws(one_str(code, 200L)))
  if (!is.null(name) && !(is.character(name) && length(name) == 1L && !is.na(name))) name <- ""
  asked <- !is.null(name)
  if (!asked && !(!is.null(cl$codes) && any(nzchar(given)))) return(hide(list(open = cl$open, roster = everyone, taken = taken())))
  if (!cl$open) return(hide(list(open = FALSE, error = "Entries are closed.", taken = taken())))
  id <- if (asked) roster_id(cl, as.character(name))
  if (!is.null(cl$codes)) {                           # the code says who it is
    owner <- if (any(nzchar(given))) names(cl$codes)[match(given[1], cl$codes)] else NA_character_
    if (is.na(owner) && too_many(cl, sid)) return(hide(list(open = cl$open, error = "Too many wrong tries. Wait a minute.")))
    if (is.na(owner) || (asked && !identical(owner, as.character(name)))) {
      if (any(nzchar(given))) wrong_try(cl, sid)
      return(hide(list(open = cl$open, error = if (any(nzchar(given))) "That code is not right.")))
    }
    id <- roster_id(cl, owner)
  }
  if (!is.null(id) && isTRUE(cl$nodes[[id]]$guest)) id <- NULL      # an added person is not a name to claim
  if (is.null(id)) return(list(open = cl$open, error = "Please choose your name from the list.", taken = taken()))
  if (!is.null(cl$claimed[[id]]))
    return(hide(list(open = cl$open, error = paste0(cl$nodes[[id]]$name, " is already taken. If that is you, tell your teacher."), taken = taken())))
  cl$claimed[[id]] <- sid
  cl$joined[[id]] <- as.numeric(Sys.time())
  state(id)
}

# a phone sends all its ties each time, so a lost or repeated request does no harm
roster_report <- function(cl, sid, ties, done, css = NULL, unsure = NULL, about = NULL) {
  id <- held_by(cl, sid)
  if (is.null(id)) return(list(open = cl$open, released = TRUE))
  if (!cl$open) return(list(open = FALSE))
  clean <- lapply(utils::head(rows(ties), 4000), function(t) {
    other <- roster_id(cl, one_str(t$other, 200L))
    kind <- kind_of(t$kind)
    dir <- one_str(t$dir, 10L)
    # one label: only ties from the participant (in a full css drawing arrows towards them are drawn too)
    dirs <- if (isTRUE(cl$one_way) && !identical(cl$css, "full")) "out" else c("out", "in")
    if (is.null(other) || identical(other, id) || !(dir %in% dirs)) return(NULL)
    if (length(kind) != 1 || is.na(kind) || kind < 0 || kind > length(cl$kinds)) return(NULL)
    list(other = other, dir = dir, kind = kind, tq = if (dir == "out") clean_tie_about(cl, t$tq))
  })
  keep <- unique(Filter(Negate(is.null), clean))
  if (isTRUE(cl$max_ties > 0L)) {        # at most max_ties people for each question and direction: the first ones stay
    seen <- list()
    keep <- Filter(function(t) { k <- paste(t$kind, t$dir); seen[[k]] <<- (if (is.null(seen[[k]])) 0L else seen[[k]]) + 1L; seen[[k]] <= cl$max_ties }, keep)
  }
  r <- list(ties = keep, done = isTRUE(done), at = as.numeric(Sys.time()))
  if (!is.null(cl$css)) {
    r$css <- clean_css(cl, id, r$ties, rows(css))
    r$unsure <- unlist(lapply(utils::head(if (is.list(unsure)) unsure else list(), 2000), function(n) roster_id(cl, one_str(n, 200L))))
  }
  if (length(cl$about)) r$about <- clean_about(cl, if (is.list(about)) about else list())
  cl$reports[[id]] <- r
  c(list(open = cl$open), guest_info(cl, id))
}

# what a phone sees when the teacher has shown the result: the picture of the whole network, once, on request.
# Names only as the screen shows them; the order of the people says nothing (sorted by place).
roster_view <- function(cl, sid) {
  id <- held_by(cl, sid)
  if (is.null(id) || !isTRUE(cl$reveal)) return(list(wait = TRUE))
  nodes <- unname(lapply(cl$nodes, function(v) with_avatar(cl, v)))
  o <- order(vapply(nodes, function(v) v$x, 1), vapply(nodes, function(v) v$y, 1))
  nodes <- nodes[o]
  ids <- vapply(nodes, function(v) v$id, "")
  list(wait = FALSE,
       nodes = lapply(nodes, function(v) c(list(x = v$x, y = v$y, name = if (cl$show == "names") v$name else "", me = identical(v$id, id)),
                                           if (!is.null(v$avatar)) list(avatar = v$avatar, avatar_colour = v$avatar_colour))),
       ties = lapply(roster_ties(cl), function(t) list(a = match(t$a, ids) - 1L, b = match(t$b, ids) - 1L)))
}

roster_status <- function(cl) lapply(unname(cl$nodes[setdiff(names(cl$nodes), guest_ids(cl))]), function(v)
  list(name = v$name, claimed = !is.null(cl$claimed[[v$id]]), done = isTRUE(cl$reports[[v$id]]$done),
       aside = length(cl$aside[[v$name]]) > 0))

#' Release or restore a name in a session with a roster
#'
#' A name can be held by one phone only. Release it when the wrong person took it, or when a participant changes phones.
#'
#' @param cl the object returned by \code{knotly_session()} with a \code{roster}
#' @param name the name on the roster
#' @param keep keep what was entered under this name (the same person, another phone); otherwise it is set
#'   aside: it is left out of the results but can be restored
#' @return \code{cl}, invisibly
#' @export
knotly_release <- function(cl, name, keep = FALSE) {
  stopifnot(inherits(cl, "knotly_session"), isTRUE(cl$list_mode))
  only_in_r(cl)
  id <- roster_id(cl, name)
  if (is.null(id)) stop(name, " is not on the roster", call. = FALSE)
  cl$claimed[[id]] <- NULL
  cl$joined[[id]] <- NULL
  cl$avatars[[id]] <- NULL
  on.exit(save_soon(cl))
  if (!keep && !is.null(cl$reports[[id]])) {
    cl$aside[[name]] <- c(cl$aside[[name]], list(cl$reports[[id]]))
    cl$reports[[id]] <- NULL
  }
  invisible(cl)
}

#' @rdname knotly_release
#' @export
knotly_restore <- function(cl, name) {
  stopifnot(inherits(cl, "knotly_session"), isTRUE(cl$list_mode))
  id <- roster_id(cl, name)
  if (is.null(id) || !length(cl$aside[[name]])) stop("nothing is set aside for ", name, call. = FALSE)
  n <- length(cl$aside[[name]])
  back <- cl$aside[[name]][[n]]
  cl$aside[[name]] <- c(cl$aside[[name]][-n], if (!is.null(cl$reports[[id]])) list(cl$reports[[id]]))
  cl$reports[[id]] <- back
  save_soon(cl)
  invisible(cl)
}

roster_collect <- function(cl) {
  nm <- vapply(cl$nodes, function(v) v$name, "")
  vert <- data.frame(name = unname(nm),
                     x = unname(vapply(cl$nodes, function(v) v$x, 1)), y = unname(800 - vapply(cl$nodes, function(v) v$y, 1)),
                     answered = names(cl$nodes) %in% names(cl$reports),
                     done = unname(vapply(names(cl$nodes), function(i) isTRUE(cl$reports[[i]]$done), TRUE)))
  vert$consented_at <- unname(vapply(names(cl$nodes), function(i) { s <- cl$claimed[[i]]; iso(if (!is.null(s)) cl$consented[[s]]) }, ""))
  vert$joined_at <- unname(vapply(names(cl$nodes), function(i) iso(cl$joined[[i]]), ""))
  vert$answered_at <- unname(vapply(names(cl$nodes), function(i) iso(cl$reports[[i]]$at), ""))
  if (has_avatars(cl)) {
    vert$avatar <- unname(vapply(names(cl$nodes), function(i) cl$avatars[[i]]$a %||% NA_character_, ""))
    vert$avatar_colour <- unname(vapply(names(cl$nodes), function(i) as.integer(cl$avatars[[i]]$k %||% NA_integer_), 1L))
  }
  for (k in names(cl$about)) vert[[k]] <- unname(vapply(names(cl$nodes), function(i) cl$reports[[i]]$about[[k]] %||% NA_character_, ""))
  if (isTRUE(cl$guests > 0L)) {
    vert$guest <- unname(vapply(cl$nodes, function(v) isTRUE(v$guest), TRUE))
    vert$added_by <- unname(vapply(cl$nodes, function(v) if (isTRUE(v$guest) && !is.null(cl$nodes[[v$by]])) cl$nodes[[v$by]]$name else NA_character_, ""))
  }
  td <- roster_ties(cl)
  ed <- data.frame(from = unname(nm[vapply(td, function(t) t$a, "")]), to = unname(nm[vapply(td, function(t) t$b, "")]),
                   kind = vapply(td, function(t) if (t$kind > 0) cl$kinds[t$kind] else NA_character_, ""),
                   by_sender = vapply(td, function(t) t$by_sender, TRUE),
                   by_receiver = vapply(td, function(t) t$by_receiver, TRUE))
  for (k in names(cl$tie_about)) {
    ans <- vapply(td, function(t) t$tq[[k]] %||% NA_character_, "")
    ed[[k]] <- ans
    ed[[paste0(k, "_n")]] <- match(ans, cl$tie_about[[k]])
  }
  igraph::graph_from_data_frame(ed, directed = TRUE, vertices = vert)
}
