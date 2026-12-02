---
title: "Tutorial 4: Node attributes"
parent: "nwcommands: first steps"
nav_order: 4
description: "How the rows of your data belong to the nodes of a network: adding attributes by name, sorting and merging, several networks, and getting the node names back."
---

# Tutorial 4: Node attributes
{: .no_toc }

Age, office, gender or a centrality score: almost every analysis needs something you know about the nodes. This
tutorial shows how those variables are tied to the nodes of a network, and what to do when the tie breaks. It needs
nwcommands 3.40.0 or later (`nwversion` shows what you have). The commands are in [example.do](example.do) and the full
output in [example.log](example.log). The same rules are in `help nwattributes`.

1. TOC
{:toc}

## The one rule

A network stores its ties and the names of its nodes. It does **not** store their attributes. Attributes are ordinary
Stata variables in the data in memory, and **row 1 belongs to node 1 of the network, row 2 to node 2, and so on.**

The variable `_nwnode` holds the name of each row's node. It is what ties a row to its node after the rows have moved.
Do not rename, delete or edit it.

The good side of this design is that every Stata command works on your attributes, and every result a network command
computes for the nodes is a variable you can use straight away.

## Declare the network first, then add attributes by name

Suppose you have one file about people, in no particular order:

```stata
. nwclear

. clear

. input str6 name byte age str6 office

          name       age     office
  1. "Dora" 31 "north"
  2. "Anna" 20 "north"
  3. "Carl" 40 "south"
  4. "Ben"  30 "south"
  5. end

. save people, replace
file people.dta saved
```

and a list of who asks whom for advice. Declare the network first:

```stata
. clear

. input str6 ego str6 alter

           ego      alter
  1. "Anna" "Ben"
  2. "Ben"  "Anna"
  3. "Carl" "Dora"
  4. "Dora" "Carl"
  5. "Anna" "Carl"
  6. end

. nwset ego alter, edgelist directed name(advice)

.

. list _nwnode, clean

       _nwnode
  1.      Anna
  2.       Ben
  3.      Carl
  4.      Dora
```

The nodes of a network declared from a list of ties are in the order of their names. To add the attributes, make a
copy of `_nwnode` under the name your other file uses, merge, and let `nwsync` put the rows back into node order:

```stata
. generate name = _nwnode

. merge 1:1 name using people, nogenerate
(variable name was str4, now str6 to accommodate using data's values)

    Result                      Number of obs
    -----------------------------------------
    Not matched                             0
    Matched                                 4
    -----------------------------------------

. nwsync advice, label

. list _nwnode age office, clean

       _nwnode   age   office
  1.      Anna    20    north
  2.       Ben    30    south
  3.      Carl    40    south
  4.      Dora    31    north
```

Look at the `merge` table every time. A name spelled differently in the two files shows up as "Not matched". The
spelling must be exact: `Anna` and `anna` are two different people.

Now network commands can use the variables. Most need numbers, so encode a text variable first:

```stata
. encode office, generate(site)

. nwassortativity advice, attribute(site)

  Network name: advice
  Attribute: site
----------------------------------------
    (directed network: the attribute of the sender against that of the
    receiver, one pair per tie)
    Ties: 5
    Assortativity coefficient: -1
```

## After you sort or merge

`sort`, `gsort`, `bysort` and `merge` move rows:

```stata
. sort age

. list _nwnode age, clean

       _nwnode   age
  1.      Anna    20
  2.       Ben    30
  3.      Dora    31
  4.      Carl    40
```

`nwsync` with the option `label` puts them back. Each row keeps its values:

```stata
. nwsync advice, label

. list _nwnode age, clean

       _nwnode   age
  1.      Anna    20
  2.       Ben    30
  3.      Carl    40
  4.      Dora    31
```

**Make this a habit: after moving rows, run `nwsync` *netname*`, label`.** The commands of nwcommands that read or
write node variables align the rows themselves, so a network command can change the order of your data. Your own code,
or anything else that takes the *i*th row to be node *i*, does not. Without the option `label`, `nwsync` does not
reorder the rows.

## Several networks among the same people

