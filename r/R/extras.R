# Autosave, questions about people, and what your screen can add to the network.

# ---- autosave: the session is written to a file shortly after something changed
NOT_SAVED <- c("server", "app", "tunnel", "workspace", "key", "saving", "source")
save_now <- function(cl) {
  if (is.null(cl$file)) return(invisible(FALSE))
  ok <- tryCatch({
    tmp <- paste0(cl$file, ".tmp")
    saveRDS(mget(setdiff(ls(cl, all.names = TRUE), NOT_SAVED), envir = cl), tmp)
    file.rename(tmp, cl$file)
  }, error = function(e) FALSE, warning = function(w) FALSE)
  if (!isTRUE(ok)) warning("the session could not be saved to ", cl$file, call. = FALSE)
  invisible(isTRUE(ok))
}
save_soon <- function(cl) {
  if (is.null(cl$file) || isTRUE(cl$saving)) return(invisible())
  cl$saving <- TRUE
  later::later(function() { cl$saving <- FALSE; save_now(cl) }, 1)
  invisible()
}

#' Open a saved session
#'
#' While a session runs, what was entered is saved to a file (argument \code{autosave} of \code{knotly_session()}). The
#' file holds the names and answers, so treat it like your data.
#'
#' @param file the file
#' @return the session, closed and without a server: \code{knotly_collect()} and \code{knotly_css()} work on it
#' @export
knotly_load <- function(file) {
  if (grepl("\\.json$", file)) {
    cl <- read_result(file)
    cl$open <- FALSE; class(cl) <- "knotly_session"
    return(cl)
  }
  cl <- list2env(readRDS(file), envir = new.env())
  cl$open <- FALSE; cl$file <- NULL; cl$relay <- NULL; cl$workspace <- parent.frame()
  cl$source <- normalizePath(file)          # knotly_remove() writes it back
  class(cl) <- "knotly_session"
  cl
}

# ---- questions about the person
check_about <- function(about) {
  if (is.null(about)) return(list())
  if (!is.list(about)) about <- as.list(about)
  n <- names(about)
  if (is.null(n) || any(!nzchar(n)) || anyDuplicated(n) || any(n %in% c("name", "x", "y", "answered", "done", "code", "consented_at", "joined_at", "answered_at")))
    stop("about must be a list with a different name for every question", call. = FALSE)
  lapply(stats::setNames(n, n), function(k) {
    ch <- unique(trimws(as.character(about[[k]]))); ch <- ch[nzchar(ch)]
    if (length(ch) == 1) stop("about: give two or more choices for ", k, ", or \"\" for free text", call. = FALSE)
    ch
  })
}
clean_about <- function(cl, about) {
  out <- list()
  for (k in names(cl$about)) {
    v <- substr(trimws(as.character(unlist(about[[k]]) %||% "")), 1, 60)
    if (length(v) == 1 && nzchar(v) && (!length(cl$about[[k]]) || v %in% cl$about[[k]])) out[[k]] <- v
  }
  out
}

# what a participant said about one person they chose: only the listed questions and choices
clean_tie_about <- function(cl, tq) {
  out <- list()
  if (!is.list(tq)) return(out)
  for (k in names(cl$tie_about)) {
    v <- substr(trimws(as.character(unlist(tq[[k]]) %||% "")), 1, 60)
    if (length(v) == 1 && nzchar(v) && v %in% cl$tie_about[[k]]) out[[k]] <- v
  }
  out
}

# ---- the order in which ties appeared, for the replay
tie_key <- function(t) paste(t$a, t$b, t$kind)
stamp <- function(cl) {
  ties <- if (isTRUE(cl$list_mode)) roster_ties(cl) else unname(cl$ties)
  for (k in setdiff(vapply(ties, tie_key, ""), names(cl$first))) cl$first[[k]] <- length(cl$first) + 1L
}

# the ties others believe in, in the form of the screen: kind 1 if also reported by those involved, else 4
consensus_ties <- function(cl) {
  e <- igraph::as_data_frame(knotly_css(cl)$consensus)
  said <- vapply(roster_ties(cl), function(t) paste(t$a, t$b), "")
  lapply(seq_len(nrow(e)), function(i) {
    a <- roster_id(cl, e$from[i]); b <- roster_id(cl, e$to[i])
    list(a = a, b = b, kind = if (paste(a, b) %in% said) 1L else 4L)
  })
}
# what the screen needs besides the network: answers about people, groups, the order of the ties
decorate <- function(cl, shared, groups = FALSE) {
  ids <- vapply(shared$nodes, function(v) v$id, "")
  if (length(cl$about)) shared$nodes <- lapply(shared$nodes, function(v) { v$about <- cl$reports[[v$id]]$about; v })
  if (groups && length(ids)) {                          # communities (Louvain); 0: in no group
    from <- vapply(shared$ties, function(t) match(t$a, ids), 1L); to <- vapply(shared$ties, function(t) match(t$b, ids), 1L)
    g <- igraph::make_empty_graph(length(ids), directed = FALSE)
    if (length(from)) g <- igraph::simplify(igraph::add_edges(g, c(rbind(from, to))[rep(!(is.na(from) | is.na(to)), each = 2)]))
    m <- as.integer(igraph::membership(igraph::cluster_louvain(g)))
    size <- tabulate(m)
    rank <- integer(length(size)); big <- which(size > 1); rank[big[order(-size[big])]] <- seq_along(big)
    shared$nodes <- Map(function(v, k) { v$grp <- rank[k]; v }, shared$nodes, m)
  }
  shared$ties <- lapply(shared$ties, function(t) { t$t <- cl$first[[tie_key(t)]] %||% 0L; t })
  shared
}
