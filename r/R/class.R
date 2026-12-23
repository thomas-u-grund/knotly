#' Draw networks with a whole group
#'
#' Your screen opens in the web browser with a QR code and a live view; participants scan the code and answer on
#' their phones or laptops, all at the same time. \code{vignette("knotly")} explains it step by step.
#'
#' \describe{
#'   \item{\code{mode = "ego"}}{every participant draws their own network (by default a network map with "you" in
#'     the middle). The live view shows one small picture per participant, without names unless you turn them on.
#'     Participants press Send when they are done; drafts arrive before that.}
#'   \item{\code{mode = "shared"}}{the whole group draws one network together on a common canvas.}
#'   \item{\code{mode = "shared"} with \code{roster}}{participants pick their name and mark their ties in a list;
#'     the network is directed.}
#' }
#'
#' On your screen: \strong{Send to R}, \strong{Freeze} (hold the picture while you discuss it),
#' \strong{Close entries}, the QR code, and behind the gear layouts, colours, export, names and more.
#'
#' By default phones reach the session through a relay, so they only need internet; what they say is encrypted
#' with a key that is in the QR code. With \code{relay = FALSE} they connect to your computer directly, which
#' needs a network that lets devices reach each other.
#'
#' With \code{run_in = "r"} R answers the phones: R stays usable, but keep it idle while participants answer. With
#' \code{run_in = "browser"} your browser runs the session and R is free.
#'
#' @param mode \code{"ego"} or \code{"shared"}
#' @param title the heading of the instructor's screen
#' @inheritParams knotly
#' @param max_ties session with a roster: the most people a participant can choose for one question (and one direction);
#'   \code{NULL} (default) means no limit. The limit is also enforced by the server
#' @param guests session with a roster: how many people who are not on the roster each participant may add (a whole number from 1
#'   to 50; \code{NULL}, the default, means none). Added people appear in the participants' lists; behind \strong{Who joined} you can
#'   join an added person with someone on the roster, or remove them. The result marks them (\code{guest}, \code{added_by}). Needs
#'   no \code{css}.
#' @param min_ties session with a roster: the least people a participant must choose for a question before going on
#'   (checked on the phone only)
#' @param pick session with a roster: \code{"type"} shows empty places where the participant types a few letters and
#'   taps the matching name from the roster (up to \code{max_ties}, 5 if not given; only the first direction is asked);
#'   \code{"list"} shows every name. The default is \code{"type"} with one question and \code{"list"} when there are two
#'   directions (\code{labels} of length two, such as "I support" and "supports me")
#' @param avatars \code{FALSE} (default), \code{TRUE} or \code{"unique"}, or \code{"repeat"}: participants choose an avatar (an
#'   emoji) that stands for them on your screen and on their phone, in a session with a roster or a shared drawing where
#'   participants give their name. With \code{"unique"} (and \code{TRUE}) an avatar can be taken by one person only; with
#'   \code{"repeat"} up to 8 people can choose the same one, told apart by a ring of their own colour. The results have the
#'   node attributes \code{avatar} and \code{avatar_colour}
#' @param show_all with \code{pick = "type"}: keep a link "Show everyone" for those who cannot recall a name
#' @param names show names on the instructor's screen at the start (it can be switched there)
#' @param live shared mode without a roster: \code{TRUE} lets the phones see what the others draw, as it happens, for the
#'   first 30 phones (or give the number); later phones show only their own drawing. The default \code{FALSE} shows each
#'   phone only its own drawing, while your screen shows everybody's network together. Live view needs every phone to ask
#'   now and then, which costs many requests on a relay; it suits small groups
#' @param identify shared mode: every participant first says who they are and becomes a person of the network;
#'   the ties a participant draws are recorded as theirs (edge attribute \code{added_by})
#' @param roster shared mode with \code{identify}: the names of the group. Everybody is a node from the start, and
#'   instead of drawing, participants pick their name and mark their ties in a list. The network is directed.
#' @param labels with a \code{roster}: the two buttons beside each person, for a tie from the participant to the
#'   person and from the person to the participant; with one text only, participants report just their own ties to others.
#'   By default one button "Select" (participants name the people they mean). For both directions give two texts, for example
#'   \code{c("I support", "supports me")}
#' @param tie_about with a \code{roster}: questions about each person a participant chooses ("name interpreters"), a named
#'   list of choices, for example \code{list(strength = c("distant", "close", "very close"), known = c("family", "work", "friends"))}.
#'   The answers become edge attributes: the choice (\code{strength}) and its position (\code{strength_n}, 1 for the first
#'   choice), which makes valued ties. The first question also sets the width of the lines on your screen.
#' @param teams with a \code{roster}: names of teams, such as \code{c("Red", "Blue")}. Participants choose their team after they
#'   say who they are; it is a question in \code{about} called \code{team}, and the colours on your screen show it unless you set \code{color_by}.
#' @param language the language of the participants' phones and of your screen: \code{"en"} (English) or \code{"de"} (German).
#'   Texts you write yourself (questions, names, button texts) stay as you wrote them.
#' @param port the port; by default a free one
#' @param host the address of this computer in the local network; found by itself if \code{NULL}
#' @param url the address participants open, if not \code{http://host:port} (for example a tunnel of your own)
#' @param relay the address of a knotly relay (see \code{system.file("relay", package = "knotly")}). By default
#'   the public relay of knotly (option \code{knotly.relay}), so that phones reach the session from any network.
#'   \code{FALSE}: participants connect to this computer directly (also when \code{host} or \code{url} is given). R connects out to the relay, so no network settings are
#'   needed here; participants open the relay's address. Drawings pass through the relay but are not stored there.
#'   R must stay idle (not busy computing) while participants draw.
#' @param pin \code{TRUE} (or four or more characters of your own): participants also type a PIN, which is printed in
#'   the R console only, for you to say aloud
#' @param codes with a \code{roster}: \code{TRUE} (or a named character vector, name = code): every participant needs
#'   a personal code to take their name; see \code{knotly_codes()}. The list of names is then shown only after a code
#' @param browse open your screen in the web browser
#' @param show shared mode: what your screen shows for people: \code{"names"}, \code{"alias"} (random stand-ins such
#'   as P07; you can switch to the real names) or \code{"none"}. With \code{"alias"} and \code{"none"} the real names are
#'   not sent to your screen, and positions do not follow the roster. Phones always show the names.
#' @param css with a \code{roster}: participants also draw ties among others, as they see them: \code{"full"} (the whole
#'   session, instead of the list of own ties), \code{"random"} (\code{css_size} others) or \code{"alters"} (those they
#'   marked as tied to them); results with \code{knotly_css()}
#' @param css_size the number of others with \code{css = "random"}
#' @param result the name under which the button \code{Send to R} on your screen puts the result of
#'   \code{knotly_collect()} into your workspace (with \code{css}, also \code{<result>_css} from \code{knotly_css()})
#' @param question what participants are asked, shown on their phones
#' @param css_question with \code{css}: the question of the drawing step
#' @param rounds with a \code{roster}: several questions in turn, a named character vector such as
#'   \code{c(advice = "Who do you ask for advice?", friends = "Who are your friends?")}; the names become the kinds of tie
#' @param about with a \code{roster}: questions about the participant, a named list; a vector of choices or \code{""} for
#'   free text, such as \code{list(gender = c("female", "male", "other"), hometown = "")}; they become node attributes
#' @param autosave save what is entered to a file while the session runs: \code{TRUE} (a file \code{knotly-<date>-<code>.rds}
#'   in R's temporary folder, which is deleted when you quit R), a file name (use one for data you want to keep), or
#'   \code{FALSE}; open it with \code{knotly_load()}
#' @param tie_colors the colours of the ties, one for each kind of tie (the first also for ties without a kind); those not given stay
#'   as they are: grey first, then quiet colours
#' @param color_by what the node colours on your screen show at the start: a question in \code{about}, or \code{"groups"}; the colours
#'   are \code{colors}, in the order of the choices. You can change it on your screen
#' @param shape_by the same for the shapes (circle, square, triangle, diamond): a question in \code{about}
#' @param size_by the same for the node sizes: a question in \code{about} (numbers, or the choices from small to large), or
#'   \code{"chosen"} for how often somebody was chosen
#' @param run_in where the session runs: \code{"r"} (R answers the phones and must stay idle at the prompt) or
#'   \code{"browser"} (R writes the settings into a page that runs the session; it works through the relay. \code{Send to R}
#'   on that page saves a file in your downloads, which \code{knotly_collect()} reads)
#' @param consent for research: a text (or several lines) that participants see first; nothing is recorded before they agree.
#'   The times of consent, joining and answering are kept (node attributes, in UTC)
#' @param attributes ego session and shared drawing: what participants fill in for every person they draw, a character vector of
#'   names such as \code{c("age", "gender")} (free text), or a named list with categories, such as
#'   \code{list(gender = c("female", "male", "other"), age = "")}; \code{""} means free text. The first attribute with categories
#'   colours the people on the phone. They become node attributes
#' @param ask_name ego session: participants give their own name before they draw; this text says how to write it.
#'   It links the drawings on your screen, and \code{knotly_collect()} keeps it as the graph attribute \code{name}.
#'   \code{FALSE}: do not ask
#' @param poll how often (seconds) the pages talk to the server
#' @return an object of session \code{knotly_session}; print it for the addresses and counts
#' @examplesIf interactive()
#' cl <- knotly_session("shared", roster = c("Anna", "Ben", "Carla"))
#' g <- knotly_collect(cl)
#' knotly_stop(cl)
#'
#' cl <- knotly_session("ego", map = TRUE, sectors = c("family", "friends", "study", "others"))
#' # ... participants draw ...
#' maps <- knotly_collect(cl)               # a list of igraph objects, one per participant
#' knotly_stop(cl)
#'
#' cl <- knotly_session("shared", title = "Who knows whom in this session?")
#' g <- knotly_collect(cl)                  # one igraph object; node attribute added_by
#' @export
knotly_session <- function(mode = c("ego", "shared"), title = NULL, map = (mode == "ego"), rings = 3,
                         sectors = c("family", "friends", "work", "others"), kinds = NULL, attributes = NULL,
                         directed = FALSE, colors = NULL, names = (mode == "shared"), identify = (mode == "shared"),
                         roster = NULL, labels = NULL, port = NULL, host = NULL,
                         url = NULL, relay = NULL, pin = FALSE, codes = FALSE, show = NULL,
                         css = FALSE, css_size = 8, result = "knotly_result",
                         question = NULL, css_question = NULL, rounds = NULL, about = NULL,
                         autosave = getOption("knotly.autosave", TRUE),
                         tie_colors = NULL, color_by = NULL, shape_by = NULL, size_by = NULL,
                         run_in = getOption("knotly.run_in", "r"), consent = NULL,
                         ask_name = "first name and first letter of your surname, e.g. Anna B", browse = interactive(), poll = 1.5, live = FALSE,
                         max_ties = NULL, min_ties = NULL, guests = NULL, pick = NULL, show_all = TRUE, avatars = FALSE, tie_about = NULL, teams = NULL, language = "en") {
  language <- match.arg(language, c("en", "de"))
  avatar_kind <- avatar_mode(avatars)
  live_max <- if (isTRUE(live)) 30L else if (is.numeric(live) && length(live) == 1L && is.finite(live) && live > 0) as.integer(live) else 0L
  mode <- match.arg(mode)
  ask_name <- if (mode == "ego" && is.character(ask_name) && nzchar(trimws(paste(ask_name, collapse = " ")))) trimws(paste(ask_name, collapse = " ")) else FALSE
  if (mode == "shared" && isTRUE(map)) stop("a shared network is drawn on a plain canvas: use map = FALSE", call. = FALSE)
  if (!is.null(show)) {
    show <- match.arg(show, c("names", "alias", "none"))
    if (mode != "shared") stop("show is for shared mode", call. = FALSE)
    names <- show != "none"
  } else show <- "names"
  if (!is.null(teams)) {
    teams <- unique(trimws(as.character(teams))); teams <- teams[nzchar(teams)]
    if (length(teams) < 2) stop("teams: give two or more names", call. = FALSE)
    if (mode != "shared" || is.null(roster)) stop("teams need a roster", call. = FALSE)
    if ("team" %in% names(about)) stop("teams makes the question \"team\": about already has one with that name", call. = FALSE)
    about <- c(as.list(about), list(team = teams))
    if (is.null(color_by)) color_by <- "team"
  }
  about <- check_about(about)
  tie_about <- check_about(tie_about)
  if (length(tie_about) && (mode != "shared" || is.null(roster))) stop("tie_about needs a roster", call. = FALSE)
  if (any(vapply(tie_about, length, 1L) == 0L)) stop("tie_about: give the choices for every question", call. = FALSE)
  if (!is.null(consent)) {
    consent <- paste(as.character(consent[!is.na(consent)]), collapse = "\n")
    if (!nzchar(trimws(consent))) consent <- NULL
  }
  if (!is.null(rounds)) {
    if (is.null(names(rounds)) || any(!nzchar(names(rounds)))) stop("rounds needs a name for every question", call. = FALSE)
    if (!is.null(kinds)) stop("give rounds or kinds, not both", call. = FALSE)
    if (anyDuplicated(names(rounds))) stop("every question in rounds needs its own name", call. = FALSE)
    kinds <- names(rounds)
  }
  if (anyDuplicated(kinds)) stop("kinds must be different from each other", call. = FALSE)
  if (!is.numeric(poll) || length(poll) != 1L || !is.finite(poll) || poll <= 0) stop("poll must be a number of seconds above 0", call. = FALSE)
  if ((!is.null(rounds) || length(about)) && (mode != "shared" || is.null(roster))) stop("rounds and about need a roster", call. = FALSE)
  one_of <- function(value, more, what) {
    if (!is.null(value) && !(length(value) == 1 && value %in% c(names(about), more)))
      stop(what, " must be one of: ", paste(c(names(about), more), collapse = ", "), call. = FALSE)
  }
  one_of(color_by, "groups", "color_by"); one_of(shape_by, NULL, "shape_by"); one_of(size_by, "chosen", "size_by")
  if (is.null(title)) title <- if (mode == "ego") "Draw your network" else "Draw our network"
  list_mode <- mode == "shared" && !is.null(roster)
  if (isFALSE(css)) css <- NULL else {
    css <- match.arg(css, c("full", "random", "alters"))
    if (!list_mode) stop("css needs a roster", call. = FALSE)
  }
  # one button: participants name the people they mean; two texts (e.g. "I support", "supports me") give both directions
  plain_labels <- is.null(labels)
  if (plain_labels) labels <- "Select"
  if (list_mode) { directed <- TRUE; if (!length(labels) %in% 1:2) stop("labels needs one or two texts", call. = FALSE) }
  # one question: participants type names; two directions ("I support", "supports me"): the whole list
  pick <- if (is.null(pick)) (if (list_mode && length(labels) == 1L) "type" else "list") else match.arg(pick, c("list", "type"))
  if (!is.null(max_ties) && (!is.numeric(max_ties) || length(max_ties) != 1L || !is.finite(max_ties) || max_ties < 1 || max_ties > 200 || max_ties != round(max_ties))) stop("max_ties must be a whole number from 1 to 200", call. = FALSE)
  if (!is.null(min_ties) && (!is.numeric(min_ties) || length(min_ties) != 1L || !is.finite(min_ties) || min_ties < 1 || min_ties != round(min_ties) || (!is.null(max_ties) && min_ties > max_ties))) stop("min_ties must be a whole number of at least 1 and not above max_ties", call. = FALSE)
  if (!is.null(guests) && (!is.numeric(guests) || length(guests) != 1L || !is.finite(guests) || guests < 1 || guests > 50 || guests != round(guests))) stop("guests must be a whole number from 1 to 50", call. = FALSE)
  if (!is.null(guests) && !list_mode) stop("guests needs a roster", call. = FALSE)
  if (!is.null(guests) && !is.null(css)) stop("guests cannot be combined with css", call. = FALSE)
  if (!list_mode && (!is.null(max_ties) || !is.null(min_ties) || pick == "type")) stop("max_ties, min_ties and pick = \"type\" need a roster", call. = FALSE)
  if (pick == "type" && is.null(max_ties)) max_ties <- 5
  if (nzchar(avatar_kind) && !(list_mode || (mode == "shared" && isTRUE(identify)))) stop("avatars need a roster, or a shared drawing where participants give their name", call. = FALSE)
  attr_choices <- NULL
  if (is.list(attributes)) {                       # list(gender = c("female", "male"), age = ""): categories, or "" for free text
    if (is.null(names(attributes)) || any(!nzchar(names(attributes)))) stop("attributes: a list needs a name for each attribute", call. = FALSE)
    if (any(vapply(attributes, function(x) length(x) == 1L && nzchar(as.character(x)), TRUE))) stop("attributes: give two or more categories, or \"\" for free text", call. = FALSE)
    attr_choices <- lapply(Filter(function(x) length(x) > 1L, attributes), function(x) I(as.character(x)))
    attributes <- names(attributes)
  }
  data <- page_data(NULL, directed, map, rings, sectors, kinds, attributes, colors, tie_colors)
  if (length(attr_choices)) data$attrChoices <- attr_choices
  for_phones <- list(title = title, language = language, css = css, poll = round(poll * 1000), question = question %||% if (plain_labels && is.null(rounds) && is.null(kinds)) "Whom do you pick?",
                                                     tieColors = data$tieColors, cssQuestion = css_question %||% if (!is.null(rounds)) "" else if (plain_labels && identical(labels, "Select"))
                                                       (if (is.null(question)) "Who is tied to whom, as you see it?" else paste("As you see it:", question)) else if (identical(as.character(labels), c("I support", "supports me")))
                                                       "Who supports whom, as you see it?" else paste0("As you see it: who would say \"", labels[1], "\" about whom?"),
                                                     rounds = if (!is.null(rounds)) I(unname(as.character(rounds))),
                                                     about = I(lapply(names(about), function(k) list(name = k, choices = I(about[[k]])))),
                                                     labels = I(as.character(labels)), kinds = I(as.character(data$kinds)),
                                                     maxTies = if (is.null(max_ties)) 0L else as.integer(max_ties), minTies = if (is.null(min_ties)) 0L else as.integer(min_ties), guests = if (is.null(guests)) 0L else as.integer(guests),
                                                     pick = pick, showAll = isTRUE(show_all), avatars = avatar_kind, avatarList = I(AVATARS),
                                                     tieAbout = I(lapply(names(tie_about), function(k) list(name = k, choices = I(tie_about[[k]])))))
  for_screen <- list(canMerge = TRUE, mode = mode, title = title, language = language, tieWidth = if (length(tie_about)) length(tie_about[[1]]) else 0L, map = as.integer(isTRUE(map)),
             names = isTRUE(names), identify = mode == "shared" && isTRUE(identify), roster = list_mode, show = show, css = !is.null(css), kinds = I(as.character(data$kinds)),
             about = I(lapply(names(about), function(k) list(name = k, choices = I(about[[k]])))),
             colorBy = if (identical(color_by, "groups")) "grp" else color_by %||% "", shapeBy = shape_by %||% "", sizeBy = size_by %||% "",
             tieColors = data$tieColors, directed = as.integer(isTRUE(as.logical(data$directed))), colors = data$colors)
  run_in <- match.arg(run_in, c("r", "browser"))
  if (run_in == "browser") {
    if (!is.null(host) || !is.null(url) || isFALSE(relay)) stop("run_in = \"browser\" works through a relay: leave host and url empty", call. = FALSE)
    if (!is.null(roster)) roster <- unique(trimws(as.character(roster)))[nzchar(unique(trimws(as.character(roster))))]
    if (!is.null(roster) && length(roster) < 2) stop("roster needs at least two different names", call. = FALSE)
    if (!is.null(roster) && !(mode == "shared" && isTRUE(identify))) stop("roster needs mode = \"shared\" and identify = TRUE", call. = FALSE)
    if (!isFALSE(codes) && !list_mode) stop("codes need a roster", call. = FALSE)
    cl <- new.env()
    cl$mode <- mode; cl$open <- TRUE; cl$list_mode <- list_mode; cl$kinds <- as.character(data$kinds)
    cl$directed <- isTRUE(as.logical(data$directed)); cl$attrs <- as.character(data$attrs); cl$about <- about; cl$css <- css
    cl$students <- list(); cl$nodes <- list(); cl$ties <- list(); cl$claimed <- list()
    if (isTRUE(pin)) pin <- rand_chars(4L, as.character(0:9))
    if (!isTRUE(pin) && !isFALSE(pin) && !is.null(pin) &&
        !(length(pin) == 1L && !is.na(pin) && nchar(trimws(as.character(pin))) >= 4L))
      stop("pin must be TRUE, FALSE or a text of at least 4 characters", call. = FALSE)
    cl$pin <- if (isFALSE(pin) || is.null(pin)) NULL else toupper(as.character(pin))
    if (!isFALSE(codes)) cl$codes <- make_codes(codes, roster)
    page_settings <- data[setdiff(names(data), "classmode")]
    return(browser_start(cl, list(
      id = rand_chars(12L, c(letters, 0:9)),
      relay = sub("/+$", "", if (is.null(relay)) getOption("knotly.relay", RELAY) else relay),
      mode = mode, roster = I(as.character(roster)), labels = I(as.character(labels)), kinds = I(cl$kinds),
      directed = cl$directed, attrs = I(cl$attrs), about = for_screen$about, css = css, cssSize = max(2L, as.integer(css_size)),
      consent = consent, pin = cl$pin, codes = if (length(cl$codes)) as.list(cl$codes), show = show, identify = isTRUE(identify), page = page_settings,
      student = if (list_mode) for_phones else list(language = language, mode = mode, askName = ask_name, question = question, poll = round(poll * 1000), live = live_max, avatars = avatar_kind, avatarList = I(AVATARS), names = isTRUE(names),
                                                   identify = mode == "shared" && isTRUE(identify), roster = if (length(roster)) I(roster)),
      screen = c(for_screen, saves = TRUE)), browse))
  }
  code <- rand_chars(6L, c(LETTERS[-c(9, 15)], 2:9))   # no I, O, 0, 1
  tt <- rand_chars(24L, c(letters, 0:9))
  if (is.null(relay)) relay <- if (is.null(host) && is.null(url)) getOption("knotly.relay", RELAY) else FALSE
  if (isFALSE(relay)) relay <- NULL
  tun <- NULL
  if (!is.null(relay)) {
    relay <- sub("/+$", "", relay)
    tun <- relay_open(relay)
    code <- tun$code
    url <- relay
  }
  listen <- if (is.null(relay)) getOption("knotly.listen", "0.0.0.0") else "127.0.0.1"
  if (is.null(port)) port <- httpuv::randomPort(host = listen)
  if (is.null(url)) {
    if (is.null(host)) host <- lan_ip()
    url <- paste0("http://", host, ":", port, "/c/", code)
  } else url <- paste0(sub("/+$", "", url), "/c/", code)
  key <- if (!is.null(relay)) openssl::rand_bytes(32)        # phones and R talk encrypted through a relay
  if (!is.null(key)) url <- paste0(url, "#k=", url_key(key))
  identify <- mode == "shared" && isTRUE(identify)
  if (!is.null(roster)) {
    roster <- unique(trimws(as.character(roster))); roster <- roster[!is.na(roster) & nzchar(roster)]
    if (!identify) stop("roster needs mode = \"shared\" and identify = TRUE", call. = FALSE)
    if (length(roster) < 2) stop("roster needs at least two different names", call. = FALSE)
    if (anyDuplicated(tolower(roster))) stop("two names of the roster differ only in capital letters; please make them different", call. = FALSE)
  }
  data$classmode <- list(language = language, mode = mode, askName = ask_name, code = code, sealed = !is.null(key), question = question, poll = round(poll * 1000), live = live_max, avatars = avatar_kind, avatarList = I(AVATARS), names = isTRUE(names),
                         identify = identify, roster = if (length(roster)) I(roster) else NULL)
  cl <- new.env()
  cl$result <- result
  cl$workspace <- parent.frame()      # where Send to R puts the result
  cl$live_max <- live_max
  cl$mode <- mode; cl$identify <- identify; cl$code <- code; cl$url <- url; cl$open <- TRUE; cl$started <- Sys.time()
  cl$students <- list()            # by participant id: number, text, view, final, time
  cl$nodes <- list(); cl$ties <- list(); cl$v <- 0
  cl$kinds <- as.character(data$kinds); cl$directed <- isTRUE(as.logical(data$directed))
  cl$attrs <- as.character(data$attrs)
  cl$claimed <- list()              # node id -> participant id (identify)
  cl$list_mode <- list_mode
  cl$about <- about
  cl$tie_about <- tie_about
  cl$first <- list()                  # tie -> the order in which it appeared
  if (is.character(autosave) && !dir.exists(dirname(autosave))) stop("autosave: the folder ", dirname(autosave), " does not exist", call. = FALSE)
  cl$file <- if (isFALSE(autosave)) NULL else if (is.character(autosave)) autosave else
    file.path(tempdir(), sprintf("knotly-%s-%s.rds", format(Sys.time(), "%Y%m%d-%H%M"), code))
  cl$one_way <- list_mode && length(labels) == 1
  cl$max_ties <- if (is.null(max_ties)) 0L else as.integer(max_ties)
  cl$guests <- if (is.null(guests)) 0L else as.integer(guests)       # people each participant may add who are not on the roster
  cl$gone <- list()                  # common canvas: people the teacher joined with another: old id -> id that stays
  cl$touched <- list()               # common canvas: when each person was last changed (people with the same name are joined after a few seconds)
  cl$avatar_mode <- avatar_kind; cl$avatars <- list(); cl$reveal <- FALSE
  cl$css <- css
  cl$css_size <- max(2L, as.integer(css_size))
  cl$subset <- list()                # css random: by node id, whom the participant is asked about
  cl$key <- key
  cl$show <- show
  cl$alias <- character(0)           # by node id
  cl$relay <- relay
  if (isTRUE(pin)) pin <- rand_chars(4L, as.character(0:9))
  if (!isTRUE(pin) && !isFALSE(pin) && !is.null(pin) &&
      !(length(pin) == 1L && !is.na(pin) && nchar(trimws(as.character(pin))) >= 4L))
    stop("pin must be TRUE, FALSE or a text of at least 4 characters", call. = FALSE)
  cl$pin <- if (isFALSE(pin) || is.null(pin)) NULL else toupper(as.character(pin))
  cl$passed <- character(0)          # phones that gave the PIN
  cl$consent <- consent
  cl$consented <- list()             # by participant id: when they agreed
  cl$joined <- list()                # by node id: when the name was taken
  cl$wrong <- list()                 # times of wrong PINs and codes, by phone
  cl$wrong_all <- numeric(0)         # and of all phones together
  if (!isFALSE(codes)) {
    if (!list_mode) stop("codes need a roster", call. = FALSE)
    cl$codes <- make_codes(codes, roster)
  }
  if (list_mode) {
    roster_setup(cl, roster, shuffle = show != "names")
    page <- www_file("roster_student.html")
    i <- grep("/*ROSTER_DATA*/", page, fixed = TRUE)
    page[grep("/*SEAL_JS*/", page, fixed = TRUE)] <- paste(c(www_file("seal.js"), www_file("i18n.js")), collapse = "\n")
    page[i] <- paste0("const D = ", script_json(c(list(code = code, sealed = !is.null(key)), for_phones)), ";")
    student_page <- paste(page, collapse = "\n")
  } else student_page <- fill_template(data)

  teacher <- www_file("teacher.html")
  i <- grep("/*TEACHER_DATA*/", teacher, fixed = TRUE)
  td <- c(list(url = url, base = paste0("/t/", tt), qr = qr_svg(url)), for_screen)
  teacher[i] <- paste(c(www_file("i18n.js"), paste0("const T = ", script_json(td), ";"), "knotlyI18n(T.language);"), collapse = "\n")
  teacher_page <- paste(teacher, collapse = "\n")

  reply <- function(status, body = "", type = "application/json; charset=utf-8")
    list(status = status, headers = list("Content-Type" = type, "Cache-Control" = "no-store"), body = body)
  json <- function(x) reply(200L, as.character(jsonlite::toJSON(x, auto_unbox = TRUE, digits = NA, null = "null")))
  read_body <- function(req) {
    b <- req$rook.input$read()
    if (length(b) > 512 * 1024) return(NULL)
    tryCatch({
      s <- rawToChar(b); Encoding(s) <- "UTF-8"
      x <- jsonlite::fromJSON(s, simplifyVector = FALSE)
      if (is.list(x) && !is.null(names(x))) x else NULL            # a body is an object
    }, error = function(e) NULL)
  }
  student <- function(sid) {
    if (!is.character(sid) || length(sid) != 1 || !grepl("^[a-z0-9]{8,40}$", sid)) return(NULL)
    if (is.null(cl$students[[sid]])) {
      if (length(cl$students) >= 2000) return(NULL)
      cl$students[[sid]] <- list(number = length(cl$students) + 1L, text = NULL, view = NULL, final = FALSE, time = Sys.time(),
                                 me = NULL, node = NULL)
    }
    cl$students[[sid]]
  }
  shared_state <- function() list(nodes = unname(lapply(cl$nodes, function(v) { v$student <- !is.null(cl$claimed[[v$id]]); with_avatar(cl, v) })),
                                   ties = unname(cl$ties))
  # a participant says who they are: an existing person of that name (not yet taken) or a new one
  join <- function(sid, s, name) {
    name <- substr(trimws(gsub("[\t\r\n]+", " ", name)), 1, 60)
    if (!nzchar(name)) return(list(error = "Please give your name."))
    if (length(roster) && !(name %in% roster)) return(list(error = "Please choose your name from the list."))
    ids <- names(cl$nodes)
    hit <- ids[vapply(cl$nodes, function(v) tolower(v$name) == tolower(name), TRUE)]
    hit <- hit[!vapply(hit, function(i) !is.null(cl$claimed[[i]]) && cl$claimed[[i]] != sid, TRUE)]
    taken <- any(vapply(cl$nodes, function(v) tolower(v$name) == tolower(name), TRUE)) && !length(hit)
    if (taken) return(list(error = paste0(name, " is already taken. Add an initial, for example ", name, " K.")))
    if (length(hit)) id <- hit[1]
    else {
      if (length(cl$nodes) >= 2000) return(list(error = "The network is full."))
      id <- rand_chars(10L, c(letters, 0:9))
      k <- length(cl$nodes); a <- k * 2.399963; r <- 70 * sqrt(k + 0.6)     # a sunflower: nobody on top of another
      cl$nodes[[id]] <- list(id = id, name = name, group = 1L, shape = 1L, x = 450 + r * cos(a), y = 400 + r * sin(a),
                             attrs = list(), by = s$number)
    }
    if (!is.null(s$node) && !identical(s$node, id)) cl$claimed[[s$node]] <- NULL
    cl$claimed[[id]] <- sid
    s$me <- cl$nodes[[id]]$name; s$node <- id; cl$students[[sid]] <- s
    cl$v <- cl$v + 1
    c(list(number = s$number, open = cl$open, me = s$me), if (has_avatars(cl)) avatar_info(cl, sid))
  }
  apply_op <- function(op, by) {
    if (!is.list(op) || is.null(names(op))) return()
    if (!is.null(op$del)) {
      if (!one_id(op$del)) return()
      id <- op$del
      if (!is.null(cl$claimed[[id]])) return()
      if (identical(op$what, "tie")) cl$ties[[id]] <- NULL
      else {
        cl$nodes[[id]] <- NULL
        drop <- vapply(cl$ties, function(t) identical(t$a, id) || identical(t$b, id), TRUE)
        if (length(drop)) cl$ties <- cl$ties[!drop]
      }
    } else if (!is.null(op$node)) {
      r <- op$node
      if (!is.list(r) || is.null(names(r)) || !one_id(r$id) || !is.null(cl$gone[[r$id]]) || length(cl$nodes) >= 2000) return()
      old <- cl$nodes[[r$id]]
      if (!(!is.null(cl$claimed[[r$id]]) && !is.null(old)) && !nzchar(trimws(one_str(r$name, 80L)))) return()      # a person needs a name
      name <- if (!is.null(cl$claimed[[r$id]]) && !is.null(old)) old$name else one_str(r$name, 80L)
      kept <- list()
      if (is.list(r$attrs) && !is.null(names(r$attrs)))
        for (a in intersect(names(r$attrs), cl$attrs)) kept[[a]] <- if (is.numeric(r$attrs[[a]]) && length(r$attrs[[a]]) == 1L) r$attrs[[a]] else one_str(r$attrs[[a]], 80L)
      cl$touched[[r$id]] <- as.numeric(Sys.time())
      cl$nodes[[r$id]] <- list(id = r$id, name = name,
                               group = one_int(r$group, 1L), shape = one_int(r$shape, 1L),
                               x = one_num(r$x, 0), y = one_num(r$y, 0),
                               attrs = kept, by = if (is.null(old)) by else old$by)
    } else if (!is.null(op$tie)) {
      r <- op$tie
      if (is.list(r) && !is.null(names(r))) { r$a <- to_id(cl, r$a); r$b <- to_id(cl, r$b) }       # people joined by the teacher
      if (!is.list(r) || is.null(names(r)) || !one_id(r$id) || !one_id(r$a) || !one_id(r$b) || identical(r$a, r$b) ||
          is.null(cl$nodes[[r$a]]) || is.null(cl$nodes[[r$b]]) || length(cl$ties) >= 10000) return()
      old <- cl$ties[[r$id]]
      kind <- if (is.null(r$kind)) 0L else one_int(r$kind, -1L)
      if (kind < 0L || kind > length(cl$kinds)) return()                 # a kind that does not exist: no tie
      # two participants drawing the same tie (same kind; in an undirected network in either direction): keep one
      same <- vapply(cl$ties, function(t) !identical(t$id, r$id) && t$kind == kind &&
                       ((t$a == r$a && t$b == r$b) || (!cl$directed && t$a == r$b && t$b == r$a)), TRUE)
      if (any(same)) return()
      cl$ties[[r$id]] <- list(id = r$id, a = r$a, b = r$b, value = one_num(r$value, 1), kind = kind,
                              by = if (is.null(old)) by else old$by)
    }
  }

  app <- list(call = function(req) {
    p <- req$PATH_INFO; m <- req$REQUEST_METHOD
    sp <- paste0("/c/", code); tp <- paste0("/t/", tt)
    b <- if (m == "POST") read_body(req)
    merge_same(cl)
    if (m == "POST" && startsWith(p, paste0(sp, "/")) && !is.null(cl$pin)) {
      asked <- pin_check(cl, b$sid, b$pin)
      if (!is.null(asked)) return(json(asked))
    }
    # nothing is recorded before they agree
    if (m == "POST" && startsWith(p, paste0(sp, "/")) && !is.null(cl$consent) && !is.null(s <- student(b$sid)) && is.null(cl$consented[[b$sid]])) {
      if (!isTRUE(b$consent)) return(json(list(open = cl$open, consent = cl$consent)))
      cl$consented[[b$sid]] <- as.numeric(Sys.time())
    }
    if (m == "GET" && p == sp) return(reply(200L, student_page, "text/html; charset=utf-8"))
    if (m == "GET" && p == tp) return(reply(200L, teacher_page, "text/html; charset=utf-8"))
    if (m == "POST" && p == paste0(sp, "/draft") && mode == "ego") {
      s <- student(b$sid)
      if (is.null(s)) return(reply(400L, "{}"))
      if (is.character(b$text) && length(b$text) == 1L && !is.na(b$text) && cl$open) {
        s$text <- drawing_text(b$text); s$view <- clean_view(b$view); s$final <- isTRUE(b$final); s$time <- Sys.time()
        cl$students[[b$sid]] <- s
      }
      return(json(list(number = s$number, open = cl$open)))
    }
    if (has_avatars(cl) && m == "POST" && p == paste0(sp, "/avatar")) {
      if (is.null(student(b$sid))) return(reply(400L, "{}"))
      return(json(avatar_choose(cl, b$sid, b$avatar)))
    }
    if (list_mode && m == "POST" && p == paste0(sp, "/view")) {
      if (is.null(student(b$sid))) return(reply(400L, "{}"))
      return(json(roster_view(cl, b$sid)))
    }
    if (list_mode && isTRUE(cl$guests > 0L) && m == "POST" && p == paste0(sp, "/guest")) {
      if (is.null(student(b$sid))) return(reply(400L, "{}"))
      return(json(roster_guest(cl, b$sid, b$name)))
    }
    if (list_mode && m == "POST" && p == paste0(tp, "/guest-merge")) {      # your screen only
      ok <- tryCatch(roster_guest_merge(cl, one_str(b$name, 200L), if (is.null(b$into)) NULL else one_str(b$into, 200L)), error = function(e) FALSE)
      return(if (isTRUE(ok)) json(list(ok = TRUE)) else reply(400L, "{}"))
    }
    if (!list_mode && mode == "shared" && m == "POST" && p == paste0(tp, "/canvas-merge")) {      # your screen only
      ok <- tryCatch(canvas_merge(cl, one_str(b$from, 80L), one_str(b$into, 80L)), error = function(e) FALSE)
      return(if (isTRUE(ok)) json(list(ok = TRUE)) else reply(400L, "{}"))
    }
    if (list_mode && m == "POST" && p %in% paste0(sp, c("/join", "/report"))) {
      s <- student(b$sid)
      if (is.null(s)) return(reply(400L, "{}"))
      return(json(if (endsWith(p, "/join")) roster_join(cl, b$sid, b$name, b$code) else roster_report(cl, b$sid, b$ties, b$final, b$css, b$unsure, b$about)))
    }
    if (list_mode && m == "POST" && p %in% paste0(tp, c("/release", "/restore"))) {      # your screen only
      ok <- tryCatch({
        if (endsWith(p, "/release")) knotly_release(cl, b$name, isTRUE(b$keep)) else knotly_restore(cl, b$name)
        TRUE
      }, error = function(e) FALSE)
      return(if (ok) json(list(ok = TRUE)) else reply(400L, "{}"))
    }
    if (m == "POST" && p == paste0(sp, "/join") && identify && !list_mode) {
      s <- student(b$sid)
      if (is.null(s)) return(reply(400L, "{}"))
      if (is.null(b$name)) return(json(c(list(number = s$number, open = cl$open, me = s$me), if (has_avatars(cl)) avatar_info(cl, b$sid))))
      if (!cl$open) return(json(list(error = "Entries are closed.", open = FALSE)))
      if (!is.character(b$name) || length(b$name) != 1L || is.na(b$name)) return(json(list(error = "Please give your name.")))
      return(json(join(b$sid, s, b$name)))
    }
    if (m == "POST" && p == paste0(sp, "/sync") && mode == "shared" && !list_mode) {
      s <- student(b$sid)
      if (is.null(s)) return(reply(400L, "{}"))
      ops <- if (is.list(b$ops) && is.null(names(b$ops))) b$ops else list()
      if (cl$open && length(ops) && (!identify || !is.null(s$me))) {    # say who you are first
        for (op in ops) apply_op(op, s$number)
        cl$v <- cl$v + 1
        s$time <- Sys.time(); cl$students[[b$sid]] <- s
      }
      if (identify && is.null(s$me)) return(json(list(number = s$number, open = cl$open)))
      out <- list(number = s$number, open = cl$open, v = cl$v, me = s$me)
      if (has_avatars(cl)) out <- c(out, avatar_info(cl, b$sid))
      if (isTRUE(cl$live_max > 0L)) out$live <- s$number <= cl$live_max
      if (!isTRUE(b$quiet) && !identical(one_num(b$since, NA_real_), as.numeric(cl$v))) out$state <- shared_state()
      return(json(out))
    }
    if (m == "GET" && p == paste0(tp, "/state")) {
      st <- lapply(unname(cl$students), function(s) list(number = s$number, final = s$final, view = s$view))
      shared <- if (list_mode) list(nodes = shared_state()$nodes, ties = roster_ties(cl)) else shared_state()
      q <- as.character(req$QUERY_STRING %||% "")
      if (!is.null(cl$css) && grepl("view=consensus", q)) shared$ties <- consensus_ties(cl)
      if (mode == "shared") shared <- decorate(cl, shared, groups = grepl("groups=1", q))
      if (cl$show == "none" || (cl$show == "alias" && !grepl("real=1", q))) shared <- masked(cl, shared)
      out <- list(open = cl$open, reveal = isTRUE(cl$reveal), students = st, shared = shared)
      if (list_mode && (cl$show == "names" || grepl("people=1", q))) out$roster <- roster_status(cl)
      if (list_mode && isTRUE(cl$guests > 0L) && (cl$show == "names" || grepl("people=1", q))) out$guests <- guest_rows(cl)
      return(json(out))
    }
    if (m == "POST" && p == paste0(tp, "/send")) return(json(send_to_r(cl, b$merged)))       # your screen only
    if (list_mode && m == "POST" && p %in% paste0(tp, c("/reveal", "/unreveal"))) {
      cl$reveal <- endsWith(p, "/reveal")
      return(json(list(reveal = cl$reveal)))
    }
    if (m == "POST" && p %in% paste0(tp, c("/close", "/open"))) {
      cl$open <- endsWith(p, "/open")
      return(json(list(open = cl$open)))
    }
    reply(404L, "{}")
  })
  app <- local({                        # after what participants send: note the new ties, and save
    inner <- app$call
    list(call = function(req) {
      res <- tryCatch(inner(req), error = function(e) reply(400L, "{}"))      # whatever a phone sends, the answer says nothing of R
      tryCatch(if (req$REQUEST_METHOD == "POST") { if (mode == "shared") stamp(cl); if (!endsWith(req$PATH_INFO, "/join") || list_mode) save_soon(cl) },
               error = function(e) NULL)
      res
    })
  })
  app <- sealed(cl, app, paste0("/c/", code, "/"))
  cl$app <- app
  cl$server <- httpuv::startServer(listen, port, app)
  if (!is.null(tun)) relay_start(cl, app, relay, tun)
  cl$teacher <- paste0("http://127.0.0.1:", port, "/t/", tt)
  class(cl) <- "knotly_session"
  if (is.function(browse)) browse(cl$teacher) else if (isTRUE(browse)) utils::browseURL(cl$teacher)
  print(cl)
  invisible(cl)
}

