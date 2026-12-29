---
title: "nwcommands: more topics"
parent: "Tutorials"
has_children: true
has_toc: false
nav_order: 3
permalink: /tutorials/nwcommands-more/
description: "Two-mode and valued networks, networks over time, testing hypotheses, a first look at models, programming in Mata, diffusion, and events in time windows."
---

# nwcommands: more topics
{: .no_toc }

Two-mode and valued networks, networks over time, testing hypotheses, a first look at models, programming in Mata, diffusion, and events in time windows. These tutorials use the core package, [nwcommands](/nwcommands/).

- [Tutorial 16: Two-Mode Networks](../16-two-mode-networks/) — affiliation data (people and events or companies):
   degree, projection to one mode, components, communities (bipartite modularity), nestedness, null models, saving and
   exchanging, what stops on a two-mode network, plotting; the data sets `davis` and `ftdirectors_se` · *Try it first:* [Shared clubs](/play/clubs/)
- [Tutorial 17: Valued Networks](../17-valued-networks/) — ties with numbers: strength, weighted distances and
   clustering, the `binary` option, dichotomizing · *Try it first:* [Where do you draw the line?](/play/threshold/)
- [Tutorial 18: Networks over Time](../18-networks-over-time/) — turnover between waves, correlation between waves,
   slicing a temporal edge list into snapshots
- [Tutorial 19: Testing Hypotheses about Networks](../19-testing/) — conditional uniform graph tests (`nwcug`), QAP
   correlation and QAP regression · *Try it first:* [Like with like](/play/like-with-like/), [Compared with what?](/play/compared-with-what/)
- [Tutorial 20: Longitudinal Models: An Overview](../20-intro-longitudinal-models/) — a first look at
   stochastic actor-oriented models (`nwsaom`), relational event models (`nwrem`) and dynamic network
   actor models (`nwdynam`), with their install steps
- [Tutorial 21: Programming with Mata](../21-programming-mata-bridge/) — moving a network into Mata, computing a
   measure of your own and returning it as variables and networks (`nwtomata`, `nwset, mat()`)
- [Tutorial 22: Reading Networks in Mata with the nwapi Functions](../22-programming-mata-internals/) — reading
   the networks in memory from your own Mata code: properties, the adjacency matrix, the edge list, degrees
   and neighbors (`nwapi_*()`)
- [Tutorial 23: Diffusion and Contagion](../23-diffusion/) — how news and behaviour spread: simple and complex
   contagion, adoption curves, exposure and thresholds, a hazard model of adoption, simulating a cascade
   (`nwdiffuse`) · *Try it first:* [Two friends needed](/play/contagion/)
- [Tutorial 24: Events and Time Windows](../24-events-time-windows/) — looking at time-stamped events and cutting them
   into windows: timeline and arc diagram (`nwplotevents`), a window of a temporal network (`nwattime`), a series
   of statistics per window and the trajectory of single actors (`nwtseries`)
- [Tutorial 26: Backbones](../26-backbones/) — reducing a dense, valued network to the ties that matter
   (`nwbackbone`): one cutoff, spanning tree, metric backbone, salience, disparity filter, projections
- [Collecting Networks in the Room](../25-collecting-networks/) — a group builds a network together on
   their phones and it arrives in Stata ([`nwknotly`](https://thomas-u-grund.github.io/knotly/))
