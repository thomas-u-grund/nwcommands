// Downloads for "Two friends needed", generated from logic.js (npm run data writes them to data/).
import { NODES, EDGES, GROUPS, nameOf } from './logic.js';

const edges = ['from_id,to_id,from_name,to_name', ...EDGES.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name,floor_id,floor', ...NODES.map((n) => `${n.id},${n.name},${n.group},${GROUPS[n.group].name}`)].join('\n') + '\n';

const doFile = `* Two friends needed: simple and complex contagion
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/contagion/)
* Goes with Tutorial 23: Diffusion and contagion (https://nwcommands.org/tutorials/23-diffusion/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put contagion_edges.csv, contagion_nodes.csv and this file in one folder,
* make it the working directory (cd) and run:  do contagion.do

version 15
clear
nwclear

* --- 1. The students: one row each ------------------------------------
import delimited using contagion_nodes.csv, clear varnames(1) stringcols(2 3 4)
tempfile nodes
quietly save \`nodes'

* --- 2. The friendships: each listed once, so declare them undirected ---
import delimited using contagion_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(hall) undirected keeporiginal
nwsummarize hall

* Attach names and floors by student id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync hall, label

* --- 3. Choose two starters by name -------------------------------------
local start1 "Abel"
local start2 "Jon"
generate seed = inlist(name, "\`start1'", "\`start2'")

* --- 4. Spread them -------------------------------------------------------
* The party news: one friend who has heard is enough (threshold 1)
nwdiffuse simulate hall, model(threshold) threshold(1) seedvar(seed) generate(t_news) steps(20)
* The running club: two friends must already go (threshold 2)
nwdiffuse simulate hall, model(threshold) threshold(2) seedvar(seed) generate(t_club) steps(20)

* Period 1 = the starters; period 2 = round 1 in the game, and so on.
* Missing (.) = never adopts.
list id name floor t_news t_club, noobs sep(0)

* --- 5. Classroom follow-up ------------------------------------------------
* Predict first: add the row
*     9,11,Ines,Kemal
* to contagion_edges.csv (a second tie to Floor 3). Can the club now reach
* Floor 3? Which starters would you choose? Change the names above and rerun.
`;

export const files = {
  'contagion_edges.csv': edges,
  'contagion_nodes.csv': nodes,
  'contagion.do': doFile,
};
