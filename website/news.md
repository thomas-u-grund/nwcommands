---
title: "News"
nav_order: 0.2
description: "News about nwcommands and the book: workshops, talks, teaching material and other announcements."
permalink: /news/
has_children: true
has_toc: false
parent: "Help and about"
---

# News
{: .no_toc }

Announcements about workshops, talks, the book and teaching material, newest first. They also go to the [nwcommands mailing list](https://groups.google.com/g/nwcommands). New versions of the software are listed on the [Release notes](../releases/) page, with the current version of every package.

## 28 December 2026: A tutorial in The Stata Gallery

[Seeing networks in Stata: from Renaissance marriages to a spinning globe](https://medium.com/the-stata-gallery/seeing-networks-in-stata-from-renaissance-marriages-to-a-spinning-globe-6af6482b0006) is a tutorial on network visualization with nwcommands, published in [The Stata Gallery](https://medium.com/the-stata-gallery) on Medium. It starts with how network data are built, using a very small example, and then works through a series of pictures: marriages between Florentine families, and finally a globe that you can turn.

## 15 December 2026: Draw your network, with nwdraw

A new way to get data into Stata: draw it. `nwdraw` opens a drawing window. Click to add people, drag from one person to another to add a tie, give the ties kinds (support, conflict, ...) and colours, and press *Send to Stata*. You get a network (and one network for each kind of tie) and the positions, groups and shapes you drew as node variables, ready for `nwplot` and every other command. Tick the map box to draw an interview *network map*, with rings and sectors around "you", the way ego networks are often collected. The drawing can be saved as a JPEG or EPS picture, and a saved drawing is a plain text file that `nwdraw using` reads again.

It is useful when the network exists only in someone's head or on paper, in teaching (students draw a network and analyse it), and for collecting ego networks in interviews. It comes with nwcommands 3.57 ([release notes](../releases/)); the [reference page](../reference/nwdraw) has the details, and [Tutorial 3](../tutorials/03-importing-exporting/) and [Tutorial 10](../tutorials/10-paths-ego-networks/) show it step by step.

## 8 December 2026: Try it first, exercises for learning the idea before the command

[Try it first](../play/) is a set of short network exercises that teach the intuition before any command. Each one takes about five minutes and needs no Stata: it starts with a question, asks for your guess, lets you try the idea on a small network, and only then gives it a name. Many exercises are about the idea and concept behind a measure: what makes someone important in a network, what distance means, why triangles matter, what like-with-like means. The model packages have exercises as well, on what each model asks of a network. The last step of every exercise shows the same network in Stata, with a do-file to download and a link to the tutorial that goes further. The exercises also suit a class: let students play them in pairs and compare their guesses before the reveal.

## 30 November 2026: Video tutorials

Video tutorials on network analysis in Stata are on YouTube, in two playlists:

- [Network Analysis in Stata with nwcommands](https://www.youtube.com/playlist?list=PLZbcIoPhcKSw): ten videos on the core, from installation to describing, plotting and testing networks.
- [Statistical network models in Stata with nwcommands](https://www.youtube.com/playlist?list=PLBzwwyAsCse8): nine videos on the packages for statistical models of networks.

The [Videos](../videos/) page shows them all, each with its written tutorials.

## 22 November 2026: Workshops at Sunbelt 2027 in Montreal

Two workshops are planned for the Sunbelt conference of the International Network for Social Network Analysis (INSNA) in Montreal, Canada: one on network analysis with nwcommands in general, and one on statistical models of networks in Stata (the packages for stochastic actor-oriented, exponential random graph, dynamic network actor, relational event, autologistic actor attribute, latent space and stochastic block models). The conference runs from Monday 21 to Saturday 26 June 2027 at Le Centre Sheraton Montreal Hotel. INSNA schedules the workshops on Monday 21 June (9:00 to 16:00), Tuesday 22 June (9:00 to 16:00) and Wednesday 23 June (9:00 to 12:00), all in person. The workshops are proposed to INSNA; the dates and times will be posted here once INSNA has confirmed and scheduled them. For registration, the programme and all other information, see the [Sunbelt 2027 Montreal website](https://www.insna.org/events/sunbelt-2027-montreal). The [workshop slides](../book/teaching/workshop/) of the three-session workshop are already available.

## 21 November 2026: Manuals updated

The manuals of **nwergm** (series 1.12), **nwrem** (1.7), **nwdynam** (1.11), **nwlsm** and **nwsbm** (series 1.0, with the listings of the current versions) have been updated. The PDFs of the nwdynam and nwrem manuals on this site are the new ones ([nwdynam](../nwdynam/manual/), [nwrem](../nwrem/manual/)); the updated sources are in the repositories of the packages.

## 11 November 2026: The book's do-files

The do-files of *Network Analysis with Stata*, one per chapter, are on the [book's do-file page](../book/dofiles/).

## 24 October 2026: New sections for the model packages

New sections for [nwsaom](../nwsaom/), [nwergm](../nwergm/), [nwdynam](../nwdynam/) and [nwrem](../nwrem/), each with an install page, tutorials, a comparison with the R package and a citation page; pages for [choosing a package](../which-package/), [citing and licenses](../citing/) and [getting help](../help/).