# the button on your screen: the result as it is now goes into the workspace knotly_session() was called from
# the merged personal networks of the instructor's screen (people combined by hand included) as one graph
# the common canvas: two people who are one. The teacher joins them; what a phone still says about the one that went goes to the other
to_id <- function(cl, x) {
  k <- 0L
  while (is.character(x) && length(x) == 1L && !is.na(x) && !is.null(cl$gone[[x]]) && k < 50L) { x <- cl$gone[[x]]; k <- k + 1L }
  x
}
canvas_merge <- function(cl, drop, keep) {
  f <- cl$nodes[[drop]]; t <- cl$nodes[[keep]]
  if (isTRUE(cl$list_mode) || !identical(cl$mode, "shared") || is.null(f) || is.null(t) || identical(drop, keep)) return(FALSE)
  if (!is.null(cl$claimed[[drop]]) && !is.null(cl$claimed[[keep]])) return(FALSE)          # two phones cannot be one person
  if (!is.null(cl$claimed[[drop]])) {                                                        # the phone goes on as the person that stays
    sid <- cl$claimed[[drop]]
    cl$claimed[[drop]] <- NULL; cl$claimed[[keep]] <- sid
    s <- cl$students[[sid]]
    if (!is.null(s)) { s$node <- keep; s$me <- t$name; cl$students[[sid]] <- s }
    if (!is.null(cl$avatars[[drop]]) && is.null(cl$avatars[[keep]])) cl$avatars[[keep]] <- cl$avatars[[drop]]
  }
  cl$avatars[[drop]] <- NULL
  seen <- character(); ties <- list()
  for (tie in cl$ties) {
    a <- if (identical(tie$a, drop)) keep else tie$a
    b <- if (identical(tie$b, drop)) keep else tie$b
    if (identical(a, b)) next
    k <- paste(c(if (isTRUE(cl$directed) || a < b) c(a, b) else c(b, a), tie$kind), collapse = " ")
    if (k %in% seen) next
    seen <- c(seen, k); tie$a <- a; tie$b <- b; ties[[tie$id]] <- tie
  }
  cl$ties <- ties
  cl$nodes[[keep]]$attrs <- utils::modifyList(f$attrs %||% list(), t$attrs %||% list())
  for (i in names(cl$gone)) if (identical(cl$gone[[i]], drop)) cl$gone[[i]] <- keep
  cl$gone[[drop]] <- keep
  cl$nodes[[drop]] <- NULL
  cl$v <- cl$v + 1
  TRUE
}

