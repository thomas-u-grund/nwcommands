// Downloads for "Who is most important?", generated from logic.js (npm run data writes them to data/).
import { NODES, EDGES, GROUPS, nameOf } from './logic.js';

const edges = ['from_id,to_id,from_name,to_name', ...EDGES.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name,team_id,team', ...NODES.map((n) => `${n.id},${n.name},${n.group},${GROUPS[n.group].name}`)].join('\n') + '\n';

const doFile = `* Who is most important? Four centrality measures
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/most-important/)
* Goes with Tutorial 9: Centrality (https://nwcommands.org/tutorials/09-centrality/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put most-important_edges.csv, most-important_nodes.csv and this file in one
* folder, make it the working directory (cd) and run:  do most-important.do

version 15
clear
nwclear

* --- 1. The people: one row each ------------------------------------------
import delimited using most-important_nodes.csv, clear varnames(1) stringcols(2 3 4)
tempfile nodes
quietly save \`nodes'

* --- 2. The working ties: each listed once, so declare them undirected ----
import delimited using most-important_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(firm) undirected keeporiginal
nwsummarize firm

* Attach names and teams by person id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync firm, label

* --- 3. Four measures of "important" ---------------------------------------
* Degree: the number of ties
nwdegree firm, generate(degree)
* Closeness: (number of others) / (sum of the steps to all of them)
nwcloseness firm, generate(closeness farness nearness)
* Betweenness: how often a person lies on the shortest paths between two others
nwbetween firm, generate(between)
* Eigenvector: ties to well-connected people count more
nwevcent firm, generate(eigen)

format closeness eigen %5.3f
format between %6.2f
list id name team degree closeness between eigen, noobs sep(0)

* --- 4. Who is first on each measure? -------------------------------------
foreach m in degree closeness between eigen {
    gsort -\`m' id
    display as text _n "Top three on \`m':"
    list name degree closeness between eigen in 1/3, noobs
}

* --- 5. Classroom follow-up --------------------------------------------------
* Predict first: Femi and Ines start working together. Add the row
*     6,9,Femi,Ines
* to most-important_edges.csv. Does Hugo stay first on betweenness?
* Who gains? Write your answer down, then run this file again.
`;

export const files = {
  'most-important_edges.csv': edges,
  'most-important_nodes.csv': nodes,
  'most-important.do': doFile,
};
