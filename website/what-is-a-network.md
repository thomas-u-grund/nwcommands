---
title: "What is a network?"
parent: "Start here"
nav_order: 0
permalink: /start/what-is-a-network/
description: "What a network is, the four things that distinguish one network from another, three ways to write the same network down, and how nwcommands stores it."
---

# What is a network?
{: .no_toc }

If you are new to network analysis, read this page first. It takes ten minutes and explains the words that every other page uses: **node**, **tie**, **directed**, **adjacency matrix**, **edge list**. It also shows how nwcommands keeps a network in Stata's memory, which explains why its commands look the way they do.

1. TOC
{:toc}

## Actors and the relations between them

A **network** is a set of **nodes** and the **ties** between them. The nodes can be people, organisations, countries, genes, web pages or anything else that can be listed. A tie says that two nodes are related in some way: they are friends, they trade, they cite each other, one sent a message to the other.

What makes network analysis different from ordinary statistics is that the *relations* are data too. A table of pupils with their age and smoking status says nothing about who is friends with whom. A network records exactly that, and many questions are about it: who is central, who is cut off, whether friends resemble each other, why some ties form and others do not.

## Four questions that describe any network

Before you analyze a network, answer four questions. `nwsummarize` reports the answers for every network (see below).

| Question | Options | Example |
|---|---|---|
| Does a tie have a direction? | **Undirected**: if A is tied to B, B is tied to A. **Directed**: A can name B without B naming A. | Marriage between families is undirected. "I regard you as a friend" is directed. |
| Does a tie have a strength? | **Binary**: a tie is there or not. **Valued**: each tie has a number. | Friend or not (binary); number of emails sent (valued). |
| How many kinds of nodes are there? | **One-mode**: all nodes are of one kind and can be tied to each other. **Two-mode**: two kinds, and ties run between the kinds only. | Pupils and pupils (one-mode); people and the clubs they belong to (two-mode). |
| Does it change over time? | **Static**: one snapshot. **Temporal**: several waves, or ties with times. | The friendships of one class in September, or in September, January and May. |

A **self-loop** is a tie from a node to itself. Most networks have none, and nwcommands tells you when a network does.

## One network, three ways to write it

Take five people. A and B are friends, A and C, B and C, C and D, and D and E. This is the same network in three forms.

<figure class="net-fig">
<svg viewBox="0 20 520 140" role="img" aria-label="A network of five nodes A to E: A-B, A-C, B-C, C-D, D-E">
  <g stroke="#7f15f3" stroke-width="3" stroke-linecap="round" opacity=".75">
    <line x1="70" y1="50" x2="150" y2="130"/><line x1="70" y1="50" x2="230" y2="50"/><line x1="150" y1="130" x2="230" y2="50"/>
    <line x1="230" y1="50" x2="330" y2="90"/><line x1="330" y1="90" x2="430" y2="50"/>
  </g>
  <g font-family="Inter,system-ui,sans-serif" font-size="17" font-weight="700" text-anchor="middle" fill="#fff">
    <circle cx="70" cy="50" r="22" fill="#7f15f3"/><text x="70" y="56">A</text>
    <circle cx="150" cy="130" r="22" fill="#009392"/><text x="150" y="136">B</text>
    <circle cx="230" cy="50" r="22" fill="#e29204"/><text x="230" y="56">C</text>
    <circle cx="330" cy="90" r="22" fill="#7f15f3"/><text x="330" y="96">D</text>
    <circle cx="430" cy="50" r="22" fill="#009392"/><text x="430" y="56">E</text>
  </g>
</svg>
<figcaption>1. As a drawing: nodes and ties. Easy to read for a few nodes, hopeless for a few thousand.</figcaption>
</figure>

**2. As an edge list**: one row per tie. This is how most data arrive, for example from a survey ("name up to five friends") or a database of transactions.

| from | to |
|---|---|
| A | B |
| A | C |
| B | C |
| C | D |
| D | E |
{: .compact }

**3. As an adjacency matrix**: a square table with one row and one column per node. The cell in row *i* and column *j* is 1 if there is a tie between *i* and *j*, and 0 if there is none.

| | A | B | C | D | E |
|---|---|---|---|---|---|
| **A** | · | 1 | 1 | 0 | 0 |
| **B** | 1 | · | 1 | 0 | 0 |
| **C** | 1 | 1 | · | 1 | 0 |
| **D** | 0 | 0 | 1 | · | 1 |
| **E** | 0 | 0 | 0 | 1 | · |
{: .compact }

Three things to notice in the matrix:

