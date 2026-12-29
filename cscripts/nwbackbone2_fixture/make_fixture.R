# Reference values for the added methods of nwbackbone, written independently of nwbackbone.ado
# (loops and Floyd-Warshall; the conventions are those of the Python package nx-backbone 1.0.0).
# Run from this directory: Rscript make_fixture.R
suppressMessages(library(igraph))
w <- function(x, f) write.table(format(x, digits = 17, trim = TRUE), f, sep = ",", row.names = FALSE, col.names = FALSE, quote = FALSE)
set.seed(20261229)
n <- 24
U <- matrix(0, n, n)
for (i in 1:(n - 1)) for (j in (i + 1):n) if (runif(1) < 0.25) U[i, j] <- U[j, i] <- sample(1:12, 1)
D <- matrix(0, n, n)
for (i in 1:n) for (j in 1:n) if (i != j && runif(1) < 0.18) D[i, j] <- sample(1:12, 1)
# two components, for the connectivity rule
T2 <- matrix(0, 12, 12)
for (i in 1:11) for (j in (i + 1):12) if ((i <= 6) == (j <= 6) && runif(1) < 0.7) T2[i, j] <- T2[j, i] <- sample(1:9, 1)

fw <- function(A, minimax) {
  d <- ifelse(A > 0, 1 / A, Inf); diag(d) <- 0
  for (k in seq_len(nrow(A))) for (i in seq_len(nrow(A))) for (j in seq_len(nrow(A))) {
    via <- if (minimax) max(d[i, k], d[k, j]) else d[i, k] + d[k, j]
    if (via < d[i, j]) d[i, j] <- via
  }
  d
}
metric <- function(A, minimax) { d <- fw(A, minimax); 1 * (A > 0 & 1 / A <= d * (1 + 1e-9)) }
salience <- function(A, directed) {
  n <- nrow(A); d <- fw(A, FALSE); S <- matrix(0, n, n)
  for (r in 1:n) for (v in 1:n) {
    if (v == r || !is.finite(d[r, v])) next
    p <- which(A[, v] > 0 & d[r, ] < d[r, v] * (1 - 1e-12) & d[r, ] + 1 / A[, v] <= d[r, v] * (1 + 1e-12))
    S[p, v] <- S[p, v] + 1 / length(p)
  }
  S <- S / n
  if (!directed) S <- S + t(S)
  S
}
noisec <- function(A) {
  N <- sum(A); n <- nrow(A); p <- matrix(NA_real_, n, n)
  for (i in 1:n) for (j in 1:n) {
    ni <- sum(A[i, ]); nj <- sum(A[, j])
    if (A[i, j] == 0) next
    m <- ni * nj / N^2
    v <- ni * nj * (N - ni) * (N - nj) / (N^4 * (N - 1))
    a <- m^2 / v * (1 - m) - m
    b <- m / v * (1 - m^2) - (1 - m)
    post <- (a + A[i, j]) / (a + A[i, j] + N - A[i, j] + b)
    vn <- post * (1 - post) * N
    k <- N / (ni * nj)
    dk <- 1 / (ni * nj) - N * (ni + nj) / (ni * nj)^2
    sd <- sqrt(vn * (2 * (k + A[i, j] * dk) / (k * A[i, j] + 1)^2)^2)
    p[i, j] <- pnorm((k * A[i, j] - 1) / (k * A[i, j] + 1) / sd, lower.tail = FALSE)
  }
  p
}
strongest <- function(A, top, directed) {
  B <- 0 * A
  for (i in 1:nrow(A)) { v <- sort(A[i, A[i, ] > 0], decreasing = TRUE); if (length(v)) B[i, ] <- 1 * (A[i, ] >= v[min(top, length(v))]) }
  if (!directed) B <- pmax(B, t(B))
  B
}
ds <- function(A, directed) {
  D <- A
  for (it in 1:1000) {
    r <- rowSums(D); D <- D / ifelse(r > 0, r, 1)
    cc <- colSums(D); D <- sweep(D, 2, ifelse(cc > 0, cc, 1), "/")
    r <- rowSums(D); cc <- colSums(D)
    if (max(abs(r[r > 0] - 1)) < 1e-8 && max(abs(cc[cc > 0] - 1)) < 1e-8) break
  }
  if (directed) D else sqrt(D * t(D))
}
# add links, strongest level first, until each component of the input is connected again
dskeep <- function(A, directed) {
  S <- ds(A, directed); n <- nrow(A); B <- 0 * A
  full <- components(graph_from_adjacency_matrix(1 * (S > 0), mode = "max"))
  for (cmp in unique(full$membership)) {
    nodes <- which(full$membership == cmp)
    if (length(nodes) < 2) next
    s <- S[nodes, nodes]
    repeat {
      sel <- B[nodes, nodes]
      if (is_connected(graph_from_adjacency_matrix(sel, mode = "max"), mode = "weak")) break
      rest <- s[s > 0 & sel == 0]
      add <- s >= max(rest) * (1 - 1e-8) & s > 0
      sel[add] <- 1
      if (!directed) sel <- pmax(sel, t(sel))
      B[nodes, nodes] <- sel
    }
  }
  B
}
for (nm in c("u", "d", "two")) {
  A <- list(u = U, d = D, two = T2)[[nm]]
  dirn <- nm == "d"
  w(A, paste0(nm, ".csv"))
  w(metric(A, FALSE), paste0("b_", nm, "_metric.csv"))
  w(metric(A, TRUE), paste0("b_", nm, "_ultrametric.csv"))
  w(salience(A, dirn), paste0("s_", nm, "_salience.csv"))
  w(noisec(A), paste0("p_", nm, "_nc.csv"))
  w(strongest(A, 1, dirn), paste0("b_", nm, "_top1.csv"))
  w(strongest(A, 3, dirn), paste0("b_", nm, "_top3.csv"))
  # the directed network d has no doubly stochastic scaling: nwbackbone stops with an error there (see d2 below)
  if (!dirn) {
    w(ds(A, dirn), paste0("s_", nm, "_ds.csv"))
    w(dskeep(A, dirn), paste0("b_", nm, "_ds.csv"))
  }
  if (!dirn) {
    g <- graph_from_adjacency_matrix(A, mode = "undirected", weighted = TRUE)
    t0 <- mst(g, weights = max(E(g)$weight) + 1 - E(g)$weight)
    w(matrix(c(ecount(t0), sum(E(t0)$weight)), 1), paste0("mst_", nm, ".csv"))
  }
}
# a directed network with all ties present, which has a doubly stochastic scaling
D2 <- matrix(sample(1:40, 100, replace = TRUE), 10, 10); diag(D2) <- 0
w(D2, "d2.csv")
w(ds(D2, TRUE), "s_d2_ds.csv")
w(dskeep(D2, TRUE), "b_d2_ds.csv")
writeLines(c(R.version.string, paste("igraph", packageVersion("igraph"))), "VERSIONS.txt")
