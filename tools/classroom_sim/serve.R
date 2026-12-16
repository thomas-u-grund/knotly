# Rscript serve.R <mode> <seconds> <outdir>
a <- commandArgs(TRUE); mode <- a[1]; secs <- as.numeric(a[2]); out <- a[3]
library(nwdraw)
cl <- if (mode == "ego") nwdraw_class("ego", map = TRUE, rings = c("close", "medium", "distant"),
                                      sectors = c("family", "friends", "study", "others"), host = "127.0.0.1", port = 8765, browse = FALSE) else nwdraw_class("shared", kinds = c("friend", "study"), host = "127.0.0.1", port = 8766, browse = FALSE)
writeLines(c(cl$teacher, cl$url), file.path(out, paste0("urls_", mode, ".txt")))
t0 <- Sys.time()
while (difftime(Sys.time(), t0, units = "secs") < secs && !file.exists(file.path(out, paste0("stop_", mode)))) httpuv::service(50)
print(cl)
res <- nwdraw_collect(cl)
saveRDS(res, file.path(out, paste0("result_", mode, ".rds")))
if (mode == "ego") { for (n in names(res)) cat(n, igraph::vcount(res[[n]]), "nodes", igraph::ecount(res[[n]]), "ties, sent:", igraph::graph_attr(res[[n]], "sent"), "\n") } else {
  print(res); print(igraph::as_data_frame(res, "vertices")[, c("name", "added_by", "group")]) }
nwdraw_stop(cl)