# people with the same name are one person: when two people on the common canvas have had the same name for a few seconds (not while
# it is still being typed), they are joined; the phone of one stays with the person. Not for the names n1, n2, ... that are given first.
name_key <- function(x) {
  x <- iconv(as.character(x), to = "ASCII//TRANSLIT")
  tolower(trimws(gsub("\\s+", " ", x)))
}
merge_same <- function(cl, now = as.numeric(Sys.time())) {
  if (isTRUE(cl$list_mode) || !identical(cl$mode, "shared") || isFALSE(cl$same_name) || length(cl$nodes) < 2L) return(invisible())
  keys <- vapply(cl$nodes, function(v) name_key(v$name), "")
  ids <- names(cl$nodes)
  for (k in unique(keys[duplicated(keys)])) {
    if (is.na(k) || !nzchar(k) || grepl("^n[0-9]+$", k)) next
    g <- ids[keys == k]
    if (any(now - vapply(g, function(i) cl$touched[[i]] %||% 0, 0) < 4)) next
    claimed <- g[vapply(g, function(i) !is.null(cl$claimed[[i]]), TRUE)]
    keep <- if (length(claimed)) claimed[1] else g[1]
    for (i in setdiff(g, keep)) if (is.null(cl$claimed[[i]]) || is.null(cl$claimed[[keep]])) canvas_merge(cl, i, keep)
  }
  invisible()
}

