---
title: "Tutorial 1: Collecting Networks in the Room"
parent: "nwknotly: collect networks"
package: nwknotly
nav_order: 25
description: "A group, such as a class, a team or an audience, builds a network together on their phones, and it arrives in Stata: nwknotly. Class lists, several questions, personal networks, practice mode, and what to tell participants."
---

# Tutorial 1: Collecting Networks in the Room

A network is easiest to understand when you are part of it. With `nwknotly` the people in the room scan a QR code, answer one or
more network questions on their phones, and the network grows on your screen. When you are done, it is in Stata, ready
for every nwcommands command. No app and no account is needed.

`nwknotly` is the Stata part of [knotly](https://thomas-u-grund.github.io/knotly/), which also has an R package and a web version that needs no software.

The script of this tutorial is [`example.do`](example.do), its output [`example.log`](example.log), and the answers of
an invented group are in [`class.nwdraw`](class.nwdraw), so you can follow the second half without collecting anything.

## Installing

`nwknotly` is a package of its own. It needs nwcommands.

```stata
. net install nwknotly, from("https://raw.githubusercontent.com/thomas-u-grund/knotly/main/stata/") replace
```

## Starting a session

Give the names of the people, or a string variable that holds them.

```stata
. nwknotly shared, roster(Amira Ben Carla David Elif Finn Greta) ///
     rounds(advice "Whom do you ask for advice?" friends "Who are your friends?") ///
     about("gender: female male" "year: 1 2") colorby(gender) sizeby(chosen) nwclear
```

Your browser opens the screen for the projector. Keep its tab open: it runs the session. Stata waits until you send the
result.

![The screen with a QR code, the buttons for the questions and the network](screen.png)

Participants scan the code, tap their own name and mark the others, one question after the other.

![The phone of a participant](phone.png){: width="280" }

## While the room is watching

- **All / advice / friends** show all ties or those of one question.
- Pinch or use **+** and **−** to zoom; drag the empty space to move.
- Behind the gear: layout, colours, sizes of nodes and names, replay, and export.
- **Practice with invented people**, also behind the gear, lets you rehearse. Nothing is sent or stored, and real
  answers stay as they are.
- **Exit** asks whether to send the result and whether to save the picture.

## The network in Stata

Press **Send to Stata**. To follow along without collecting, load the answers of the invented group:

```stata
. nwknotly using class.nwdraw, nwclear
Network knotly (directed): 14 nodes, 35 ties.
One network for each kind of tie: knotly_advice knotly_friends
Node variables: nwd_group nwd_x nwd_y nwd_shape gender year
```

`knotly` holds all ties, and there is one network for each question. The answers about the people are variables.

```stata
. nwsummarize knotly_advice
   Network name:  knotly_advice
   Directed: true
   Nodes: 14
   Arcs: 21
   Density:  .115
   Mean outdegree:  1.50
```

Whom do people go to for advice? `nwdegree` counts, for each person, whom they named and how often they were chosen.

```stata
. nwdegree knotly_advice, generate(named chosen)
   ...
   Indegree centralization: .29
   Outdegree centralization: .041

. gsort -chosen

. list _nwnode gender chosen in 1/6, noobs
  +---------------------------+
  | _nwnode   gender   chosen |
  |---------------------------|
  |     Kim   female        5 |
  |   Greta   female        4 |
  |   David     male        4 |
  |   Carla   female        3 |
  |   Marco     male        2 |
  |---------------------------|
  |    Finn     male        1 |
  +---------------------------+
```

Nobody named more than two others, but choices received range from none to five: the indegree centralization (.29) is
much higher than the outdegree centralization (.041).

```stata
. nwplot knotly_advice, color(gender) size(chosen) label(_nwnode)
```

![The advice network, coloured by gender, sized by how often somebody is chosen](plot.png)

Nadia did not answer, so has no `gender`: the node is grey.

[Tutorial 7](../07-centrality/) has more on centrality, [Tutorial 4](../04-node-attributes/) on node variables.

## Personal networks

`nwknotly ego` lets everybody draw the people around them. The drawings arrive as `ego1`, `ego2`, …, and
`nwknotly merge` joins them into one network in which the same name is the same person. Treat such a merged network as
an illustration: one person may be written in several ways, and two people may share a name.

## Before you collect real data

Tell participants what you collect, why, and who sees it. The names on your screen are visible to the whole room:
`show(alias)` or `show(none)` hides them, and `consent()` shows your own text first. For a study, check your
university's rules, and see `help nwknotly`. The [knotly website](https://thomas-u-grund.github.io/knotly/#research) has more on research use, consent texts and data protection.
