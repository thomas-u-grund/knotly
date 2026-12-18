#' Data protection: only those who took part, IDs instead of names, removing a person
#'
#' \code{knotly_consenters()} keeps only the people who took part (they agreed, if you asked for consent, or
#' answered), and the ties among them. Ties with anybody else are dropped, including what others said about them.
#'
#' \code{knotly_pseudonymise()} replaces names with random IDs and writes the list that links the two to a file of its
#' own. Store that file apart from the data. It also removes the times, and answers in free text, which can identify
#' people. Answers to questions with choices stay: in a small group they can still identify somebody.
#'
#' \code{knotly_remove()} removes a person and every tie that names them. Given a session, it removes what is stored
#' about them and saves the session file again. Copies you made earlier (backups, exports, the file of a survey tool)
#' are not touched: delete them yourself.
#'
#' @param x a network from \code{knotly_collect()} or \code{knotly_survey_read()}, or a list of networks (such as
#'   \code{knotly_css(cl)$perceived}); for \code{knotly_remove()} also a session
#' @param from where to look up who took part, if \code{x} does not say: usually \code{knotly_collect(cl)}
#' @return \code{knotly_consenters()} and \code{knotly_remove()}: \code{x} without those people.
#'   \code{knotly_pseudonymise()}: \code{x} with IDs, and the attribute \code{key} (a data.frame of names and IDs)
#' @examples
#' g <- igraph::graph_from_data_frame(data.frame(from = c("Anna", "Ben"), to = c("Ben", "Carla")),
#'   vertices = data.frame(name = c("Anna", "Ben", "Carla"), answered = c(TRUE, TRUE, FALSE)))
#' knotly_consenters(g)
#' key <- tempfile(fileext = ".csv")
#' igraph::V(knotly_pseudonymise(g, key))$name
#' knotly_remove(g, "Ben")
#' @export
knotly_consenters <- function(x, from = x) {
  if (!igraph::is_igraph(from)) stop("give from = knotly_collect(cl), which says who took part", call. = FALSE)
  v <- igraph::as_data_frame(from, "vertices")
  if (!any(c("consented_at", "answered", "student") %in% names(v)))
    stop("this network does not say who took part", call. = FALSE)
  took <- (v$answered %||% v$student %||% rep(FALSE, nrow(v))) | !is.na(v$consented_at %||% rep(NA, nrow(v)))
  keep <- v$name[took %in% TRUE]
  one <- function(g) igraph::delete_vertices(g, which(!igraph::V(g)$name %in% keep))
  if (igraph::is_igraph(x)) return(one(x))
  lapply(x[intersect(names(x), keep)], one)
}

#' @rdname knotly_consenters
#' @param key_file the file that links names and IDs (CSV). If it exists, its IDs are used again and new people are
#'   added, so that several exports of one study fit together
#' @export
knotly_pseudonymise <- function(x, key_file) {
  graphs <- if (igraph::is_igraph(x)) list(x) else x
  people <- unique(c(unlist(lapply(graphs, function(g) igraph::V(g)$name)), if (!igraph::is_igraph(x)) names(x)))
  key <- if (file.exists(key_file)) utils::read.csv(key_file, colClasses = "character", fileEncoding = "UTF-8")
         else data.frame(name = character(0), id = character(0))
  new <- setdiff(people, key$name)
  if (length(new)) {
    free <- setdiff(sprintf("ID%04d", seq_len(9999)), key$id)
    key <- rbind(key, data.frame(name = new, id = sample(free, length(new))))
    utils::write.csv(key, key_file, row.names = FALSE, fileEncoding = "UTF-8")
  }
  id <- function(n) key$id[match(n, key$name)]
  one <- function(g) {
    v <- igraph::as_data_frame(g, "vertices"); e <- igraph::as_data_frame(g, "edges")
    real <- v$name
    e$from <- id(e$from); e$to <- id(e$to)
    for (col in intersect("added_by", names(e))) e[[col]] <- id(e[[col]])
    for (col in intersect("added_by", names(v))) v[[col]] <- id(v[[col]])
    v$name <- id(real)
    safe <- vapply(names(v), function(k) {
      y <- v[[k]]
      if (k %in% c("name", "added_by", "group", "shape")) TRUE
      else if (k %in% c("x", "y") || grepl("_at$", k)) FALSE
      else !is.character(y) || anyDuplicated(y[!is.na(y)]) > 0        # all texts different: free text
    }, TRUE)
    e <- e[, !grepl("_at$", names(e)), drop = FALSE]
    igraph::graph_from_data_frame(e, directed = igraph::is_directed(g), vertices = v[order(v$name), safe, drop = FALSE])
  }
  out <- lapply(graphs, one)
  if (!igraph::is_igraph(x)) { names(out) <- id(names(x)) } else out <- out[[1]]
  attr(out, "key") <- key[key$name %in% people, ]
  out
}