merged_graph <- function(m, mode = "ego") {
  nodes <- rows(m$nodes); ties <- rows(m$ties)
  if (!length(nodes) || length(nodes) > 5000L) return(NULL)
  name <- make.unique(vapply(nodes, function(v) { n <- one_str(v$name, 200L); if (nzchar(n)) n else "?" }, ""), sep = "_")
  student <- vapply(nodes, function(v) isTRUE(v$student), TRUE)
  from <- vapply(ties, function(t) one_int(t$a, NA_integer_), 1L); to <- vapply(ties, function(t) one_int(t$b, NA_integer_), 1L)
  ok <- !is.na(from) & !is.na(to) & from >= 1L & to >= 1L & from <= length(nodes) & to <= length(nodes) & from != to
  edges <- data.frame(from = name[from[ok]], to = name[to[ok]], kind = vapply(ties[ok], function(t) one_int(t$kind, 0L), 1L), stringsAsFactors = FALSE)
  igraph::graph_from_data_frame(edges, directed = isTRUE(m$directed), vertices = data.frame(name = name, student = student, stringsAsFactors = FALSE))
}
send_to_r <- function(cl, merged = NULL) tryCatch({
  got <- knotly_collect(cl)
  assign(cl$result, got, envir = cl$workspace)
  what <- cl$result
  if (cl$mode == "ego" && is.list(merged) && length(rows(merged$nodes))) {
    g <- merged_graph(merged)
    if (!is.null(g)) {
      assign(paste0(cl$result, "_merged"), g, envir = cl$workspace)
      what <- paste(what, "and", paste0(cl$result, "_merged"))
    }
  }
  if (!is.null(cl$css)) {
    assign(paste0(cl$result, "_css"), knotly_css(cl), envir = cl$workspace)
    what <- paste(what, "and", paste0(cl$result, "_css"))
  }
  message("Sent to R: ", what)
  list(ok = TRUE, what = what)
}, error = function(e) list(ok = FALSE, error = conditionMessage(e)))

