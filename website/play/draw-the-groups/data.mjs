// Downloads for "Draw the groups", generated from logic.js (npm run data writes them to data/).
import { NODES, EDGES, PLAUSIBLE, LABELS, nameOf } from './logic.js';

const byEye = new Map(PLAUSIBLE.flatMap((g, i) => g.map((id) => [id, LABELS[i]])));
const edges = ['from_id,to_id,from_name,to_name', ...EDGES.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name,by_eye', ...NODES.map((n) => `${n.id},${n.name},${byEye.get(n.id)}`)].join('\n') + '\n';

const doFile = `* Draw the groups: components, k-cores and communities
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/draw-the-groups/)
* Goes with Tutorial 11: Cohesion and subgroups (https://nwcommands.org/tutorials/11-cohesion-subgroups/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put draw-the-groups_edges.csv, draw-the-groups_nodes.csv and this file
* in one folder, make it the working directory (cd) and run:  do draw-the-groups.do

version 15
clear
nwclear

* --- 1. The students: one row each ------------------------------------
* by_eye: a grouping that looks right on the board (Cy with Fay's group)
import delimited using draw-the-groups_nodes.csv, clear varnames(1) stringcols(2 3)
tempfile nodes
quietly save \`nodes'

* --- 2. The friendships: each listed once, so declare them undirected ---
import delimited using draw-the-groups_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(friends) undirected keeporiginal
nwsummarize friends

* Attach names by id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync friends, label

* --- 3. Components: who can reach whom? -----------------------------------
nwcomponents friends, generate(component)

* --- 4. k-cores: peel away everyone with fewer than k ties -----------------
nwkcore friends, generate(core)

* --- 5. Communities (Louvain, the default; it is deterministic) ------------
nwcommunity friends, generate(community)

* --- 6. Modularity of fixed groupings ---------------------------------------
nwmodularity friends, group(community)
nwmodularity friends, group(by_eye)
nwmodularity friends, group(component)

list id name component core community by_eye, noobs sep(0)

* --- 7. Classroom follow-up ------------------------------------------------
* Score your own groups: the exercise shows the lines to add, e.g.
*     generate mine = .
*     replace mine = 1 if inlist(id, 1, 2, 3, 4, 5)
*     ...
*     nwmodularity friends, group(mine)
* Predict first: if Ed made friends with Ola (add the row 5,15,Ed,Ola to
* draw-the-groups_edges.csv), would the number of components change?
* Ed's coreness? The communities? Then rerun.
`;

export const files = {
  'draw-the-groups_edges.csv': edges,
  'draw-the-groups_nodes.csv': nodes,
  'draw-the-groups.do': doFile,
};
