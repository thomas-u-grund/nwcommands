---
title: "Tutorial 15: Homophily, Assortativity & Mixing"
parent: "nwcommands: describe networks"
nav_order: 15
description: "Do similar people connect? Assortativity of a number across ties, mixing tables and the E-I index for a category, and the correlation of two networks, on the Glasgow friendship panel."
---

# Tutorial 15: Homophily, Assortativity & Mixing

"Birds of a feather flock together": friends tend to resemble each other in age, behavior or attitudes.
Two things can produce this. People may *choose* friends who are like them (selection), or friends may
*become* alike (influence). The commands in this tutorial describe the pattern itself, whatever its
cause: **do ties connect similar nodes more often than chance would?** The model-based tutorials of
[nwsaom](../../nwsaom/) separate selection from influence.

{: .note }
> **Try it first.** [*Like with like*](/play/like-with-like/): Do people mostly stay inside their own group? A short exercise in the browser, about five minutes, no Stata needed.

The data are the 50 pupils of the Glasgow friendship study that come with the core (`glasgow`): three
waves of the friendship network (`glasgow1`, `glasgow2`, `glasgow3`) and, for each wave, the pupil's
sport (`sport1`: 1 = not regular, 2 = regular), smoking (`smoke1`: 1 = non, 2 = occasional, 3 = regular)
and alcohol use (`alcohol1`: 1 to 5). The script is [`example.do`](example.do), the complete output
[`example.log`](example.log).

```stata
. nwwebuse glasgow, nwclear

. nwsummarize glasgow1
--------------------------------------------------
   Network name:  glasgow1
   Network id:  1
   Directed: true
   Valued: false
   Two-mode: false
   Nodes: 50
   Selfloop: false
   Arcs: 113
   Minimum value:  0
   Maximum value:  1
   Density:  .0461
   Mean outdegree:  2.26
   Temporal: false
```

{% include video.html key="likewithlike" %}

## A number across ties: assortativity

