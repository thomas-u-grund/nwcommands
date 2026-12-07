* Same network? A drawing is not the network
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/same-network/)
* Goes with Tutorial 6: Visualization (https://nwcommands.org/tutorials/06-visualization/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put same-network_edges.csv, same-network_nodes.csv and this file in one
* folder, make it the working directory (cd) and run:  do same-network.do

version 15
clear
nwclear

* --- 1. The students, with their positions in the two drawings ------------
import delimited using same-network_nodes.csv, clear varnames(1) stringcols(2 3 4)
tempfile nodes
quietly save `nodes'

* --- 2. The friendships: each listed once, so declare them undirected -----
import delimited using same-network_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(show) undirected keeporiginal
nwsummarize show

* Attach names, groups and positions by id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using `nodes', assert(match) nogenerate
nwsync show, label

* --- 3. Degree: read from the ties, not from a picture ---------------------
nwdegree show, generate(degree)

* --- 4. Four drawings of the same network ---------------------------------
* The two drawings from the browser (bigger symbols = more ties)
nwplot show, nodexy(x1 y1) label(name) size(degree) title("Drawing 1") name(drawing1, replace)
nwplot show, nodexy(x2 y2) label(name) size(degree) title("Drawing 2") name(drawing2, replace)
* Two layouts computed by nwplot
nwplot show, layout(circle) label(name) size(degree) title("layout(circle)") name(circle, replace)
nwplot show, layout(kk) label(name) size(degree) title("layout(kk)") name(kk, replace)
graph combine drawing1 drawing2 circle kk, name(all, replace)

* Four pictures, one list of degrees
sort id
list id name group degree, noobs sep(0)

* --- 5. Classroom follow-up --------------------------------------------------
* Predict first: in the circle layout, who looks the most central? And in
* layout(kk)? Write your guesses down, look at the graphs, then compare
* with the degree column.
