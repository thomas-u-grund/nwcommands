suppressMessages({library(igraph); library(sna)})
set.seed(20261207)
n <- 12; K <- 3
out <- character()
emit <- function(...) out <<- c(out, paste0(...))
lit <- function(m, nm) {
  rows <- apply(m, 1, function(r) paste(r, collapse=","))
  emit("matrix ", nm, " = (", paste(rows, collapse="\\"), ")")
}
for (dir in c(FALSE, TRUE)) {
  tag <- if (dir) "d" else "u"
  mats <- list()
  for (k in 1:K) {
    p <- c(0.18, 0.3, 0.12)[k]
    m <- matrix(rbinom(n*n, 1, p), n, n); diag(m) <- 0
    if (!dir) { m[lower.tri(m)] <- t(m)[lower.tri(m)] }
    mats[[k]] <- m
  }
  # make layer 2 overlap layer 1 more
  m2 <- mats[[2]]; m2[] <- ifelse(runif(n*n) < 0.6, mats[[1]], mats[[2]]); diag(m2) <- 0; mats[[2]] <- m2
  if (!dir) { m <- mats[[2]]; m[lower.tri(m)] <- t(m)[lower.tri(m)]; mats[[2]] <- m }
  for (k in 1:K) lit(mats[[k]], paste0("L", tag, k))
  mode <- if (dir) "directed" else "undirected"
  gs <- lapply(mats, function(m) graph_from_adjacency_matrix(m, mode=mode))
  # overlap
  for (i in 1:K) for (j in i:K) {
    if (i == j) next
    ei <- ecount(gs[[i]]); ej <- ecount(gs[[j]])
    cc <- ecount(intersection(gs[[i]], gs[[j]], keep.all.vertices=TRUE))
    un <- ei + ej - cc
    D <- if (dir) n*(n-1) else n*(n-1)/2
    emit("assert r_", tag, "_common[", i, ",", j, "] == ", cc)
    emit("assert reldif(r_", tag, "_jac[", i, ",", j, "], ", cc/un, ") < 1e-12")
    emit("assert reldif(r_", tag, "_sm[", i, ",", j, "], ", (D-un+cc)/D, ") < 1e-12")
    emit("assert reldif(r_", tag, "_cor[", i, ",", j, "], ", gcor(mats[[i]], mats[[j]], mode=if (dir) "digraph" else "graph"), ") < 1e-9")
  }
  ug <- Reduce(function(a, b) union(a, b, byname=FALSE), gs)
  ig <- Reduce(function(a, b) intersection(a, b, keep.all.vertices=TRUE), gs)
  emit("assert r_", tag, "_union == ", ecount(ug))
  emit("assert r_", tag, "_inter == ", ecount(ig))
  # node level; mode all
  mm <- "all"
  degs <- sapply(gs, function(g) igraph::degree(g, mode=mm))
  tot <- rowSums(degs)
  part <- K/(K-1) * (1 - rowSums((degs/tot)^2))
  nb <- lapply(1:n, function(v) lapply(gs, function(g) as.integer(igraph::neighbors(g, v, mode=mm))))
  nbrs <- sapply(nb, function(l) length(unique(unlist(l))))
  xn <- sapply(1:K, function(a) sapply(nb, function(l) {
    others <- unique(unlist(l[-a])); length(setdiff(l[[a]], others)) }))
  rel <- sapply(1:K, function(a) sapply(nb, function(l) length(unique(l[[a]]))))/nbrs
  emit("matrix ", tag, "_deg = (", paste(apply(degs,1,paste,collapse=","), collapse="\\"), ")")
  emit("matrix ", tag, "_xn = (", paste(apply(xn,1,paste,collapse=","), collapse="\\"), ")")
  emit("matrix ", tag, "_nb = (", paste(nbrs, collapse="\\"), ")")
  emit("matrix ", tag, "_part = (", paste(sprintf("%.15g", ifelse(is.nan(part), -9, part)), collapse="\\"), ")")
  emit("matrix ", tag, "_rel = (", paste(apply(rel,1,function(r) paste(sprintf("%.15g", ifelse(is.nan(r), -9, r)), collapse=",")), collapse="\\"), ")")
  # flatten
  el <- as_edgelist(ug, names=FALSE)
  emit("local ", tag, "_flat_ties ", ecount(ug))
  emit("local ", tag, "_flat2_ties ", ecount(Reduce(function(a,b) a, list(ig))))
  # atleast 2
  cnt <- Reduce(`+`, lapply(mats, function(m) (m != 0)*1))
  if (!dir) cnt[lower.tri(cnt)] <- 0
  emit("local ", tag, "_atl2_ties ", sum(cnt >= 2))
  emit("local ", tag, "_sum_total ", sum(Reduce(`+`, mats)[if (dir) TRUE else upper.tri(mats[[1]])]))
}
writeLines(out, "gen_expected.do")
