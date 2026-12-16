# Rscript serve.R <mode> <seconds> <outdir>
a <- commandArgs(TRUE); mode <- a[1]; secs <- as.numeric(a[2]); out <- a[3]; relay <- if (length(a) > 3) a[4] else NULL
library(knotly)
cl <- if (mode == "ego") knotly_session("ego", map = TRUE, rings = c("close", "medium", "distant"),
                                      sectors = c("family", "friends", "study", "others"), host = "127.0.0.1", port = 8765, browse = FALSE, relay = relay) else knotly_session("shared", kinds = c("friend", "study"), host = "127.0.0.1", port = 8766, browse = FALSE, relay = relay)
writeLines(c(cl$teacher, cl$url), file.path(out, paste0("urls_", mode, ".txt")))
t0 <- Sys.time()
while (difftime(Sys.time(), t0, units = "secs") < secs && !file.exists(file.path(out, paste0("stop_", mode)))) httpuv::service(50)
print(cl)
res <- knotly_collect(cl)
saveRDS(res, file.path(out, paste0("result_", mode, ".rds")))
if (mode == "ego") { for (n in names(res)) cat(n, igraph::vcount(res[[n]]), "nodes", igraph::ecount(res[[n]]), "ties, sent:", igraph::graph_attr(res[[n]], "sent"), "\n") } else {
  print(res); print(igraph::as_data_frame(res, "vertices")[, c("name", "student", "added_by")]); print(igraph::as_data_frame(res, "edges")[, c("from", "to", "kind", "added_by")]) }
knotly_stop(cl)
