# The drawing page: the template of the package with the network and the settings filled in.

page_data <- function(g = NULL, directed = FALSE, map = FALSE, rings = 3, sectors = c("family", "friends", "work", "others"),
                      kinds = NULL, attributes = NULL, colors = NULL, tie_colors = NULL) {
  if (is.numeric(rings) && length(rings) == 1) {
    if (rings < 1 || rings > 6 || rings != round(rings)) stop("rings must be 1 to 6, or one name for each ring", call. = FALSE)
    rings <- as.character(seq_len(rings))
  }
  rings <- as.character(rings)
  if (length(rings) < 1 || length(rings) > 6) stop("rings must be 1 to 6, or one name for each ring", call. = FALSE)
  sectors <- as.character(sectors)
  if (length(sectors) > 12) stop("at most 12 sectors", call. = FALSE)
  if (is.null(colors)) colors <- c("#ff0000", "#0000ff", "#008000", "#ff7f00", "#00ffff", "#ff00ff")
  if (length(colors) != 6) stop("colors must be 6 colours", call. = FALSE)
  colors <- vapply(colors, function(c) { v <- grDevices::col2rgb(c); sprintf("#%02x%02x%02x", v[1], v[2], v[3]) }, "", USE.NAMES = FALSE)

  nodes <- list(); ties <- list(); attrs <- as.character(attributes)
  if (!is.null(g)) {
    if (!inherits(g, "igraph")) stop("g must be an igraph object", call. = FALSE)
    n <- vcount(g)
    if (n > 300) stop("g has ", n, " nodes; drawing by hand works for up to 300 nodes", call. = FALSE)
    if (is_directed(g)) directed <- TRUE
    va <- vertex_attr_names(g)
    if (is.null(kinds)) {
      kinds <- igraph::graph_attr(g, "knotly_kinds")
      ek <- edge_attr(g, "kind")
      if (is.null(kinds) && !is.null(ek)) kinds <- sort(unique(ek[!is.na(ek)]))
    }
    missing <- setdiff(attributes, va)
    if (length(missing)) stop("g has no node attribute ", paste(missing, collapse = ", "), call. = FALSE)
    attrs <- as.character(attributes)
    names <- if ("name" %in% va) as.character(V(g)$name) else paste0("n", seq_len(n))
    get <- function(a) if (a %in% va) vertex_attr(g, a) else rep(NA, n)
    group <- suppressWarnings(as.integer(get("group")))
    group[is.na(group) | group < 1 | group > 6] <- 1L
    shape <- get("shape")
    shape <- if (is.character(shape)) match(shape, SHAPES) else suppressWarnings(as.integer(shape))
    shape[is.na(shape) | shape < 1 | shape > 4] <- 1L
    ego <- get("ego"); ego <- !is.na(ego) & as.logical(ego)
    # positions of a map and of a plain canvas are not alike: use them only on the same kind
    was_map <- isTRUE(igraph::graph_attr(g, "knotly_map"))
    usexy <- was_map == map && all(c("x", "y") %in% va)
    x <- if (usexy) as.numeric(V(g)$x) else rep(NA, n)
    y <- if (usexy) as.numeric(V(g)$y) else rep(NA, n)
    for (i in seq_len(n)) {
      v <- list(name = names[i], group = group[i], shape = shape[i], ego = as.integer(ego[i]))
      # stored upwards as in a plot, drawn downwards as on a screen (the page is about 800 high)
      if (!is.na(x[i]) && !is.na(y[i])) { v$x <- round(x[i], 1); v$y <- round(800 - y[i], 1) }
      av <- lapply(attrs, function(a) { z <- vertex_attr(g, a)[i]; if (is.na(z)) "" else format(z, digits = 15, trim = TRUE) })
      v$attrs <- stats::setNames(av, attrs)
      nodes[[i]] <- v
    }
    if (ecount(g)) {
      el <- ends(g, E(g), names = FALSE)
      w <- if ("weight" %in% edge_attr_names(g)) as.numeric(E(g)$weight) else rep(1, ecount(g))
      ek <- edge_attr(g, "kind")
      k <- if (is.null(ek) || !length(kinds)) rep(0L, ecount(g)) else { m <- match(ek, kinds); m[is.na(m)] <- 0L; m }
      keep <- el[, 1] != el[, 2] & !is.na(w) & w != 0
      seen <- character(0)
      for (r in which(keep)) {
        a <- el[r, 1]; b <- el[r, 2]
        key <- if (directed) paste(a, b, k[r]) else paste(min(a, b), max(a, b), k[r])
        if (key %in% seen) next
        seen <- c(seen, key)
        ties[[length(ties) + 1]] <- c(a, b, w[r], k[r])
      }
    }
  }
  kinds <- as.character(kinds)
  if (length(kinds) > 6) stop("at most 6 kinds of ties", call. = FALSE)
  tc <- c("#a0a0a0", "#0000ff", "#008000", "#ff0000", "#cac27e", "#00ffff")
  if (length(tie_colors)) {
    if (length(tie_colors) > 6) stop("tie_colors: at most 6 colours", call. = FALSE)
    tc[seq_along(tie_colors)] <- vapply(tie_colors, function(c) { v <- grDevices::col2rgb(c); sprintf("#%02x%02x%02x", v[1], v[2], v[3]) }, "")
  }
  list(directed = as.integer(directed), map = as.integer(map), rings = I(rings), sectors = I(sectors), colors = I(colors),
       kinds = I(kinds), attrs = I(attrs), nodes = nodes, ties = ties, tieColors = I(tc))
}

www_file <- function(f) {
  p <- system.file("www", f, package = "knotly")
  if (!nzchar(p)) stop("a file of the package (", f, ") was not found; reinstall knotly", call. = FALSE)
  readLines(p, encoding = "UTF-8", warn = FALSE)
}

# JSON for a <script> block: "<" written as \u003c, so that no text can close the script
script_json <- function(x) gsub("<", "\\u003c", jsonlite::toJSON(x, auto_unbox = TRUE, digits = NA, null = "null"), fixed = TRUE)

fill_template <- function(data) {
  html <- www_file("knotly.html")
  i <- grep("/*NWDRAW_DATA*/", html, fixed = TRUE)
  html[i] <- paste0("const DATA = ", script_json(data), ";")
  if (!is.null(data$classmode)) {
    j <- grep("/*NWDRAW_CLASS*/", html, fixed = TRUE)
    html[j] <- paste(c(www_file("seal.js"), www_file("i18n.js"), www_file("class_student.js")), collapse = "\n")
  }
  paste(html, collapse = "\n")
}

#' Write the drawing page to a file
#'
#' Writes the page without starting R's listener. Open it in any browser; "Send to R" then saves
#' \code{drawing.nwdraw} in the downloads, which \code{read_nwdraw()} reads.
#' @param file the HTML file to write
#' @inheritParams knotly
#' @export
knotly_page <- function(file, g = NULL, directed = FALSE, map = FALSE, rings = 3,
                        sectors = c("family", "friends", "work", "others"), kinds = NULL, attributes = NULL, colors = NULL, tie_colors = NULL) {
  writeLines(fill_template(page_data(g, directed, map, rings, sectors, kinds, attributes, colors, tie_colors)), file, useBytes = TRUE)
  invisible(file)
}
