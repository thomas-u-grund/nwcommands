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
`eventtime()` (see above and [`nwset`](../../help/)) and the compiled plugin of the core (`nwinstall`).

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
get to this node? Both are counted over the whole observation period and both include the node itself.

The example data are the three waves of the Glasgow study from above, read as one temporal network: a friendship named
in wave *w* exists at time *w*. This is a **snapshot** network (`time()`), not a log of events: a path
can use a tie of wave 1, then a tie of wave 2. The data are real, but the question is an illustration (we do not
claim that anything really travelled along the friendships). The script builds the temporal network from the three
wave networks and attaches the pupil attributes again (see [`example.do`](example.do)):

```stata
. nwset from to, time(wave) name(gl) directed
. merge 1:1 _nwnode using `nodes', nogenerate
. nwsummarize gl
--------------------------------------------------
   Network name:  gl
   Directed: true
   Nodes: 50
   Arcs: 214
   Density:  .0873
   Mean outdegree:  4.28
   Temporal: true
      Temporal type: snapshot
```

(`Arcs: 214` counts each pair that is a tie at some wave once; the 351 ties of the three waves, 113 + 116 + 122, are the observations that `nwtpath` uses.)
First all ties of one wave follow each other freely (step time 0), then one tie per wave (step time 1):

```stata
. nwtpath gl, generate(free)
  Mean forward reachable set:     26.68 of 50 nodes

. nwtpath gl, generate(tp) steptime(1) betweenness
  Mean forward reachable set:     12.38 of 50 nodes

. summarize free_reach free_reachback tp_reach tp_reachback

    Variable |        Obs        Mean    Std. dev.       Min        Max
-------------+---------------------------------------------------------
  free_reach |         50       26.68    16.87341          1         48
free_reach~k |         50       26.68     9.36001          1         37
    tp_reach |         50       12.38      6.8449          1         28
tp_reachback |         50       12.38    6.137506          1         28
```

With step time 0 a pupil reaches on average 27 of the 50 pupils, because all friendships of one wave can be chained.
With step time 1 only one friendship is passed per wave, so at most three steps are possible and the average falls to
12. Forward and backward sets have the same mean (every path is counted from both ends), but they differ pupil by
pupil: some pupils can send far and be reached from few, or the other way round.

The start time matters as well. `start()` lets the paths begin later, so that you can ask how far something sent at
time *t* gets:

```stata
. forvalues s = 1/3 {
.     quietly nwtpath gl, generate(s`s') start(`s') steptime(1)
.     display "start at wave `s': mean reach = " %5.2f r(mean_reach)
. }
start at wave 1: mean reach = 12.38
start at wave 2: mean reach =  6.76
start at wave 3: mean reach =  3.44
```

Whatever starts late has little time left: starting at wave 3, a pupil reaches 3.4 pupils on average (the pupil
and the friends named in the last wave). The earliest path from one pupil shows the same:

```stata
. nwtpath gl, generate(fr) from(n1) steptime(1)
. list _nwnode fr_tdist fr_steps if fr_tdist < ., noobs

  |      n1          0          0 |
  |     n10          2          1 |
  |     n11          1          1 |
  |     n12          3          2 |
  |     n41          3          1 |   (first rows; 15 of the 50 pupils are reached)
```

Pupil n41 is a friend named in wave 1 but is reached only at elapsed time 3: n1 names n41 in the third wave. Waiting
for a tie is allowed, but it takes time.

## Temporal closeness and betweenness

`generate()` also stores temporal **closeness**, `_close` for the node as the source of paths and `_closeback` for the
node as the target. It is high for a node that reaches many nodes soon (the formula is in `help nwtpath`). `betweenness`
adds temporal betweenness (`_betw`): the share of the earliest paths between all pairs on which a node lies between
the ends. Betweenness needs a step time larger than 0 (a path can only go on after it has arrived). Compare the
measures with the number of friends named in wave 1:

```stata
. nwdegree glasgow1, generate(od1 id1)
. correlate tp_reach tp_close od1 id1 tp_betw
(obs=48)

             | tp_reach tp_close      od1      id1  tp_betw
-------------+---------------------------------------------
    tp_reach |   1.0000
    tp_close |   0.9922   1.0000
         od1 |   0.7304   0.7976   1.0000
         id1 |   0.4481   0.4611   0.4200   1.0000
     tp_betw |   0.5196   0.5388   0.4282   0.6375   1.0000
```

(48 pupils: closeness is missing for the two pupils who reach nobody.) Reach and closeness are almost the same
here, because with three waves the times of arrival differ little. Both follow the number of friends a pupil names
(correlation about .7 to .8). Betweenness follows the number of friends who name the pupil (.64), the in-degree: pupils
named by many others tend to stand on the way of the paths of others.

```stata
. nwplot glasgow1, size(tp_reach) color(smoke1) scheme(s1network) export("plot_tpath_reach.svg") replace
. twoway (scatter tp_reach od1, jitter(2) mcolor(navy%60)) (lfit tp_reach od1, lcolor(maroon)), ///
>     scheme(s1mono) xtitle("Friends named in wave 1 (outdegree)") ///
>     ytitle("Pupils reached (temporal path)") legend(off)
. graph export "plot_tpath_scatter.svg", replace
```

![Wave 1 of the Glasgow study; node size is the number of pupils reached by time-respecting paths, colour is smoking](plot_tpath_reach.svg)

![Number of pupils reached against the number of friends named in wave 1](plot_tpath_scatter.svg)

The first picture shows wave 1 with the size of a pupil showing how many pupils it reaches over the three waves.
Pupils in the large connected group reach the most; the small cliques and the isolated pupils on the right reach
few, in the temporal network as in wave 1 (a pupil who has no tie in wave 1 can still reach others through later waves).
The second picture plots reach against the number of friends named. Pupils with the same number of friends reach
very different numbers of pupils: where the friends are matters, not only how many.

The most between pupils are not the ones that reach the most:

```stata
. gsort -tp_betw
. list _nwnode tp_betw tp_close tp_reach od1 id1 in 1/5, noobs

  +--------------------------------------------------------+
  | _nwnode     tp_betw    tp_close   tp_reach   od1   id1 |
  |--------------------------------------------------------|
  |     n11   46.583333    .1674397         20     3     8 |
  |     n21        39.5   .11111111         15     1     5 |
  |     n19        32.5   .22179438         25     4     3 |
  |     n15   28.833333    .1594043         18     3     3 |
  |     n30   28.333333    .1638322         18     4     4 |
  +--------------------------------------------------------+
```

Pupil n11 is named by eight pupils and stands most often on the earliest paths. Pupil n21 names one friend only, but is
named by five and lies between many pairs.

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

The definitions follow the R package tsna of the statnet suite, and the numbers agree with `tPath()`, `tReach()` and
`tiedDuration()` of tsna for the same data (temporal closeness is computed from the elapsed times of the paths; tsna has no
such function). If you use R as well, you can check your results there.

## Which command when?

| Question | Command |
|---|---|
| How many ties were kept, formed and dissolved between two waves? | `nwturnover` |
| How alike are two waves, corrected for density? | `nwcorrelate` |
| Show the waves as an animation | `nwmovie` ([Tutorial 6](../06-visualization/)) |
| A list of ties with times: the network at one time | `nwset ..., time()`, `nwattime` |
| Who can reach whom in time; temporal closeness, betweenness, tie durations | `nwtpath` |
| A model of how the network changes | [Tutorial 20](../20-intro-longitudinal-models/), [nwsaom](../../nwsaom/) |
