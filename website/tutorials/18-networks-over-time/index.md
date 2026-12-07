---
title: "Tutorial 18: Networks over Time"
parent: "nwcommands: more topics"
nav_order: 18
description: "Repeated observations of the same network: how many ties were kept, formed and dissolved between waves (nwturnover), correlation between waves, slicing a temporal edge list into snapshots (nwattime), and time-respecting paths, reachable sets, temporal closeness and betweenness and tie durations (nwtpath)."
---

# Tutorial 18: Networks over Time

Many network data sets observe the same group more than once: a school class in autumn and again in spring, a firm
every year. Before you fit a model of change you want to know how much *changed*. This tutorial shows the
descriptive tools of the core: turnover between waves, correlation between waves, and how to turn a list of
ties with time stamps into snapshots, and how to follow paths that respect the order of time (`nwtpath`). The animated version, `nwmovie`, is in [Tutorial 6](../06-visualization/); models
of change are in [Tutorial 20](../20-intro-longitudinal-models/) and the [nwsaom](../../nwsaom/) tutorials.

The data are the three waves of the Glasgow friendship study (`glasgow1`, `glasgow2`, `glasgow3`, 50 pupils). The
script is [`example.do`](example.do), the complete output [`example.log`](example.log).

```stata
. nwwebuse glasgow, nwclear

. nwsummarize glasgow1
```

(`Arcs: 113`, `Density: .0461`; the second wave has 116 arcs. The full summaries are in the log.)

{% include video.html key="morethanties" %}

## Turnover: stable, formed and dissolved ties

`nwturnover` compares two networks on the same nodes and counts the ties that were **stable** (present in both),
**formed** (new in the second) and **dissolved** (gone in the second). Only presence is compared, not tie values.

```stata
. nwturnover glasgow1 glasgow2, generate(stab12)
----------------------------------------
  Networks: glasgow1 -> glasgow2
  Stable: 57  Formed: 59  Dissolved: 56
  Jaccard index: .331
  Persistence: .504

. nwturnover glasgow2 glasgow3, generate(stab23)
----------------------------------------
  Networks: glasgow2 -> glasgow3
  Stable: 66  Formed: 56  Dissolved: 50
  Jaccard index: .384
  Persistence: .569
```

