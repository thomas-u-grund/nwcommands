# Reference values of the ego-network commands nwegocomp and nwegosim, computed with the R package xucinet
# (xaltercomposition, xegoaltersimilarity; xucinet 2.0.0.9000, commit 75cc472, GPL >= 3).
# Run from the core directory:  Rscript cscripts/ref/xucinet_nwego_attr.R
# Writes cscripts/ref/xucinet_ego_<case>.csv (one row per node: attributes, adjacency matrix v1..vn, reference columns
# r<spec>_<k>) and cscripts/ref/xucinet_ego_specs.csv (one row per call of nwegocomp or nwegosim).
suppressMessages(library(xucinet))
outdir <- "cscripts/ref"
specs <- list()

cases <- list()
# 1. Lazega, advice network (directed, binary, 71 lawyers)
m1 <- as.matrix(lazega, relation = 2)
cases$lazega <- list(m = m1,
  cat = list(Gender = lazega_attr$Gender, Office = lazega_attr$Office),
  num = list(Age = lazega_attr$Age))
# 2. Zachary karate club (undirected, valued)
m2 <- as.matrix(zachary, relation = 1)
za <- zachary_attr
cases$zachary <- list(m = m2,
  cat = setNames(lapply(names(za)[1], function(v) za[[v]]), names(za)[1]),
  num = list(Num = seq_len(nrow(m2)) %% 7 + (seq_len(nrow(m2)) %% 3) / 2))
# 3. synthetic directed valued network: missing ties, negative values, an isolate, missing attribute values
set.seed(20261205)
n <- 14
m3 <- matrix(sample(c(0, 0, 0, 0, 1, 2, 3, -1), n * n, replace = TRUE), n, n)
diag(m3) <- 0
m3[n, ] <- 0; m3[, n] <- 0                       # node 14 has no ties
m3[sample(which(row(m3) != col(m3) & m3 != 0 & row(m3) < n & col(m3) < n), 6)] <- NA
m3[2, 3] <- NA; m3[3, 2] <- 2
cc <- sample(c("a", "b", "c"), n, replace = TRUE); cc[c(4, 9)] <- NA
nn <- round(rnorm(n, 10, 3), 2); nn[c(2, 11)] <- NA
cases$synth <- list(m = m3,
  cat = list(Grp = cc, Code = ifelse(is.na(cc), NA, match(cc, c("a", "b", "c"))), One = rep("x", n)),
  num = list(Score = nn, Level = sample(1:9, n, replace = TRUE)))
# 4. synthetic undirected valued network
set.seed(77)
n <- 10
a <- matrix(0, n, n)
a[upper.tri(a)] <- sample(c(0, 0, 0, 1, 2, 5), n * (n - 1) / 2, replace = TRUE)
m4 <- a + t(a)
cases$undir <- list(m = m4,
  cat = list(Grp = sample(c("u", "v"), n, replace = TRUE)),
  num = list(Score = round(runif(n, 1, 20), 1)))

TIES <- c("any", "out", "in", "reciprocated")
dn <- function(m) { rownames(m) <- colnames(m) <- paste0("n", seq_len(nrow(m))); m }

for (cn in names(cases)) {
  cs <- cases[[cn]]
  m <- dn(cs$m)
  net <- as_xucinet(m)
  n <- nrow(m)
  df <- data.frame(node = rownames(m))
  for (a in names(cs$cat)) df[[paste0("c_", a)]] <- cs$cat[[a]]
  for (a in names(cs$num)) df[[paste0("x_", a)]] <- cs$num[[a]]
  for (j in seq_len(n)) df[[paste0("v", j)]] <- m[, j]
  add <- function(id, cmd, type, attr, ties, opt, vals) {
    vals <- as.matrix(vals)
    for (k in seq_len(ncol(vals))) {
      v <- vals[, k]; v[!is.finite(v)] <- NA
      df[[sprintf("r%s_%d", id, k)]] <<- v
    }
    specs[[length(specs) + 1]] <<- data.frame(case = cn, id = id, cmd = cmd, type = type, attr = attr, ties = ties,
                                              opt = opt, ncol = ncol(vals))
  }
  id <- 0
  for (a in names(cs$cat)) {
    att <- cs$cat[[a]]
    for (ties in TIES) {
      for (ig in c(FALSE, TRUE)) {
        id <- id + 1
        r <- suppressWarnings(suppressMessages(xaltercomposition(net, att, type = "categorical", ties = ties, ignoreown = ig)))
        nd <- r$nodes[, -1, drop = FALSE]
        add(id, "comp", "categorical", paste0("c_", a), ties, if (ig) "ignoreown" else "", nd)
      }
      for (corr in c(0, 0.5)) {
        id <- id + 1
        r <- suppressWarnings(suppressMessages(xegoaltersimilarity(net, att, type = "categorical",
                ties = if (ties == "reciprocated") "reciprocated" else ties, correction = corr)))
        nd <- r$nodes[, seq_len(13), drop = FALSE]
        add(id, "sim", "categorical", paste0("c_", a), ties, paste0("correction(", corr, ")"), nd)
      }
    }
  }
  for (a in names(cs$num)) {
    att <- cs$num[[a]]
    for (ties in TIES) {
      for (w in c("analytic", "none", "multiply")) {
        id <- id + 1
        r <- suppressWarnings(suppressMessages(xaltercomposition(net, att, type = "continuous", ties = ties, weighting = w)))
        add(id, "comp", "continuous", paste0("x_", a), ties, paste0("weighting(", w, ")"), r$nodes)
      }
      for (nm in c("none", "additive", "ratio", "interval")) {
        id <- id + 1
        r <- suppressWarnings(suppressMessages(xegoaltersimilarity(net, att, type = "continuous", ties = ties,
                method = c("zegers", "minovermax", "absdiff", "sqdiff", "product", "negabsdiff"), normalize = nm)))
        add(id, "sim", "continuous", paste0("x_", a), ties, paste0("normalize(", nm, ")"), r$nodes)
      }
    }
  }
  utils::write.csv(df, file.path(outdir, sprintf("xucinet_ego_%s.csv", cn)), row.names = FALSE, na = "")
}
sp <- do.call(rbind, specs)
utils::write.csv(sp, file.path(outdir, "xucinet_ego_specs.csv"), row.names = FALSE)
cat(nrow(sp), "specs\n")
