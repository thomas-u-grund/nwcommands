---
title: "Teaching and workshops"
has_children: true
nav_order: 7
permalink: /teaching/
description: "Teaching material for network analysis with Stata: slides for workshops and courses, course outlines, notes on every chapter, assignments, the do-files of the book and the tutorials."
parent: "Book companion"
---

# Teaching and workshops
{: .no_toc }

{: .workshops }
> **Sunbelt 2027, Montreal, Canada** (INSNA conference, 21 to 26 June 2027, Le Centre Sheraton Montreal Hotel).
> Two workshops are planned: one on network analysis with nwcommands in general, and one on statistical models of
> networks in Stata. They are proposed to INSNA; dates and times will be posted once INSNA has confirmed them.
> [More details](/news/) · [Conference website](https://www.insna.org/events/sunbelt-2027-montreal)
>
> **A workshop somewhere else?** If you would like to organize one at your university, institute or conference,
> please contact me, Thomas Grund, at tgrund [at] soziologie.rwth-aachen.de. I am happy to do it.

Everything you need to teach network analysis with Stata and the nwcommands packages, in one place. The slides are
PowerPoint files with speaker notes (and PDFs); instructors are free to use, adapt and share them.
Most decks carry short *In class* slides built on the [Try it first](/play/) exercises: each has a QR code that
sends students straight to the exercise, a task for pairs of 5 to 10 minutes, and, in the speaker notes, what to look
for and how to run it. The outline of each week and day names the exercise to open with.

## Slides

- [Workshop](/book/teaching/workshop/): two sessions of three hours, with slides. Session 1: the
  nwcommands core. Session 2: ERGMs with nwergm and SAOMs with nwsaom. An optional Session 3: relational events
  with nwrem and nwdynam.
- [Course outlines and slides](/book/teaching/outlines/): a 12-week course on descriptive and inferential network analysis,
  a 12-week course on statistical models for networks, and a five-day workshop. Each week or day gives the chapters, the
  core idea, a demonstration with data and commands, and exercises.
  Week 7 of the models course has an optional block on autologistic actor attribute models (ALAAM) with `nwalaam`.

## Material for instructors

- [knotly](https://thomas-u-grund.github.io/knotly/): the class scans a QR code and builds its own network live on their phones. It works with Stata (`nwknotly`), R or just a browser.
- [Teaching with the book](/book/teaching/): how the book's chapters are built and how to turn them into class sessions.
- [Notes on every chapter](/book/teaching/chapter-notes/): the exercises of each chapter by level.
- [Assignments](/book/teaching/assignments/): assignments with other data sets.
- [Do-files of the book](/book/dofiles/): every printed command, chapter by chapter, to run in class as they are.

## For students

- [Tutorials](/tutorials/): step-by-step introductions to the core commands, with data and do-files.
- [Try it first](/play/): short browser exercises that introduce an idea before its tutorial (predict, try,
  see, then name it), each with a do-file that reproduces it in Stata. Good for opening a class.
- [Installation and setup](/tutorials/01-installation-setup/): what students need on their computers before the first class.
- [Data sets](/datasets/): the example data and how to load them with `nwwebuse`.
- The manuals of the model packages: [nwergm](/nwergm/manual/), [nwsaom](/nwsaom/manual/), [nwdynam](/nwdynam/manual/), [nwrem](/nwrem/manual/),
  [nwalaam](/nwalaam/manual/), [nwlsm](/nwlsm/manual/) and [nwsbm](/nwsbm/manual/).

The software is free (GNU General Public License, version 3), and Stata/BE, the smallest edition, runs every example.
