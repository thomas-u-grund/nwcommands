* What makes a tie likely? Change statistics in an ERGM
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/ergm-ties/)
* Goes with nwergm Tutorial 1: A first ERGM (https://nwcommands.org/nwergm/tutorial-1-first-ergm/)
*
* Needs nwcommands and the nwergm package. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall, models
* Put ergm_ties_edges.csv, ergm_ties_nodes.csv and this file in one folder,
* make it the working directory (cd) and run:  do ergm-ties.do

version 15
clear
nwclear

* --- 1. The students: one row each ------------------------------------
import delimited using ergm_ties_nodes.csv, clear varnames(1) stringcols(2 3)
tempfile nodes
quietly save `nodes'

* --- 2. The friendships: each listed once, so declare them undirected ---
import delimited using ergm_ties_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(hall) undirected keeporiginal
nwsummarize hall

* Attach names and courses by student id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using `nodes', assert(match) nogenerate
nwsync hall, label

* --- 3. Ties and same course only: every tie is independent (a logit) ---
nwergm hall, edges nodematch(course)

* --- 4. Add closure: gwesp(.5) counts shared partners, so ties depend on
* each other and nwergm estimates by simulation (MCMC); seed() makes it
* reproducible
nwergm hall, edges gwesp(.5) nodematch(course) seed(2026)

* --- 5. The four pairs of the exercise: the chance of each tie, given all
* the other ties (P), and its log-odds, the "points" (XB)
predict, matrix(P)
predict, matrix(XB) xb
matrix four = (P[2,8], P[10,12], P[11,14], P[1,5]) \ (XB[2,8], XB[10,12], XB[11,14], XB[1,5])
matrix rownames four = chance logodds
matrix colnames four = A_Ben_Hugo B_Jack_Lena C_Kai_Nora D_Ada_Eva
matrix list four, format(%6.3f)

* --- 6. Classroom follow-up ------------------------------------------------
* Predict first: add the row
*     10,12,Jack,Lena
* to ergm_ties_edges.csv. Is a tie Hugo-Lena now more or less likely?
* Count the triangles it would close, then rerun and compare P[8,12].
