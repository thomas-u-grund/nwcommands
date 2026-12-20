---
title: "Try it first"
nav_order: 2
permalink: /try-it-first/
description: "Short browser exercises that introduce one idea of network analysis each, in about five minutes and without Stata, before the tutorial that goes with it."
parent: "Start here"
---

# Try it first
{: .no_toc }

Short exercises in the browser that introduce one idea each, before you meet the command. Each takes about five
minutes and needs no Stata. You answer a question, guess, try it on a small network and see whether you were right;
only then does the idea get its name. The last step shows the same network in Stata, with a do-file to download, the
real Stata output and a link to the tutorial that goes further.

[Open the exercises](/play/){: .btn .btn-purple }

## The core: nwcommands

| Exercise | The question | What you find out | Tutorial |
|---|---|---|---|
| [**Same network?**](/play/same-network/) | Two drawings, two different “most central” people. Or are they? | A drawing is not the network: layout changes what you see, not the ties. | [6](/tutorials/06-visualization/) |
| [**How did it grow?**](/play/growing/) | Three networks, three growth rules. Which rule made which? | Random, small-world and preferential-attachment rules leave different fingerprints. | [7](/tutorials/07-generating-networks/) |
| [**The Missing Link**](/play/missing-link/) | Brief two students. Can the news reach all 13 by Friday? | Degree, betweenness and cut points answer different questions. | [9](/tutorials/09-centrality/), [12](/tutorials/12-brokerage/), [10](/tutorials/10-paths-ego-networks/) |
| [**Who is most important?**](/play/most-important/) | Point at the most important person. Then see four measures disagree. | Degree, closeness, betweenness and eigenvector centrality measure different things. | [9](/tutorials/09-centrality/) |
| [**How many handshakes?**](/play/how-far/) | How many steps from one person to another, and can you get back? | Geodesic distance, reachability with one-way ties, and ego networks. | [10](/tutorials/10-paths-ego-networks/) |
| [**Draw the groups**](/play/draw-the-groups/) | Circle the groups you see. Does the algorithm agree? | Components, k-cores and communities are different kinds of “group”. | [11](/tutorials/11-cohesion-subgroups/) |
| [**Close the triangle**](/play/triangles/) | A friend of a friend: who becomes friends next? And can enemies be balanced? | Triadic closure and structural balance. | [13](/tutorials/13-triads-motifs/) |
| [**Who could replace whom?**](/play/who-could-replace/) | Find two people with the same position, even if they have never met. | Structural equivalence: same ties, not a tie to each other. | [14](/tutorials/14-positions-equivalence/) |
| [**Like with like**](/play/like-with-like/) | Do people mostly stay inside their own group? | Homophily and the E-I index, and why you need a baseline. | [15](/tutorials/15-homophily-mixing/), [19](/tutorials/19-testing/) |
| [**Shared clubs**](/play/clubs/) | Two students never met but share three clubs. Are they connected? | Two-mode networks and their one-mode projections. | [16](/tutorials/16-two-mode-networks/) |
| [**Where do you draw the line?**](/play/threshold/) | How often must two people talk before it counts as a tie? | In a valued network the threshold decides the network you analyse. | [17](/tutorials/17-valued-networks/) |
| [**Compared with what?**](/play/compared-with-what/) | Is this a lot of triangles? Compared with what? | Conditional uniform graph tests: compare with random networks of the same size and density. | [19](/tutorials/19-testing/) |
| [**Two friends needed**](/play/contagion/) | News spreads from one friend. Habits often need two. Does that change who should start? | Simple and complex contagion: bridges help news, triangles help behaviour. | [23](/tutorials/23-diffusion/), [13](/tutorials/13-triads-motifs/) |

## The statistical models

Each model package asks a different question of a network. These exercises show the idea of each model on a small
example before its first tutorial.

| Exercise | The question | What you find out | Package |
|---|---|---|---|
| [**What makes a tie likely?**](/play/ergm-ties/) | Four pairs are not friends yet. Which tie is most likely to appear next? | ERGMs: the chance of a tie depends on what it would add to the network: a tie, a triangle, a tie inside a group. | [nwergm](/nwergm/) |
| [**Chose them, or became like them?**](/play/saom-steps/) | Friends end up alike. Did they choose each other, or did they become alike? | Stochastic actor-oriented models: one actor changes one tie or one behaviour at a time, which separates selection from influence. | [nwsaom](/nwsaom/) |
| [**Who writes next?**](/play/rem-next-event/) | After a run of messages, which message comes next? | Relational event models: the rate of every possible event depends on the history, such as repeating and replying. | [nwrem](/nwrem/) |
| [**Who acts, and whom do they choose?**](/play/dynam-choices/) | After 40 messages, who writes next, and to whom? | Dynamic network actor models split each event into two decisions: who acts (the rate) and whom they choose (the choice). | [nwdynam](/nwdynam/) |
| [**Catching it from friends?**](/play/alaam-contagion/) | Smokers sit together in the network. Is that contagion, or would it happen anyway? | ALAAMs: a person's outcome depends on their own attributes and on the outcomes of the people they are tied to. | [nwalaam](/nwalaam/) |
| [**Draw the map**](/play/lsm-map/) | Place everyone on a map so that friends sit close. Can a map get every pair right? | Latent space models: the chance of a tie falls with the distance between two people on a hidden map. | [nwlsm](/nwlsm/) |
| [**Sort the matrix**](/play/sbm-sort/) | Reorder the rows and columns of the matrix until a pattern appears. What kind of groups are they? | Stochastic block models: groups defined by how they tie to every group, which need not mean many ties inside. | [nwsbm](/nwsbm/) |

## For teachers

Open a class with an exercise. Let students play it in pairs and collect their guesses before the reveal, then discuss
why the guesses were wrong. Move on to the tutorial and run the downloaded do-file together. The exercises work with a
keyboard and on a phone, and every number they show is checked against the output of the do-file in Stata.

The Stata help file of each command used links to its exercise under **Try it first**. More material for teaching:
[teaching and workshops](/teaching/).