`nwassortativity` takes a numeric node attribute and computes the correlation between its value at one end of
a tie and its value at the other end (Newman's assortativity coefficient). On a directed network the ends are the
sender and the receiver of a tie. It runs from -1 (ties join
*dissimilar* nodes) to +1 (ties join *similar* nodes). Without `attribute()` the attribute is the node's own
degree: do popular pupils befriend other popular pupils?

```stata
. nwassortativity glasgow1

  Network name: glasgow1
  Attribute: degree
----------------------------------------
    (directed network: out-degree of the sender against in-degree of the receiver, one
    pair per tie)
    Ties: 113
    Assortativity coefficient: .151

. nwassortativity glasgow1, attribute(alcohol1)

  Network name: glasgow1
  Attribute: alcohol1
----------------------------------------
    (directed network: the attribute of the sender against that of the receiver, one
    pair per tie)
    Ties: 113
    Assortativity coefficient: .39

. nwassortativity glasgow1, attribute(sport1)

  Network name: glasgow1
  Attribute: sport1
----------------------------------------
    (directed network: the attribute of the sender against that of the receiver, one
    pair per tie)
    Ties: 113
    Assortativity coefficient: .174
```

Pupils who drink more tend to name pupils who drink more (.39), pupils who name many friends tend to name pupils
whom many others name (.15), and sport matters less (.17). The network is directed with 113 arcs, and the
coefficient is computed over those 113 arcs: one pair per arc, the value at the sender against the value at the
receiver (`Ties: 113`); for the default attribute that is the out-degree of the sender against the in-degree of the
receiver. The option `sym` symmetrizes the network first (a friendship in either direction counts once) and gives
the symmetrized variant on 74 ties: .17 for degree, .32 for alcohol and .07 for sport. The command gives a
coefficient but no p-value; for a test see
[Tutorial 19](../19-testing/).

## A category across ties: mixing tables and the E-I index

For a categorical attribute, `nwmixing` cross-tabulates every tie by the category of its sender (ego) and
of its receiver (alter), and computes the **E-I index** (Krackhardt and Stern 1988): external ties minus
internal ties, divided by all ties. It is -1 if every tie stays within a category, +1 if every tie crosses
categories. Its p-value comes from permuting the network (QAP) while keeping the attribute fixed.

```stata
. nwmixing glasgow1, attribute(sport1) permutations(500)

   Network:  glasgow1      Directed: true
   Attribute:  sport1
    (directed network: the table counts every tie from ego (row) to alter (column))

 sport1_ego | sport1_alter
            | not regular     regular        Total
------------+-------------------------------------
not regular |          13          17           30
regular     |          21          62           83
------------+-------------------------------------
Total       |          34          79          113

   E-I Index: -.327   p-value: .351
```

Of 113 arcs, 75 (13 + 62) join pupils of the same sport category: an E-I index of -.33. That looks like
homophily, but 70 percent of the ties *go to* regular sport players, who are the large group, so most
ties land inside it anyway. The permutation p-value (.35) says the pattern is no stronger than what the group
sizes alone would produce. Read the index together with its p-value, and with the table.

Smoking has three categories:

```stata
. nwmixing glasgow1, attribute(smoke1) permutations(500)

   Network:  glasgow1      Directed: true
   Attribute:  smoke1
    (directed network: the table counts every tie from ego (row) to alter (column))

 smoke1_ego | smoke1_alter
            |         non occassional     regular        Total
------------+-------------------------------------------------
non         |          71           5          11           87
occassional |           5           2           4           11
regular     |           7           5           3           15
------------+-------------------------------------------------
Total       |          83          12          18          113

   E-I Index: -.345   p-value: .224
```

Any other option is passed on to the underlying `tabulate`, so row percentages show where each group's ties go:

```stata
. nwmixing glasgow1, attribute(smoke1) permutations(1) row

            |           smoke1_alter
 smoke1_ego |       non  occassion    regular |     Total
------------+---------------------------------+----------
        non |        71          5         11 |        87 
            |     81.61       5.75      12.64 |    100.00 
------------+---------------------------------+----------
occassional |         5          2          4 |        11 
            |     45.45      18.18      36.36 |    100.00 
------------+---------------------------------+----------
    regular |         7          5          3 |        15 
            |     46.67      33.33      20.00 |    100.00 
------------+---------------------------------+----------
      Total |         83         12         18 |       113 
            |     73.45      10.62      15.93 |    100.00 
   E-I Index: -.345
```

82 percent of the non-smokers' ties go to other non-smokers, against 73 percent of all ties. For the
occasional and regular smokers the largest share of ties also goes to non-smokers, simply because there are
so many of them. With `permutations(1)` the permutation test is skipped. `eiplot` draws the null distribution
and `plot` draws the table with `tabplot`.

## Is a network like another one? `nwcorrelate`

The same idea works between networks: the correlation between the cells of two networks over the same
nodes. For the same friendship network observed twice it measures stability:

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
```

A correlation of .47 means that friendships in the first wave are a strong predictor of friendships in the
second, although far from identical. The significance test for this is in [Tutorial 19](../19-testing/).

## Plot

```stata
. nwplot glasgow1, color(smoke1) label(_nwnode) edgeopacity(60) scheme(s1network) export("plot_glasgow_smoke.svg") replace
```

![Glasgow friendship network, colored by smoking](plot_glasgow_smoke.svg)

## Which command when?

| Question | Command |
|---|---|
| Do ties join nodes with similar *numbers* (age, income, degree)? | `nwassortativity` |
| Do ties join nodes of the same *category*? How many go where? | `nwmixing` |
| How strongly does a category segregate the network (Freeman, Gupta-Anderson-May, odds ratio, ...)? | `nwmixing` with `index()` or `generate()` |
| How similar are two networks on the same nodes? | `nwcorrelate` |
| How similar is each node to its alters on an attribute? | `nwegosim` |


Neither command says *why* similar nodes are tied. For that, see the
[nwsaom tutorials](../../nwsaom/) on selection and influence.
