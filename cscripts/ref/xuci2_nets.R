# Small test networks shared by the reference scripts of nwkrackhardt, nwprestige, nwkcensus and nwsegregation.
# Every network has 8 nodes A..H. Missing ties are coded NA; the comparisons use the matrix with NA read as 0.
nodes8 <- LETTERS[1:8]
stata_num <- function(x) ifelse(is.na(x), ".", trimws(formatC(x, digits = 15, format = "g")))
stata_mat <- function(m) paste0("(", paste(apply(m, 1, function(r) paste(stata_num(r), collapse = ",")), collapse = "\\"), ")")
nwset_line <- function(name, m, directed = TRUE, n = nodes8[seq_len(nrow(m))])
  sprintf("nwset, mat(%s) name(%s) %s labs(%s)", stata_mat(m), name, if (directed) "directed" else "undirected", paste(n, collapse = ","))
mk <- function(n, arcs) { m <- matrix(0, n, n); for (a in arcs) m[a[1], a[2]] <- 1; m }
rnd <- function(n, p, seed, directed = TRUE) {
  set.seed(seed); m <- matrix(rbinom(n * n, 1, p), n, n); diag(m) <- 0
  if (!directed) { m[lower.tri(m)] <- t(m)[lower.tri(m)] }
  m
}
# directed networks
tree  <- mk(8, list(c(1,2), c(1,3), c(2,4), c(2,5), c(3,6), c(3,7), c(4,8)))              # out-tree
tree2 <- tree; tree2[1,4] <- 1; tree2[5,8] <- 1                                           # with shortcuts
cyc   <- mk(8, list(c(1,2), c(2,3), c(3,1), c(3,4), c(4,5), c(5,4), c(6,7), c(7,8)))       # cycle, mutual pair, a path
disc  <- mk(8, list(c(1,2), c(2,3), c(1,3), c(4,5), c(5,4)))                               # two parts and three isolates
rd1 <- rnd(8, 0.25, 11); rd2 <- rnd(8, 0.15, 12); rd3 <- rnd(8, 0.40, 13)
valn  <- rnd(8, 0.3, 14); valn[valn == 1] <- sample(c(1, 2, 3, 4), sum(valn == 1), replace = TRUE)   # valued
missn <- rnd(8, 0.3, 15); missn[2, 5] <- NA; missn[6, 1] <- NA; missn[4, 4] <- NA
und1  <- rnd(8, 0.35, 16, FALSE); und2 <- rnd(8, 0.2, 17, FALSE)
