#' A network for statnet
#'
#' Turns a result into a \code{network} object, as used by the statnet packages (\code{sna}, \code{ergm}).
#' Node and edge attributes come along. The package \code{network} must be installed.
#'
#' @param x an igraph object (from \code{knotly()}, \code{knotly_collect()} or \code{read_nwdraw()}), a session
#'   (\code{knotly_session()} with a shared network), or the list of networks of an ego session
#' @param kind keep the ties of one kind only; by default all ties, so two people can have several (the edge
#'   attribute \code{kind} tells them apart)
#' @return a \code{network} object, or a list of them for a list of networks
#' @examples
#' if (requireNamespace("network", quietly = TRUE)) {
#'   cl <- knotly_load(system.file("extdata", "example-class.rds", package = "knotly"))
#'   knotly_network(cl, kind = "advice")
#' }
#' @export
knotly_network <- function(x, kind = NULL) {
  if (!requireNamespace("network", quietly = TRUE))
    stop("knotly_network() needs the package network: install.packages(\"network\")", call. = FALSE)
  if (inherits(x, "knotly_session")) x <- knotly_collect(x)
  if (!inherits(x, "igraph")) {
    if (is.list(x) && all(vapply(x, inherits, TRUE, "igraph"))) return(lapply(x, knotly_network, kind = kind))
    stop("x must be an igraph object or a class", call. = FALSE)
  }
  if (!is.null(kind)) x <- knotly_kind(x, kind)
  e <- igraph::as_data_frame(x, "edges"); v <- igraph::as_data_frame(x, "vertices")
  if (!"name" %in% names(v)) v$name <- as.character(seq_len(igraph::vcount(x)))
  v <- v[c("name", setdiff(names(v), "name"))]
  if (!nrow(e)) {                                  # as.network() cannot read an empty list of ties
    net <- network::network.initialize(nrow(v), directed = igraph::is_directed(x))
    for (a in names(v)) network::set.vertex.attribute(net, if (a == "name") "vertex.names" else a, v[[a]])
    return(net)
  }
  network::as.network(e, directed = igraph::is_directed(x), vertices = v, multiple = TRUE)
}
