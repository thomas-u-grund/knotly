# Cognitive social structure (CSS): participants also report who they think is tied to whom among others.
#   "full"    everybody: each participant draws the whole network as they see it (their own ties are in it)
#   "random"  a random set of others of each participant
#   "alters"  the others the participant marked as tied to or from them
# Own ties stay in reports[[id]]$ties; ties among others are reports[[id]]$css (from, to, kind).

# a random set for one participant, chosen among those asked about least so far
css_subset <- function(cl, id) {
  if (is.null(cl$subset[[id]])) {
    others <- setdiff(names(cl$nodes), id)
    used <- table(factor(unlist(cl$subset), levels = others))
    cl$subset[[id]] <- others[order(as.vector(used), stats::runif(length(others)))][seq_len(min(cl$css_size, length(others)))]
  }
  cl$subset[[id]]
}
# whom the participant may report on
css_set <- function(cl, id, ties) switch(cl$css,
  full = setdiff(names(cl$nodes), id),
  random = css_subset(cl, id),
  alters = unique(vapply(ties, function(t) t$other, "")))

clean_css <- function(cl, id, ties, css) {
  set <- css_set(cl, id, ties)
  out <- lapply(utils::head(css, 20000), function(t) {
    from <- roster_id(cl, as.character(t$from %||% "")); to <- roster_id(cl, as.character(t$to %||% ""))
    kind <- suppressWarnings(as.integer(t$kind %||% 0))
    if (is.null(from) || is.null(to) || identical(from, to) || !(from %in% set) || !(to %in% set)) return(NULL)
    if (length(kind) != 1 || is.na(kind) || kind < 0 || kind > length(cl$kinds)) return(NULL)
    list(from = from, to = to, kind = kind)
  })
  unique(Filter(Negate(is.null), out))
}

#' What participants think about the ties among others
#'
#' For a session started with \code{css}. A pair that a participant was asked about and did not draw counts as "no tie",
#' unless the participant marked one of the two as somebody they cannot judge.
#'
#' @param cl the object returned by \code{knotly_session(..., css = )}
#' @param threshold the consensus network keeps a tie if at least this share of those who judged the pair drew it
#' @param done_only only participants who pressed "I'm done" (the drawing of the others may be unfinished)
#' @param anonymous aliases instead of names
#' @return a list: \code{perceived}, for each participant an igraph of the network as they see it (their own ties and
#'   the ties they drew among others); \code{consensus}, an igraph with the edge attributes \code{share} and
#'   \code{judges}; \code{accuracy}, for each participant the number of pairs judged among others, and of these the ties
#'   drawn that were reported by those involved (\code{hits}), drawn but not reported (\code{false_alarms}) and
#'   reported but not drawn (\code{misses}), with \code{correct}, the share of pairs judged rightly
#' @export
knotly_css <- function(cl, threshold = 0.5, done_only = TRUE, anonymous = FALSE) {
  stopifnot(inherits(cl, "knotly_session"), !is.null(cl$css))
  refresh(cl)
  ids <- names(cl$nodes)
  label <- if (anonymous) aliases(cl, ids) else unname(vapply(cl$nodes, function(v) v$name, ""))
  names(label) <- ids
  self <- unique(vapply(roster_ties(cl), function(t) paste(t$a, t$b), ""))
  who <- Filter(function(i) !done_only || isTRUE(cl$reports[[i]]$done), intersect(ids, names(cl$reports)))
  graph <- function(from, to, ...) igraph::graph_from_data_frame(
    data.frame(from = unname(label[from]), to = unname(label[to]), ...), directed = TRUE,
    vertices = data.frame(name = sort(unname(label))))
  perceived <- list(); acc <- list()
  judged <- yes <- matrix(0, length(ids), length(ids), dimnames = list(ids, ids))
  for (i in who) {
    r <- cl$reports[[i]]
    own <- lapply(r$ties, function(t) if (t$dir == "out") list(from = i, to = t$other, kind = t$kind)
                                        else list(from = t$other, to = i, kind = t$kind))
    all <- c(own, r$css)
    g <- graph(vapply(all, function(t) t$from, ""), vapply(all, function(t) t$to, ""),
               kind = vapply(all, function(t) if (t$kind > 0) cl$kinds[t$kind] else NA_character_, ""))
    set <- setdiff(css_set(cl, i, r$ties), c(r$unsure, i))
    igraph::V(g)$judged <- igraph::V(g)$name %in% label[set]
    perceived[[unname(label[i])]] <- g
    pairs <- expand.grid(a = set, b = set, stringsAsFactors = FALSE); pairs <- pairs[pairs$a != pairs$b, ]
    said <- paste(pairs$a, pairs$b) %in% vapply(r$css, function(t) paste(t$from, t$to), "")
    true <- paste(pairs$a, pairs$b) %in% self
    m <- cbind(pairs$a, pairs$b)
    judged[m] <- judged[m] + 1; yes[m] <- yes[m] + said
    acc[[length(acc) + 1]] <- data.frame(name = unname(label[i]), pairs = nrow(pairs), hits = sum(said & true),
                                         false_alarms = sum(said & !true), misses = sum(!said & true),
                                         correct = if (nrow(pairs)) mean(said == true) else NA_real_)
  }
  k <- which(judged > 0 & yes > 0 & yes >= threshold * judged, arr.ind = TRUE)
  consensus <- graph(ids[k[, 1]], ids[k[, 2]], share = yes[k] / judged[k], judges = judged[k])
  list(perceived = perceived, consensus = consensus,
       accuracy = if (length(acc)) do.call(rbind, acc) else
         data.frame(name = character(0), pairs = integer(0), hits = integer(0), false_alarms = integer(0),
                    misses = integer(0), correct = numeric(0)))
}
