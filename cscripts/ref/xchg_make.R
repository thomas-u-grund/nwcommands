# Reference files for the GraphML / GEXF / VNA import of nwimport (cscripts/test_nwimport_formats.do).
# Writes, into the directory given as first argument (default: cscripts/ref/xchg):
#   * files written by igraph (GraphML), rgexf (GEXF), xucinet (VNA) and two hand-written files in the style of
#     yEd (GraphML) and Gephi (GEXF)
#   * for every file: <name>.nodes.csv (node names and node variables as the R reader gives them) and
#     <name>.edges.csv (from, to, weight) as the R reader sees them; the test do-file compares these exactly.
# Packages: igraph, rgexf, xucinet (https://github.com/StephenBorgatti/xucinet).
args <- commandArgs(trailingOnly = TRUE)
out <- if (length(args) >= 1) args[1] else "cscripts/ref/xchg"
dir.create(out, showWarnings = FALSE, recursive = TRUE)
suppressMessages({ library(igraph); library(rgexf); library(xucinet); library(xml2) })

# GEXF read independently with xml2 (rgexf::read.gexf stops on the viz elements that rgexf itself writes)
read_gexf_ref <- function(f) {
  d <- read_xml(f); xml_ns_strip(d)
  an <- xml_find_all(d, "//attributes[@class='node']/attribute")
  aid <- xml_attr(an, "id"); atl <- xml_attr(an, "title"); adf <- vapply(an, function(a) { v <- xml_text(xml_find_first(a, "default")); if (is.na(v)) NA_character_ else v }, "")
  nd <- xml_find_all(d, "//nodes/node")
  nid <- xml_attr(nd, "id"); lab <- xml_attr(nd, "label")
  lab[is.na(lab)] <- nid[is.na(lab)]
  att <- lapply(seq_along(aid), function(k) vapply(nd, function(n) {
    v <- xml_attr(xml_find_first(n, sprintf("attvalues/attvalue[@for='%s']", aid[k])), "value")
    if (is.na(v)) adf[k] else v }, ""))
  names(att) <- atl
  defdir <- xml_attr(xml_find_first(d, "//graph"), "defaultedgetype"); if (is.na(defdir)) defdir <- "undirected"
  ed <- xml_find_all(d, "//edges/edge")
  ty <- xml_attr(ed, "type"); ty[is.na(ty)] <- defdir
  w <- as.numeric(xml_attr(ed, "weight")); w[is.na(w)] <- 1
  e <- data.frame(from = lab[match(xml_attr(ed, "source"), nid)], to = lab[match(xml_attr(ed, "target"), nid)], weight = w, type = ty, stringsAsFactors = FALSE)
  # mutual ties go both ways; in a graph with any directed tie, an undirected tie goes both ways too
  dirgraph <- any(e$type != "undirected") || defdir != "undirected"
  both <- e[e$type == "mutual" | (dirgraph & e$type == "undirected"), ]
  if (nrow(both)) e <- rbind(e, data.frame(from = both$to, to = both$from, weight = both$weight, type = both$type))
  list(nodes = data.frame(name = lab, att, check.names = FALSE, stringsAsFactors = FALSE), edges = e[, c("from", "to", "weight")], directed = any(e$type != "undirected") || defdir != "undirected")
}

wr <- function(name, nodes, edges) {
  write.csv(nodes, file.path(out, paste0(name, ".nodes.csv")), row.names = FALSE, fileEncoding = "UTF-8", na = "")
  write.csv(edges, file.path(out, paste0(name, ".edges.csv")), row.names = FALSE)
}
edges_of <- function(g, nm) {
  e <- as_edgelist(g, names = FALSE)
  w <- if ("weight" %in% edge_attr_names(g)) E(g)$weight else rep(1, nrow(e))
  data.frame(from = nm[e[, 1]], to = nm[e[, 2]], weight = w, stringsAsFactors = FALSE)
}