- It is **symmetric**, because the network is undirected: the cell for (A, B) equals the cell for (B, A). In a directed network the two cells can differ, and row *i* then lists whom *i* names.
- The **diagonal** (a node with itself) is empty, because there are no self-loops.
- In a **valued** network the cells hold the strength instead of 1. In a **two-mode** network the rows are one kind of node and the columns the other.

The matrix is the form that nearly all network measures are computed from. The **degree** of a node, the number of ties it has, is its row sum: C has degree 3. The **density** of a network is the share of possible ties that exist: here 5 of the 10 possible pairs, so 0.5.

## How nwcommands stores a network

nwcommands keeps each network as an **adjacency matrix** in Mata, Stata's matrix language, together with a few facts about it. You never have to handle the matrix yourself, but the design explains four things you will see all the time.

**A network has a name.** `nwwebuse florentine` loads two networks of the Florentine families of the fifteenth century, `flomarriage` and `flobusiness`. Several networks can exist side by side, and most commands take the name of the network to work on. If you leave it out, the command uses the **current network**, the one set or created most recently (`nwcurrent` shows it and changes it).

**A network knows what kind it is.** `nwsummarize` prints the four answers from above, and the size:

```stata
. nwwebuse florentine, nwclear

. nwsummarize flomarriage
--------------------------------------------------
   Network name:  flomarriage
   Network id:  2
   Directed: false
   Valued: false
   Two-mode: false
   Nodes: 16
   Selfloop: false
   Edges: 20
   Minimum value:  0
   Maximum value:  1
   Density:  .167
   Mean degree:  2.50
   Temporal: false
```

This network has 16 families (nodes) and 20 marriages (ties). Of the 120 pairs of families, 20 are tied: a density of 0.167. In a directed network such as `glasgow1`, the 50 pupils' friendship nominations, the summary says `Arcs` instead of `Edges` and reports the mean *outdegree*.

**The matrix is there when you want it.** Here is the top-left corner of the matrix of `flomarriage`, copied into Mata with `nwtomata`:

```stata
. nwtomata flomarriage, mat(A)

. mata: A[1..5, 1..5]
[symmetric]
       1   2   3   4   5
    +---------------------+
  1 |  .                  |
  2 |  0   .              |
  3 |  0   0   .          |
  4 |  0   0   0   .      |
  5 |  0   0   1   0   .  |
    +---------------------+
```

The dots on the diagonal are the missing values from the figure above; the matrix is stored in symmetric form, so only one triangle is shown. Row 5 (Castellani) has a 1 in column 3 (Barbadori): they are tied.

**Information about the nodes lives in ordinary Stata variables.** There is one observation per node, in the same order as the rows of the matrix. The variable `_nwnode` holds the node names, and everything you know about the nodes, such as age, wealth or party, is a variable next to it:

```stata
. list _nwnode wealth in 1/5

     +---------------------+
     |    _nwnode   wealth |
     |---------------------|
  1. | acciaiuoli       10 |
  2. |    albizzi       36 |
  3. |  barbadori       55 |
  4. |   bischeri       44 |
  5. | castellani       20 |
     +---------------------+
```

This is why `regress`, `tabulate` and the rest of Stata work on network data unchanged, and why a command like `nwplot, color(smoke1)` can colour nodes by a variable. The tie structure is held by the network; the node characteristics are the dataset.

## The vocabulary on one page

| Word | Meaning |
|---|---|
| node (vertex, actor) | One member of the network. One observation in Stata. |
| tie (edge, arc, link) | A relation between two nodes. *Edge* is the undirected word, *arc* the directed one. |
| adjacency matrix | Square table of 0s and 1s (or tie values); row *i*, column *j* is the tie from *i* to *j*. |
| edge list | One row per tie. The usual shape of raw data. |
| degree | The number of ties of a node (outdegree and indegree in a directed network). |
| density | The share of all possible ties that are present. |
| netname | The name of a network in nwcommands. Commands work on the *current network* unless you name another. |

## Where to go next

- [Tutorial 2: Core concepts](../../tutorials/02-core-concepts/) works with several networks and the current network in Stata.
- [Tutorial 3: Importing and exporting](../../tutorials/03-importing-exporting/) brings an edge list or a matrix of your own into nwcommands.
- [Tutorial 4: Node attributes](../../tutorials/04-node-attributes/) puts the characteristics of the nodes next to the network.
- [Start here](../) installs the software and draws your first network.
- The book companion has the [definitions and derivations](../../book/mathematics/) behind the measures.
