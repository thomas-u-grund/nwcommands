# Shared test networks (7 nodes A..G) for the xucinet cross-checks of nwegotie, nwegorecip, nwpncent and nwhits.
# Frozen literals (drawn once with set.seed(20261205)); the same matrices are written into the test do-files.
# Usage: source() this file; then reference results come from xucinet (https://github.com/StephenBorgatti/xucinet).
nodes7 <- LETTERS[1:7]
mat7 <- function(v) matrix(v, 7, 7, byrow = TRUE, dimnames = list(nodes7, nodes7))
dirbin <- mat7(c(0,1,1,0,1,1,0,1,0,0,0,1,1,0,1,1,0,1,1,0,0,0,0,0,0,1,1,0,1,0,1,0,0,1,0,0,1,0,1,1,0,0,0,0,0,0,0,0,0))
dirval <- mat7(c(0,3,4,0,4,5,0,2,0,0,0,3,5,0,2,2,0,5,4,0,0,0,0,0,0,1,4,0,4,0,2,0,0,4,0,0,2,0,4,4,0,0,0,0,0,0,0,0,0))
undir <- mat7(c(0,1,0,1,0,1,0,1,0,1,1,1,0,0,0,1,0,1,1,1,0,1,1,1,0,1,1,0,0,1,1,1,0,1,0,1,0,1,1,1,0,0,0,0,0,0,0,0,0))
signed <- mat7(c(0,1,0,-1,-2,2,0,1,0,1,2,1,1,0,0,1,0,-2,-2,-2,0,-1,2,-2,0,0,2,0,-2,1,-2,0,0,0,0,2,1,-2,2,0,0,0,0,0,0,0,0,0,0))
signeddir <- mat7(c(0,-1,0,0,0,0,-2,-2,0,0,0,-2,2,0,2,-1,0,2,1,-2,0,-1,0,1,0,0,0,1,1,0,0,1,0,-1,1,-1,2,0,0,-1,0,1,0,0,0,0,0,0,0))
missval <- mat7(c(0,3,4,0,4,5,0,2,0,0,0,NA,5,0,2,2,0,5,4,0,0,0,0,0,0,1,NA,0,4,0,2,0,0,4,0,0,2,0,4,4,0,0,0,NA,0,0,0,0,0))
rel3 <- mat7(c(0,1,1,0,0,0,0,-1,0,-1,1,2,1,0,0,2,0,2,1,0,-1,-1,0,2,0,2,0,0,0,-1,0,0,0,0,0,0,0,2,0,-1,0,0,0,0,1,0,1,0,0))
# nwset, mat() string of a matrix (a missing value is a dot), and the same as a Mata literal
stata_mat <- function(m) paste0('(', paste(apply(m, 1, function(r) paste(ifelse(is.na(r), '.', format(r, trim = TRUE, scientific = FALSE)), collapse = ',')), collapse = '\\'), ')')
mata_vec <- function(x) paste0('(', paste(ifelse(is.na(x), '.', formatC(x, digits = 15, format = 'g')), collapse = ','), ')')
mata_mat <- function(m) paste0('(', paste(apply(m, 1, function(r) paste(ifelse(is.na(r), '.', formatC(r, digits = 15, format = 'g')), collapse = ',')), collapse = '\\'), ')')
# tell the test do-file which network is which
nwset_line <- function(name, m, directed = TRUE) sprintf('nwset, mat(%s) name(%s) %s labs(%s)', stata_mat(m), name, if (directed) 'directed' else 'undirected', paste(nodes7, collapse = ','))
