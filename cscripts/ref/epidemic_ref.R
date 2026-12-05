# Reference numbers for nwdiffuse simulate, model(sir) and model(sis).
# 1. exact expected curves of the discrete-time chain on a small network (all 3^n states);
# 2. final size of an SIR epidemic of a fixed network: igraph::sir (continuous time) for small time steps.
.libPaths(c('/private/tmp/claude-501/-Users-tgrund-FILES-NEW-SOFTWARE-nwcommands/adf7c246-3890-4721-b70b-15df7dbad5c9/scratchpad/rlib', .libPaths()))
suppressMessages(library(igraph))
out <- if (length(commandArgs(TRUE))) commandArgs(TRUE)[1] else "."

# ---- 1. exact chain
n <- 5
A <- matrix(0, n, n)
for (e in list(c(1,2), c(2,3), c(3,4), c(4,5), c(2,4))) { A[e[1], e[2]] <- 1; A[e[2], e[1]] <- 1 }
write.csv(which(A == 1 & upper.tri(A), arr.ind = TRUE), file.path(out, "epidemic_small_edges.csv"), row.names = FALSE)
states <- as.matrix(expand.grid(rep(list(0:2), n)))      # 0 S, 1 I, 2 R
key <- function(s) sum(s * 3^(0:(n-1))) + 1
exact_curve <- function(beta, gamma, sir, seed, steps) {
  p <- rep(0, nrow(states)); s0 <- rep(0, n); s0[seed] <- 1; p[key(s0)] <- 1
  res <- matrix(0, steps + 1, 3)
  moments <- function(p) c(sum(p * rowSums(states == 0)), sum(p * rowSums(states == 1)), sum(p * rowSums(states == 2)))
  res[1, ] <- moments(p)
  for (t in 2:(steps + 1)) {
    q <- rep(0, length(p))
    for (k in which(p > 0)) {
      s <- states[k, ]
      inf <- which(s == 1); sus <- which(s == 0)
      pinf <- sapply(sus, function(i) 1 - (1 - beta)^sum(A[i, inf]))
      # outcomes: each susceptible infected or not, each infectious recovers or not
      out_s <- list(list(s = s, p = 1))
      step <- function(lst, idx, pr, newval) {
        res <- list()
        for (o in lst) {
          a <- o; a$s[idx] <- newval; a$p <- o$p * pr; res[[length(res) + 1]] <- a
          b <- o; b$p <- o$p * (1 - pr); res[[length(res) + 1]] <- b
        }
        res
      }
      lst <- list(list(s = s, p = 1))
      for (j in seq_along(sus)) lst <- step(lst, sus[j], pinf[j], 1)
      for (i in inf) lst <- step(lst, i, gamma, if (sir) 2 else 0)
      for (o in lst) { kk <- key(o$s); q[kk] <- q[kk] + p[k] * o$p }
    }
    p <- q
    res[t, ] <- moments(p)
  }
  res
}
cfg <- list(list(name = "sir", beta = .35, gamma = .25, sir = TRUE,  seed = 1, steps = 6),
            list(name = "sis", beta = .35, gamma = .25, sir = FALSE, seed = 1, steps = 8),
            list(name = "sir2", beta = .6, gamma = .1, sir = TRUE, seed = 3, steps = 6))
ex <- do.call(rbind, lapply(cfg, function(c) {
  r <- exact_curve(c$beta, c$gamma, c$sir, c$seed, c$steps)
  data.frame(model = c$name, beta = c$beta, gamma = c$gamma, seed = c$seed, period = 1:(c$steps + 1), S = r[, 1], I = r[, 2], R = r[, 3])
}))
write.csv(ex, file.path(out, "epidemic_exact.csv"), row.names = FALSE)

# ---- 2. igraph::sir on a fixed random graph
set.seed(20261205)
repeat { g <- sample_gnp(30, 0.12); if (min(degree(g)) > 0 && is_connected(g)) break }
el <- as_edgelist(g)
write.csv(data.frame(i = el[, 1], j = el[, 2]), file.path(out, "epidemic_gnp_edges.csv"), row.names = FALSE)
b <- 0.8; gm <- 0.5; dt <- 0.02
sims <- sir(g, beta = b, gamma = gm, no.sim = 4000)
fs <- sapply(sims, function(x) tail(x$NR, 1))
pk <- sapply(sims, function(x) max(x$NI))
write.csv(data.frame(beta_step = 1 - exp(-b * dt), gamma_step = 1 - exp(-gm * dt), finalsize_mean = mean(fs), finalsize_se = sd(fs) / sqrt(length(fs)),
                     peak_mean = mean(pk), peak_se = sd(pk) / sqrt(length(pk)), nsim = length(fs)),
          file.path(out, "epidemic_igraph.csv"), row.names = FALSE)
cat("done\n")
