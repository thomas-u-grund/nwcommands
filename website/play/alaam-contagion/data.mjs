// Downloads for "Catching it from friends?", generated from logic.js (npm run data writes them to data/).
import { NODES, EDGES, SMOKERS, nameOf } from './logic.js';

const edges = ['from_id,to_id,from_name,to_name', ...EDGES.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name,job,smoke', ...NODES.map((n) => `${n.id},${n.name},${n.job},${SMOKERS.includes(n.id) ? 1 : 0}`)].join('\n') + '\n';

const doFile = `* Catching it from friends? Contagion or a shared reason
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/alaam-contagion/)
* Goes with nwalaam Tutorial 1: A first ALAAM (https://nwcommands.org/nwalaam/tutorial-1-first-alaam/)
*
* Needs nwcommands and the nwalaam package. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall, models
* Put alaam_contagion_edges.csv, alaam_contagion_nodes.csv and this file in
* one folder, make it the working directory (cd) and run:  do alaam-contagion.do

version 15
clear
nwclear

* --- 1. The students: one row each (job: weekend job; smoke: smokes) ---
import delimited using alaam_contagion_nodes.csv, clear varnames(1) stringcols(2)
tempfile nodes
quietly save \`nodes'

* --- 2. The friendships: each listed once, so declare them undirected ---
import delimited using alaam_contagion_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(friends) undirected keeporiginal
nwsummarize friends

* Attach names, job and smoking by student id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync friends, label
tabulate job smoke

* --- 3. An ALAAM with contagion only ---------------------------------------
* 16 students: small enough to go through all 2^16 outcomes, so the
* estimate is exact (no simulation, the same every time)
nwalaam smoke friends, effects(density contagion) method(exact)
* the observed statistics: smokers, ties between two smokers
matrix list e(obs_stats)

* --- 4. Add the students' own reason: smokers with a job ------------------
nwalaam smoke friends, effects(density contagion ego(job)) method(exact)
matrix list e(obs_stats)

* --- 5. Classroom follow-up ------------------------------------------------
* Predict first: Marta smokes, but none of her friends does. If she did not
* smoke (change her smoke to 0 in alaam_contagion_nodes.csv), would the
* contagion coefficient of the first model go up or down? Then rerun.
* For larger networks drop method(exact): the default estimates by
* simulation (stochastic approximation); add seed() to make it reproducible.
`;

export const files = {
  'alaam_contagion_edges.csv': edges,
  'alaam_contagion_nodes.csv': nodes,
  'alaam-contagion.do': doFile,
};