# random stand-ins for people, given when first needed
aliases <- function(cl, ids) {
  new <- setdiff(ids, names(cl$alias))
  if (length(new)) {
    free <- setdiff(seq_len(max(length(cl$nodes), 99)), as.integer(substring(cl$alias, 2)))
    cl$alias[new] <- sprintf("P%02d", free[sample.int(length(free), length(new))])
  }
  unname(cl$alias[ids])
}
# the state for your screen without names: the ids say nothing either, and the order is that of the aliases
masked <- function(cl, shared) {
  ids <- vapply(shared$nodes, function(v) v$id, "")
  a <- aliases(cl, ids)
  label <- if (cl$show == "none") rep("", length(a)) else a
  open <- names(cl$about)[lengths(cl$about) == 0]                       # free text could give names away
  nodes <- lapply(order(a), function(i) {
    v <- shared$nodes[[i]]
    v$about <- v$about[setdiff(names(v$about), open)]
    c(list(id = a[i], name = label[i]), v[intersect(c("group", "shape", "x", "y", "student", "about", "grp", "avatar", "avatar_colour"), names(v))])
  })
  ties <- lapply(shared$ties, function(t) { t$a <- a[match(t$a, ids)]; t$b <- a[match(t$b, ids)]; t[intersect(c("a", "b", "kind", "t", "value"), names(t))] })
  list(nodes = nodes, ties = ties)
}
# an export without names: aliases for names, in the order of the aliases, without positions
anonymise <- function(cl, g) {
  ids <- names(cl$nodes)
  a <- aliases(cl, ids)
  real <- igraph::V(g)$name                       # the vertices are in the order of the nodes
  v <- igraph::as_data_frame(g, "vertices"); e <- igraph::as_data_frame(g, "edges")
  for (col in intersect("added_by", names(v))) v[[col]] <- a[match(v[[col]], real)]
  if ("added_by" %in% names(e)) e$added_by <- a[match(e$added_by, real)]
  e$from <- a[match(e$from, real)]; e$to <- a[match(e$to, real)]
  v$name <- a
  v <- v[order(a), setdiff(names(v), c("x", "y", names(cl$about)[lengths(cl$about) == 0])), drop = FALSE]
  igraph::graph_from_data_frame(e, directed = igraph::is_directed(g), vertices = v)
}

