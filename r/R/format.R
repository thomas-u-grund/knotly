# The drawing format: a tab-separated text, the same as nwdraw of the nwcommands for Stata.
#   nwdraw <version> <directed 0/1> <map 0/1>
#   A <attribute names ...>
#   K <kinds of ties ...>
#   R <ring names ...>
#   N <name> <group> <x> <y> <ring> <sector> <shape> <ego> <attribute values ...>     one line per node
#   T <from> <to> <value> <kind>                                                       one line per tie (kind 0: none)
# Positions: on a plain canvas x to the right and y upwards (the page is about 800 high); on a map the
# centre is (0, 0) and the outer ring has radius 100.

SHAPES <- c("circle", "square", "triangle", "diamond")

#' Read a drawing saved by the drawing page
#'
#' @param file a \code{.nwdraw} file, as saved by the drawing page (\code{drawing.nwdraw} in the downloads)
#'   or by \code{nwdraw} of the nwcommands for Stata.
#' @return an igraph object; see \code{\link{knotly}} for its attributes.
#' @export
read_nwdraw <- function(file) {
  parse_nwdraw(readLines(file, encoding = "UTF-8", warn = FALSE))
}

split_tab <- function(line) {
  f <- strsplit(line, "\t", fixed = TRUE)[[1]]
  # strsplit drops a trailing empty field
  if (endsWith(line, "\t")) f <- c(f, "")
  if (!length(f)) f <- ""
  f
}

parse_nwdraw <- function(lines) {
  lines <- sub("\r$", "", lines)
  if (length(lines)) lines[1] <- sub("^\ufeff", "", lines[1])        # a byte order mark
  lines <- lines[nzchar(lines)]
  if (length(lines) < 4) stop("this is not a drawing made by knotly or nwdraw", call. = FALSE)
  h <- split_tab(lines[1])
  if (length(h) < 4 || h[1] != "nwdraw") stop("this is not a drawing made by knotly or nwdraw", call. = FALSE)
  if (!is.na(suppressWarnings(as.numeric(h[2]))) && as.numeric(h[2]) > 1) stop("this drawing was made by a newer version of knotly; please update the package", call. = FALSE)
  directed <- h[3] == "1"
  is_map <- h[4] == "1"
  rest_of <- function(l) { f <- split_tab(l); f <- f[-1]; f[nzchar(f)] }
  attrs <- rest_of(lines[2])
  kinds <- rest_of(lines[3])
  rings <- split_tab(lines[4])[-1]
  body <- lines[-(1:4)]
  type <- substr(body, 1, 2)
  nl <- body[type == "N\t"]
  tl <- body[type == "T\t"]
  if (!length(nl)) stop("the drawing has no node", call. = FALSE)
  width <- 9 + length(attrs)
  cells <- t(vapply(nl, function(l) { f <- split_tab(l); length(f) <- width; f[is.na(f)] <- ""; f },
                    character(width), USE.NAMES = FALSE))
  if (length(nl) == 1) cells <- matrix(cells, nrow = 1)
  num <- function(x) suppressWarnings(as.numeric(x))
  nodes <- data.frame(name = cells[, 2], stringsAsFactors = FALSE)
  if (anyDuplicated(nodes$name)) stop("two nodes of the drawing have the same name", call. = FALSE)
  nodes$group <- as.integer(num(cells[, 3]))
  nodes$shape <- SHAPES[pmin(pmax(as.integer(num(cells[, 8])), 1L), 4L)]
  nodes$x <- num(cells[, 4])
  nodes$y <- num(cells[, 5])
  if (is_map) {
    nodes$ring <- as.integer(num(cells[, 6]))
    nodes$sector <- cells[, 7]
    nodes$ego <- cells[, 9] == "1"
  }
  for (k in seq_along(attrs)) {
    v <- cells[, 9 + k]
    n <- num(v)
    at <- if (attrs[k] %in% c("name", "group", "shape", "x", "y", "ring", "sector", "ego")) paste0("attr_", attrs[k]) else attrs[k]
    nodes[[at]] <- if (all(!is.na(n) | v %in% c("", "."))) n else v
  }
  ties <- data.frame(from = character(0), to = character(0), weight = numeric(0), kind = character(0), stringsAsFactors = FALSE)
  if (length(tl)) {
    tc <- t(vapply(tl, function(l) { f <- split_tab(l); length(f) <- 5; f[is.na(f)] <- "0"; f }, character(5), USE.NAMES = FALSE))
    if (length(tl) == 1) tc <- matrix(tc, nrow = 1)
    a <- as.integer(num(tc[, 2])); b <- as.integer(num(tc[, 3])); w <- num(tc[, 4]); k <- as.integer(num(tc[, 5]))
    n <- nrow(nodes)
    ok <- !is.na(a) & !is.na(b) & !is.na(w) & a >= 1 & a <= n & b >= 1 & b <= n & a != b
    k[is.na(k) | k < 0 | k > length(kinds)] <- 0L
    ties <- data.frame(from = nodes$name[a[ok]], to = nodes$name[b[ok]], weight = w[ok],
                       kind = ifelse(k[ok] > 0, kinds[pmax(k[ok], 1)], NA_character_), stringsAsFactors = FALSE)
  }
  g <- graph_from_data_frame(ties, directed = directed, vertices = nodes)
  igraph::graph_attr(g, "knotly_map") <- is_map
  igraph::graph_attr(g, "knotly_kinds") <- kinds
  if (is_map) {
    igraph::graph_attr(g, "knotly_rings") <- rings
  }
  g
}

#' The ties of one kind
#'
#' A drawing with several kinds of ties gives one igraph object whose edges have the attribute \code{kind}.
#' \code{knotly_kind()} keeps the edges of one kind (all nodes stay).
#' @param g an igraph object returned by \code{knotly()} or \code{read_nwdraw()}
#' @param kind the name of a kind of tie
#' @export
knotly_kind <- function(g, kind) {
  k <- edge_attr(g, "kind")
  if (is.null(k)) stop("the network has no kinds of ties", call. = FALSE)
  igraph::delete_edges(g, which(is.na(k) | k != kind))
}
