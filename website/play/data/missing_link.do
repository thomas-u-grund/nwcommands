* =====================================================================
* The Missing Link - festival network (case 1)
* Degree and betweenness with nwcommands (https://nwcommands.org)
*
* Put this file in the same folder as
*   missing_link_edges.csv  (13 undirected ties, listed once each)
*   missing_link_nodes.csv  (13 students: stable id, name, society)
* and run:  do missing_link.do
*
* Needs nwcommands (Stata 17 or later). To install:
*   net install nwcommands, from(https://nwcommands.org/net/) replace
*   nwinstall
* (see https://nwcommands.org/tutorials/01-installation-setup/)
* =====================================================================

version 17
clear all
nwclear

* --- 1. The node table: stable ids, names, societies -----------------
import delimited using "missing_link_nodes.csv", clear varnames(1) encoding("utf-8")
isid id
tempfile nodes
quietly save `nodes'

* --- 2. The edge list, declared as an undirected network -------------
* Each tie is listed once. 'undirected' makes sure nwfromedge stores it
* in both directions instead of reading the list as one-way arcs.
* 'keeporiginal' keeps each node's id from the file in _nodeoriginal,
* so the results can be matched to the right student below.
import delimited using "missing_link_edges.csv", clear varnames(1) encoding("utf-8")
keep from_id to_id
nwfromedge from_id to_id, name(festival) undirected keeporiginal
nwsummarize festival

* --- 3. Degree and betweenness ----------------------------------------
nwdegree festival, generate(degree)
nwbetween festival, generate(between)

* --- 4. Attach names and societies by id, not by row order -----------
rename _nodeoriginal id
merge 1:1 id using `nodes', assert(match) nogenerate

* Betweenness relative to its largest possible value, (N-1)(N-2)/2 pairs
generate between_rel = between / ((_N - 1) * (_N - 2) / 2)
format between_rel %5.3f

* --- 5. Node-level comparison ----------------------------------------
gsort -degree id
list id name society degree, noobs sepby(degree) abbreviate(12)

gsort -between id
list id name society degree between between_rel, noobs abbreviate(12)

* The three students compared in the game
list name degree between between_rel if inlist(name, "Ava", "Maya", "Nia"), noobs abbreviate(12)

* --- 6. Classroom follow-up -----------------------------------------
* Predict first: if Ava and Pia were introduced, how would the degree and
* betweenness rankings change? Write your prediction down, then add the
* row
*     1,12,Ava,Pia
* to the end of missing_link_edges.csv and run this file again.
