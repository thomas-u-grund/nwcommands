---
title: "nwattributes"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Node attributes: how the rows of the data belong to the nodes"
---

# `nwattributes`

Node attributes: how the rows of the data belong to the nodes

## Contents

- [The rule](nwattributes)
- [The node order of a network](nwattributes)
- [The variable _nwnode](nwattributes)
- [Adding attributes by node name](nwattributes)
- [After sort and merge](nwattributes)
- [When _nwnode was removed](nwattributes)
- [Several networks](nwattributes)
- [Adding and removing nodes](nwattributes)
- [Missing values](nwattributes)
- [Messages and what to do](nwattributes)
- [How to check](nwattributes)

## The rule

A network stores its ties and the names of its nodes. It does not store attributes of the nodes. Attributes are ordinary Stata variables in the data in memory, and

- **row 1 of the data belongs to node 1 of the network, row 2 to node 2, and so on.**

A command such as `nwassortativity friends, attribute(age)` takes the *i*th value of `age` as the age of node *i*. The variable `_nwnode` holds the name of each row's node. It is what ties a row to its node when the rows have moved.

## The node order of a network

The node order is set when the network is declared.

- **Declared from** --- Node order

- **an edge list** --- the node names in ascending order: alphabetical for text IDs, by value for numeric IDs (1, 2, 10; the nodes are then named n1, n2, n10). The order of the rows of the edge list does not matter
- **a matrix with `labs()`** --- the order of `labs()`, unless the rule below applies
- **a matrix without names** --- the order of the matrix. The nodes are named n1, n2, ...; when data in memory already hold the rows of another network, the node names of those rows are used

**The same node name means the same node.** Networks with the same node names are taken to describe the same nodes, in different relations or at different times, so that one set of attributes belongs to all of them.

**Networks with the same node names therefore share one node order.** When a network is declared, imported or loaded and its node names are the names of a network already in memory, listed in another order, the new network is given the order of the one in memory. Its ties stay between the same names, and a note says so:

- txt:(note: network two has the same node names as network one in another order; its nodes are listed in the order of one)

This is what makes commands that combine two networks, such as [nwqap](nwqap), [nwcorrelate](nwcorrelate), [nwgenerate](nwgenerate) and [nwreplace](nwreplace), and the covariate networks and waves of the model packages, compare the same pair of people. The order that was listed in `labs()` or in a file is then not kept.

For two-mode networks the same holds when every name also belongs to the same mode in both networks (mode 1 stays first).

**This also holds for the names n1, n2, ...** that [nwset](nwset) makes up for a matrix without names, and that [nwrandom](nwrandom) and other generators give their nodes. Any number of random networks therefore match each other, and a matrix without names matches a network whose nodes are called n1, n2, ...: row *i* of the matrix is the node called n*i*, wherever that name stands in the order. A matrix whose rows are other nodes must be given their names with `labs()`. (When the data in memory hold the rows of a network of the same size, a matrix without names takes the names of those rows instead: row *i* of the matrix is row *i* of the data.)

Rows of the data that have no node names yet, one per node, belong to the nodes in the order in which the network is declared, also when the network is then reordered: they get their names first.

When two networks of the same size have *different* node names, there is nothing to match by: node *i* of one is compared with node *i* of the other. [nwqap](nwqap), [nwcorrelate](nwcorrelate) (with two networks) and [nwgenerate](nwgenerate) (with two or more networks in an expression) then say so in a note. Other commands may not. A name spelled differently in one network (`Anna` and `anna`) makes the names different.

## The variable _nwnode

**Do not rename, delete or edit \_nwnode.** If a `merge` needs the node names under another name, make a copy: `generate name = _nwnode`.

Without `_nwnode`, nothing shows which node a row belongs to; see [nwattributes](nwattributes).

## Adding attributes by node name

Declare the network first, then merge the attributes by name. The example first saves the ages, one row per person with the variables `name` and `age`, in a temporary file. With your own data, use your file instead.

- `. nwclear`
- `. clear`
- `. input str4 name age`
- Anna 21
- Ben 24
- Carl 19
- `. end`
- `. tempfile ages`
- `. save `ages'`
- `. clear`
- `. input str4 ego str4 alter`
- Carl Anna
- Anna Ben
- Ben Anna
- `. end`
- `. nwset ego alter, edgelist directed name(club)`
- `. generate name = _nwnode`
- `. merge 1:1 name using `ages', nogenerate`
- `. nwsync club, label`

`merge` changes the order of the rows; `nwsync club, label` puts them back into the node order. After `nwset ..., edgelist` the variables of the edge list are no longer in memory, so save them first if you need them. The names must match exactly, including capital letters and blanks.

Attributes that are already in memory in node order can be declared with a matrix: row *i* is taken to be node *i*, whatever other variables say. If your data have their own name variable, do not rely on it; declare the network and then merge by name as above.

## After sort and merge

`sort`, `gsort`, `bysort` and `merge` move rows. To put them back into node order, type

- `. nwsync` *netname*`, label`

Each row keeps its values. Without the option `label`, [nwsync](nwsync) does not align the rows.

Commands of the package that use a node attribute or create one put the rows into node order themselves before they read or write. **A network command can therefore change the order of your data.** Some say so: txt:(data sorted into the node order of network club). Stata commands know nothing of the network: `regress` uses the rows as they are, which is right as long as each row holds the variables of one node, in any order.

