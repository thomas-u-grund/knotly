#' A network question inside a survey
#'
#' Makes the code to paste into a question of a survey tool. Respondents choose names from a list (or type names),
#' and the answer is stored as text with the rest of the survey. No relay and no live session is involved.
#' \code{knotly_survey_read()} turns the exported answers into a network.
#'
#' The names of the roster are part of the survey page: whoever can open the survey can see them.
#'
#' @param roster the names to choose from; \code{NULL}: respondents type names themselves (a name generator for
#'   personal networks)
#' @param questions a character vector; with names, such as \code{c(advice = "Whom do you ask for advice?")}, they
#'   become the kinds of tie
#' @param tool \code{"limesurvey"} (question type "Long free text", paste into the source of the question text),
#'   \code{"qualtrics"} (question type "Text entry", paste into its JavaScript), \code{"sosci"} (SoSci Survey:
#'   an "Internal variables" item stores the answer; not yet tried on a real installation) or \code{"html"} (any tool that lets
#'   you add HTML; give \code{field})
#' @param labels one or two buttons beside each name; a second one records the other direction
#' @param ask_who respondents say who they are; \code{FALSE} if the survey already knows
#' @param consent a consent text shown before the question, if the survey does not ask elsewhere
#' @param field with \code{tool = "html"} or \code{"sosci"}: the id of the field whose value the survey stores; for
#'   SoSci Survey the item ID of the internal variable, by default \code{AB01_01}
#' @param file write the code to this file
#' @return the code, invisibly
#' @examples
#' code <- knotly_survey_question(c("Anna", "Ben", "Carla"), c(advice = "Whom do you ask for advice?"))
#' @export
knotly_survey_question <- function(roster = NULL, questions = NULL, tool = c("limesurvey", "qualtrics", "sosci", "html"),
                                   labels = "Select", ask_who = TRUE, consent = NULL, field = NULL, file = NULL) {
  tool <- match.arg(tool)
  plain <- function(x) trimws(gsub("[{}<>]", "", as.character(x)))           # braces and tags would confuse survey tools
  roster <- unique(substr(plain(roster), 1, 60)); roster <- roster[nzchar(roster)]
  if (length(roster) == 1) stop("give at least two names, or none", call. = FALSE)
  if (!length(labels) %in% 1:2) stop("labels needs one or two texts", call. = FALSE)
  if (is.null(questions)) questions <- c(tie = "")
  n <- names(questions) %||% rep("", length(questions))
  n[!nzchar(n)] <- paste0("q", which(!nzchar(n)))
  if (anyDuplicated(n)) stop("two questions have the same name", call. = FALSE)
  cfg <- list(roster = I(roster), questions = lapply(seq_along(questions), function(i) list(name = plain(n[i]), text = plain(questions[[i]]))),
              labels = I(if (length(roster)) plain(labels) else "Select"), askWho = isTRUE(ask_who) && length(roster) > 0,
              consent = plain(paste(consent, collapse = "\n")))
  # SoSci Survey takes the general code; its field is the hidden input of an internal variable
  if (tool == "sosci" && !length(field)) field <- "AB01_01"
  code <- paste(www_file(paste0("survey_", if (tool == "sosci") "html" else tool, ".txt")), collapse = "\n")
  put <- function(mark, text) code <<- gsub(mark, text, code, fixed = TRUE)
  put("/*KNOTLY_CODE*/", trimws(paste(www_file("survey.js"), collapse = "\n")))
  id <- gsub("[^A-Za-z0-9_-]", "", field %||% "")
  put("/*KNOTLY_FIELD*/", if (nzchar(id)) id else "YOUR_FIELD_ID")
  put("/*KNOTLY_CONFIG*/", as.character(jsonlite::toJSON(cfg, auto_unbox = TRUE, pretty = 1)))
  if (!is.null(file)) writeLines(enc2utf8(code), file, useBytes = TRUE)
  invisible(code)
}

#' @rdname knotly_survey_question
#' @param x the column of the survey export that holds the answers (character)
#' @param respondent who answered, one for each element of \code{x}, for example a name or code from the survey;
#'   by default what respondents chose in the question
#' @export
knotly_survey_read <- function(x, respondent = NULL) {
  x <- as.character(x)
  if (!is.null(respondent) && length(respondent) != length(x)) stop("respondent needs one entry for each answer", call. = FALSE)
  answers <- lapply(x, function(s) {
    a <- if (is.character(s) && !is.na(s) && nzchar(s)) tryCatch(jsonlite::fromJSON(s, simplifyVector = FALSE), error = function(e) NULL)
    ok <- tryCatch(is.list(a) && !is.null(names(a)) && identical(as.integer(a$knotly), 1L), error = function(e) FALSE, warning = function(w) FALSE)
    if (ok) {                                       # one odd answer must not spoil the others: keep only well-formed ties
      good <- Filter(function(t) is.list(t) && length(t) >= 3L && all(vapply(t[1:3], function(z) is.character(z) && length(z) == 1L && !is.na(z), TRUE)) &&
                       nzchar(t[[2]]) && t[[3]] %in% c("out", "in"), if (is.list(a$ties) && is.null(names(a$ties))) a$ties else list())
      a$ties <- good
      a
    }
  })
  who <- vapply(seq_along(x), function(i) {
    given <- if (is.null(respondent)) "" else trimws(as.character(respondent[i]))
    if (is.na(given) || !nzchar(given)) given <- one_str(answers[[i]]$me, 200L)
    if (nzchar(given)) given else paste("respondent", i)
  }, "")
  use <- which(!vapply(answers, is.null, TRUE))
  twice <- sum(duplicated(who[use]))
  if (twice) warning(twice, " answer(s) replaced by a later one of the same person", call. = FALSE)
  use <- use[!duplicated(who[use], fromLast = TRUE)]
  rows <- list()
  for (i in use) for (t in answers[[i]]$ties) {
    if (identical(t[[2]], who[i])) next                # nobody is tied to themselves
    other <- if (isTRUE(answers[[i]]$free == 1)) paste(who[i], "/", t[[2]]) else t[[2]]
    out <- t[[3]] != "in"
    from <- if (out) who[i] else other; to <- if (out) other else who[i]
    key <- paste(from, to, t[[1]], sep = "\r")
    r <- rows[[key]] %||% list(from = from, to = to, kind = t[[1]], by_sender = FALSE, by_receiver = FALSE)
    if (out) r$by_sender <- TRUE else r$by_receiver <- TRUE
    rows[[key]] <- r
  }
  col <- function(k, type) unname(vapply(rows, function(r) r[[k]], type))
  edges <- data.frame(from = col("from", ""), to = col("to", ""), kind = col("kind", ""),
                      by_sender = col("by_sender", TRUE), by_receiver = col("by_receiver", TRUE))
  people <- unique(c(who[use], edges$from, edges$to))
  at <- function(k) vapply(people, function(p) { i <- use[match(p, who[use])]; v <- if (!is.na(i)) answers[[i]][[k]]; if (length(v) == 1L && !is.list(v) && !is.na(v) && nzchar(as.character(v))) as.character(v) else NA_character_ }, "")
  vert <- data.frame(name = people, answered = people %in% who[use], consented_at = at("consent"), started_at = at("started"),
                     answered_at = at("at"), row.names = NULL)
  igraph::graph_from_data_frame(edges, directed = TRUE, vertices = vert)
}
