// Downloads for "Close the triangle", generated from logic.js (npm run data writes them to data/).
import { NODES, EDGES, GROUPS, NEXT, SIGNED_NODES, SIGNED_EDGES, nameOf, minimumFlips, signsAfter } from './logic.js';
import { edgeKey } from '../src/graph.js';

const best = minimumFlips().solutions[0];
const after = signsAfter(best);

const nodes = ['id,name,course', ...NODES.map((n) => `${n.id},${n.name},${GROUPS[n.group].name}`)].join('\n') + '\n';
const edges = ['from_id,to_id,from_name,to_name,wave',
  ...EDGES.map(([a, b]) => `${a},${b},${nameOf(a)},${nameOf(b)},1`),
  `${NEXT[0]},${NEXT[1]},${nameOf(NEXT[0])},${nameOf(NEXT[1])},2`].join('\n') + '\n';
const signedNodes = ['id,name', ...SIGNED_NODES.map((n) => `${n.id},${n.name}`)].join('\n') + '\n';
const signedEdges = ['from_id,to_id,from_name,to_name,sign,sign_after',
  ...SIGNED_EDGES.map(([a, b, s]) => `${a},${b},${nameOf(a)},${nameOf(b)},${s},${after.get(edgeKey(a, b))}`)].join('\n') + '\n';

const flipped = best.map((k) => k.split('-').map(Number).map(nameOf).join('-')).join(' and ');

const doFile = `* Close the triangle: triadic closure and structural balance
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/triangles/)
* Goes with Tutorial 13: Triads, dyads and motifs (https://nwcommands.org/tutorials/13-triads-motifs/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put the four csv files and this file in one folder,
* make it the working directory (cd) and run:  do triangles.do

version 15
clear
nwclear

* ===== Part 1: who becomes friends next? ==================================

* --- 1. The students: one row each ------------------------------------
import delimited using triangles_nodes.csv, clear varnames(1) stringcols(2 3)
tempfile nodes
quietly save \`nodes'

* --- 2. The friendships: wave 1 = now, wave 2 = ${nameOf(NEXT[0])}-${nameOf(NEXT[1])}, the tie that forms next
* Each tie is listed once, so declare the networks undirected.
* "later" has all ties; "now" only those of wave 1.
import delimited using triangles_edges.csv, clear varnames(1)
nwfromedge from_id to_id, name(later) undirected keeporiginal
import delimited using triangles_edges.csv, clear varnames(1)
nwfromedge from_id to_id if wave == 1, name(now) undirected keeporiginal

* Attach names by student id, then put the rows back in node order
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
nwsync now, label

* --- 3. Open and closed triads, before and after --------------------------
* Undirected: 201 = open triad (two ties), 300 = closed triad (triangle)
nwtriads now
nwtriads later
* Share of closed triples: the global clustering coefficient
nwclustering now, generate(clustering)
nwclustering later, generate(clustering_later)
list id name clustering clustering_later, noobs sep(0)

* ===== Part 2: friends and enemies ========================================

* --- 4. The flatmates and their signed ties (1 = friends, -1 = enemies) ---
import delimited using triangles_signed_nodes.csv, clear varnames(1) stringcols(2)
tempfile flat
quietly save \`flat'

* sign_after: the same ties after the ${best.length} changes (${flipped} become enemies)
import delimited using triangles_signed_edges.csv, clear varnames(1)
nwfromedge from_id to_id sign_after, name(rebalanced) undirected keeporiginal
import delimited using triangles_signed_edges.csv, clear varnames(1)
nwfromedge from_id to_id sign, name(signed) undirected keeporiginal
rename _nodeoriginal id
merge 1:1 id using \`flat', assert(match) nogenerate
nwsync signed, label

* --- 5. Structural balance ------------------------------------------------
* A closed triad is balanced when the product of its three signs is positive.
nwbalance signed
* _clotriad: triangles a person is in; _baltriad: how many of them are balanced
list id name _clotriad _baltriad, noobs sep(0)
nwbalance rebalanced

* --- 6. Classroom follow-up -------------------------------------------------
* Predict first: if Ben and Hugo became friends instead of Cleo and Iris
* (replace the last row of triangles_edges.csv by  2,8,Ben,Hugo,2 ),
* would the clustering coefficient of "later" go up or down? Then rerun.
* And: if only Uma and Vik made up (sign 1 instead of -1), how many
* triangles of "signed" stay unbalanced?
`;

export const files = {
  'triangles_nodes.csv': nodes,
  'triangles_edges.csv': edges,
  'triangles_signed_nodes.csv': signedNodes,
  'triangles_signed_edges.csv': signedEdges,
  'triangles.do': doFile,
};
