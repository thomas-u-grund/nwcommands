// Downloads for "How many handshakes?", generated from logic.js (npm run data writes them to data/).
import { NODES, EDGES, ARCS, GROUPS, nameOf } from './logic.js';

const csv = (rows) => ['from_id,to_id,from_name,to_name', ...rows.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name,area_id,area', ...NODES.map((n) => `${n.id},${n.name},${n.group},${GROUPS[n.group].name}`)].join('\n') + '\n';

const doFile = `* How many handshakes? Distance, reachability and ego networks
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/how-far/)
* Goes with Tutorial 10: Paths & Ego Networks (https://nwcommands.org/tutorials/10-paths-ego-networks/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put how-far_edges.csv, how-far_arcs.csv, how-far_nodes.csv and this file in
* one folder, make it the working directory (cd) and run:  do how-far.do
*
* The networks are built from the names (from_name, to_name), so that nwpath
* can be asked for a pair by name: nwpath town, ego(Ava) alter(Ruth).

version 15
clear
nwclear

* --- 1. The people: one row each ------------------------------------------
import delimited using how-far_nodes.csv, clear varnames(1) stringcols(2 3 4)
tempfile nodes
quietly save \`nodes'

* --- 2. Who knows whom: ties that work both ways --------------------------
import delimited using how-far_edges.csv, clear varnames(1)
nwfromedge from_name to_name, name(town) undirected keeporiginal
rename _nodeoriginal name
merge 1:1 name using \`nodes', assert(match) nogenerate
nwsync town, label

* How many handshakes from Ava to Ruth? (nwpath lists every shortest path)
nwpath town, ego(Ava) alter(Ruth)

* All pairs at once: a network of distances; longest = each person's eccentricity
nwgeodesic town, name(steps) generate(longest)
nwsummarize steps, mat

* --- 3. Ego networks: size and density of each person's own network ------
nwego town, sizevar(egosize) densvar(egodensity)
sort id
list id name area longest egosize egodensity, noobs sep(0)

* Keep the results; the next import replaces the data in memory
keep id name area longest egosize egodensity
tempfile people
quietly save \`people'

* --- 4. One-way ties: who writes to whom ----------------------------------
import delimited using how-far_arcs.csv, clear varnames(1)
nwfromedge from_name to_name, name(oneway) directed keeporiginal
rename _nodeoriginal name
merge 1:1 name using \`people', assert(match) nogenerate
nwsync oneway, label

* There and back
nwpath oneway, ego(Ava) alter(Ruth)
nwpath oneway, ego(Ruth) alter(Ava)

* Reachability: 1 if there is any path along the arrows. Its outdegree is
* the number of people someone can reach, its indegree the number who can
* reach them.
nwreach oneway, name(canreach)
nwdegree canreach, generate(reaches reachedby)
sort id
list id name reaches reachedby, noobs sep(0)

* --- 5. Classroom follow-up --------------------------------------------------
* Predict first: Ruth starts writing to Lou. Add the row
*     10,12,Ruth,Lou
* to how-far_arcs.csv. Can Ruth now reach Ava? How many people can reach
* Ava? Write your answer down, then run this file again.
`;

export const files = {
  'how-far_edges.csv': csv(EDGES),
  'how-far_arcs.csv': csv(ARCS),
  'how-far_nodes.csv': nodes,
  'how-far.do': doFile,
};
