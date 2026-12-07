// The exercises and the nwcommands tutorials they lead to. One source for the index page,
// the exercise headers and the "In Stata" cards.

export const SITE = 'https://nwcommands.org';

export const TUTORIALS = {
  6: { slug: '06-visualization', title: 'Visualization' },
  7: { slug: '07-generating-networks', title: 'Generating Networks' },
  9: { slug: '09-centrality', title: 'Centrality' },
  10: { slug: '10-paths-ego-networks', title: 'Paths & Ego Networks' },
  11: { slug: '11-cohesion-subgroups', title: 'Cohesion & Subgroups' },
  12: { slug: '12-brokerage', title: 'Brokerage & Structural Holes' },
  13: { slug: '13-triads-motifs', title: 'Triads, Dyads & Motifs' },
  14: { slug: '14-positions-equivalence', title: 'Positions & Equivalence' },
  15: { slug: '15-homophily-mixing', title: 'Homophily, Assortativity & Mixing' },
  16: { slug: '16-two-mode-networks', title: 'Two-Mode Networks' },
  17: { slug: '17-valued-networks', title: 'Valued Networks' },
  19: { slug: '19-testing', title: 'Testing Hypotheses about Networks' },
  23: { slug: '23-diffusion', title: 'Diffusion and Contagion' },
};

/** URL of a tutorial, optionally of one section (the heading anchor as Jekyll writes it). */
export function tutorialUrl(n, anchor = '') {
  const t = TUTORIALS[n];
  return `${SITE}/tutorials/${t.slug}/${anchor ? `#${anchor}` : ''}`;
}

/**
 * The exercises, in tutorial order. `tutorials` lists the tutorials an exercise leads to,
 * the first one being the main one. `idea` is what students find out; `question` is
 * how the exercise opens. `commands` are the nwcommands whose help files link to the exercise
 * (scripts/site-links.mjs writes those links).
 */
export const EXERCISES = [
  { slug: 'same-network', commands: ['nwplot'], title: 'Same network?', tutorials: [6], batch: 2,
    question: 'Two drawings, two different “most central” people. Or are they?',
    idea: 'A drawing is not the network: layout changes what you see, not the ties.' },
  { slug: 'growing', commands: ['nwrandom', 'nwsmall', 'nwpref', 'nwlattice'], title: 'How did it grow?', tutorials: [7], batch: 2,
    question: 'Three networks, three growth rules. Which rule made which?',
    idea: 'Random, small-world and preferential-attachment rules leave different fingerprints.' },
  { slug: 'missing-link', commands: ['nwdegree', 'nwbetween', 'nwbridges', 'nwcomponents'], title: 'The Missing Link', tutorials: [9, 12, 10], batch: 1,
    question: 'Brief two students. Can the news reach all 13 by Friday?',
    idea: 'Degree, betweenness and cut points answer different questions.' },
  { slug: 'most-important', commands: ['nwdegree', 'nwcloseness', 'nwbetween', 'nwevcent'], title: 'Who is most important?', tutorials: [9], batch: 1,
    question: 'Point at the most important person. Then see four measures disagree.',
    idea: 'Degree, closeness, betweenness and eigenvector centrality measure different things.' },
  { slug: 'how-far', commands: ['nwgeodesic', 'nwpath', 'nwreach', 'nwego'], title: 'How many handshakes?', tutorials: [10], batch: 2,
    question: 'How many steps from one person to another, and can you get back?',
    idea: 'Geodesic distance, reachability with one-way ties, and ego networks.' },
  { slug: 'draw-the-groups', commands: ['nwcomponents', 'nwkcore', 'nwcommunity', 'nwmodularity'], title: 'Draw the groups', tutorials: [11], batch: 2,
    question: 'Circle the groups you see. Does the algorithm agree?',
    idea: 'Components, k-cores and communities are different kinds of “group”.' },
  { slug: 'triangles', commands: ['nwtriads', 'nwclustering', 'nwbalance'], title: 'Close the triangle', tutorials: [13], batch: 1,
    question: 'A friend of a friend: who becomes friends next? And can enemies be balanced?',
    idea: 'Triadic closure and structural balance.' },
  { slug: 'who-could-replace', commands: ['nwsimilar', 'nwhierarchy', 'nwconcor'], title: 'Who could replace whom?', tutorials: [14], batch: 2,
    question: 'Find two people with the same position, even if they have never met.',
    idea: 'Structural equivalence: same ties, not a tie to each other.' },
  { slug: 'like-with-like', commands: ['nwmixing', 'nwhomophily', 'nwassortativity'], title: 'Like with like', tutorials: [15, 19], batch: 1,
    question: 'Do people mostly stay inside their own group?',
    idea: 'Homophily and the E-I index, and why you need a baseline.' },
  { slug: 'clubs', commands: ['nw2fromedge', 'nw2project'], title: 'Shared clubs', tutorials: [16], batch: 2,
    question: 'Two students never met but share three clubs. Are they connected?',
    idea: 'Two-mode networks and their one-mode projections.' },
  { slug: 'threshold', commands: ['nwdichotomize'], title: 'Where do you draw the line?', tutorials: [17], batch: 2,
    question: 'How often must two people talk before it counts as a tie?',
    idea: 'In a valued network the threshold decides the network you analyse.' },
  { slug: 'compared-with-what', commands: ['nwcug'], title: 'Compared with what?', tutorials: [19], batch: 1,
    question: 'Is this a lot of triangles? Compared with what?',
    idea: 'Conditional uniform graph tests: compare with random networks of the same size and density.' },
  { slug: 'contagion', commands: ['nwdiffuse'], title: 'Two friends needed', tutorials: [23, 13], batch: 1,
    question: 'News spreads from one friend. Habits often need two. Does that change who should start?',
    idea: 'Simple and complex contagion: bridges help news, triangles help behaviour.' },
];


