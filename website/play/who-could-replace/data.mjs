// Downloads for "Who could replace whom?", generated from logic.js (npm run data writes them to data/).
import { NODES, EDGES, nameOf } from './logic.js';

const edges = ['from_id,to_id,from_name,to_name', ...EDGES.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name', ...NODES.map((n) => `${n.id},${n.name}`)].join('\n') + '\n';

const doFile = `* Who could replace whom? Structural equivalence
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/who-could-replace/)
* Goes with Tutorial 14: Positions and equivalence (https://nwcommands.org/tutorials/14-positions-equivalence/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put who-could-replace_edges.csv, who-could-replace_nodes.csv and this file
* in one folder, make it the working directory (cd) and run:  do who-could-replace.do

version 15
clear
nwclear

* --- 1. The choir members: one row each --------------------------------
import delimited using who-could-replace_nodes.csv, clear varnames(1) stringcols(2)
tempfile nodes
quietly save \`nodes'

* --- 2. The friendships: each listed once, so declare them undirected ---
import delimited using who-could-replace_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(choir) undirected keeporiginal
nwsummarize choir

* Attach names by id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync choir, label
* Use the names as node labels, so that the results below show names
nwname choir, newlabsfromvar(name)

* --- 3. How alike are the tie profiles of every pair? ----------------------
* Jaccard similarity: friends shared / friends of either. The two people
* themselves are left out, so their own tie counts neither way.
nwsimilar choir, type(jaccard) name(sim)

* --- 4. One row per pair (in both orders) ----------------------------------
* nwtoedge replaces the data in memory with the list of pairs.
nwtoedge sim, full
rename (_ego _alter sim) (person other jaccard)
drop if person == other
gsort person -jaccard other

* Who could replace Kai? And who comes closest to Rui?
list other jaccard if person == "Kai", noobs sep(0)
list other jaccard if person == "Rui", noobs sep(0)

* --- 5. Classroom follow-up ------------------------------------------------
* Predict first: if nwhierarchy sorts the twelve into 4 positions, will Kai
* and Mira end up together? Kai and Lea? Rui and Wen? Then add, before
* step 4 (while the data still have one row per person):
*     nwhierarchy choir, type(jaccard) linkage(averagelinkage) groups(4) equivgen(position)
*     list name position, noobs
* Are the positions groups of friends?
`;

export const files = {
  'who-could-replace_edges.csv': edges,
  'who-could-replace_nodes.csv': nodes,
  'who-could-replace.do': doFile,
};
