# Reference values for the methods polya, gloss, ecm and hbackbone of nwbackbone, written from the papers,
# independently of nwbackbone.ado (conventions of the Python package nx-backbone 1.0.0).
# Run from this directory, after make_fixture.R (which writes u.csv, d.csv, two.csv): Rscript make_fixture2.R
suppressMessages(library(igraph))
w <- function(x, f) write.table(format(x, digits = 17, trim = TRUE), f, sep = ",", row.names = FALSE, col.names = FALSE, quote = FALSE)
rd <- function(nm) unname(as.matrix(read.csv(paste0(nm, ".csv"), header = FALSE)))

# Polya urn filter (Marcaccioli and Livan 2019)
bbtail <- function(x, s, k, a) {
  if (k <= 1) return(1)
  if (a == 0) return(pbinom(x - 1, s, 1 / k, lower.tail = FALSE))
  al <- 1 / a; be <- (k - 1) / a; j <- x:s
  min(1, sum(exp(lchoose(s, j) + lbeta(j + al, s - j + be) - lbeta(al, be))))
}
polya <- function(A, a) {
  n <- nrow(A); P <- matrix(NA_real_, n, n)
  for (i in 1:n) for (j in 1:n) if (A[i, j] > 0)
    P[i, j] <- min(bbtail(A[i, j], sum(A[i, ]), sum(A[i, ] > 0), a), bbtail(A[i, j], sum(A[, j]), sum(A[, j] > 0), a))
  P
}

# GloSS (Radicchi, Ramasco and Fortunato 2011): convolutions of the empirical weight distribution
gloss <- function(A) {
  n <- nrow(A); vals <- A[upper.tri(A) & A > 0]; wmax <- max(vals)
  P <- tabulate(vals, wmax) / length(vals)
  k <- rowSums(A > 0); s <- rowSums(A)
  F <- list(); cur <- P                              # cur[x] = probability that the sum is x (x = 1, 2, ...)
  for (d in 1:(max(k) - 1)) {
    F[[d]] <- cur / max(cur)
    nxt <- numeric(length(F[[d]]) + wmax)
    for (x in seq_along(F[[d]])) nxt[x + seq_len(wmax)] <- nxt[x + seq_len(wmax)] + F[[d]][x] * P
    cur <- nxt[seq_len(min(length(nxt), max(s)))]
  }
  val <- function(d, x) if (x >= 1 && x <= length(F[[d]])) F[[d]][x] else 0
  out <- matrix(NA_real_, n, n)
  for (i in 1:n) for (j in 1:n) if (A[i, j] > 0) {
    if (k[i] < 2 || k[j] < 2) { out[i, j] <- 1; next }
    term <- sapply(1:wmax, function(x) P[x] * val(k[i] - 1, s[i] - x) * val(k[j] - 1, s[j] - x))
    out[i, j] <- sum(term[A[i, j]:wmax]) / sum(term)
  }
  out
}

# enhanced configuration model (Gemmetto, Cardillo and Garlaschelli 2017), solved one node at a time
ecm <- function(A) {
  n <- nrow(A); k <- rowSums(A > 0); s <- rowSums(A); act <- which(k > 0)
  x <- k / sqrt(sum(k)); y <- rep(0.5, n)
  pr <- function(i, xi, yi) { j <- setdiff(act, i); q <- yi * y[j]; r <- xi * x[j] * q; list(p = r / (1 - q + r), q = q) }
  for (it in 1:100000) {
    for (i in act) {
      ym <- max(y[setdiff(act, i)])
      # for a given y_i the degree fixes x_i; y_i then solves the strength equation
      xof <- function(yi) exp(uniroot(function(lx) sum(pr(i, exp(lx), yi)$p) - k[i], c(-60, 60), tol = 1e-14)$root)
      st <- function(yi) { m <- pr(i, xof(yi), yi); sum(m$p / (1 - m$q)) - s[i] }
      y[i] <- uniroot(st, c(1e-9, (1 - 1e-12) / ym), tol = 1e-14)$root
      x[i] <- xof(y[i])
    }
    err <- max(sapply(act, function(i) { m <- pr(i, x[i], y[i]); max(abs(sum(m$p) / k[i] - 1), abs(sum(m$p / (1 - m$q)) / s[i] - 1)) }))
    if (err < 1e-10) break
  }
  stopifnot(err < 1e-10)
  up <- matrix(1, n, n); lo <- matrix(1, n, n)
  for (i in 1:n) for (j in 1:n) if (i != j) {
    q <- y[i] * y[j]; r <- x[i] * x[j] * q; p <- if (k[i] > 0 && k[j] > 0) r / (1 - q + r) else 0
    if (A[i, j] > 0) up[i, j] <- p * q^(A[i, j] - 1)
    lo[i, j] <- 1 - p * q^A[i, j]
  }
  diag(up) <- NA; diag(lo) <- NA
  list(upper = up, lower = lo)
}

# h-backbone (Zhang, Stanley and Ye 2018)
hidx <- function(v) sum(sort(v, decreasing = TRUE) >= seq_along(v) - 1e-9)
hbb <- function(A, directed) {
  g <- graph_from_adjacency_matrix(A, mode = if (directed) "directed" else "undirected", weighted = TRUE)
  eb <- edge_betweenness(g, directed = directed, weights = NA) * (if (directed) 1 else 2) / nrow(A)
  wt <- E(g)$weight; el <- as_edgelist(g, names = FALSE)
  hs <- hidx(wt); hb <- hidx(eb)
  keep <- (hs > 0 & wt >= hs) | (hb > 0 & eb >= hb - 1e-9)
  B <- 0 * A
  for (e in which(keep)) { B[el[e, 1], el[e, 2]] <- 1; if (!directed) B[el[e, 2], el[e, 1]] <- 1 }
  list(B = B, h = c(hs, hb))
}

# a network in which some ties are bridges in the sense of the h-bridge (two dense groups joined by one tie)
set.seed(20261230)
br <- matrix(0, 20, 20)
for (i in 1:19) for (j in (i + 1):20) if ((i <= 10) == (j <= 10) && runif(1) < 0.6) br[i, j] <- br[j, i] <- sample(1:9, 1)
br[1, 11] <- br[11, 1] <- 1
w(br, "br.csv")

for (nm in c("u", "d", "two", "br")) {
  A <- rd(nm); dirn <- nm == "d"
  for (a in c(0, 0.2, 1)) w(polya(A, a), paste0("p_", nm, "_polya", a * 10, ".csv"))
  h <- hbb(A, dirn)
  w(h$B, paste0("b_", nm, "_h.csv"))
  w(matrix(h$h, 1), paste0("h_", nm, ".csv"))
  if (!dirn) {
    w(gloss(A), paste0("p_", nm, "_gloss.csv"))
    e <- ecm(A)
    w(e$upper, paste0("p_", nm, "_ecm.csv"))
    w(e$lower, paste0("l_", nm, "_ecm.csv"))
  }
}