## 1. igraph, undirected, weighted, special characters, an isolate, a self-loop, node variables
nm <- c("Ann", "Bo & Cy", "x<y>z", "Zoë", "Dee", "Eve", "Isolde")
g <- make_empty_graph(7, directed = FALSE)
g <- add_edges(g, c(1,2, 2,3, 3,4, 4,5, 1,5, 2,6, 6,6), weight = c(2, 1.5, 3, 0.25, 4, 1, 5))
V(g)$name <- nm
V(g)$age <- c(23, 31, 45, 52, 38, 29, NA)
V(g)$grp <- c("a", "b", "a", "c", "b", "a", "c")
V(g)$active <- c(TRUE, FALSE, TRUE, TRUE, FALSE, TRUE, FALSE)
write_graph(g, file.path(out, "ig_und.graphml"), format = "graphml")
gg <- read_graph(file.path(out, "ig_und.graphml"), format = "graphml")
wr("ig_und", data.frame(name = V(gg)$name, age = V(gg)$age, grp = V(gg)$grp, active = as.integer(V(gg)$active)), edges_of(gg, V(gg)$name))

## 2. igraph, directed, weighted
nd <- c("n1", "n2", "n3", "n4", "n5")
h <- make_empty_graph(5, directed = TRUE)
h <- add_edges(h, c(1,2, 2,3, 3,1, 3,4, 4,3, 5,1), weight = c(1, 2, 3, 4, 5, 6))
V(h)$name <- nd
write_graph(h, file.path(out, "ig_dir.graphml"), format = "graphml")
hh <- read_graph(file.path(out, "ig_dir.graphml"), format = "graphml")
wr("ig_dir", data.frame(name = V(hh)$name), edges_of(hh, V(hh)$name))

## 3. igraph, no vertex names, binary, directed
k <- make_ring(6, directed = TRUE)
write_graph(k, file.path(out, "ig_ring.graphml"), format = "graphml")
kk <- read_graph(file.path(out, "ig_ring.graphml"), format = "graphml")
wr("ig_ring", data.frame(name = paste0("n", 0:5)), data.frame(from = paste0("n", as_edgelist(kk, names = FALSE)[, 1] - 1), to = paste0("n", as_edgelist(kk, names = FALSE)[, 2] - 1), weight = 1))

## 4. rgexf, undirected and directed, with node variables
nodes <- data.frame(id = 1:5, label = c("Ann", "Bo Cy", "Cy", "Dee", "Eve"), stringsAsFactors = FALSE)
edg <- data.frame(source = c(1, 2, 3, 4, 1), target = c(2, 3, 4, 5, 5))
natt <- data.frame(age = c(23, 31, 45, 52, 38), grp = c("a", "b", "a", "c", "b"), stringsAsFactors = FALSE)
for (dt in c("undirected", "directed")) {
  gx <- gexf(nodes, edg, edgesWeight = c(2, 1.5, 3, 0.25, 4), nodesAtt = natt, defaultedgetype = dt)
  f <- file.path(out, paste0("rg_", substr(dt, 1, 3), ".gexf"))
  write.gexf(gx, output = f)
  rr <- read_gexf_ref(f)
  rr$nodes$age <- as.numeric(rr$nodes$age)
  wr(paste0("rg_", substr(dt, 1, 3)), rr$nodes, rr$edges)
}

## 5. yEd-style GraphML: key defaults, key for="all", an edge that is directed in an undirected graph, comments, CDATA
yed <- '<?xml version="1.0" encoding="UTF-8" standalone="no"?>
<!-- a comment before the graph, with a < sign -->
<graphml xmlns="http://graphml.graphdrawing.org/xmlns" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:y="http://www.yworks.com/xml/graphml">
  <key attr.name="label" attr.type="string" for="node" id="d1"/>
  <key attr.name="size" attr.type="int" for="node" id="d2"><default>7</default></key>
  <key attr.name="weight" attr.type="double" for="edge" id="d3"><default>1</default></key>
  <key attr.name="note" attr.type="string" for="all" id="d4"/>
  <graph edgedefault="undirected" id="G">
    <node id="a"><data key="d1">Alpha</data><data key="d2">3</data></node>
    <node id="b"><data key="d1"><![CDATA[Beta <1> & more]]></data></node>
    <node id="c"><data key="d1">Gamma</data><data key="d4">hello</data></node>
    <node id="d"/>
    <edge id="e1" source="a" target="b"><data key="d3">2.5</data></edge>
    <edge id="e2" source="b" target="c"/>
    <!-- <edge id="x" source="a" target="d"/> -->
    <edge id="e3" source="c" target="a" directed="false"><data key="d3">4</data></edge>
  </graph>