**The same node name means the same node.** Here is a second relation, who eats lunch with whom, from a matrix whose
rows are in another order:

```stata
. nwset, mat((0,1,0,0 \ 1,0,0,0 \ 0,0,0,1 \ 0,0,1,0)) labs(Dora, Carl, Ben, Anna
> ) name(lunch)

. nwname lunch

. display "`r(labs)'"
Anna,Ben,Carl,Dora

. nwcorrelate advice lunch

Network correlation
Network 1: advice
Network 2: lunch

-------------
 Correlation
-------------
   .83666003
-------------
```

The new network is stored in the node order of `advice`, not in the order given in `labs()`. The ties still join the
same two people. So one data set serves both networks, and `nwcorrelate` compares each pair of people with itself. The
same holds for `nwqap`, `nwgenerate`, the waves of a panel and the network covariates of a model. A note about the new
order appears when the data in memory do not already hold these rows.

Two consequences:

- The order you give in `labs()` or in a file is not always the order the network keeps.
- Use the same names, spelled the same way, in every relation and wave.

## When the people differ between networks

In a later wave Anna has left and Eve has joined. Here the new wave is declared while the attribute data are set aside
with `preserve`:

```stata
. clear

. input str6 ego str6 alter

           ego      alter
  1. "Ben"  "Carl"
  2. "Carl" "Dora"
  3. "Dora" "Eve"
  4. "Eve"  "Ben"
  5. end

. nwset ego alter, edgelist directed name(advice2)

. list, clean

       _nwnode   _nwinc~e
  1.       Ben          1
  2.      Carl          1
  3.      Dora          1
  4.       Eve          1
```

Back in the attribute data, switch to the new wave. Rows still follow names:

```stata
. nwsync advice2, label
(note: 1 node of network advice2 had no row in the data; a row was added, with
your variables missing. Check the spelling in _nwnode if you expected a match;
see nwattributes.)

. list _nwnode age office _nwinclude, clean

       _nwnode   age   office   _nwinc~e
  1.       Ben    30    south          1
  2.      Carl    40    south          1
  3.      Dora    31    north          1
  4.       Eve     .                   1
  5.      Anna    20    north          0

. nwcorrelate advice advice2
(note: networks advice and advice2 do not have the same node names; node i of
one is compared with node i of the other; see nwattributes.)

Network correlation
Network 1: advice
Network 2: advice2

-------------
 Correlation
-------------
   .11952286
-------------
```

Eve gets a new row with missing values, and Anna's row moves to the end with `_nwinclude` equal to 0. Her values are
kept.

Look at the note after `nwcorrelate`. The two networks have different people, so there is no common node order. Node
1 is compared with node 1, which is Anna in one wave and Ben in the other, and **the correlation means nothing**.
`nwqap` and `nwgenerate` print the same note; do not rely on every command to do so. Before comparing waves, give each
of them the same full set of people. Someone who is absent from a wave is then a node without ties, or is handled by
the composition options of the model you fit.

Switching back works the same way:

```stata
. nwsync advice, label

. list _nwnode age office _nwinclude, clean

       _nwnode   age   office   _nwinc~e
  1.      Anna    20    north          1
  2.       Ben    30    south          1
  3.      Carl    40    south          1
  4.      Dora    31    north          1
  5.       Eve     .                   0
```

The data can be in the node order of only one of the two networks at a time.

## If `_nwnode` is gone

Your data remember that they had node names. If `_nwnode` is deleted, renamed, emptied or left out by `keep`, a
command that needs the rows stops. It does not guess. Here the rows were sorted before the variable was dropped:

```stata
. sort age

. drop _nwnode

. capture noisily nwdegree advice
the node names of the data were removed (variable _nwnode is missing or
empty), so the rows cannot be matched to the nodes of network advice. Bring
the names back first:
    nwsync advice, id(varname) if a variable holds the node name of each row;
        this is also right after sorting
    nwsync advice, byposition only if row i is node i: the rows were not
        sorted, dropped or added since they were in node order
