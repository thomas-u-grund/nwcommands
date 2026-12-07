// Downloads for "Draw the map", generated from logic.js (scripts/build-data.mjs writes them to data/).
import { NODES, EDGES, GROUPS, nameOf } from './logic.js';

const edges = ['from_id,to_id,from_name,to_name', ...EDGES.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name,crew_id,crew', ...NODES.map((n) => `${n.id},${n.name},${n.group},${GROUPS[n.group].name}`)].join('\n') + '\n';

const doFile = `* Draw the map: a latent space model of a climbing club
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/lsm-map/)
* Goes with nwlsm Tutorial 1: A latent space for the karate club
* (https://nwcommands.org/nwlsm/tutorial-1-first-lsm/)
*
* Needs nwcommands and the package nwlsm. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* and nwlsm as described on https://nwcommands.org/nwlsm/install/
* Put lsm-map_edges.csv, lsm-map_nodes.csv and this file in one folder,
* make it the working directory (cd) and run:  do lsm-map.do

version 15
clear
nwclear

* --- 1. The climbers: one row each ---------------------------------------
import delimited using lsm-map_nodes.csv, clear varnames(1) stringcols(2 3 4)
tempfile nodes
quietly save \`nodes'

* --- 2. The friendships: each listed once, so declare them undirected ----
import delimited using lsm-map_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(club) undirected keeporiginal
nwsummarize club

* Attach names and crews by id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync club, label

* --- 3. A map in two dimensions: log odds of a tie = intercept - distance --
nwlsm club, dim(2) nsample(2000) burnin(5000) interval(10) chains(2) seed(20261207)

* Did the two chains agree? (Rhat close to 1)
estat mcmcdiag

* The estimated positions, and the network drawn on them
estat positions
nwlsmplot, title("The climbing club in the latent space")

* Posterior mean chance of a tie for every pair (row and column = node order)
matrix P_map = e(P)
matrix list P_map, format(%4.2f)

* --- 4. Add sociality: everyone gets their own tendency to have ties ------
nwlsm club, dim(2) sociality nsample(2000) burnin(5000) interval(10) chains(2) seed(20261207)
matrix list e(sociality), format(%5.2f)
nwlsmplot, title("With sociality")

list id name crew, noobs sep(0)

* --- 5. Classroom follow-up ----------------------------------------------
* Predict first: which tie gets the lowest chance in P_map, and whose
* sociality is largest in the second fit? Then compare P_map with e(P)
* of the second fit for Sam and his six friends (Ada, Cleo, Eva, Gia,
* Ines, Kim). Does Sam still need his friends to sit close together?
`;

export const files = {
  'lsm-map_edges.csv': edges,
  'lsm-map_nodes.csv': nodes,
  'lsm-map.do': doFile,
};