</graphml>
'
writeLines(yed, file.path(out, "yed_like.graphml"), useBytes = TRUE)
yy <- read_graph(file.path(out, "yed_like.graphml"), format = "graphml")
cat("yed_like (igraph):", vcount(yy), ecount(yy), is_directed(yy), "\n")
print(vertex_attr(yy)); print(edge_attr(yy))
ynm <- ifelse(V(yy)$label == "", V(yy)$id, V(yy)$label)  # a node without a label is named by its id
wr("yed_like", data.frame(name = ynm, size = V(yy)$size), edges_of(yy, ynm))

## 6. Gephi-style GEXF: namespaces (viz), attribute defaults, a mutual edge, a directed edge in an undirected graph
gephi <- '<?xml version="1.0" encoding="UTF-8"?>
<gexf xmlns="http://gexf.net/1.3" xmlns:viz="http://gexf.net/1.3/viz" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="http://gexf.net/1.3 http://gexf.net/1.3/gexf.xsd" version="1.3">
  <meta lastmodifieddate="2026-01-01"><creator>Gephi 0.10</creator><description></description></meta>
  <graph defaultedgetype="undirected" mode="static">
    <attributes class="node" mode="static">
      <attribute id="0" title="Modularity Class" type="integer"><default>0</default></attribute>
      <attribute id="1" title="kind" type="string"/>
    </attributes>
    <nodes>
      <node id="0" label="Hub"><attvalues><attvalue for="0" value="2"/><attvalue for="1" value="x"/></attvalues><viz:size value="10.0"/><viz:color r="1" g="2" b="3"/></node>
      <node id="1" label="Left"><viz:size value="4.0"/></node>
      <node id="2" label="Right"><attvalues><attvalue for="1" value="y &amp; z"/></attvalues></node>
      <node id="3" label="Alone"/>
    </nodes>
    <edges>
      <edge id="0" source="0" target="1" weight="2.0"/>
      <edge id="1" source="0" target="2" type="directed" weight="3.0"/>
      <edge id="2" source="1" target="2" type="mutual"/>
    </edges>
  </graph>
</gexf>
'
writeLines(gephi, file.path(out, "gephi_like.gexf"), useBytes = TRUE)
gp <- read_gexf_ref(file.path(out, "gephi_like.gexf"))
names(gp$nodes)[names(gp$nodes) == "Modularity Class"] <- "Modularity_Class"; gp$nodes$Modularity_Class <- as.numeric(gp$nodes$Modularity_Class)
wr("gephi_like", gp$nodes, gp$edges)
print(gp)

## 7. xucinet VNA: names with blanks, attributes, valued ties; and a two-relation file
vm <- matrix(c(0,2,0,0, 2,0,1,0, 0,1,0,0, 0,0,0,0), 4, 4, dimnames = list(c("Ann Lee", "Bo", "Cy", "Dee"), c("Ann Lee", "Bo", "Cy", "Dee")))
xn <- as_xucinet(vm, directed = FALSE)
xn$attributes <- data.frame(age = c(23, 31, 45, 52), grp = c("a", "b", "a", "c"), row.names = rownames(vm))
xsavevna(xn, file.path(out, "xu_und.vna"))
xv <- xreadvna(file.path(out, "xu_und.vna"))
m <- xv$data
idx <- which(m != 0, arr.ind = TRUE)
wr("xu_und", data.frame(name = rownames(m), age = xv$attributes$age, grp = as.character(xv$attributes$grp)),
   data.frame(from = rownames(m)[idx[, 1]], to = rownames(m)[idx[, 2]], weight = m[idx]))
cat(readLines(file.path(out, "xu_und.vna")), sep = "\n")
rel <- list(friend = matrix(c(0,1,0, 1,0,1, 0,0,0), 3, 3, dimnames = list(c("A", "B", "C"), c("A", "B", "C"))),
            work = matrix(c(0,0,1, 0,0,0, 1,0,0), 3, 3, dimnames = list(c("A", "B", "C"), c("A", "B", "C"))))
xsavevna(as_xucinet(rel, directed = TRUE), file.path(out, "xu_multi.vna"))
cat(readLines(file.path(out, "xu_multi.vna")), sep = "\n")
cat("done\n")
