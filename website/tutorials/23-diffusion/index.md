---
title: "Tutorial 23: Diffusion and Contagion"
parent: "nwcommands: more topics"
nav_order: 23
description: "How news, behaviour or an infection spreads through a network: simple and complex contagion, adoption curves, exposure and thresholds, a hazard model of adoption, and simulating a cascade (nwdiffuse)."
---

# Tutorial 23: Diffusion and Contagion

News, rumours, habits and infections travel along ties. Who hears first, how fast it goes and where it stops depend
on the network. This tutorial uses `nwdiffuse` in two ways. First it **simulates** spreading on a small network
that you can follow by hand. Then it **describes** an observed spread: when the girls of the Glasgow study started
smoking, and whether their friends had started before them.

{: .note }
> **Try it first.** [*The Missing Link*](/play/missing-link/) is a short browser exercise on the network of section 1:
> pick two students to spread a message, watch it travel and find out where it stops. [*Two friends needed*](/play/contagion/)
> lets you try simple against complex contagion. Both take about five minutes and need no Stata.

The script is [`example.do`](example.do), the complete output [`example.log`](example.log).
`nwdiffuse` follows the definitions of the R package netdiffuseR (Vega Yon and Valente); see `help nwdiffuse`.

## Who hears the news, and when?

Section 1 of the script types in 13 students and their 13 friendships, all undirected, and names them. Ava and Kai get
the news first. In a **threshold** model a student passes it on as soon as at least `threshold()` friends have it,
and all students decide at the same time, one step after another:

```stata
. generate seed = inlist(name, "Ava", "Kai")

. nwdiffuse simulate festival, model(threshold) threshold(1) seedvar(seed) generate(t_simple) steps(10)
  (undirected network)
Simulated threshold diffusion on 13 nodes: 13 adopters (100.0%), last adoption in period 3

. list name t_simple, noobs sep(0)

  +------------------+
  |  name   t_simple |
  |------------------|
  |   Ava          1 |
  |   Ben          2 |
  |  Cleo          2 |
  |   Dan          2 |
  |   Eva          2 |
  |   Nia          3 |
  |  Maya          3 |
  |   Leo          2 |
  | Imani          3 |
  |   Kai          1 |
  |  Omar          2 |
  |   Pia          2 |
  |  Ruth          3 |
  +------------------+
```

`t_simple` is the **period of adoption**. The starting nodes adopt in period 1, and each step adds one period. Ava and
Kai together reach everybody in two steps, because between them every student is at most two ties away. Try other
pairs with `replace seed = ...`. Many pairs leave someone out. Every route from the Film Society to the Community
Garden runs through Ben, Nia, Maya and Leo, and each of them is a cut point ([Tutorial 12](../12-brokerage/)).
The time a node needs to hear from a given start is its distance from it ([Tutorial 10](../10-paths-ego-networks/)),
and a node that is close to everyone is a good start ([closeness, Tutorial 9](../09-centrality/)).

## Simple and complex contagion

News needs one source. Many behaviours need more: you start smoking, join a protest or adopt a new app when
*several* friends do. That is **complex contagion** (Centola and Macy). Set the threshold to two:

```stata
. nwdiffuse simulate festival, model(threshold) threshold(2) seedvar(seed) generate(t_complex) steps(10)
  (undirected network)
Simulated threshold diffusion on 13 nodes: 2 adopters ( 15.4%), last adoption in period 1

. replace seed = inlist(name, "Maya", "Leo")
(4 real changes made)

. nwdiffuse simulate festival, model(threshold) threshold(2) seedvar(seed) generate(t_triangle) steps(10) replace
  (undirected network)
Simulated threshold diffusion on 13 nodes: 3 adopters ( 23.1%), last adoption in period 2
```

The same pair that reached everybody now reaches nobody: Ava and Kai have no friend in common. Maya and Leo do.
Imani, the third corner of their triangle, adopts, and then it stops. Under complex contagion, ties that close
triangles matter more than long bridges ([Tutorial 13](../13-triads-motifs/)), which is why the measures of
brokerage that predict fast news do not predict the spread of behaviour.

`model(fraction)` uses a share of the friends instead of a number. `model(cascade)` is the **independent cascade**:
each new adopter gets one chance to pass the behaviour to each friend, with probability `prob()` (section 6).

## Observed adoption: smoking among the Glasgow girls

The Glasgow data ([Tutorial 18](../18-networks-over-time/)) record smoking at three waves (1 = never, 2 = occasional,
3 = regular). The time of adoption, `toa`, is the first wave in which a girl smokes at all. It is missing for girls
who never do:

```stata
. nwwebuse glasgow, nwclear

. generate toa = cond(smoke1 > 1, 1, cond(smoke2 > 1, 2, cond(smoke3 > 1, 3, .)))
(26 missing values generated)

. nwdiffuse curve, toa(toa)
----------------------------------------------------
  Period  Adopters  Proportion      Rate  New
       1        12      0.2400    0.0000   12
       2        20      0.4000    0.6667    8
       3        24      0.4800    0.2000    4
----------------------------------------------------
```

The **adoption curve** gives 12 smokers at the first wave, 8 more at the second and 4 at the third, so that 24 of the 50
girls smoke by the end. The `Rate` is the growth of the cumulative number: 8 new on top of 12 is .67. It is 0 in the first period, which has no earlier period to grow from. `nwdiffuse curve, toa(toa) graph` draws the cumulative
proportion, which in a full diffusion has the familiar S shape. The 12 girls of the first wave had started before
the study began: their time of adoption is only known to be "wave 1 or earlier".

