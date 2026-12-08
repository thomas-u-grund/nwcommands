// Downloads for "Like with like", generated from logic.js (npm run data writes them to data/).
import { NODES, EDGES, GROUPS, nameOf } from './logic.js';

const edges = ['from_id,to_id,from_name,to_name', ...EDGES.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name,course,seminar', ...NODES.map((n) => `${n.id},${n.name},${GROUPS[n.course].name},${GROUPS[n.seminar].name}`)].join('\n') + '\n';

const doFile = `* Like with like: homophily, the E-I index and a permutation test
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/like-with-like/)
* Goes with Tutorial 15: Homophily, assortativity and mixing
* (https://nwcommands.org/tutorials/15-homophily-mixing/)
* and Tutorial 19: Testing hypotheses about networks (https://nwcommands.org/tutorials/19-testing/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put like-with-like_edges.csv, like-with-like_nodes.csv and this file in one
* folder, make it the working directory (cd) and run:  do like-with-like.do

version 15
clear
nwclear

* --- 1. The students: one row each, with course and seminar group --------
import delimited using like-with-like_nodes.csv, clear varnames(1) stringcols(2 3 4)
tempfile nodes
quietly save \`nodes'

* --- 2. The friendships: each listed once, so declare them undirected ---
import delimited using like-with-like_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(friends) undirected keeporiginal
nwsummarize friends

* Attach names, courses and seminar groups by student id, then put the rows
* back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync friends, label

* --- 3. Mixing table and E-I index, with a permutation test ---------------
* The table counts every friendship from both ends (an undirected network),
* so a cell inside a group is twice the browser's count, and each friendship
* between two groups appears once in each of their two cells. The E-I index
* is the same.
* The p-value is two-sided: shares of 1,000 shuffles of the network.
set seed 2026
nwmixing friends, attribute(course) permutations(1000)
scalar ei_course = r(EI_index)
scalar p_course = r(EI_pvalue)
matrix mix_course = r(table)

nwmixing friends, attribute(seminar) permutations(1000)
scalar ei_seminar = r(EI_index)
scalar p_seminar = r(EI_pvalue)
matrix mix_seminar = r(table)

scalar list ei_course p_course ei_seminar p_seminar

* --- 4. Classroom follow-up ------------------------------------------------
* Predict first: delete the friendship Eva-Ines (the row 5,9,Eva,Ines) from
* like-with-like_edges.csv. Does the E-I index for course go up or down?
* Does its p-value change much? Then run this file again.
* Add the option eiplot to nwmixing to see the shuffled values as a curve.
`;

export const files = {
  'like-with-like_edges.csv': edges,
  'like-with-like_nodes.csv': nodes,
  'like-with-like.do': doFile,
};
