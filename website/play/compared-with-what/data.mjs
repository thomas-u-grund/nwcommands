// Downloads for "Compared with what?", generated from logic.js (npm run data writes them to data/).
import { NETS, PEOPLE, nameOf } from './logic.js';

const edgesCsv = (net) => ['from_id,to_id,from_name,to_name', ...NETS[net].edges.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)}`)].join('\n') + '\n';
const nodes = ['id,name', ...PEOPLE.map((name, i) => `${i + 1},${name}`)].join('\n') + '\n';

const doFile = `* Compared with what? A conditional uniform graph (CUG) test of triangles
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/compared-with-what/)
* Goes with Tutorial 19: Testing hypotheses about networks
* (https://nwcommands.org/tutorials/19-testing/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put compared-with-what_friends.csv, compared-with-what_lunch.csv,
* compared-with-what_nodes.csv and this file in one folder, make it the
* working directory (cd) and run:  do compared-with-what.do

version 15
clear
nwclear

* --- 1. The students: one row each ----------------------------------------
import delimited using compared-with-what_nodes.csv, clear varnames(1) stringcols(2)
tempfile nodes
quietly save \`nodes'

* --- 2. The friendships: each listed once, so declare them undirected ---
import delimited using compared-with-what_friends.csv, clear varnames(1)
nwfromedge from_id to_id, name(friends) undirected keeporiginal
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync friends, label
nwsummarize friends

* Triangles: on an undirected network the triad type 300 (all three tied)
nwtriads friends
scalar tri_friends = r(_300)

* --- 3. Is that a lot? Compare with 1,000 random networks with the same ---
* number of students and the same density (the same number of ties)
nwcug friends, stat(nwtriads) rname(_300) reps(1000) seed(2026)
scalar p_friends = r(p_greater)
scalar mean_friends = r(mean_null)

* --- 4. The lunch network: the same students, more ties -----------------
import delimited using compared-with-what_lunch.csv, clear varnames(1)
nwfromedge from_id to_id, name(lunch) undirected keeporiginal
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync lunch, label
nwsummarize lunch
nwtriads lunch
scalar tri_lunch = r(_300)
nwcug lunch, stat(nwtriads) rname(_300) reps(1000) seed(2026)
scalar p_lunch = r(p_greater)
scalar mean_lunch = r(mean_null)

* P >= obs: the share of random networks with at least as many triangles
scalar list tri_friends mean_friends p_friends tri_lunch mean_lunch p_lunch

* --- 5. Classroom follow-up ------------------------------------------------
* Predict first: is the transitivity of the lunch network unusually LOW for
* its density? Then run
*     nwcug lunch, stat(nwtriads) rname(transitivity) reps(1000) seed(2026)
* and read the column P <= obs. Add the option plot to see the histogram.
`;

export const files = {
  'compared-with-what_friends.csv': edgesCsv('friends'),
  'compared-with-what_lunch.csv': edgesCsv('lunch'),
  'compared-with-what_nodes.csv': nodes,
  'compared-with-what.do': doFile,
};