# the public relay (inst/relay/cloudflare)
RELAY <- "https://relay.knotly.workers.dev"

# What a phone sends is checked field by field: one value of the right kind, or nothing.
one_str <- function(x, n = 80L) if (is.character(x) && length(x) == 1L && !is.na(x)) substr(x, 1L, n) else ""
one_num <- function(x, d) if (is.numeric(x) && length(x) == 1L && is.finite(x)) as.numeric(x) else d
one_int <- function(x, d) { v <- one_num(x, NA_real_); if (is.na(v)) d else as.integer(max(-1e6, min(1e6, trunc(v)))) }
one_id <- function(x) is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x) && nchar(x) <= 80L
# an absent kind is 0; anything else that is not one whole number is NA
kind_of <- function(x) if (is.null(x)) 0L else one_int(x, NA_integer_)
# a list of records (an array of objects); anything else is empty
rows <- function(x) if (is.list(x) && is.null(names(x))) Filter(function(t) is.list(t) && !is.null(names(t)), x) else list()
# the small description of a drawing for the teacher's screen; anything else is dropped
clean_view <- function(v) {
  if (!is.list(v) || is.null(names(v)) || !is.list(v$nodes) || !is.null(names(v$nodes)) || length(v$nodes) > 2000L) return(NULL)
  ok <- function(n) is.list(n) && length(n) >= 6L && all(vapply(n[1:5], function(z) is.numeric(z) && length(z) == 1L && is.finite(z), TRUE)) &&
    is.character(n[[6]]) && length(n[[6]]) == 1L && !is.na(n[[6]])
  if (!all(vapply(v$nodes, ok, TRUE))) return(NULL)
  nodes <- lapply(v$nodes, function(n) list(n[[1]], n[[2]], n[[3]], n[[4]], n[[5]], substr(n[[6]], 1L, 80L)))
  ties <- list()
  for (t in utils::head(if (is.list(v$ties)) v$ties else list(), 10000L))
    if (is.list(t) && length(t) >= 2L && is.numeric(t[[1]]) && is.numeric(t[[2]]) && length(t[[1]]) == 1L && length(t[[2]]) == 1L &&
        is.finite(t[[1]]) && is.finite(t[[2]]) && t[[1]] >= 0 && t[[2]] >= 0 && t[[1]] < length(nodes) && t[[2]] < length(nodes))
      ties[[length(ties) + 1L]] <- list(as.integer(t[[1]]), as.integer(t[[2]]), if (length(t) >= 3L) one_int(t[[3]], 0L) else 0L)
  list(me = one_str(v$me), map = if (isTRUE(v$map) || identical(v$map, 1L) || identical(v$map, 1)) 1L else 0L,
       rings = max(1L, min(10L, one_int(v$rings, 1L))), directed = if (isTRUE(v$directed) || identical(v$directed, 1L) || identical(v$directed, 1)) 1L else 0L,
       sectors = lapply(utils::head(if (is.list(v$sectors)) v$sectors else list(), 12L), one_str, 40L), nodes = nodes, ties = ties)
}
# the drawing as text: only the lines of the file format, so that nothing else can be written into the results
drawing_text <- function(s) {
  l <- strsplit(substr(s, 1L, 512L * 1024L), "\n", fixed = TRUE)[[1]]
  paste0(paste(l[grepl("^(nwdraw|A|K|R|N|T)(\t|$)", l)], collapse = "\n"), "\n")
}

