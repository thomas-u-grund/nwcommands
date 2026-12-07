suppressMessages({library(igraph); library(multinet)})
set.seed(20261207)
n <- 12; K <- 3
out <- character()
fmt <- function(x) sprintf("%.15g", ifelse(is.nan(x) | is.na(x), -9, x))
mat <- function(nm, m) { m <- as.matrix(m); out <<- c(out, paste0("matrix ", nm, " = (", paste(apply(m, 1, function(r) paste(fmt(r), collapse=",")), collapse="\\"), ")")) }
for (dir in c(FALSE, TRUE)) {
  tag <- if (dir) "d" else "u"
  mats <- list()
  for (k in 1:K) {
    p <- c(0.18, 0.3, 0.12)[k]
    m <- matrix(rbinom(n*n, 1, p), n, n); diag(m) <- 0
    if (!dir) { m[lower.tri(m)] <- t(m)[lower.tri(m)] }
    mats[[k]] <- m
  }
  m2 <- mats[[2]]; m2[] <- ifelse(runif(n*n) < 0.6, mats[[1]], mats[[2]]); diag(m2) <- 0; mats[[2]] <- m2
  if (!dir) { m <- mats[[2]]; m[lower.tri(m)] <- t(m)[lower.tri(m)]; mats[[2]] <- m }
  mode <- if (dir) "directed" else "undirected"
  net <- ml_empty(); lay <- paste0("L", 1:K)
  for (k in 1:K) { g <- graph_from_adjacency_matrix(mats[[k]], mode=mode); V(g)$name <- as.character(1:n); add_igraph_layer_ml(net, g, lay[k]) }
  mat(paste0("mn_", tag, "_jac"), layer_comparison_ml(net, method="jaccard.edges"))
  mat(paste0("mn_", tag, "_sm"), layer_comparison_ml(net, method="sm.edges"))
  mat(paste0("mn_", tag, "_cor"), layer_comparison_ml(net, method="pearson.degree"))  # degree correlation, not compared
  act <- actors_ml(net)$actor; stopifnot(identical(act, as.character(1:n)))
  mat(paste0("mn_", tag, "_deg"), sapply(lay, function(l) degree_ml(net, layers=l)))
  mat(paste0("mn_", tag, "_degall"), degree_ml(net))
  mat(paste0("mn_", tag, "_nb"), neighborhood_ml(net))
  mat(paste0("mn_", tag, "_red"), connective_redundancy_ml(net))
  mat(paste0("mn_", tag, "_xn"), sapply(lay, function(l) xneighborhood_ml(net, layers=l)))
  mat(paste0("mn_", tag, "_rel"), sapply(lay, function(l) relevance_ml(net, layers=l)))
  mat(paste0("mn_", tag, "_xrel"), sapply(lay, function(l) xrelevance_ml(net, layers=l)))
  flatten_ml(net, "flat", layers=lay, method="weighted")
  fe <- edges_ml(net, layers1="flat", layers2="flat"); print(class(fe)); print(str(fe))
  out <- c(out, paste0("local mn_", tag, "_flat_ties ", num_edges_ml(net, layers1="flat", layers2="flat")))
  fe2 <- edges_ml(net, layers1="flat", layers2="flat")
  out <- c(out, paste0("local mn_", tag, "_flat_wsum ", sum(get_values_ml(net, "weight", edges=fe2)[[1]])))
}
writeLines(out, "mn_expected.do")
print(sapply(out, substr, 1, 70))
