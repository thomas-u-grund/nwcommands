---
title: "Tutorial 24: Events and Time Windows"
parent: "nwcommands: more topics"
nav_order: 24
description: "Looking at time-stamped events and cutting them into time windows: timeline and arc diagram (nwplotevents), a moment, a window and an aggregate (nwattime), a series of network statistics per window (nwtseries), and the trajectory of single actors."
---

# Tutorial 24: Events and Time Windows

Much network data is a log: who wrote to whom, and when. Such a **temporal network** is not one picture but many.
This tutorial shows how to look at the events, how to cut time into windows, and how to follow network
statistics through time, for the whole network and for single actors. [Tutorial 18](../18-networks-over-time/) treats waves and
time-respecting paths (`nwtpath`); here the question is how the network looks *in* a day or a week.

The data are the e-mails of a manufacturing company: sender, receiver and time of each message, for the first two
weeks. The script is [`example.do`](example.do), the complete output [`example.log`](example.log).
The data are from Michalski, R. (2020), "Manufacturing company email metadata and corporate hierarchy", Harvard
Dataverse, [doi:10.7910/DVN/6Z3CGX](https://doi.org/10.7910/DVN/6Z3CGX), released under CC0 1.0; see Nurek and
Michalski (2020), *Applied Sciences* 10(5), 1699. Only metadata is in the data, no message text.

## Declaring the events

The time of an event is a number of days since 1 January 2010, so 3 is Monday 4 January and 7 is Friday 8 January.
`nwset` with `eventtime()` makes the list an **event network**: every row is one event at one moment.

```stata
. nwwebuse manufacturing, nwclear

. keep if t < 14
(47,495 observations deleted)

. nwset sender receiver, directed eventtime(t) name(mail)

. nwsummarize mail
   ...
   Nodes: 129
   Arcs: 1162
   Density:  .0704
   Mean outdegree:  9.01
   Temporal: true
      Temporal type: event
```

There are 2,738 messages among 129 employees in these two weeks. The network counts 1,162 *different* sender-receiver
pairs: many messages repeat a pair. The first message is sent early on Monday (`t` = 3.24).

## Looking at the events

`nwplotevents` draws the log before you compute anything. In the **timeline** the actors are the rows, time runs
to the right, and each event is a vertical line from sender (dot) to receiver (ring). Here are the 25 most active
employees on Monday and Tuesday:

```stata
. nwplotevents mail, top(25) from(3) to(5) scheme(s1mono) ///
>     xtitle("Days since 1 January 2010") export(plot_events_timeline.svg)
```

![Timeline of the e-mails of the 25 most active employees on Monday and Tuesday](plot_events_timeline.svg)

The night between the two days is the empty strip in the middle (the first message of Monday comes shortly after 5 a.m.). Dark places are bursts: several employees
writing at the same time, or the same pair writing again and again. The **arc diagram** drops time from the axis
(it is colour: violet early, orange late) and shows who writes to whom. Arcs above the line go from left to right,
arcs below it from right to left:

```stata
. nwplotevents mail, arc top(25) from(4) to(5) scheme(s1mono) export(plot_events_arc.svg)
```

![Arc diagram of the e-mails of the 25 most active employees on Tuesday](plot_events_arc.svg)

`top()` keeps the busiest actors and the events among them, `from()` and `to()` the part of the time axis. With
more than a few thousand events a plot of everything turns into a block of colour, and these two options are what
makes it readable again.

## Slicing time: a moment, a window, an aggregate

Every static command of the package works on a network without time. `nwattime` hands it one: a **static view**
of the temporal network. At one moment, `at()`, only the events at exactly that moment are in it; with an event
network this is rarely useful (here: the one message at the time of the first e-mail, `Ties: 1`). A **window**,
`from()` and `to()`, keeps the events from the start up to, but not including, the end:

```stata
. nwattime mail, from(7) to(8) name(friday)
----------------------------------------
  Static graph view: friday
  Source network: mail (event)
  Window: [7, 8)
  Observations in the window: 267
  Ties: 204
```

On Friday 267 messages were sent between 204 different pairs. The view `friday` is an ordinary network, with
the provenance noted in `nwsummarize`: density .0124, 1.58 messages out per employee on average. The same window with
`aggregate(count)` keeps *how many* messages a pair exchanged as the value of the tie:

```stata
. nwattime mail, from(7) to(8) aggregate(count) name(friday_n)
. nwsummarize friday_n
   Valued: true
   Minimum value:  0
   Maximum value:  4
```

The busiest pair wrote four times on Friday. The other choices are `binary` (the default), `first` and `last`. Windows
can be as wide as you like. The weekend `[8, 10)` holds only 25 messages and 11 pairs, the second working week
`[10, 14)` 1,177 messages and 669 pairs (density .0405).

For networks whose ties last for a while (declared with `interval()`) a window needs a rule. With `rule(any)`, the
default, a tie is in the window if it was active at some moment of it; with `rule(all)` only if it was active throughout.
Four made-up contacts, A-B from 1 to 4, B-C from 3 to 6, A-C from 5 to 9 and C-D from 6 to 8, cut at the window [3, 6):

```stata
. nwattime spells, from(3) to(6) rule(any) name(w_any)
  Ties: 3

. nwattime spells, from(3) to(6) rule(all) name(w_all)
  Ties: 1
```

Three contacts touch the window; only B-C lasts through all of it.

## A series of windows

One window is a snapshot. To see change, cut the whole time axis into windows and compute a statistic in each. That is
`nwtseries`. It replaces the data in memory with a small data set, one row per window:

```stata
. nwtseries mail, width(1) from(3) to(14) stats(ties density meandegree lcc components) clear
Series of 11 windows of width 1, step 1, for mail (event); the data in memory is
now the series.

. list tfrom ties density meandegree lcc components, noobs sep(7)

  +-------------------------------------------------------+
  | tfrom   ties     density   meandeg~e   lcc   compon~s |
  |-------------------------------------------------------|
  |     3    246   .01489826   1.9069767    56         72 |
  |     4    188   .01138566   1.4573643    50         77 |
  |     5    275   .01665455   2.1317829    59         70 |
  |     6    181   .01096172   1.4031008    46         79 |
  |     7    204   .01235465   1.5813953    46         78 |
  |     8     10   .00060562   .07751938     1        129 |
  |     9      1   .00006056   .00775194     1        129 |
  |-------------------------------------------------------|
  |    10    240   .01453488   1.8604651    50         74 |
  ...
```

`width(1)` is a window of one day and `step()` is how far each window moves (it defaults to the width, so the
windows do not overlap). `ties` counts different pairs, `lcc` is the size of the largest component, `components`
their number. On a working day about 180 to 280 pairs write, and the largest connected group holds 46 to 59 of the 129
employees; on the weekend the network falls apart into 129 components, and on Sunday a single message is sent.
Since the series is data, a Stata graph does the rest:

```stata
. twoway (bar ties day, barwidth(.8) color(navy%60)) (line lcc day, lcolor(maroon)), ///
>     scheme(s1mono) xlabel(3(1)13) xtitle("Days since 1 January 2010 (3 = Monday 4 January)") ///
>     ytitle("Number") legend(order(1 "Distinct sender-receiver pairs" 2 "Largest component (nodes)") rows(1))
```

![Pairs writing and the largest component, day by day](plot_tseries_ties.svg)

The weekly rhythm is the whole picture. The statistics available are `ties`, `density`, `meandegree`, `maxdegree`,
`centralization`, `components`, `lcc`, `communities`, `modularity`, `reciprocity`, `transitivity`, `avgpath` and the change
statistics of the next sections.

Days are a natural unit here, but any width works. A **moving window**, a width larger than the step, smooths the
series. Two days wide, moved by one day:

```stata
. nwtseries mail, width(2) step(1) from(3) to(14) stats(ties density) clear
. list tfrom tto ties density in 1/6, noobs

  | tfrom   tto   ties     density |
  |     3     5    374   .02265019 |
  |     4     6    398   .02410368 |
  |     5     7    397   .02404312 |
  |     6     8    332   .02010659 |
  |     7     9    214   .01296027 |
  |     8    10     11   .00066618 |
```

The first window holds 374 pairs, fewer than the 246 and 188 of its two days added up, because a pair that writes on both days
counts once.

## Actors over time

The same idea works for single actors. With `nstats()` the series has one row for every actor in every window
(the long format): `tfrom`, `tto`, the number `node`, its `label` and one variable per statistic. The statistics are
`degree`, `indegree`, `outdegree`, `closeness`, `harmonic`, `betweenness`, `component`, `compsize`, `evcent`,
`pagerank`, `clustering`, `constraint` and `jaccard` (how stable the actor's own ties are from the window before). An actor
without a tie in a window is still there, with degree 0.

```stata
. nwtseries mail, width(1) from(3) to(14) nstats(degree betweenness) clear
Node-level series of 11 windows of width 1, step 1, for mail (event): 129 nodes
in each, 1419 rows; the data in memory is now the series.
```

That is 129 actors times 11 days. Who is the most active over the two weeks? Add each actor's daily degrees, keep
the top three, and draw their trajectories:

```stata
. preserve
. collapse (sum) degree, by(label)
. gsort -degree
. list label degree in 1/5, noobs

  +----------------+
  | label   degree |
  |----------------|
  |  E136      162 |
  |   E45      145 |
  |  E152      114 |
  |   E89      110 |
  |   E90      101 |
  +----------------+
. restore
. twoway (line degree tfrom if label == "E136", lpattern(solid)) ///
>     (line degree tfrom if label == "E45", lpattern(dash)) ///
>     (line degree tfrom if label == "E152", lpattern(shortdash)), scheme(s1mono) xlabel(3(1)13) ...
```

(In the script the three labels are put into local macros, so the graph needs no typing of names.)

![Degree per day of the three most active employees](plot_tseries_nodes.svg)

All three fall to nearly nothing on the weekend (days 8 and 9), but they differ the rest of the time. E136 is steady, between
14 and 24 contacts a day. E45 has quiet days of 3 to 6 and two spikes: 40 contacts on Friday the 8th and 64 on Monday the 11th, the
highest of the two weeks. A sum over the period (the 145 of E45) hides such bursts; the series shows them.

Betweenness, the same series for a different notion of importance, is more erratic. E136's degree is 22, 16, 24, 14 and 21 from
Monday to Friday, and the betweenness 1,406, 948, 712, 739 and 2,119. On Friday E136 is no busier than on Monday, yet lies on far
more of the shortest paths between colleagues that day.

Each node statistic is that of the corresponding command (`nwdegree`, `nwcloseness`, `nwbetween`,
`nwcomponents`) applied to the window. To use a command or an option that `nwtseries` does not offer, cut the
window with `nwattime` and run the command on it, as in the section on slicing time.

## How much changes from one window to the next

Two days can have the same number of ties and still connect quite different people. Five statistics compare each
window with the one before it, with the definitions of `nwturnover`:

```stata
. nwtseries mail, width(1) from(3) to(8) stats(ties stable formed jaccard persistence) clear
. list tfrom ties stable formed jaccard persistence, noobs

  +--------------------------------------------------------+
  | tfrom   ties   stable   formed     jaccard   persist~e |
  |--------------------------------------------------------|
  |     3    246        .        .           .           . |
  |     4    188       60      128   .16042781   .24390244 |
  |     5    275       65      210   .16331658   .34574468 |
  |     6    181       59      122   .14861461   .21454545 |
  |     7    204       53      151   .15963855   .29281768 |
  +--------------------------------------------------------+
```

The number of pairs looks steady over the working week, but the pairs themselves are not. Of the 246 pairs of Monday, 60
write again on Tuesday, a `persistence` of .24, and most of Tuesday's ties are new (`formed`). `jaccard`, the share of
the ties of both days that are in both, stays around .15. The first window has nothing to compare with.

## More statistics, and growing windows

`reciprocity` (the share of connected pairs that write in both directions), `transitivity` and `avgpath` (the mean
length of the shortest paths over the pairs that are connected) are available as well:

```stata
. nwtseries mail, width(1) from(3) to(8) stats(reciprocity transitivity avgpath) clear
. list tfrom reciprocity transitivity avgpath, noobs

  +-------------------------------------------+
  | tfrom   recipro~y   transit~y     avgpath |
  |-------------------------------------------|
  |     3   .24242424   .11721068   4.4519007 |
  |     4   .34285714   .11340206   4.7302895 |
  |     5   .26728111   .18579686   3.5515505 |
  |     6   .32116788   .10638298   4.6244275 |
  |     7   .26708075   .15414258   5.1038375 |
  +-------------------------------------------+
```

With `cumulative` every window starts at the first one and grows, so each row describes everything sent up to that
time:

```stata
. nwtseries mail, width(1) from(3) to(8) cumulative stats(ties density lcc) clear
. list tto ties density lcc, noobs

  +------------------------------+
  | tto   ties     density   lcc |
  |------------------------------|
  |   4    246   .01489826    56 |
  |   5    374   .02265019    77 |
  |   6    553   .03349079    88 |
  |   7    646   .03912306    89 |
  |   8    744   .04505814    95 |
  +------------------------------+
```

The network of the week is three times that of Monday: new pairs keep appearing every day.

## From describing to modelling

Windows describe how the network changes, but they cut the events into artificial pieces and cannot say *why*
one employee writes to another. Models of the process use the order of the events themselves. Relational event
models ([nwrem](../../nwrem/)) ask what raises the rate of an event between two actors (earlier events between them, reciprocation,
shared contacts); dynamic network actor models ([nwdynam](../../nwdynam/)) separate who acts from whom they choose. [Tutorial 20](../20-intro-longitudinal-models/)
gives the overview and the install steps.

## Which command when?

| Question | Command |
|---|---|
| What does the event log look like? | `nwplotevents` (timeline, `arc`) |
| What was the network in one window? | `nwattime, from() to()` (`aggregate()`, `rule()`) |
| How does a network statistic change from window to window? | `nwtseries, width() step() stats()` |
| How many ties are kept from one window to the next? | `nwtseries, stats(jaccard persistence)` |
| How does the position of each actor change? | `nwtseries, width() nstats()` |
| Who can reach whom in the order of time? | `nwtpath` ([Tutorial 18](../18-networks-over-time/)) |
| Which events follow which? | [nwrem](../../nwrem/), [nwdynam](../../nwdynam/) |

**References.**
- Michalski, R. 2020. Manufacturing company email metadata and corporate hierarchy. Harvard Dataverse, V2. [doi:10.7910/DVN/6Z3CGX](https://doi.org/10.7910/DVN/6Z3CGX).
- Nurek, M., and R. Michalski. 2020. Combining machine learning and social network analysis to reveal the organizational structures. *Applied Sciences* 10(5): 1699.
