# Avatars: a participant can choose a picture (an emoji) that stands for them on the instructor's screen. Only emojis of
# this list can be chosen, so that nothing else can be written there. The list is the same in the browser engine
# (inst/www/engine.js); a test compares them.
AVATARS <- c("\U0001F98A", "\U0001F43C", "\U0001F428", "\U0001F981", "\U0001F42F", "\U0001F438", "\U0001F435", "\U0001F427",
             "\U0001F989", "\U0001F984", "\U0001F419", "\U0001F98B", "\U0001F422", "\U0001F42C", "\U0001F992", "\U0001F993",
             "\U0001F418", "\U0001F994", "\U0001F41D", "\U0001F41E", "\U0001F980", "\U0001F433", "\U0001F99C", "\U0001F9A9",
             "\U0001F430", "\U0001F43B", "\U0001F436", "\U0001F431", "\U0001F42D", "\U0001F439", "\U0001F437", "\U0001F42E",
             "\U0001F414", "\U0001F986", "\U0001F985", "\U0001F43A", "\U0001F99D", "\U0001F40C", "\U0001F420", "\U0001F335")
AVATAR_RINGS <- 8L          # the same avatar can be held by this many people, each with a ring of its own colour

avatar_mode <- function(avatars) {
  if (is.null(avatars) || isFALSE(avatars)) return("")
  if (isTRUE(avatars)) return("unique")
  if (is.character(avatars) && length(avatars) == 1L && avatars %in% c("unique", "repeat")) return(avatars)
  stop("avatars must be FALSE, TRUE, \"unique\" or \"repeat\"", call. = FALSE)
}

# what a phone needs to know: its own avatar and the ones it cannot choose
avatar_info <- function(cl, sid) {
  id <- held_by(cl, sid)
  mine <- if (!is.null(id)) cl$avatars[[id]]
  others <- cl$avatars[setdiff(names(cl$avatars), id)]
  em <- vapply(others, function(a) a$a, "")
  gone <- if (identical(cl$avatar_mode, "unique")) unique(em) else names(which(table(em) >= AVATAR_RINGS))
  list(avatar = mine$a, avatarColour = mine$k, avatarsTaken = I(unname(as.character(gone))))
}

avatar_choose <- function(cl, sid, emoji) {
  if (!has_avatars(cl)) return(list(error = "Avatars are not used in this session."))
  id <- held_by(cl, sid)
  if (is.null(id)) return(list(error = "Say who you are first."))
  if (!cl$open) return(list(error = "Entries are closed."))
  if (!is.character(emoji) || length(emoji) != 1L || is.na(emoji) || !(emoji %in% AVATARS)) return(list(error = "Please choose one of the avatars."))
  others <- cl$avatars[setdiff(names(cl$avatars), id)]
  em <- vapply(others, function(a) a$a, "")
  same <- sum(em == emoji)
  if ((identical(cl$avatar_mode, "unique") && same > 0L) || same >= AVATAR_RINGS)
    return(c(list(error = "That avatar is taken. Please choose another."), avatar_info(cl, sid)))
  used <- vapply(others[em == emoji], function(a) a$k, 1L)
  cl$avatars[[id]] <- list(a = emoji, k = setdiff(0:(AVATAR_RINGS - 1L), used)[1])
  cl$v <- cl$v + 1L
  save_soon(cl)
  c(list(ok = TRUE), avatar_info(cl, sid))
}

# a node for the screens and the results: the avatar and the colour of its ring
with_avatar <- function(cl, v) {
  a <- cl$avatars[[v$id]]
  if (!is.null(a)) { v$avatar <- a$a; v$avatar_colour <- a$k }
  v
}

has_avatars <- function(cl) length(cl$avatar_mode) == 1L && nzchar(cl$avatar_mode)
