// Downloads for "How did it grow?", generated from the frozen networks in logic.js (npm run data writes them to data/).
import { RULE_KEYS, edgesOf, addedAt } from './logic.js';

const csv = (rule) => {
  const at = addedAt(rule);
  return ['from_id,to_id,step', ...edgesOf(rule).map(([a, b], i) => `${a},${b},${at[i]}`)].join('\n') + '\n';
};

const doFile = `* How did it grow? Random, small-world and preferential-attachment networks
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/growing/)
* Goes with Tutorial 7: Generating networks
* (https://nwcommands.org/tutorials/07-generating-networks/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put growing_random.csv, growing_smallworld.csv, growing_pref.csv and this
* file in one folder, make it the working directory (cd) and run:  do growing.do
*
* The three networks of the exercise: 16 people each, ids 1 to 16.
*   network A: random (chance)            growing_random.csv
*   network B: preferential attachment    growing_pref.csv
*   network C: small world                growing_smallworld.csv
* The column step says when a tie was added in the browser's replay.

version 15
clear
nwclear

* --- 1. Import each network and take its fingerprints ---------------------
foreach rule in random smallworld pref {
    import delimited using growing_\`rule'.csv, clear varnames(1)
    nwfromedge from_id to_id, name(\`rule') undirected keeporiginal

    * Degree: how many ties each person has (the table is the degree distribution)
    nwdegree \`rule', generate(degree)
    quietly summarize degree
    scalar maxdeg_\`rule' = r(max)

    * Clustering: the share of pairs with a contact in common who are tied
    nwclustering \`rule'
    scalar cc_\`rule' = r(cluster_global)

    * Average path length: the mean number of steps between two people
    nwgeodesic \`rule'
    scalar apl_\`rule' = r(avgpath)
}
scalar list

* --- 2. Grow new networks by the same rules (different every run) --------
nwrandom 16, density(.25) undirected name(new_random)
nwsmall 16, k(2) prob(.15) undirected name(new_small)
nwpref 16, m0(3) m(2) undirected name(new_pref)
nwclustering new_random new_small new_pref
nwgeodesic new_random new_small new_pref

* --- 3. Classroom follow-up ------------------------------------------------
* Predict first: grow a preferential-attachment network of 200 people. How
* many ties will its biggest hub have: about 10, 30 or 100?
*     nwpref 200, undirected name(big_pref)
*     nwdegree big_pref, generate(degree_big)
*     summarize degree_big
`;

export const files = Object.fromEntries([
  ...RULE_KEYS.map((r) => [`growing_${r}.csv`, csv(r)]),
  ['growing.do', doFile],
]);
