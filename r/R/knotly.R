#' Draw a network on screen
#'
#' Opens a drawing page in the web browser. Draw with the mouse (or a finger): click on empty space to add a
#' node, drag from the small circle of a node to another node to tie them, drag a node to move it, click a node
#' or tie to change it. Press \strong{Send to R}, and \code{knotly()} returns the drawing. R waits while the page
#' is open; closing the page, or pressing Esc / Ctrl-C in R, cancels.
#'
#' The page is served by R itself, on this computer only (127.0.0.1), and nothing leaves the computer.
#'
#' @param g an igraph object to change, or \code{NULL} for a new drawing
#' @param directed a new drawing starts with directed ties (there is also a box on the page)
#' @param map draw on a network map: "you" in the middle, rings and sectors around
#' @param rings number of rings of the map (1 to 6), or one name for each ring from the inside out
#' @param sectors the sectors of the map
#' @param kinds names of several kinds of ties, for example \code{c("support", "conflict")}
#' @param attributes node attributes of \code{g} to show and change on the page
#' @param colors the 6 colours of the node groups
#' @param tie_colors the colours of the ties, one for each kind; grey first by default
#' @param browse open the page in the browser; with \code{FALSE} the address is only printed; a function
#'   is called with the address (for example to open it in a particular browser)
#' @param timeout seconds to wait for the drawing; \code{Inf} waits until it is sent or the page is closed
#' @param .autosend for tests: the page sends itself as soon as it is open
#'
#' @return An igraph object, or \code{NULL} (invisibly) if nothing was sent. Node attributes: \code{name},
#'   \code{group} (colour 1 to 6), \code{shape}, \code{x} and \code{y} (the position, used by \code{plot()}),
#'   for a map \code{ring} (1 = innermost; one more than the number of rings = outside), \code{sector} and
#'   \code{ego} (tied to "you"), and one attribute for each attribute added on the page (numeric if all its
#'   values are numbers). Edge attributes: \code{weight}, and \code{kind} when there are kinds of ties (then
#'   two nodes can have one edge of each kind; see \code{\link{knotly_kind}}).
#' @examples
#' \dontrun{
#' g <- knotly()
#' plot(g)                                   # where you put the nodes
#' g <- knotly(g, attributes = "age")        # change it
#' m <- knotly(map = TRUE, sectors = c("family", "friends", "work"),
#'             rings = c("very close", "close", "known"))
#' }
#' @export
knotly <- function(g = NULL, directed = FALSE, map = FALSE, rings = 3, sectors = c("family", "friends", "work", "others"),
                   kinds = NULL, attributes = NULL, colors = NULL, tie_colors = NULL, browse = interactive(), timeout = Inf, .autosend = FALSE) {
  data <- page_data(g, directed, map, rings, sectors, kinds, attributes, colors, tie_colors)
  token <- paste(sample(c(letters, 0:9), 24, replace = TRUE), collapse = "")
  port <- httpuv::randomPort(host = "127.0.0.1")
  base <- paste0("http://127.0.0.1:", port)
  data$endpoint <- base
  data$token <- token
  data$autosend <- as.integer(.autosend)
  page <- fill_template(data)
  state <- new.env()
  state$text <- NULL; state$closed_at <- NULL
  query_token <- function(req) {
    q <- req$QUERY_STRING
    if (is.null(q)) return("")
    m <- regmatches(q, regexpr("token=[A-Za-z0-9]+", q))
    if (length(m)) sub("token=", "", m) else ""
  }
  reply <- function(status, body = "", type = "text/plain; charset=utf-8")
    list(status = status, headers = list("Content-Type" = type, "Cache-Control" = "no-store"), body = body)
  app <- list(call = function(req) {
    path <- req$PATH_INFO
    if (req$REQUEST_METHOD == "GET" && path == paste0("/draw/", token)) {
      state$closed_at <- NULL            # a reload: the page is open again
      return(reply(200L, page, "text/html; charset=utf-8"))
    }
    if (req$REQUEST_METHOD == "POST" && query_token(req) == token) {
      body <- rawToChar(req$rook.input$read())
      Encoding(body) <- "UTF-8"
      if (path == "/send") {
        state$text <- body
        return(reply(200L, "ok"))
      }
      if (path == "/closed") {
        state$closed_at <- Sys.time()
        return(reply(200L, "ok"))
      }
    }
    reply(404L, "not found")
  })
  srv <- httpuv::startServer("127.0.0.1", port, app)
  on.exit(httpuv::stopServer(srv), add = TRUE)
  url <- paste0(base, "/draw/", token)
  if (is.function(browse)) {
    browse(url)
  } else if (isTRUE(browse)) {
    utils::browseURL(url)
    message("Draw in the browser, then press Send to R. R waits; closing the page, or Esc / Ctrl-C here, cancels.")
  } else message("Open this page to draw: ", url)
  start <- Sys.time()
  repeat {
    httpuv::service(100)
    if (!is.null(state$text)) break
    # the page was closed (not reloaded) without sending
    if (!is.null(state$closed_at) && difftime(Sys.time(), state$closed_at, units = "secs") > 3) {
      message("The page was closed; nothing was sent.")
      return(invisible(NULL))
    }
    if (difftime(Sys.time(), start, units = "secs") > timeout) {
      message("Nothing was sent within ", timeout, " seconds.")
      return(invisible(NULL))
    }
  }
  # let the page receive its answer before the listener stops
  for (i in 1:5) httpuv::service(20)
  lines <- strsplit(state$text, "\n", fixed = TRUE)[[1]]
  out <- parse_nwdraw(lines)
  message("Network: ", vcount(out), " nodes, ", ecount(out), " ties", if (is_directed(out)) " (directed)" else "", ".")
  out
}
