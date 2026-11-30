# Step 1 of 2 for data/chesapeake.nwdta; step 2 is tools/build_chesapeake.do.
# Run from the repository root:  Rscript --vanilla tools/build_chesapeake.R
#
# Source: R package enaR 3.0.0 (CRAN, GPL-3; Borrett and Lau), data set enaModels, model "Chesapeake Bay"
# (annual carbon flows, mg C per square metre per year, and standing stocks, mg C per square metre).
# Original study: Baird and Ulanowicz (1989), Ecological Monographs 59, 329-364.
#
# What this script changes:
#   - adds the nodes Input, Output and Respiration for the flows that cross the system boundary
#     (enaR stores them as the node attributes input, export and respiration);
#   - leaves out the one flow of a compartment to itself (Blue Crab, 249.7562);
#   - corrects two spellings in the compartment names: "Partculate" and "Microflagelates";
#   - codes ECO: 1 living, 2 nonliving pool (from enaR's attribute living), 3 Input, 4 Output, 5 Respiration.

url <- "https://cran.r-project.org/src/contrib/enaR_3.0.0.tar.gz"
archive <- "https://cran.r-project.org/src/contrib/Archive/enaR/enaR_3.0.0.tar.gz"
tmp <- tempfile(); dir.create(tmp)
tgz <- file.path(tmp, "enaR.tar.gz")
ok <- tryCatch(download.file(url, tgz, mode = "wb", quiet = TRUE) == 0, error = function(e) FALSE, warning = function(w) FALSE)
if (!ok) download.file(archive, tgz, mode = "wb", quiet = TRUE)
stopifnot(unname(tools::md5sum(tgz)) == "4063cd7d7c39c81c61a28ec22985b6f0")
untar(tgz, files = "enaR/data/enaModels.rda", exdir = tmp)

e <- new.env(); load(file.path(tmp, "enaR/data/enaModels.rda"), e)
m <- e$enaModels[["Chesapeake Bay "]]          # the name ends in a blank in the package

# a "network" object is a list; read it directly, so that no further package is needed
node <- function(v) sapply(m$val, function(z) z[[v]])
fix <- function(x) sub("Microflagelates", "Microflagellates", sub("Partculate", "Particulate", x, fixed = TRUE), fixed = TRUE)
name <- fix(node("vertex.names"))
flows <- do.call(rbind, lapply(m$mel, function(z) if (is.null(z)) NULL else
    data.frame(from = name[z$outl], to = name[z$inl], weight = as.numeric(z$atl[["flow"]]))))
flows <- flows[flows$from != flows$to, ]
cross <- function(from, to, w) data.frame(from = from, to = to, weight = as.numeric(w))[as.numeric(w) > 0, ]
edges <- rbind(cross("Input", name, node("input")), flows,
               cross(name, "Output", node("export")), cross(name, "Respiration", node("respiration")))
nodes <- data.frame(name = c(name, "Input", "Output", "Respiration"),
                    ECO = c(ifelse(node("living"), 1, 2), 3, 4, 5),
                    Biomass = c(node("storage"), 0, 0, 0))

stopifnot(nrow(nodes) == 39, nrow(edges) == 176, !anyDuplicated(nodes$name), !anyDuplicated(edges[, 1:2]))
op <- options(digits = 15)
write.csv(nodes, "data/chesapeake_nodes.csv", row.names = FALSE)
write.csv(edges, "data/chesapeake_edges.csv", row.names = FALSE)
options(op)
cat("written: data/chesapeake_nodes.csv (39 nodes), data/chesapeake_edges.csv (176 flows)\n")
