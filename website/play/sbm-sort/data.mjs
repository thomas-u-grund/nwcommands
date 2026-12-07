// Downloads for "Sort the matrix", generated from logic.js (scripts/build-data.mjs writes them to data/).
import { NODES, EDGES, GROUPS, nameOf } from './logic.js';

const edges = ['from_id,to_id,from_name,to_name', ...EDGES.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name,team_id,team', ...NODES.map((n) => `${n.id},${n.name},${n.group},${GROUPS[n.group].name}`)].join('\n') + '\n';

const doFile = `* Sort the matrix: a stochastic block model of an office
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/sbm-sort/)
* Goes with nwsbm Tutorial 1: Blocks in the karate club
* (https://nwcommands.org/nwsbm/tutorial-1-first-sbm/)
*
* Needs nwcommands and the package nwsbm. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* and nwsbm as described on https://nwcommands.org/nwsbm/install/
* Put sbm-sort_edges.csv, sbm-sort_nodes.csv and this file in one folder,
* make it the working directory (cd) and run:  do sbm-sort.do

version 15
clear
nwclear

* --- 1. The people: one row each ------------------------------------------
import delimited using sbm-sort_nodes.csv, clear varnames(1) stringcols(2 3 4)
tempfile nodes
quietly save \`nodes'

* --- 2. Who works with whom: each pair listed once, so undirected ---------
import delimited using sbm-sort_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(office) undirected keeporiginal
nwsummarize office

* Attach names and teams by id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync office, label

* --- 3. How many blocks? Fit one to four, the ICL chooses -----------------
nwsbm office, maxblocks(4) seed(20261207)

* --- 4. Two blocks, numbered by size (block 1 = the larger) ---------------
nwsbm office, blocks(2) orderblocks seed(20261207) generate(block)
estat blocks
* the connectivity matrix: the chance of a tie for each pair of blocks
matrix list e(pi), format(%5.3f)

* Who is in which block, and are the blocks the teams?
list id name team block, noobs sep(0)
tabulate block team

* The sorted matrix, as you sorted it in the browser
nwsbmplot, type(matrix) shade blocklabels(periphery core)

* --- 5. Classroom follow-up ------------------------------------------------
* Predict first: if Ana and Bo stopped working together (delete the row
* 1,2,Ana,Bo) and each worked with two more people of the periphery, would
* the core still be a block? Edit sbm-sort_edges.csv and run this file again.
`;

export const files = {
  'sbm-sort_edges.csv': edges,
  'sbm-sort_nodes.csv': nodes,
  'sbm-sort.do': doFile,
};