Between the first two waves the pupils kept 57 friendships, dropped 56 and made 59 new ones: about half of the
ties of the first wave were still there in the second (**persistence** .50 = 57 / (57 + 56)). The **Jaccard
index** is the share of all ties of either wave that are stable: 57 / (57 + 59 + 56) = .33. It is the number
that the longitudinal literature uses (Snijders' SIENA documentation) to judge whether a network changes enough to be
worth modelling, and whether it changes so much that the waves are hard to bridge: a common rule of thumb is that
values below about .3 make estimation difficult. These networks, at .33 and .38, are in the usable range
but with a lot of change.

The results are also stored (`r(stable)`, `r(formed)`, `r(dissolved)`, `r(jaccard)`, `r(persistence)`) for use in
loops and tables. `generate()` saves for each pupil an own Jaccard index, restricted to that pupil's ties, so you can see who
is stable and who changes:

```stata
. summarize stab12 stab23

    Variable |        Obs        Mean    Std. dev.       Min        Max
-------------+---------------------------------------------------------
      stab12 |         48    .3944444    .3421413          0          1
      stab23 |         48    .3881944    .3075288          0          1
```

The average pupil has an own Jaccard index of about .39, and individuals range from 0 (no tie kept) to 1 (all
ties kept). The variable has 48 values, not 50: for two pupils the own index is undefined (missing).

## Correlation between waves

`nwcorrelate` ([Tutorial 15](../15-homophily-mixing/)) correlates the tie cells of two networks. It answers a related
but different question from turnover: it compares the values of the cells, not only the counts of kept and new ties:

```stata
. nwcorrelate glasgow1 glasgow2

Network correlation
Network 1: glasgow1
Network 2: glasgow2

-------------
 Correlation
-------------
   .47324572
-------------

. nwcorrelate glasgow2 glasgow3

Network correlation
Network 1: glasgow2
Network 2: glasgow3

-------------
 Correlation
-------------
   .53208682
-------------
```

The second pair of waves is more alike in both measures. Both fit the same picture: friendships are
fairly persistent, but a great deal changes in a year.

## From time-stamped ties to snapshots

Panel data come as separate networks. Other data come as one list of ties with a time: an e-mail log, contacts with
the day on which they happened. Declare the time variable with `nwset` and `nwattime` cuts out the ties active at a given time as an
ordinary static network, to which every other command applies:

```stata
. input ego alter wave
. nwset ego alter, time(wave) name(mynet)

. nwattime mynet, at(2) name(t2)
----------------------------------------
  Static graph view: t2
  Source network: mynet (snapshot)
  At: 2
  Ties: 2

. nwturnover t1 t2, generate(stab_t12)
----------------------------------------
  Networks: t1 -> t2
  Stable: 1  Formed: 1  Dissolved: 1
  Jaccard index: .333
  Persistence: .5
```

In this toy example (the five ties are listed in the script) a tie is active in the wave in which it is recorded
(`snapshot`). With `interval()` instead, a tie is active from its start time up to, but not including, its end time,
and a tie without an end is open-ended; with `eventtime()` it is active at exactly the moment of the event. `nwattime`
is deliberately simple: it gives you a static view, not a model of the process.

## Paths that follow time

In a static network a path is a chain of ties. In a temporal network a chain of ties is only a path if the ties come
in the right order: a message can go from A to B to C only if the tie B-C exists at the same time as the tie A-B
or later. `nwtpath` finds such **time-respecting paths**. It needs a network declared with `time()`, `interval()` or
`eventtime()` (see above, `nwset`) and the compiled plugin of the core (`nwinstall`).

Here is the smallest example. A sends something to B at time 2, B sends something to C at time 1. Seen as a static
network there is a path A to B to C. In time there is not: when A reaches B, the tie B to C has already happened.

```stata
. input str1 a str1 b t
. nwset a b, eventtime(t) name(toy) directed

. nwtpath toy, generate(tp) from(A) matrix(M)
----------------------------------------
  Temporal paths in toy (event, 2 contacts)
  Window: 1 to the end, step time 0
  Mean forward reachable set:     1.667 of 3 nodes
  Variables: tp_*

. matrix list M

M[3,3]
   A  B  C
A  0  1  .
B  .  0  0
C  .  .  0
```

`matrix()` holds the elapsed time of the earliest path for every pair (rows start, columns arrive; a dot means no
path). A reaches B after 1 time unit (counted from time 1, the first time of the network) but never reaches C. B
reaches C. `generate()` stores for every node the number of nodes it reaches (`tp_reach`) and the number of nodes
from which it can be reached (`tp_reachback`), each counting the node itself:

```stata
. list _nwnode tp_reach tp_reachback tp_tdist tp_steps in 1/3

     +-----------------------------------------------------+
     | _nwnode   tp_reach   tp_rea~k   tp_tdist   tp_steps |
     |-----------------------------------------------------|
  1. |       A          2          1          0          0 |
  2. |       B          2          2          1          1 |
  3. |       C          1          2          .          . |
     +-----------------------------------------------------+
```

`from(A)` adds the earliest path from A to every node: `tp_tdist` is its elapsed time and `tp_steps` its number of
steps. A reaches itself at once, B in one step, C not at all. Turn the two events around (A to B at time 1, B to
C at time 2) and the matrix shows A reaching C at elapsed time 1.

Two ties at the same time may follow each other by default. If passing a tie takes time, say one unit, they may not.
`steptime()` sets this:

```stata
. input str1 a str1 b t
. nwset a b, eventtime(t) name(toy3) directed       // A-B and B-C, both at time 2

. nwtpath toy3, generate(t0) from(A)
. nwtpath toy3, generate(t1) from(A) steptime(1)
. list _nwnode t0_tdist t1_tdist in 1/3

     +-------------------------------+
     | _nwnode   t0_tdist   t1_tdist |
     |-------------------------------|
  1. |       A          0          0 |
  2. |       B          0          1 |
  3. |       C          0          . |
     +-------------------------------+
```

With step time 0 the message runs from A to C within time 2. With step time 1 it arrives at B at time 3, when
the tie B-C is gone.

## Reachable sets: how far does it get?

The reachable set of a node is the set of nodes its paths lead to. The forward set (`_reach`) answers: how far can
something that starts at this node get? The backward set (`_reachback`) answers: from how many nodes can something
get to this node? Both count the node itself.

The example data are real event data: 2,738 e-mails among 129 employees of a manufacturing company in the first
two weeks of 2010 (time is measured in days since 1 January 2010). They are a subset of the
data of Michalski (2020), "Manufacturing company email metadata and corporate hierarchy", Harvard Dataverse,
[doi:10.7910/DVN/6Z3CGX](https://doi.org/10.7910/DVN/6Z3CGX) (CC0; see also Nurek and Michalski 2020, *Applied Sciences*
10(5), 1699). Only sender, receiver and time are in the data, no content. The data set is described on the
[data sets page](../../datasets/). Every e-mail is an event:

```stata
. nwwebuse manufacturing, nwclear
. keep if t < 14
(47,495 observations deleted)

. nwset sender receiver, directed eventtime(t) name(mail)
. nwsummarize mail
--------------------------------------------------
   Network name:  mail
   Directed: true
   Nodes: 129
   Arcs: 1162
   Density:  .0704
   Mean outdegree:  9.01
   Temporal: true
      Temporal type: event
```

(`Arcs: 1162` counts every pair of employees with at least one e-mail once; the 2,738 e-mails are the events.) If you
ignore the order of time, `nwreach` gives the static reachability network (who is connected to whom by a chain of
ties). On average an employee reaches 104.4 of the other 128:

```stata
. nwreach mail
. quietly nwdegree _reach, generate(sreach_out sreach_in)
. summarize sreach_out

    Variable |        Obs        Mean    Std. dev.       Min        Max
-------------+---------------------------------------------------------
  sreach_out |        129    104.3721    9.270307          0        107
```

Now follow the order of time. `start(0)` lets the paths start at day 0 (the default is the first time of the network,
day 3.2, the first e-mail):

```stata
. nwtpath mail, generate(all) start(0)
----------------------------------------
  Temporal paths in mail (event, 2738 contacts)
  Window: 0 to the end, step time 0
  Mean forward reachable set:     98.77 of 129 nodes
  Variables: all_*

. summarize all_reach all_reachback

    Variable |        Obs        Mean    Std. dev.       Min        Max
-------------+---------------------------------------------------------
   all_reach |        129    98.76744    16.37047          1        106
all_reachb~k |        129    98.76744    47.37508          1        128
```

The forward reachable set is 98.8 employees including the sender, which is 97.8 others: a little less than the
static 104.4, because some static chains need the e-mails in the wrong order. The forward and backward sets have the
same mean (each path is counted from both ends), but the backward sets vary much more: 22 of the 129 employees
receive no e-mail in these two weeks, so nobody can reach them.

The averages over two weeks say little about speed. `start()` and `end()` give a window: no path leaves a node before
`start()` or at `end()` or later. How far does an e-mail sent at the start of day 7 get within one day? And within a
week, in the first week and in the second?

```stata
. nwtpath mail, generate(day) start(7) end(8)
  Window: 7 to 8, step time 0
  Mean forward reachable set:     5.217 of 129 nodes

. nwtpath mail, generate(wk2) start(7) end(14)
  Window: 7 to 14, step time 0
  Mean forward reachable set:     86.98 of 129 nodes

. nwtpath mail, generate(wk1) start(0) end(7)
  Window: 0 to 7, step time 0

. summarize day_reach wk1_reach wk2_reach

    Variable |        Obs        Mean    Std. dev.       Min        Max
-------------+---------------------------------------------------------
   day_reach |        129    5.217054    5.455733          1         20
   wk1_reach |        129    61.32558    34.81854          1         93
   wk2_reach |        129    86.9845    23.13006          1         98
```

Within one day an e-mail reaches on average the sender and about 4 more employees (at most 19 more). Within a week it reaches 87
employees if sent in the second week, but only 61 in the first week (the first e-mail is sent on day 3.2, so
the first week is shorter). Whether something spreads depends on when it starts.

`from()` adds the earliest path from one employee to every other. Take the first employee of the network, E101:

```stata
. local who = _nwnode[1]
. nwtpath mail, generate(fr) start(0) from(`who')
. summarize fr_tdist fr_steps

    Variable |        Obs        Mean    Std. dev.       Min        Max
-------------+---------------------------------------------------------
    fr_tdist |        102    7.811382    2.323728          0   13.54478
    fr_steps |        102    3.598039    1.244869          0          7
```

E101 reaches 102 employees (itself included). The earliest paths take on average 7.8 days from day 0 (`fr_tdist`; the
last one arrives after 13.5 days) and 4.1 steps on average, 8 at most (`fr_steps`).

## Temporal closeness and betweenness

`generate()` also stores temporal **closeness**, `_close` for the node as the source of paths and `_closeback` for the
node as the target. It is high for a node that reaches many nodes soon (the formula is in `help nwtpath`). `betweenness`
adds temporal betweenness (`_betw`): the share of the earliest paths between all pairs on which a node lies between
the ends. Betweenness needs a step time larger than 0 (a path can only go on after it has arrived). Here reading and
passing on an e-mail takes an hour, 0.04 days:

```stata
. nwtpath mail, generate(tp) start(0) steptime(0.04) betweenness
  Window: 0 to the end, step time .04
  Mean forward reachable set:     96.82 of 129 nodes

. summarize tp_reach tp_reachback tp_close tp_closeback tp_betw

    Variable |        Obs        Mean    Std. dev.       Min        Max
-------------+---------------------------------------------------------
    tp_reach |        129    96.82171    19.92582          1        106
tp_reachback |        129    96.82171    46.86391          1        128
    tp_close |        128     .1061601    .0349175   .0006219   .1551487
tp_closeback |        107    .1245057    .0282329   .0008962   .1644602
     tp_betw |        129    258.8062    401.4035          0   1917.263
```

(Closeness is missing for the employee who reaches nobody, and closeness as the target for the 22 employees who
receive no e-mail.) The company has a reporting hierarchy: `manufacturing_nodes` gives for each employee the
`level`, the number of steps below the CEO (0 = CEO), and the `division`. The script merges it with the employees of
the network (see [`example.do`](example.do)). Who is central, by level?

```stata
. tabstat tp_reach tp_close tp_betw, by(level) statistics(n mean max)

Summary statistics: N, Mean, Max
Group variable: level (Steps to the CEO in the reporting hierarchy (0 = CEO))

   level |  tp_reach  tp_close   tp_betw
---------+------------------------------
       0 |         1         1         1
         |       105  .1295397   378.562
         |       105  .1295397   378.562
---------+------------------------------
       1 |        11        11        11
         |        95  .1067118  292.2166
         |       106  .1411635  583.8583
---------+------------------------------
       2 |        50        50        50
         |     99.04   .106781  363.5661
         |       106  .1521983  1917.263
---------+------------------------------
       3 |        29        28        29
         |  93.82759  .1119527  163.0813
         |       106  .1551487  1175.111
---------+------------------------------
       4 |        37        37        37
         |   96.2973  .0999106  184.6113
         |       106  .1495263  1417.361
---------+------------------------------
       5 |         1         1         1
         |       104   .114705  54.77372
         |       104   .114705  54.77372
---------+------------------------------
   Total |       129       128       129
         |  96.82171  .1061601  258.8062
         |       106  .1551487  1917.263
----------------------------------------
```

(Each block gives N, mean and maximum.) Reach and closeness differ little between levels. Betweenness does: the
mean is highest for the levels 1 and 2 (292 and 364; the CEO has 379) and lower further down (163 for level 3, 185 for
level 4). The middle of the hierarchy carries the most paths, but within each level there are large differences.
Compare with the number of different colleagues an employee e-mailed (`od`, `nwdegree` of the aggregated network):

```stata
. correlate tp_reach tp_close tp_betw od id
(obs=128)

             | tp_reach tp_close  tp_betw       od       id
-------------+---------------------------------------------
    tp_reach |   1.0000
    tp_close |   0.8196   1.0000
     tp_betw |   0.2456   0.4235   1.0000
          od |   0.4345   0.6647   0.7824   1.0000
          id |   0.1942   0.2954   0.5690   0.4742   1.0000
```

Betweenness goes with the number of colleagues e-mailed (.78) and with the number of colleagues who e-mailed the
employee (.57); closeness with the number e-mailed (.66). Reach is a weaker discriminator here because nearly everyone
who sends e-mail reaches most of the company over two weeks.

```stata
. graph hbox tp_betw, over(level) scheme(s1mono) ///
>     ytitle("Temporal betweenness") b1title("Level in the reporting hierarchy (0 = CEO)")
. graph export "plot_tpath_betweenness.svg", replace
. twoway (scatter tp_close od, mcolor(navy%60)) (lfit tp_close od, lcolor(maroon)), ///
>     scheme(s1mono) xtitle("Number of different colleagues emailed") ///
>     ytitle("Temporal closeness") legend(off)
. graph export "plot_tpath_scatter.svg", replace
```

![Temporal betweenness by level in the reporting hierarchy](plot_tpath_betweenness.svg)

![Temporal closeness against the number of different colleagues e-mailed](plot_tpath_scatter.svg)

The first figure shows the spread of betweenness within each level: at levels 2 to 4 a few employees have very high
values. The second shows closeness rising with the number of colleagues e-mailed, with a wide spread; several of the least close employees e-mailed only one colleague. The employees with the highest betweenness:

```stata
. gsort -tp_betw
. list _nwnode level division tp_betw tp_close tp_reach od id in 1/5, noobs

  +-------------------------------------------------------------------------+
  | _nwnode   level   division     tp_betw    tp_close   tp_reach   od   id |
  |-------------------------------------------------------------------------|
  |     E90       2        E69   1917.2631   .14186727        105   22   17 |
  |    E136       2        E69   1845.4395   .13291822        105   22   22 |
  |    E152       2        E69   1678.6853   .14992886        106   27   35 |
  |     E17       2        E70    1565.222   .13410222        105   21   19 |
  |     E45       4        E69   1417.3607   .13187158        105   21   96 |
  +-------------------------------------------------------------------------+
```

Four of the five are on level 2, four are in the division of E69. All five e-mailed 21 or more different colleagues.
Employee E45 is on level 4, far down the hierarchy, and still lies on the earliest paths between many pairs: the
temporal network shows brokers the organisation chart does not.

## Tie duration and spells

For networks with intervals, `duration` adds how long the ties of a node lasted in total (`_tied`) and in how many
separate spells (`_spells`). A tie that existed twice counts as two spells. Here is a small made-up network (not real
data) of four people: A and B are tied from 1 up to, but not including, 4 and again from 5 to 7; B and C from 3 to 6;
C and D from 6 to 8.

```stata
. input str1 a str1 b start end
. nwset a b, interval(start end) name(spells) undirected
. nwtpath spells, generate(sp) duration
  Mean forward reachable set:       3.5 of 4 nodes

. list _nwnode sp_tied sp_spells sp_reach in 1/4, noobs

  +-----------------------------------------+
  | _nwnode   sp_tied   sp_spe~s   sp_reach |
  |-----------------------------------------|
  |       A         5          2          4 |
  |       B         8          3          4 |
  |       C         5          2          4 |
  |       D         2          1          2 |
  +-----------------------------------------+
```

B was tied for 8 time units in three spells (3 + 3 + 2). The stored results give the total over the network
(`r(duration)` = 10, `r(spells)` = 4, `r(mean_duration)` = 2.5). `end()` cuts the observation window; with `end(5)` only
the time from 1 to 5 counts and B is tied for 5 units in two spells. In this network A reaches D (A-B from 1, B-C from 3, waiting at C until C-D begins at 6), but D reaches only C: the tie
B-C ended at 6, the moment the tie C-D begins.

## Where to go from here

`nwtpath` describes who can reach whom. To model *why* ties form over time, use the event-based models:
[nwdynam](../../nwdynam/) for dynamic network actor models and [nwrem](../../nwrem/) for relational event models.
Both start from time-stamped data like those above.

The definitions follow the R package tsna of the statnet suite. Every number in the temporal-path sections of this
tutorial was checked against tsna 0.3.6 (with networkDynamic 0.12.0): the elapsed times of the earliest paths of all pairs
(`tPath()`), the sizes of the forward reachable sets (`tReach()`, also in the windows of `start()` and `end()` and with a step
time) and, for the small interval network, the tie durations and the numbers of spells (`tiedDuration()`) are identical
to R for the toy networks, the e-mail data and the made-up network above. The backward sets are compared with the
transposed table of the `tPath()` times (for these data `tReach()` with `direction = "bkwd"` gives the same). The steps
of the earliest paths from E101 are those of `tPath()` too. Not compared with tsna, because tsna has no such function:
temporal closeness, which is computed from the elapsed times of the `tPath()` results (agreement to 1e-9), and temporal
betweenness, which was checked against a separate enumeration of the earliest paths with the fewest steps.

To repeat the comparison in R, mind two features of tsna. `tPath()` with a step time larger than 0 compares the elapsed
time with the absolute end of a tie, so times near 0 are refused (add, for instance, 1000 to all times and to `start`),
and the default observation period of a network ends at its last time and leaves out the contacts at that time (give
`end` explicitly, one unit after the last contact, when you want them in).

## Which command when?

| Question | Command |
|---|---|
| How many ties were kept, formed and dissolved between two waves? | `nwturnover` |
| How alike are two waves, corrected for density? | `nwcorrelate` |
| Show the waves as an animation | `nwmovie` ([Tutorial 6](../06-visualization/)) |
| A list of ties with times: the network at one time | `nwset ..., time()`, `nwattime` |
| Who can reach whom in time; temporal closeness, betweenness, tie durations | `nwtpath` |
| A model of how the network changes | [Tutorial 20](../20-intro-longitudinal-models/), [nwsaom](../../nwsaom/) |