/** The model packages, each with its own tutorials on the website at /<package>/. */
export const PACKAGES = {
  nwergm: { name: 'nwergm', logo: '#1e00e8', title: 'Exponential random graph models' },
  nwsaom: { name: 'nwsaom', logo: '#009392', title: 'Stochastic actor-oriented models' },
  nwrem: { name: 'nwrem', logo: '#ca0127', title: 'Relational event models' },
  nwdynam: { name: 'nwdynam', logo: '#be00b3', title: 'Dynamic network actor models' },
  nwalaam: { name: 'nwalaam', logo: '#029831', title: 'Autologistic actor attribute models' },
  nwlsm: { name: 'nwlsm', logo: '#00ccdb', title: 'Latent space models' },
  nwsbm: { name: 'nwsbm', logo: '#e29204', title: 'Stochastic block models' },
};

/** Exercises for the model packages (same fields, plus `package`, and readUrl/readTitle for the tutorial). */
export const PACKAGE_EXERCISES = [
  { slug: 'ergm-ties', package: 'nwergm', commands: ['nwergm'], title: 'What makes a tie likely?',
    readUrl: `${SITE}/nwergm/tutorial-1-first-ergm/`, readTitle: 'nwergm Tutorial 1: A first ERGM',
    question: 'Four pairs are not friends yet. Which tie is most likely to appear next?',
    idea: 'ERGMs: the chance of a tie depends on what it would add to the network: a tie, a triangle, a tie inside a group.' },
  { slug: 'saom-steps', package: 'nwsaom', commands: ['nwsaom'], title: 'Chose them, or became like them?',
    readUrl: `${SITE}/nwsaom/tutorial-4-selection-influence/`, readTitle: 'nwsaom Tutorial 4: Selection and influence',
    question: 'Friends end up alike. Did they choose each other, or did they become alike?',
    idea: 'Stochastic actor-oriented models: one actor changes one tie or one behaviour at a time, which separates selection from influence.' },
  { slug: 'rem-next-event', package: 'nwrem', commands: ['nwrem'], title: 'Who writes next?',
    readUrl: `${SITE}/nwrem/tutorial-1-first-rem/`, readTitle: 'nwrem Tutorial 1: A first relational event model',
    question: 'After a run of messages, which message comes next?',
    idea: 'Relational event models: the rate of every possible event depends on the history, such as repeating and replying.' },
  { slug: 'dynam-choices', package: 'nwdynam', commands: ['nwdynam'], title: 'Who acts, and whom do they choose?',
    readUrl: `${SITE}/nwdynam/tutorial-1-first-dynam/`, readTitle: 'nwdynam Tutorial 1: A first DyNAM',
    question: 'After 40 messages, who writes next, and to whom?',
    idea: 'Dynamic network actor models split each event into two decisions: who acts (the rate) and whom they choose (the choice).' },
  { slug: 'alaam-contagion', package: 'nwalaam', commands: ['nwalaam'], title: 'Catching it from friends?',
    readUrl: `${SITE}/nwalaam/tutorial-1-first-alaam/`, readTitle: 'nwalaam Tutorial 1: A first ALAAM on the karate club',
    question: 'Smokers sit together in the network. Is that contagion, or would it happen anyway?',
    idea: 'ALAAMs: a person\'s outcome depends on their own attributes and on the outcomes of the people they are tied to.' },
  { slug: 'lsm-map', package: 'nwlsm', commands: ['nwlsm'], title: 'Draw the map',
    readUrl: `${SITE}/nwlsm/tutorial-1-first-lsm/`, readTitle: 'nwlsm Tutorial 1: A latent space for the karate club',
    question: 'Place everyone on a map so that friends sit close. Can a map get every pair right?',
    idea: 'Latent space models: the chance of a tie falls with the distance between two people on a hidden map.' },
  { slug: 'sbm-sort', package: 'nwsbm', commands: ['nwsbm'], title: 'Sort the matrix',
    readUrl: `${SITE}/nwsbm/tutorial-1-first-sbm/`, readTitle: 'nwsbm Tutorial 1: Blocks in the karate club',
    question: 'Reorder the rows and columns of the matrix until a pattern appears. What kind of groups are they?',
    idea: 'Stochastic block models: groups defined by how they tie to every group, which need not mean many ties inside.' },
];

export const exerciseBySlug = new Map([...EXERCISES, ...PACKAGE_EXERCISES].map((e) => [e.slug, e]));