# At most 30 wrong PINs or codes a minute for each phone, and 300 for all of them (a phone can have any number of ids),
# so that they cannot be tried one after another. The right PIN or code is always accepted: one phone cannot lock out the others.
too_many <- function(cl, sid = "") {
  t <- as.numeric(Sys.time()) - 60
  if (!is.list(cl$wrong)) cl$wrong <- list()
  cl$wrong_all <- Filter(function(x) x > t, as.numeric(cl$wrong_all))
  mine <- Filter(function(x) x > t, as.numeric(cl$wrong[[sid]]))
  length(mine) >= 30L || length(cl$wrong_all) >= 300L
}
wrong_try <- function(cl, sid) {
  too_many(cl, sid)
  now <- as.numeric(Sys.time())
  cl$wrong[[sid]] <- c(Filter(function(x) x > now - 60, as.numeric(cl$wrong[[sid]])), now)
  cl$wrong_all <- c(cl$wrong_all, now)
}
pin_check <- function(cl, sid, pin) {
  if (!is.character(sid) || length(sid) != 1 || is.na(sid) || !nzchar(sid) || nchar(sid) > 64) return(list(pin = TRUE))
  if (sid %in% cl$passed) return(NULL)
  given <- toupper(trimws(one_str(pin, 200L)))
  if (nzchar(given) && identical(given, cl$pin)) { cl$passed <- c(cl$passed, sid); return(NULL) }
  if (too_many(cl, sid)) return(list(pin = TRUE, error = "Too many wrong tries. Wait a minute."))
  if (nzchar(given)) wrong_try(cl, sid)
  list(pin = TRUE, error = if (nzchar(given)) "That PIN is not right." else NULL)
}

`%||%` <- function(a, b) if (is.null(a)) b else a

#' @export
print.knotly_session <- function(x, ...) {
  if (identical(x$run_in, "browser")) {
    cat("knotly session (", x$mode, "), running in your browser\n", sep = "")
    cat("  your screen:     ", x$page, "\n", sep = "")
    if (!is.null(x$pin)) cat("  PIN (say it):    ", x$pin, "\n", sep = "")
    if (!is.null(x$codes)) cat("  personal codes:  knotly_codes()\n")
    cat("  results:         press \"Send to R\" on your screen, then knotly_collect()\n")
    return(invisible(x))
  }
  n <- length(x$students)
  cat("knotly session (", x$mode, "), ", if (x$open) "open" else "closed", "\n", sep = "")
  cat("  participants open:   ", x$url, "\n", sep = "")
  cat("  your screen:     ", x$teacher, "\n", sep = "")
  if (x$open && !is.null(x$file)) cat("  saved to:        ", x$file, "\n", sep = "")
  if (!is.null(x$pin)) cat("  PIN (say it):    ", x$pin, "\n", sep = "")
  if (!is.null(x$codes)) cat("  personal codes:  knotly_codes()\n")
  if (!is.null(x$relay)) cat("  through the relay ", x$relay, "; keep R idle while participants draw\n", sep = "")
  if (x$mode == "ego") cat("  ", n, " drawing, ", sum(vapply(x$students, function(s) isTRUE(s$final), TRUE)), " sent\n", sep = "")
  else if (isTRUE(x$list_mode)) cat("  ", length(x$claimed), " of ", length(x$nodes), " joined; ", length(roster_ties(x)), " ties\n", sep = "")
  else cat("  ", n, " drawing; ", length(x$nodes), " nodes, ", length(x$ties), " ties\n", sep = "")
  invisible(x)
}

#' Get the results of a session, close it, stop it
#'
#' \code{knotly_collect()} returns what has arrived so far and can be called at any time. \code{knotly_close()}
#' stops all changes, \code{knotly_reopen()} allows them again, and \code{knotly_stop()} ends the session. For a
#' session with \code{run_in = "browser"}, press \strong{Send to R} on your screen before collecting; closing and
#' reopening are done there.
#'
#' @param cl the object returned by \code{knotly_session()}
#' @param sent_only ego mode: only the drawings that were sent (otherwise also the drafts)
#' @param anonymous shared mode: aliases instead of names, without positions
#' @return ego mode: a named list of igraph objects (names \code{"#1"}, \code{"#2"}, ...; graph attribute
#'   \code{sent}). Shared mode: one igraph object; node attribute \code{added_by} (the number of the participant).
#'   With a roster: a directed igraph; node attributes \code{answered} and \code{done}, edge attributes
#'   \code{by_sender} and \code{by_receiver} (who reported the tie). Also \code{consented_at}, \code{joined_at} and
#'   \code{answered_at} (UTC).
#' @export
knotly_collect <- function(cl, sent_only = FALSE, anonymous = FALSE) {
  stopifnot(inherits(cl, "knotly_session"))
  refresh(cl)
  if (anonymous && cl$mode == "ego") stop("anonymous is for shared mode", call. = FALSE)
  if (cl$mode == "ego") {
    s <- cl$students[vapply(cl$students, function(s) !is.null(s$text) && (!sent_only || isTRUE(s$final)), TRUE)]
    s <- s[order(vapply(s, function(z) z$number, 1L))]
    out <- lapply(s, function(z) {
      g <- tryCatch(parse_nwdraw(strsplit(z$text, "\n", fixed = TRUE)[[1]]), error = function(e) NULL)
      if (!is.null(g)) {
        igraph::graph_attr(g, "sent") <- isTRUE(z$final); igraph::graph_attr(g, "student") <- z$number
        if (length(z$view$me) && nzchar(z$view$me)) igraph::graph_attr(g, "name") <- as.character(z$view$me)
      }
      g
    })
    names(out) <- sprintf("#%d", vapply(s, function(z) z$number, 1L))
    return(Filter(Negate(is.null), out))
  }
  if (isTRUE(cl$list_mode)) return(if (anonymous) anonymise(cl, roster_collect(cl)) else roster_collect(cl))
  nd <- unname(cl$nodes); td <- unname(cl$ties)
  nm <- vapply(nd, function(v) if (nzchar(v$name)) v$name else v$id, "")
  nm <- make.unique(nm, sep = "_")
  ids <- vapply(nd, function(v) v$id, "")
  vert <- data.frame(name = nm, group = vapply(nd, function(v) v$group, 1L),
                     shape = SHAPES[pmin(pmax(vapply(nd, function(v) v$shape, 1L), 1L), 4L)],
                     x = vapply(nd, function(v) v$x, 1), y = 800 - vapply(nd, function(v) v$y, 1),
                     added_by = vapply(nd, function(v) as.integer(v$by %||% NA), 1L), stringsAsFactors = FALSE)
  if (isTRUE(cl$identify)) {
    vert$student <- ids %in% names(cl$claimed)
    if (has_avatars(cl)) {
      vert$avatar <- vapply(ids, function(i) cl$avatars[[i]]$a %||% NA_character_, "", USE.NAMES = FALSE)
      vert$avatar_colour <- vapply(ids, function(i) as.integer(cl$avatars[[i]]$k %||% NA_integer_), 1L, USE.NAMES = FALSE)
    }
    who <- vapply(cl$students, function(s) s$me %||% NA_character_, "")
    num <- vapply(cl$students, function(s) s$number, 1L)
    vert$added_by <- unname(who[match(vert$added_by, num)])
  }
  for (a in cl$attrs) vert[[a]] <- vapply(nd, function(v) as.character(v$attrs[[a]] %||% NA), "")
  ed <- data.frame(from = nm[match(vapply(td, function(t) t$a, ""), ids)], to = nm[match(vapply(td, function(t) t$b, ""), ids)],
                   weight = vapply(td, function(t) t$value, 1),
                   kind = vapply(td, function(t) if (t$kind > 0 && t$kind <= length(cl$kinds)) cl$kinds[t$kind] else NA_character_, ""),
                   added_by = vapply(td, function(t) as.integer(t$by %||% NA), 1L), stringsAsFactors = FALSE)
  if (isTRUE(cl$identify)) ed$added_by <- unname(who[match(ed$added_by, num)])
  if (!nrow(vert)) vert <- data.frame(name = character(0))
  g <- igraph::graph_from_data_frame(ed, directed = cl$directed, vertices = vert)
  if (anonymous && nrow(vert)) anonymise(cl, g) else g
}