## When _nwnode was removed

The data remember that they had node names. If `_nwnode` is then deleted, renamed, emptied or left out by `keep`, the names are **not** given back by position, because the rows may have moved. A command that needs the rows stops with an error and changes nothing. Declaring a network still works; its rows are not named, and a note says so. Bring the names back with [nwsync](nwsync):

- **Your situation** --- Command

- **a variable holds the node name of each row (for example after `rename _nwnode name`)** --- `nwsync` *netname*`, id(`*varname*`)`; the safe choice, also after sorting
- **no such variable, and the rows were not sorted, dropped or added since they were in node order** --- `nwsync` *netname*`, byposition`
- **neither** --- load the data again and `merge` them by node name

`byposition` cannot check the order of the rows. If they were sorted, it puts attributes on the wrong nodes without any sign of it.

`clear` and `drop _all` end the old data: what is loaded afterwards is new data. **Data that never had node names are named by position**, row *i* for node *i*, with a note (see below). The same applies to data that lost this memory, for example after they were exported to a text file and read again, and to a data set saved by an earlier version of the package if `_nwnode` is removed before any network command used it.

## Several networks

Networks on the same nodes share one node order, so one data set serves all of them. This is the case to aim for with several relations among the same people, or several waves of a panel: use the same names, spelled the same way, for every one.

Networks on different nodes can both be in memory, but the data can be in the node order of only one of them at a time. Rows are matched by name when you switch (`nwsync` *netname*`, label`); rows of other nodes are kept at the end, and the variable `_nwinclude` is 0 for them.

Some commands stop with an error when the networks they combine do not list the same nodes in the same order, such as [nwdiffuse](nwdiffuse) with several networks. Do not rely on this: other commands compare node by node without a word.

## Adding and removing nodes

Remove nodes from the network, not from the data: [nwdropnodes](nwdropnodes), [nwkeepnodes](nwkeepnodes) or [nwsubset](nwsubset). Dropping rows with `drop` or `keep` leaves the network unchanged; at the next alignment the nodes get their rows back, with their names and missing attributes. Rows whose name is no node of the network are moved to the end and are not used.

## Missing values

**A tie that is unknown is not the same as no tie.** Enter it as a missing value in the matrix, or as a missing tie value in an edge list. A pair that is simply absent from an edge list is a 0, also when the reason is that a person did not answer. How a command then treats a missing tie differs: many count it as no tie and say so (txt:(3 missing ties treated as 0)), [nwsummarize](nwsummarize) leaves it out of the density, [nwqap](nwqap) leaves the pair out, and the model packages have their own rules; see the help of the command.

**A missing node attribute** is a missing value (or an empty string) in its variable. Commands do not treat two unknown values as equal. [nwexpand](nwexpand) counts a pair with an unknown value as "not the same" in `mode(same)`, or as a missing tie with its option `keepmissing` (in the other modes it is always missing). [nwqap](nwqap) leaves those pairs out, and [nwassortativity](nwassortativity), [nwmixing](nwmixing), [nwtabulate](nwtabulate) and [nwcontext](nwcontext) leave out the ties that point to or from a node without a value. Each of them says how many. [nwmodularity](nwmodularity) stops, because every node needs a group. [nwhomophily](nwhomophily) puts a node without a value in no group. Other commands have their own rules.

Leaving values out does not repair them. Report how much is missing, and think about why: the results are only trustworthy if what is missing does not depend on the unknown values themselves.

## Messages and what to do

txt:node X of network Y is in more than one row of the data (error). The data have two or more rows with the name of one node, for example long panel data. The rows cannot be matched. Keep one row per node, or `reshape` the data to wide form.

txt:the node names of the data were removed (variable _nwnode is missing or empty) (error, or a note when a network is declared). See [nwattributes](nwattributes).

txt:the data had no node names, so the names of network Y are given to the rows in the order the rows have now (note). Row *i* is taken to be node *i*. If the rows are in that order, nothing needs to be done. Otherwise load the data again and merge them by name. The note appears when the data hold variables of your own. This includes a matrix declared without names, whose rows are taken to be n1, n2, ... in the order of the matrix. Commands that generate a network, such as [nwrandom](nwrandom), say nothing, and neither does [nwset](nwset) when it takes the names from the data.

txt:N nodes of network Y had no row in the data; rows were added, with your variables missing (note). Some rows matched and some nodes found none. Look for names that are spelled differently, with `list _nwnode if _nwinclude == 0`, or for rows that were dropped. The note appears when at least half of the nodes found their rows; when fewer did, the data are taken to describe other nodes.

txt:networks A and B do not have the same node names (note). Node *i* of A is compared with node *i* of B. If both describe the same people, check the spelling of the names with `nwname`.

txt:networks A and B have node names in common but list them in another order (note). Node *i* of A is compared with node *i* of B, not name with name. This happens when two two-mode networks put a name in different modes, and can happen after [nwreplacemat](nwreplacemat) gives a network other names.

## How to check

The node order of a network is in `r(labs)` after `nwname` *netname*:

- `. nwname club`
- `. display "`r(labs)'"`

and the rows of the data are listed with

- `. list _nwnode age`

## Also see

- [nwset](nwset), [nwsync](nwsync), [nwname](nwname), [nwnoderename](nwnoderename), [nwkeepnodes](nwkeepnodes), [nwdropnodes](nwdropnodes), [nwsubset](nwsubset)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
