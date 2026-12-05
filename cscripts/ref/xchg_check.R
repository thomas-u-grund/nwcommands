# Reads the files written by cscripts/ref/xchg_export_for_r.do (the Stata side of nwexport) with igraph (GraphML), rgexf (GEXF),
# xucinet (VNA) and checks nodes, node variables, ties and values; stops at the first difference.
# Usage: Rscript xchg_check.R <directory of the files>
args <- commandArgs(trailingOnly = TRUE)
d <- if (length(args)) args[1] else "."
suppressMessages({ library(igraph); library(rgexf); library(xucinet); library(xml2) })
same <- function(a, b, what) if (!isTRUE(all.equal(a, b, tolerance = 1e-12))) stop("difference in ", what, ": ", paste(a, collapse = " "), " vs ", paste(b, collapse = " "))
nm  <- c("A&B", "x<y>", "O'Neil", "Ann Lee", "Zoë", "Isolde", "Dee")
age <- c(25, 30, NA, 40, 45, 50, 55)
grp <- c("g1", "a&b <c> 'q'", "g0", "g1", "g2", "g0", "g1")
ties_und <- data.frame(a = c("A&B", "A&B", "x<y>", "O'Neil", "Zoë"), b = c("x<y>", "Zoë", "O'Neil", "Ann Lee", "Zoë"), w = c(2, 1.5, 3, 0.25, 4))
key <- function(a, b, directed) if (directed) paste(a, b) else ifelse(a <= b, paste(a, b), paste(b, a))

## GraphML (igraph)
g <- read_graph(file.path(d, "und.graphml"), format = "graphml")
same(vcount(g), 7, "graphml: nodes"); same(ecount(g), 5, "graphml: ties"); same(is_directed(g), FALSE, "graphml: directed")
same(V(g)$label, nm, "graphml: labels"); same(V(g)$age, age, "graphml: age"); same(V(g)$grp, grp, "graphml: grp")
e <- as_edgelist(g, names = FALSE)
r <- data.frame(k = key(nm[e[, 1]], nm[e[, 2]], FALSE), w = E(g)$weight)
t <- data.frame(k = key(ties_und$a, ties_und$b, FALSE), w = ties_und$w)
same(r[order(r$k), "w"], t[order(t$k), "w"], "graphml: tie values"); same(sort(r$k), sort(t$k), "graphml: tie set")
h <- read_graph(file.path(d, "rec.graphml"), format = "graphml")
same(is_directed(h), TRUE, "graphml rec: directed"); same(ecount(h), 6, "graphml rec: ties"); same(sum(E(h)$weight), 12, "graphml rec: sum")
k <- read_graph(file.path(d, "bin.graphml"), format = "graphml")
same(is_directed(k), TRUE, "graphml bin: directed"); same(ecount(k), 4, "graphml bin: ties"); same("weight" %in% edge_attr_names(k), FALSE, "graphml bin: no weight")

## GEXF (rgexf reads what it can; the nodes, attributes and edges come from its parser)
x <- read.gexf(file.path(d, "und.gexf"))
same(nrow(x$nodes), 7, "gexf: nodes"); same(x$nodes$label, nm, "gexf: labels"); same(nrow(x$edges), 5, "gexf: ties")
same(x$atts.definitions$nodes$title, c("age", "grp"), "gexf: attribute definitions")
# rgexf::read.gexf does not return the attribute values of this file: read them with xml2
xd <- read_xml(file.path(d, "und.gexf")); xml_ns_strip(xd)
av <- function(k) vapply(xml_find_all(xd, "//nodes/node"), function(n) { v <- xml_attr(xml_find_first(n, sprintf("attvalues/attvalue[@for='%d']", k)), "value"); v }, "")
same(as.numeric(av(0)), age, "gexf: age"); same(av(1), grp, "gexf: grp")
etype <- function(f) { z <- read_xml(f); xml_ns_strip(z); xml_attr(xml_find_first(z, "//graph"), "defaultedgetype") }
same(etype(file.path(d, "und.gexf")), "undirected", "gexf: edge type")
ed <- x$edges
r <- data.frame(k = key(x$nodes$label[match(ed$source, x$nodes$id)], x$nodes$label[match(ed$target, x$nodes$id)], FALSE), w = as.numeric(as.character(ed$weight)))
same(r[order(r$k), "w"], t[order(t$k), "w"], "gexf: tie values"); same(sort(r$k), sort(t$k), "gexf: tie set")
y <- read.gexf(file.path(d, "rec.gexf")); same(etype(file.path(d, "rec.gexf")), "directed", "gexf rec: edge type"); same(nrow(y$edges), 6, "gexf rec: ties")
gi <- gexf.to.igraph(y); # (rgexf::read.gexf does not carry defaultedgetype into the igraph object, so the direction is read with xml2 above)
same(sum(E(gi)$weight), 12, "gexf rec: sum")

## VNA (xucinet)
v <- xreadvna(file.path(d, "und.vna"))
m <- v$data
same(rownames(m), nm, "vna: nodes"); same(v$attributes$age, age, "vna: age"); same(as.character(v$attributes$grp), grp, "vna: grp")
idx <- which(m != 0, arr.ind = TRUE)
r <- data.frame(k = key(rownames(m)[idx[, 1]], rownames(m)[idx[, 2]], TRUE), w = m[idx])
same(nrow(r), 9, "vna: tie rows (both directions, one self-loop)")
same(sum(m), 2 * (2 + 1.5 + 3 + 0.25) + 4, "vna: sum of values"); same(isSymmetric(unname(m)), TRUE, "vna: symmetric")
vr <- xreadvna(file.path(d, "rec.vna")); same(sum(vr$data), 12, "vna rec: sum")
vb <- xreadvna(file.path(d, "bin.vna")); same(as.vector(vb$data), as.vector(matrix(c(0,1,0,1, 0,0,1,0, 1,0,0,0, 0,0,0,0), 4, 4, byrow = TRUE)), "vna bin: matrix")

## DOT: no R reader (igraph dropped it); the lines are checked for the structure Graphviz needs
dl <- readLines(file.path(d, "und.dot"), encoding = "UTF-8")
same(dl[1], "graph nw {", "dot: header"); same(dl[length(dl)], "}", "dot: end")
same(sum(grepl(" -- ", dl, fixed = TRUE)), 5, "dot: ties")
cat("all checks passed\n")
