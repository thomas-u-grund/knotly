# The example class of the package: made-up students, answers from a random model with a fixed seed.
#   Rscript tools/make_example.R            writes inst/extdata/example-class.rds
#   Rscript tools/make_example.R serve      keeps the class open on 127.0.0.1 (for screenshots); stop with a file "stop"
library(knotly)
RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(7)
serve <- "serve" %in% commandArgs(TRUE)
students <- c("Amira", "Ben", "Carla", "David", "Elif", "Finn", "Greta", "Hassan", "Ida", "Jonas", "Kim", "Lena", "Marco", "Nadia")
file <- if (serve) FALSE else "inst/extdata/example-class.rds"
cl <- knotly_session("shared", title = "Who helps whom in this seminar?", roster = students,
                   rounds = c(advice = "Whom do you ask for advice?", friends = "Who are your friends?"),
                   labels = "I choose them", about = list(gender = c("female", "male"), year = c("1", "2", "3")),
                   css = "alters", color_by = "gender", size_by = "chosen",
                   relay = FALSE, host = "127.0.0.1", port = 47610, autosave = file, browse = FALSE)
n <- length(students)
gender <- c("female", "male", "female", "male", "female", "male", "female", "male", "female", "male", "female", "female", "male", "female")
year <- rep(c("1", "2", "3"), length.out = n)[order(stats::runif(n))]
p <- outer(seq_len(n), seq_len(n), function(i, j) 0.02 + 0.09 * (gender[i] == gender[j]) + 0.16 * (year[i] == year[j]))
tie <- array(stats::runif(2 * n * n) < c(p, p * 0.8), c(n, n, 2)); for (k in 1:2) diag(tie[, , k]) <- FALSE
for (i in seq_len(n)[-n]) {                            # the last one never joined
  sid <- sprintf("phone%08d", i)
  knotly:::roster_join(cl, sid, students[i])
  own <- list()
  for (k in 1:2) for (j in which(tie[i, , k])) own[[length(own) + 1]] <- list(other = students[j], dir = "out", kind = k)
  alters <- unique(vapply(own, function(t) t$other, ""))
  seen <- list()                                       # what this student believes about the ties among their alters
  for (a in alters) for (b in setdiff(alters, a)) for (k in 1:2) {
    real <- tie[match(a, students), match(b, students), k]
    if (stats::runif(1) < if (real) 0.7 else 0.06) seen[[length(seen) + 1]] <- list(from = a, to = b, kind = k)
  }
  knotly:::roster_report(cl, sid, own, done = TRUE, css = seen, about = list(gender = gender[i], year = year[i]))
  knotly:::stamp(cl)
}
if (serve) {
  writeLines(c(cl$url, cl$teacher), "urls.txt")
  while (!file.exists("stop")) httpuv::service(100)
}
if (!serve) knotly:::save_now(cl)
knotly_stop(cl)
