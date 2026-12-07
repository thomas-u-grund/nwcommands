// Downloads for "Where do you draw the line?", generated from logic.js (npm run data writes them to data/).
import { NODES, EDGES, GROUPS, BREAK_AT, nameOf } from './logic.js';

const edges = ['from_id,to_id,talks,from_name,to_name', ...EDGES.map(([a, b, v]) => `${a},${b},${v},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name,team_id,team', ...NODES.map((n) => `${n.id},${n.name},${n.group},${GROUPS[n.group].name}`)].join('\n') + '\n';
const lo = BREAK_AT - 1, hi = BREAK_AT;

const doFile = `* Where do you draw the line? Valued networks and thresholds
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
quietly save \`nodes'

* --- 2. Who talked with whom, and how often (each pair listed once) -------
* The third variable, talks, makes the network valued.
import delimited using threshold_edges.csv, clear varnames(1)
nwfromedge from_id to_id talks, name(talk) undirected keeporiginal
nwsummarize talk

* Attach names and teams by id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync talk, label

* --- 3. Draw the line: a tie counts from ${lo} talks, then from ${hi} --------
* nwdichotomize sets ties with talks >= threshold to 1 and all others to 0.
* name() keeps the valued network talk as it is.
nwdichotomize talk, threshold(${lo}) name(talk${lo})
nwdichotomize talk, threshold(${hi}) name(talk${hi})

* Ties and density (ties over the ${(NODES.length * (NODES.length - 1)) / 2} pairs of ${NODES.length} people)
nwsummarize talk${lo} talk${hi}

* --- 4. Does the network hold together? -----------------------------------
nwcomponents talk${lo}, generate(comp${lo})
nwcomponents talk${hi}, generate(comp${hi})
list id name team comp${lo} comp${hi}, noobs sepby(comp${hi})

* --- 5. Classroom follow-up ----------------------------------------------
* Predict first: if Eva and Gita had talked 6 times instead of 3, from which
* threshold would the network fall apart, and who would be cut off first?
* Change the row  5,7,3,Eva,Gita  in threshold_edges.csv to  5,7,6,Eva,Gita,
* rerun, and try other thresholds, for example:
*     nwdichotomize talk, threshold(6) name(talk6)
*     nwcomponents talk6, generate(comp6)
`;

export const files = {
  'threshold_edges.csv': edges,
  'threshold_nodes.csv': nodes,
  'threshold.do': doFile,
};
