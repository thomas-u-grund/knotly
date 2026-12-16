# A session that runs in your browser: R writes the settings into one page and opens it. The page talks to the relay
# and keeps the session (inst/www/engine.js); "Send to R" on it saves a result file, which R reads.

# the page with the settings, kept where it can be reloaded after R was closed
browser_start <- function(cl, config, browse) {
  dir <- getOption("knotly.pages", file.path(tools::R_user_dir("knotly", "data"), "classes"))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  dir <- normalizePath(dir)
  page <- paste(www_file("host.html"), collapse = "\n")
  page <- sub("/*KNOTLY_CONFIG*/null", as.character(script_json(config)), page, fixed = TRUE)
  cl$run_in <- "browser"
  cl$id <- config$id
  cl$page <- file.path(dir, paste0("knotly-", config$id, ".html"))
  writeLines(enc2utf8(page), cl$page, useBytes = TRUE)
  class(cl) <- "knotly_session"
  if (is.function(browse)) browse(cl$page) else if (isTRUE(browse)) utils::browseURL(cl$page)
  print(cl)
  invisible(cl)
}

# the newest result file of a session; browsers call a second download "... (1).json"
result_file <- function(id, dir = getOption("knotly.downloads", file.path(path.expand("~"), "Downloads"))) {
  f <- list.files(dir, pattern = paste0("^knotly-result-", id, ".*\\.json$"), full.names = TRUE)
  if (length(f)) f[order(file.mtime(f), nchar(f), decreasing = TRUE)][1]
}

# put what the page saved into a session object
read_result <- function(file, cl = new.env()) {
  r <- jsonlite::fromJSON(file, simplifyVector = FALSE)
  if (is.null(r$knotly)) stop(file, " is not a knotly result", call. = FALSE)
  cf <- r$config; s <- r$state
  text <- function(x) as.character(unlist(x))
  cl$mode <- cf$mode
  cl$kinds <- text(cf$kinds); cl$directed <- isTRUE(as.logical(cf$directed)); cl$attrs <- text(cf$attrs)
  cl$list_mode <- cf$mode == "shared" && length(cf$roster) > 0
  cl$identify <- cf$mode == "shared" && !isFALSE(cf$identify)
  cl$about <- stats::setNames(lapply(cf$about, function(a) text(a$choices)), vapply(cf$about, function(a) a$name, ""))
  cl$css <- cf$css; cl$css_size <- max(2L, as.integer(cf$cssSize %||% 8L)); cl$show <- cf$show %||% "names"
  cl$open <- isTRUE(s$open)
  for (k in c("students", "nodes", "ties", "claimed", "reports", "aside", "first", "consented", "joined")) assign(k, as.list(s[[k]]), envir = cl)
  cl$reports <- lapply(cl$reports, function(x) { x$unsure <- if (length(x$unsure)) text(x$unsure); x })
  cl$subset <- lapply(as.list(s$subset), text)
  cl$alias <- if (length(s$alias)) unlist(s$alias) else character(0)
  if (length(s$codes)) cl$codes <- unlist(s$codes)
  cl
}

# before results are used: fetch what the page saved last
refresh <- function(cl) {
  if (!identical(cl$run_in, "browser")) return(invisible(cl))
  f <- result_file(cl$id)
  if (is.null(f)) stop("no result yet: press \"Send to R\" (the arrow) on your screen, then try again", call. = FALSE)
  read_result(f, cl)
  message("Read ", f, " (saved ", format(file.mtime(f), "%H:%M:%S"), ")")
  invisible(cl)
}

only_in_r <- function(cl) if (identical(cl$run_in, "browser"))
  stop("this session runs in your browser: do this on your screen there", call. = FALSE)