If neither applies, load your data again and merge them by node name; see
nwattributes##lost.
```

### Best: a variable with the names

The copy called `name`, made for the merge, still says who is who. `id()` matches rows to nodes by that variable, so
the order of the rows does not matter:

```stata
. nwsync advice, id(name)
(node names restored from variable name: 4 of 4 nodes found their row)

. list _nwnode age office, clean

       _nwnode   age   office
  1.      Anna    20    north
  2.       Ben    30    south
  3.      Carl    40    south
  4.      Dora    31    north
```

It refuses a name that appears in two rows, and tells you about values that match no node.

### Only for untouched rows: by position

If no variable holds the names, and the rows have **not** been sorted, dropped or added since they were in node order,
you can give the names back by position:

```stata
. drop _nwnode name

. nwsync advice, byposition
(node names of network advice given to the rows by position: row i is now node
i)

. list _nwnode age office, clean

       _nwnode   age   office
  1.      Anna    20    north
  2.       Ben    30    south
  3.      Carl    40    south
  4.      Dora    31    north
```

### The trap

`byposition` cannot check the order. This is the same command after `sort age`:

```stata
. sort age

. drop _nwnode name

. nwsync advice, byposition
(node names of network advice given to the rows by position: row i is now node
i)

. list _nwnode age office, clean

       _nwnode   age   office
  1.      Anna    20    north
  2.       Ben    30    south
  3.      Carl    31    north
  4.      Dora    40    south
```

No error, and wrong data: compare Carl and Dora with the file about people at the top. Carl is 40 and works in the
south office; here Carl has Dora's age and office. **If the rows may have moved and no variable names them, load your
data again and merge by name.**

## One row per node

If you copy rows, or load data with several rows per person, the rows cannot be matched:

```stata
. expand 2 if _nwnode == "Ben"
(1 observation created)

. capture noisily nwsync advice, label
node Ben of network advice is in more than one row of the data (variable
_nwnode), so the rows cannot be matched to the nodes. The data must have one
row per node: drop the extra rows, or reshape the data to wide form.
```

Keep one row per node. Reshape long data (several time points per person) to wide form before you attach them. Check
with `duplicates report _nwnode`, because not every command notices an extra row.

To remove a person, remove the node (`nwdropnodes`, `nwkeepnodes`, `nwsubset`). Dropping the row leaves the node in
the network, and it gets an empty row back at the next alignment.

## A matrix without names

A matrix declared without `labs()` has no names, so nwcommands makes them up: `n1`, `n2`, and so on. If your data
already hold variables, the rows get these names in the order they are in:

```stata
. nwclear

. clear

. input str6 person byte age

        person       age
  1. "Anna" 20
  2. "Ben"  30
  3. "Carl" 40
  4. end

. nwset, mat((0,1,0 \ 0,0,1 \ 1,0,0)) name(ring)
(note: the data had no node names, so the names of network ring are given to
the 3 rows in the order the rows have now: row i is taken to be node i. If
that is not so, load your data again and add them by node name; see
nwattributes.)

. list, clean

       person   age   _nwnode   _nwinc~e
  1.     Anna    20        n1          1
  2.      Ben    30        n2          1
  3.     Carl    40        n3          1
```

Read the note: it is correct only if row *i* of your data describes row *i* of the matrix. If you know the names, give
them with `labs()` and merge your attributes by name.

Made-up names are matched like any other names. Two random networks of the same size therefore share their nodes, and
a matrix without names matches a network whose nodes really are called `n1`, `n2`, and so on. (When the data already
hold the rows of a network of the same size, a matrix without names takes the names of those rows.) If your matrix
describes other nodes, name them.

## Check before you trust a result

1. `list _nwnode` followed by a few attributes: do the values belong to these people?
2. `nwname` *netname*, then `display "`r(labs)'"`: the node order of the network.
3. `duplicates report _nwnode`: one row per name.
4. `list _nwnode if _nwinclude == 0`: rows that are not in the current network. Misspelled names end up here.
5. Read the notes. They tell you when rows were matched by position or two networks have different nodes.

What nothing can catch: a name edited by hand inside `_nwnode`, such as two names swapped, and rows given to the
wrong names with `byposition`. Data written to a text file and read back also no longer count as data that had node
names.
