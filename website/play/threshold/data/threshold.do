* Where do you draw the line? Valued networks and thresholds
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/threshold/)
* Goes with Tutorial 17: Valued networks (https://nwcommands.org/tutorials/17-valued-networks/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put threshold_edges.csv, threshold_nodes.csv and this file in one folder,
* make it the working directory (cd) and run:  do threshold.do

version 15
clear
nwclear

* --- 1. The people: one row each -----------------------------------------
import delimited using threshold_nodes.csv, clear varnames(1) stringcols(2 3 4)
tempfile nodes
quietly save `nodes'

* --- 2. Who talked with whom, and how often (each pair listed once) -------
* The third variable, talks, makes the network valued.
import delimited using threshold_edges.csv, clear varnames(1)
nwfromedge from_id to_id talks, name(talk) undirected keeporiginal
nwsummarize talk

* Attach names and teams by id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using `nodes', assert(match) nogenerate
nwsync talk, label

* --- 3. Draw the line: a tie counts from 3 talks, then from 4 --------
* nwdichotomize sets ties with talks >= threshold to 1 and all others to 0.
* name() keeps the valued network talk as it is.
nwdichotomize talk, threshold(3) name(talk3)
nwdichotomize talk, threshold(4) name(talk4)

* Ties and density (ties over the 91 pairs of 14 people)
nwsummarize talk3 talk4

* --- 4. Does the network hold together? -----------------------------------
nwcomponents talk3, generate(comp3)
nwcomponents talk4, generate(comp4)
list id name team comp3 comp4, noobs sepby(comp4)

* --- 5. Classroom follow-up ----------------------------------------------
* Predict first: if Eva and Gita had talked 6 times instead of 3, from which
* threshold would the network fall apart, and who would be cut off first?
* Change the row  5,7,3,Eva,Gita  in threshold_edges.csv to  5,7,6,Eva,Gita,
* rerun, and try other thresholds, for example:
*     nwdichotomize talk, threshold(6) name(talk6)
*     nwcomponents talk6, generate(comp6)