## Exposure and thresholds

**Exposure** is the share of a girl's friends who smoke. With `lag(1)` it is measured one wave earlier, so a friend
who starts in the same wave does not count:

```stata
. nwdiffuse exposure glasgow1, toa(toa) generate(expo) count(nexp) lag(1)
  (directed network: the exposure of a node comes from the nodes it sends ties to; option incoming uses the nodes it
  receives ties from)
Exposure computed for periods 1 to 3, lag 1; variables expo1...expo3

. summarize expo2 expo3 nexp2 nexp3

    Variable |        Obs        Mean    Std. dev.       Min        Max
-------------+---------------------------------------------------------
       expo2 |         50    .2306667    .3313437          0          1
       expo3 |         50    .3783333    .4267986          0          1
       nexp2 |         50          .6    .8806306          0          3
       nexp3 |         50         .94    1.095631          0          3
```

The network is directed, and the note says how it is read. A girl is exposed to the friends *she names*.
`incoming` would use the girls who name her instead. Between the second and third wave the average exposure rises
from .23 to .38, as more friends smoke. This example uses the friendships of the first wave for all periods. Give one
network per period (`glasgow1 glasgow2 glasgow3`) to let the network change too.

A girl's **threshold** is her exposure when she adopts: how many of her friends had already started.

```stata
. nwdiffuse threshold glasgow1, toa(toa) generate(thresh) lag(1)
Threshold of 12 adopters (lag 1): mean 0.4444
```

Twelve girls start smoking during the study (8 at wave 2, 4 at wave 3). On average, 44% of the friends they had named
already smoked. The range is wide, from 0 to 1. Some started with no smoking friends and some only once all of them
smoked. The 12 girls who smoked from the start have no threshold.

## Does exposure predict adoption?

To test it, turn the data into one row per girl and wave **at risk**, from the first wave she could start until she
does. That is a discrete-time event-history data set. Then fit a logit of `adopt` on lagged exposure:

```stata
. preserve

. nwdiffuse long glasgow1, toa(toa) clear
Person-period data: 68 rows, 12 adoptions, exposure lagged by 1 period(s).

. logit adopt exposure i.period

------------------------------------------------------------------------------
       adopt | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
-------------+----------------------------------------------------------------
    exposure |   3.027342   1.003456     3.02   0.003     1.060604    4.994079
    3.period |  -.9103173   .7657934    -1.19   0.235    -2.411245    .5906103
       _cons |  -1.963665    .503166    -3.90   0.000    -2.949852   -.9774777
------------------------------------------------------------------------------

. restore
```

A girl whose friends all smoke has far higher odds of starting than a girl with no smoking friends, about
exp(3.03) ≈ 21 times. The interval is wide: 12 events among 50 girls. And this is an **association**, not yet
influence. Girls may choose smokers as friends (**selection**), or share a setting that makes both likely. Separating
selection from influence needs a model of how the network and the behaviour change together: the
[nwsaom tutorial on selection and influence](../../nwsaom/tutorial-4-selection-influence/). For one observed
outcome and a fixed network, see [nwalaam](../../nwalaam/).

## Simulating a cascade on the friendship network

Simulations show what a network *could* do. Here five random girls start an independent cascade, and each tie passes
it on with probability .2:

```stata
. nwdiffuse simulate glasgow1, model(cascade) prob(0.2) nseeds(5) seed(23) generate(t_ic) steps(10)
Simulated cascade diffusion on 50 nodes: 9 adopters ( 18.0%), last adoption in period 2

. nwdiffuse curve, toa(t_ic)
----------------------------------------------------
  Period  Adopters  Proportion      Rate  New
       1         5      0.1000    0.0000    5
       2         9      0.1800    0.8000    4
----------------------------------------------------
```

This cascade dies out after one step. In a directed network the default is that a girl is influenced by the friends she names.
Add `incoming` for the usual cascade convention that an adopter passes the behaviour on to the girls who name her.
A single run says little. Repeat the simulation with different `seed()` values, or loop over `prob()`, and
compare the share of adopters. Compare random starting girls with chosen ones (`seedvar()`) to see whether the most central are the best
spreaders ([Tutorial 9](../09-centrality/)).

## Which command when?

| Question | Command |
|---|---|
| How would something spread from given starting nodes? | `nwdiffuse simulate, model(threshold\|fraction\|cascade) seedvar()` |
| How many adopted by each period? | `nwdiffuse curve` (`graph` draws it) |
| How many of each node's neighbours had adopted? | `nwdiffuse exposure` |
| How exposed was a node when it adopted? | `nwdiffuse threshold` |
| Does exposure predict adoption? | `nwdiffuse long`, then `logit` or `cloglog` |
| Is it influence or selection? | [nwsaom](../../nwsaom/), [nwalaam](../../nwalaam/) |

**References.**
- Valente, T. W. 1995. *Network Models of the Diffusion of Innovations*. Hampton Press.
- Centola, D., and M. Macy. 2007. Complex contagions and the weakness of long ties. *American Journal of Sociology* 113: 702–734.
- Granovetter, M. 1978. Threshold models of collective behavior. *American Journal of Sociology* 83: 1420–1443.
