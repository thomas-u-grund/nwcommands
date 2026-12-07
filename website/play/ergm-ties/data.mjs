// Downloads for "What makes a tie likely?", generated from logic.js (npm run data writes them to data/).
import { NODES, EDGES, GROUPS, CANDIDATES, nameOf } from './logic.js';

const edges = ['from_id,to_id,from_name,to_name', ...EDGES.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name,course', ...NODES.map((n) => `${n.id},${n.name},${GROUPS[n.group].name}`)].join('\n') + '\n';
const pairs = CANDIDATES.map((c) => `P[${c.a},${c.b}]`).join(', ');
const labels = CANDIDATES.map((c) => `${c.key}_${nameOf(c.a)}_${nameOf(c.b)}`).join(' ');

const doFile = `* What makes a tie likely? Change statistics in an ERGM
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
quietly save \`nodes'

* --- 2. The friendships: each listed once, so declare them undirected ---
import delimited using ergm_ties_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(hall) undirected keeporiginal
nwsummarize hall

* Attach names and courses by student id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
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
matrix four = (${pairs}) \\ (${pairs.replaceAll('P[', 'XB[')})
matrix rownames four = chance logodds
matrix colnames four = ${labels}
matrix list four, format(%6.3f)

* --- 6. Classroom follow-up ------------------------------------------------
* Predict first: add the row
*     10,12,Jack,Lena
* to ergm_ties_edges.csv. Is a tie Hugo-Lena now more or less likely?
* Count the triangles it would close, then rerun and compare P[8,12].
`;

export const files = {
  'ergm_ties_edges.csv': edges,
  'ergm_ties_nodes.csv': nodes,
  'ergm-ties.do': doFile,
};