#' @rdname knotly_collect
#' @export
knotly_close <- function(cl) { only_in_r(cl); cl$open <- FALSE; invisible(cl) }

#' @rdname knotly_collect
#' @export
knotly_reopen <- function(cl) { only_in_r(cl); cl$open <- TRUE; invisible(cl) }

#' @rdname knotly_collect
#' @export
knotly_stop <- function(cl) {
  if (identical(cl$run_in, "browser")) {
    unlink(cl$page)
    message("Close the session tab in your browser to end the session.")
    return(invisible(cl))
  }
  if (!is.null(cl$server)) {
    httpuv::stopServer(cl$server); cl$server <- NULL
    if (length(cl$students)) { saved <- save_now(cl); if (isTRUE(saved) && !is.null(cl$file)) message("Saved: ", cl$file, " (open with knotly_load())") }
  }
  if (!is.null(cl$tunnel)) relay_close(cl$tunnel)
  invisible(cl)
}

# the address of this computer in the local network
lan_ip <- function() {
  try_cmd <- function(cmd, args) tryCatch(suppressWarnings(system2(cmd, args, stdout = TRUE, stderr = FALSE)), error = function(e) character(0))
  sys <- Sys.info()[["sysname"]]
  if (sys == "Darwin") {
    ip <- unlist(lapply(c("en0", "en1", "en2"), function(i) try_cmd("ipconfig", c("getifaddr", i))))
  } else if (sys == "Windows") {
    out <- try_cmd("ipconfig", character(0))
    ip <- trimws(sub(".*:", "", out[grepl("IPv4", out)]))
  } else ip <- strsplit(paste(try_cmd("hostname", "-I"), collapse = " "), " +")[[1]]
  ip <- pick_ip(ip)
  if (is.na(ip)) {
    warning("the address of this computer in the local network was not found; give it as host = ", call. = FALSE)
    return("127.0.0.1")
  }
  ip
}

# the address to show: a private one if there is one, else another (campus networks often give public ones)
pick_ip <- function(x) {
  x <- x[grepl("^[0-9]{1,3}(\\.[0-9]{1,3}){3}$", x) & !grepl("^(0|127)\\.|^169\\.254\\.", x)]
  private <- grepl("^(10|172\\.(1[6-9]|2[0-9]|3[01])|192\\.168)\\.", x)
  c(x[private], x[!private], NA_character_)[1]
}

# the QR code of the address as SVG
qr_svg <- function(url) {
  q <- qrcode::qr_code(url, ecl = "M")
  m <- unclass(q); n <- nrow(m); b <- 4
  cells <- which(m, arr.ind = TRUE)
  d <- paste0("M", cells[, 2] - 1 + b, ",", cells[, 1] - 1 + b, "h1v1h-1z", collapse = "")
  sprintf('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" shape-rendering="crispEdges"><rect width="100%%" height="100%%" fill="#fff"/><path d="%s" fill="#000"/></svg>', n + 2 * b, n + 2 * b, d)
}

# ---------------------------------------------------------------- the relay: R polls it for participant requests
relay_post <- function(url, body, headers = list(), timeout = 15) {
  h <- curl::new_handle()
  curl::handle_setopt(h, post = TRUE, postfields = body, timeout = timeout, connecttimeout = 10)
  do.call(curl::handle_setheaders, c(list(h, "Content-Type" = "application/json"), headers))
  curl::curl_fetch_memory(url, handle = h)
}

relay_open <- function(relay) {
  r <- tryCatch(relay_post(paste0(relay, "/_tunnel/open"), "{}"), error = function(e) stop("the relay ", relay, " cannot be reached: ", conditionMessage(e), call. = FALSE))
  if (r$status_code != 200) stop("the relay ", relay, " answered ", r$status_code, call. = FALSE)
  jsonlite::fromJSON(rawToChar(r$content))
}

relay_start <- function(cl, app, relay, tun) {
  rl <- new.env()
  rl$base <- relay; rl$code <- tun$code; rl$secret <- tun$secret; rl$outbox <- list(); rl$stop <- FALSE
  rl$pool <- curl::new_pool(); rl$fails <- 0
  cl$tunnel <- rl
  hdr <- list("X-Tunnel-Code" = tun$code, "X-Tunnel-Secret" = tun$secret)
  handle <- function(r) {
    body <- if (is.null(r$body)) "" else enc2utf8(as.character(r$body))
    sp <- paste0("/c/", cl$code)                      # only what participants may reach, never the screen of the organiser
    if (!is.character(r$path) || !(identical(r$path, sp) || startsWith(r$path, paste0(sp, "/"))))
      return(list(id = r$id, status = 404L, type = "text/plain", body = "not found"))
    req <- list(REQUEST_METHOD = r$method, PATH_INFO = r$path, QUERY_STRING = r$query %||% "",
                rook.input = list(read = function(...) charToRaw(body)))
    res <- tryCatch(app$call(req), error = function(e) list(status = 500L, headers = list("Content-Type" = "text/plain"), body = "error"))
    list(id = r$id, status = res$status, type = res$headers[["Content-Type"]] %||% "text/plain", body = paste(res$body, collapse = ""))
  }
  poll <- function() {
    if (rl$stop) return()
    sent <- rl$outbox; rl$outbox <- list()
    h <- curl::new_handle()
    curl::handle_setopt(h, post = TRUE, timeout = 40, connecttimeout = 10,
                        postfields = as.character(jsonlite::toJSON(list(responses = sent), auto_unbox = TRUE, null = "null")))
    do.call(curl::handle_setheaders, c(list(h, "Content-Type" = "application/json"), hdr))
    curl::curl_fetch_multi(paste0(rl$base, "/_tunnel/poll"), pool = rl$pool, handle = h,
      done = function(res) {
        if (res$status_code == 404) { rl$stop <- TRUE; warning("the relay closed the session (R was busy for too long?)", call. = FALSE); return() }
        if (res$status_code != 200) { rl$outbox <- c(sent, rl$outbox); rl$fails <- rl$fails + 1; later::later(poll, 2); return() }
        rl$fails <- 0
        rq <- jsonlite::fromJSON(rawToChar(res$content), simplifyVector = FALSE)$requests
        for (r in rq) rl$outbox[[length(rl$outbox) + 1]] <- handle(r)
        later::later(poll, 0)
      },
      fail = function(msg) { rl$outbox <- c(sent, rl$outbox); rl$fails <- rl$fails + 1; later::later(poll, 2) })
  }
  pump <- function() {
    if (rl$stop) return()
    curl::multi_run(timeout = 0, poll = TRUE, pool = rl$pool)
    later::later(pump, 0.03)
  }
  poll(); pump()
  invisible(rl)
}

relay_close <- function(rl) {
  rl$stop <- TRUE
  try(relay_post(paste0(rl$base, "/_tunnel/close"), "{}", list("X-Tunnel-Code" = rl$code, "X-Tunnel-Secret" = rl$secret), timeout = 5), silent = TRUE)
}
