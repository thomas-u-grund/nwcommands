# Reference values for cscripts/test_nwca.do from the R package xucinet (xcorrespondence).
# Run: Rscript cscripts/ref/xucinet_nwca.R   (needs xucinet; install_github("stephenborgatti/xucinet"))
# The tables are the ones embedded in the test; the output is pasted into the test as Mata matrices.
suppressMessages(library(xucinet))
tabs <- list(
  inc54 = matrix(c(1,1,0,0,
                   1,0,1,0,
                   0,1,1,1,
                   0,0,1,1,
                   1,0,0,1), 5, byrow = TRUE),
  cnt45 = matrix(c(5,2,0,1,3,
                   1,4,2,0,2,
                   0,1,6,3,1,
                   2,0,1,5,4), 4, byrow = TRUE),
  one5 = matrix(c(0,4,1,0,2,
                  2,0,3,1,0,
                  1,2,0,5,1,
                  0,1,3,0,4,
                  3,0,0,2,0), 5, byrow = TRUE),
  zero6 = matrix(c(0,4,1,0,2,
                   2,0,3,0,0,
                   1,2,0,0,1,
                   0,0,0,0,0,
                   3,0,0,0,0), 5, byrow = TRUE),
  miss4 = matrix(c(0,3,1,2,
                   2,0,NA,1,
                   1,4,0,3,
                   3,1,2,0), 4, byrow = TRUE)
)
dims <- c(inc54 = 2, cnt45 = 3, one5 = 2, zero6 = 2, miss4 = 2)
f <- function(x) paste0("(", paste(formatC(x, digits = 15, format = "g"), collapse = ","), ")")
mrow <- function(m) paste(apply(as.matrix(m), 1, f), collapse = "\\")
for (nm in names(tabs)) {
  m <- tabs[[nm]]
  dimnames(m) <- list(paste0("r", seq_len(nrow(m))), paste0("c", seq_len(ncol(m))))
  r <- suppressWarnings(xcorrespondence(m, dim = dims[[nm]], plot = FALSE))
  cat("# ", nm, " dim=", dims[[nm]], "\n", sep = "")
  cat("rowsc: ", mrow(r$nodes), "\n", sep = "")
  cat("colsc: ", mrow(r$matrices[["Column Scores"]]), "\n", sep = "")
  cat("sing: ", mrow(r$matrices[["Singular Values"]]), "\n", sep = "")
  cat("rowcon: ", mrow(r$matrices[["Row Contributions"]]), "\n", sep = "")
  cat("colcon: ", mrow(r$matrices[["Column Contributions"]]), "\n", sep = "")
  cat("summary: ", f(c(r$summary[["Total inertia"]], r$summary[["Chi-square"]], r$summary[["df"]], r$summary[["p-value"]])), "\n", sep = "")
}
