# End-to-end encryption of what phones and R say to each other through a relay. The key is in the part of the
# address after "#" (in the QR code), which browsers never send to a server. AES-256-CBC, then HMAC-SHA256
# over the direction, the iv and the text; the same is done in inst/www/seal.js.
seal_keys <- function(key) list(enc = as.raw(openssl::sha256(c(key, charToRaw("enc")))),
                                mac = as.raw(openssl::sha256(c(key, charToRaw("mac")))))
# The MAC covers the direction, the route (for example "/join"), for an answer also the iv of the request it answers,
# and the encrypted text: a relay can neither send a message to another route nor give an answer to another request.
seal_mac <- function(k, dir, route, ctx, x) as.raw(openssl::sha256(c(charToRaw(paste0(dir, "\n", route, "\n")), ctx, x), key = k$mac))

# random text from a set of characters (not sample(): that can be predicted after set.seed())
rand_chars <- function(n, chars) {
  m <- length(chars); lim <- 256L - 256L %% m; out <- integer(0)
  while (length(out) < n) { b <- as.integer(openssl::rand_bytes(n * 2L + 8L)); out <- c(out, b[b < lim] %% m) }
  paste(chars[out[seq_len(n)] + 1L], collapse = "")
}

seal <- function(key, text, dir, route = "", ctx = raw(0)) {
  k <- seal_keys(key); iv <- openssl::rand_bytes(16)
  x <- c(iv, as.raw(openssl::aes_cbc_encrypt(charToRaw(enc2utf8(text)), k$enc, iv)))
  openssl::base64_encode(c(x, seal_mac(k, dir, route, ctx, x)))
}
# the iv of a sealed text
seal_iv <- function(e) tryCatch(as.raw(openssl::base64_decode(e))[1:16], error = function(e) raw(0))
# NULL if it was not made with this key, or was changed on the way
unseal <- function(key, e, dir, route = "", ctx = raw(0)) {
  tryCatch({
    k <- seal_keys(key); b <- openssl::base64_decode(e); n <- length(b)
    x <- b[seq_len(n - 32)]
    if (n < 64 || !identical(seal_mac(k, dir, route, ctx, x), b[(n - 31):n])) return(NULL)
    s <- rawToChar(openssl::aes_cbc_decrypt(x[-(1:16)], k$enc, x[1:16])); Encoding(s) <- "UTF-8"
    s
  }, error = function(e) NULL)
}
url_key <- function(key) gsub("=", "", chartr("+/", "-_", openssl::base64_encode(key)))

# the app behind the relay: participants' requests arrive sealed and their answers leave sealed
sealed <- function(cl, app, prefix) { force(app); list(call = function(req) {
  if (is.null(cl$key) || req$REQUEST_METHOD != "POST" || !startsWith(req$PATH_INFO, prefix)) return(app$call(req))
  body <- req$rook.input$read()
  route <- substring(req$PATH_INFO, nchar(prefix))            # "/join": what the sealed text is for
  e <- if (length(body) <= 700 * 1024) tryCatch(jsonlite::fromJSON(rawToChar(body))$e, error = function(e) NULL)
  text <- if (is.character(e) && length(e) == 1L) unseal(cl$key, e, "up", route)
  if (is.null(text)) return(list(status = 400L, headers = list("Content-Type" = "text/plain"), body = "not sealed with the key of this class"))
  plain <- charToRaw(text)
  res <- app$call(list(REQUEST_METHOD = "POST", PATH_INFO = req$PATH_INFO, QUERY_STRING = req$QUERY_STRING,
                       rook.input = list(read = function(...) plain)))
  if (res$status == 200L) res$body <- as.character(jsonlite::toJSON(list(e = seal(cl$key, res$body, "down", route, seal_iv(e))), auto_unbox = TRUE))
  res
}) }