#' @rdname knotly_consenters
#' @param name the name of the person
#' @export
knotly_remove <- function(x, name) {
  name <- as.character(name)
  if (inherits(x, "knotly_session")) return(remove_from_class(x, name))
  one <- function(g) {
    g <- igraph::delete_vertices(g, which(igraph::V(g)$name %in% name))
    if ("added_by" %in% igraph::vertex_attr_names(g)) igraph::V(g)$added_by[igraph::V(g)$added_by %in% name] <- NA
    if ("added_by" %in% igraph::edge_attr_names(g)) igraph::E(g)$added_by[igraph::E(g)$added_by %in% name] <- NA
    g
  }
  if (igraph::is_igraph(x)) { if (!name %in% igraph::V(x)$name) stop(name, " is not in this network", call. = FALSE); return(one(x)) }
  lapply(x[setdiff(names(x), name)], one)
}

#' @rdname knotly_consenters
#' @details \code{knotly_forget_names()} ends a study: in a running session, every name becomes its stand-in
#'   (\code{P01}, \code{P02}, ...), and codes and free-text answers are dropped. Save the files first, with the key
#'   (\code{knotly_pseudonymise()}): nothing links the stand-ins to the names afterwards. Phones that are still open stop
#'   working. It cannot be undone; a saved session file is written again.
#' @export
knotly_forget_names <- function(x) {
  if (!inherits(x, "knotly_session")) stop("knotly_forget_names() takes a running session", call. = FALSE)
  cl <- x
  if (cl$mode == "ego") stop("an ego session holds no names to forget", call. = FALSE)
  if (identical(cl$run_in, "browser")) stop("this session runs in your browser: use 'Research: forget all names' behind the gear", call. = FALSE)
  refresh(cl)
  ids <- names(cl$nodes)
  a <- aliases(cl, ids)
  of <- stats::setNames(a, vapply(cl$nodes, function(v) v$name, ""))
  open <- names(cl$about)[lengths(cl$about) == 0]
  for (i in seq_along(ids)) cl$nodes[[ids[i]]]$name <- a[i]
  cl$students <- lapply(cl$students, function(s) {
    s$me <- if (!is.null(s$node) && !is.null(cl$nodes[[s$node]])) cl$nodes[[s$node]]$name else NULL
    s$text <- NULL
    s
  })
  cl$reports <- lapply(cl$reports, function(r) { if (!is.null(r$about)) r$about <- r$about[setdiff(names(r$about), open)]; r })
  if (length(cl$aside)) { names(cl$aside) <- ifelse(names(cl$aside) %in% names(of), of[names(cl$aside)], names(cl$aside)) }
  cl$codes <- NULL
  cl$v <- (cl$v %||% 0) + 1
  file <- cl$file %||% cl$source
  if (!is.null(file)) {
    saveRDS(mget(setdiff(ls(cl, all.names = TRUE), c(NOT_SAVED, "source")), envir = cl), file)
    message("All names are forgotten. ", file, " was saved again; delete older copies and exports yourself.")
  } else message("All names are forgotten. Nothing is saved to a file: delete older copies and exports yourself.")
  invisible(cl)
}

remove_from_class <- function(cl, name) {
  if (cl$mode == "ego") stop("an ego session holds no names to remove; delete the drawing from the result", call. = FALSE)
  if (identical(cl$run_in, "browser")) stop("this session runs in your browser: use 'Remove a person' behind the gear", call. = FALSE)
  refresh(cl)
  ids <- names(cl$nodes)[vapply(cl$nodes, function(v) identical(v$name, name), TRUE)]
  if (!length(ids)) stop(name, " is not in this class", call. = FALSE)
  for (id in ids) {
    sid <- cl$claimed[[id]]
    if (!is.null(sid)) {
      cl$consented[[sid]] <- NULL
      s <- cl$students[[sid]]; s$me <- NULL; s$node <- NULL; s$text <- NULL; s$view <- NULL
      if (!is.null(s)) cl$students[[sid]] <- s
    }
    cl$nodes[[id]] <- NULL; cl$claimed[[id]] <- NULL; cl$joined[[id]] <- NULL; cl$reports[[id]] <- NULL
    cl$ties <- Filter(function(t) !id %in% c(t$a, t$b), cl$ties)
    clean <- function(r) {                        # what others said about this person
      r$ties <- Filter(function(t) !identical(t$other, id), r$ties)
      r$css <- if (!is.null(r$css)) Filter(function(t) !id %in% c(t$from, t$to), r$css)
      r$unsure <- if (!is.null(r$unsure)) setdiff(r$unsure, id)
      r
    }
    cl$reports <- lapply(cl$reports, clean)
    cl$aside <- lapply(cl$aside, function(a) lapply(a, clean))
    cl$subset <- lapply(cl$subset[setdiff(names(cl$subset), id)], setdiff, id)
    cl$alias <- cl$alias[setdiff(names(cl$alias), id)]
    cl$first <- cl$first[!vapply(strsplit(as.character(names(cl$first)), " "), function(k) id %in% k, TRUE)]
  }
  cl$aside[[name]] <- NULL
  if (!is.null(cl$codes)) cl$codes <- cl$codes[names(cl$codes) != name]
  cl$v <- (cl$v %||% 0) + 1
  file <- cl$file %||% cl$source
  if (!is.null(file)) {
    saveRDS(mget(setdiff(ls(cl, all.names = TRUE), c(NOT_SAVED, "source")), envir = cl), file)
    message("Removed. ", file, " was saved again; delete older copies and exports yourself.")
  } else message("Removed from the session. Nothing is saved to a file: delete older copies and exports yourself.")
  invisible(cl)
}
