# Reference values for cscripts/test_nwmds.do from the R package xucinet (xmds, classical scaling).
# Run: Rscript cscripts/ref/xucinet_nwmds.R   (needs xucinet; install_github("stephenborgatti/xucinet"))
# The matrices are the ones embedded in the test; the output is pasted into the test as Mata matrices.
suppressMessages(library(xucinet))
mats <- list(
  dis_sym = matrix(c(0,3,4,5,7,6,
                     3,0,2,4,6,5,
                     4,2,0,3,5,6,
                     5,4,3,0,2,4,
                     7,6,5,2,0,3,
                     6,5,6,4,3,0), 6, byrow = TRUE),
  dis_asym = matrix(c(0,3,4,5,7,
                      4,0,2,4,6,
                      4,3,0,3,5,
                      5,5,3,0,2,
                      8,6,5,3,0), 5, byrow = TRUE),
  sim_sym = matrix(c(6,3,1,0,2,1,
                     3,6,2,1,0,2,
                     1,2,6,4,1,0,
                     0,1,4,6,3,2,
                     2,0,1,3,6,5,
                     1,2,0,2,5,6), 6, byrow = TRUE),
  sim_asym = matrix(c(0,4,1,0,2,1,
                      2,0,3,1,0,3,
                      1,2,0,5,1,0,
                      0,1,3,0,4,2,
                      3,0,0,2,0,5,
                      1,2,1,0,4,0), 6, byrow = TRUE)
)
spec <- list(dis_sym = c("dissimilarities", 2), dis_asym = c("dissimilarities", 2),
             sim_sym = c("similarities", 2), sim_asym = c("similarities", 3))
f <- function(x) paste0("(", paste(formatC(x, digits = 15, format = "g"), collapse = ","), ")")
for (nm in names(mats)) {
  m <- mats[[nm]]; dimnames(m) <- list(letters[seq_len(nrow(m))], letters[seq_len(nrow(m))])
  d <- as.integer(spec[[nm]][2])
  r <- suppressWarnings(xmds(m, type = spec[[nm]][1], method = "classical", dim = d, plot = FALSE))
  co <- as.matrix(r$nodes)
  cat("# ", nm, " type=", spec[[nm]][1], " dim=", d, "\n", sep = "")
  cat("coords: ", paste(apply(co, 1, f), collapse = "\\"), "\n", sep = "")
  ev <- r$matrices$Eigenvalues[, "Value"]; ev <- ev[ev > 1e-8]
  cat("eigpos: ", f(ev), "\n", sep = "")
  cat("stress gof1 gof2: ", f(c(r$summary$Stress, r$summary$GOF1, r$summary$GOF2)), "\n", sep = "")
}
