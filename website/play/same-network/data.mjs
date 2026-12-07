// Downloads for "Same network?", generated from logic.js (npm run data writes them to data/).
import { NODES, EDGES, GROUPS, LAYOUTS, nameOf } from './logic.js';

// Stata draws y upwards, the browser downwards: y in the file = 640 - y on the board.
const xy = (n, id) => `${LAYOUTS[n][id].x},${640 - LAYOUTS[n][id].y}`;
const edges = ['from_id,to_id,from_name,to_name', ...EDGES.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name,group_id,group,x1,y1,x2,y2', ...NODES.map((n) => `${n.id},${n.name},${n.group},${GROUPS[n.group].name},${xy(1, n.id)},${xy(2, n.id)}`)].join('\n') + '\n';

const doFile = `* Same network? A drawing is not the network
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
quietly save \`nodes'

* --- 2. The friendships: each listed once, so declare them undirected -----
import delimited using same-network_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(show) undirected keeporiginal
nwsummarize show

* Attach names, groups and positions by id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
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
`;

export const files = {
  'same-network_edges.csv': edges,
  'same-network_nodes.csv': nodes,
  'same-network.do': doFile,
};
