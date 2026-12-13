---
title: "nwset"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Declare data to be network data"
---

# `nwset`

Declare data to be network data

## Syntax

```stata
Declare data to be network data
nwset varlist [, options ]
nwset
,
mat(matamatrix)
[ options ]
Declare a two-mode network from an edgelist of two id variables (see below)
nwset mode1id mode2id [tievalue] , twomode [ options ]
Declare a two-mode network from a Mata matrix or a wide affiliation-matrix varlist (see below)
nwset [varlist] , bipartite [mat(matamatrix)] [ options ]
Declare a temporal network from an edgelist (see below)
nwset fromid toid [tievalue] , time(varname) [ options ]
nwset fromid toid [tievalue] , interval(startvar endvar) [ options ]
nwset fromid toid , eventtime(varname) [ options ]
Display currently existing networks
nwset
Clear all networks (but keep Stata variables)
nwset, clear
Clear all networks and Stata variables
nwset, nwclear
```

| | |
|---|---|
| `edgelist` | Declare data in edgelist format |
| `bipartite` | Declare a two-mode network from a Mata matrix or a wide affiliation-matrix `varlist` (see [Declare a two-mode network](nwset) below) |
| `two:mode` | Declare a two-mode network from an edgelist of two (or three, for a valued network) id variables (see [Declare a two-mode network](nwset) below) |
| `mat(matamatrix)` | Declare a network directly from an existing Mata matrix (or a literal matrix expression) instead of `varlist`/an edgelist |
| `directed` | Force network to be directed |
| `undirected` | Force network to be undirected |
| `valued` | Force network to be treated as valued (tie strength, not just presence/absence) |
| `unvalued` | Force network to be treated as unvalued (binary) |
| `selfloop` | Allow self-loops (a tie from a node to itself); by default the diagonal is always blanked |
| `name`(*[newnetname](newnetname)*) | Name of the new network, a valid Stata name of at most 32 characters (see [netname](netname)); default = *network* |
| `replace` | Overwrite an existing network of the same name instead of auto-picking a different valid name with a warning |
| `overwrite` | Alias for `replace` |
| `nodenames(string)` | Set the network's own node identifiers directly (a Mata expression evaluating to a string or numeric vector), independent of `labs()` |
| `labs`(*lab1, lab2,...*) | Node labels |
| `labsfromvar(varname)` | Use information in varname as node labels |
| `vars(varlist)` | Save network node identifiers/labels from these existing Stata variables instead of generating new ones (the inverse of `xvars`); must have as many entries as there are nodes |
| `biprownames(varname)` | `bipartite` only: use this variable's own values as mode-1 row names instead of the default sequential numbering |
| `edgelabs(string)` | Edgelist declarations only: labels for the two (or three) id variables themselves, used in messages/output |
| `xvars` | Generate Stata variables for the network |
| `keeporiginal` | Generate variable *\_nodeoriginal* with original node id's (when setting from an edgelist) |
| `detail` | Accepted, but the list of networks is the same as without it (use [nwds](nwds) or [nwsummarize](nwsummarize) for details) |
| `nooutput` | Suppress the summary display normally printed after declaring a network |
| `clear` | Clear all networks (but keep Stata variables) |
| `nwclear` | Clear all networks and the Stata dataset (as [nwclear](nwclear)) |
| `dropvars` | Edge list declarations: allow unsaved variables that are not part of the edge list to be discarded (see [below](nwset)) |
| `time(varname)` | Declare a snapshot temporal network - each row's own time value (see [Declare a temporal network](nwset) below) |
| `interval(startvar endvar)` | Declare an interval temporal network - each row active for start<=t<end (see [Declare a temporal network](nwset) below) |
| `eventtime(varname)` | Declare an event temporal network - each row a timestamped event, not a persistent tie (see [Declare a temporal network](nwset) below) |

## Description

This command declares data to be network data (it is very similar to `xtset` or `stset`). When networks are [imported](nwimport) or [used](nwuse) or loaded from the [internet](nwwebuse) or created from an [edgelist](nwfromedge) or created by any other [network generator](nwtopical), **nwset** is automatically invoked. But one can also explicitly declare data to be network data.

Networks ultimately exist as objects in Mata. Once a network is declared one can interact with it from Stata by referring to its [netname](netname). In practice, this works just as if one would refer to a `varname` in other commands. The command sets a new network by assigning it an adjacency matrix. It can also be used to assign various meta-information to the network.

An adjacency matrix is a simple representation of a network. The adjaceny matrix *M* of a one-mode network has the dimensions *nodes* x *nodes*. The matrix cell *M\_ij* = 0 when there is no tie between nodes *i* and *j*. In binary networks, *M\_ij* = 1 when there is a network relationship between nodes *i* and *j*. However, networks can also be valued, i.e. *M\_ij* may take other values than 0 and 1 (for example 2, 0.3 or -1); in undirected networks *M\_ij = M\_ji*.

The valued flag is set when a network is created. For a matrix or variables given without a statement of intent the numbers decide, once, at creation: the network is valued when at least one tie has a value other than 0 and 1, so shares or probabilities between 0 and 1, a network whose ties all equal 2, and signed networks are valued; a network whose ties are all 1 is binary. Options `valued` and `unvalued` override this. A network created from an edgelist with a value variable ([nwfromedge](nwfromedge)) is valued, also if every value is 1. The flag is not worked out from the values again later: commands that change a network keep it (see [nwnetworktypes](nwnetworktypes)).

There are three ways to explicitly declare data to be network data:

**ul:1. Declare adjacency matrix from variables**

Declare the variables in `varlist` to represent the adjacency matrix of the network. In this case a `varlist` (var_1, var_2,..., var_z) needs to be given. Each variable is assumed to stand for one column in the adjacency matrix.

*M\_ij = var\_i[j]*

When there are more observations *n* than variables *z*, only the the first *z* observations of each variable are considered. When there are more variables than observations, then only the first *n* variables are considered as network data.

In this dummy example, we create 5 new variables v1-v5 and set a network from these variables. It creates an empty network (there are no ties).

```stata
. nwclear
. set obs 5
. forvalues i = 1/5 {
.     generate v`i' = 0
. }
. nwset v*
```
After that we can display the networks that have been set (see also [nwsummarize](nwsummarize) or [nwds](nwds))

```stata
. nwset, detail
--------------------------------------------------
 1) Current Network
--------------------------------------------------
   Network name: network
   Directed: true
   Nodes: 5
   Network id: 1
   Variables: v1 v2 v3 v4 v5
   Labels: v1 v2 v3 v4 v5
```
There is exactly one network. When neither **name()**, **vars()**, or **labs()** are specified, the command comes up with a suggestion to fill this meta-information.

**ul:2. Declare edgelist from variables**

In this case, the command interprets the variables `varlist` as egdelist (see [nwfromedge](nwfromedge)).

An edgelist or arclist is a set of two (or three in the case of a valued network) variables representing relations. Nodes are identified by entries in the cells.  For example, the data

```stata
   +---------------+
   |  fromid  toid |
   |---------------|
1. |  1       2    |
2. |  2       3    |
3. |  4       2    |
   +---------------+
```
stores information about three *ties* (1=>2), (2=>3) and (4=>2) among four unique network nodes. The variables defining the edges can also be `string` variables.

```stata
   +--------------------------+
   |  fromid    toid     value|
   |--------------------------|
1. |  Peter     Thomas   1    |
2. |  Tim       Peter    3    |
3. |  Mathilde  Thomas   2    |
   +--------------------------+
```
Here, there are also three relationships: (Peter => Thomas), (Tim => Peter) and (Mathilde => Thomas).

The following commands enter these data, declare them as network data and give the new network the name *mynet*:

```stata
. nwclear
. clear
. input str8 fromid str6 toid value
Peter    Thomas 1
Tim      Peter  3
Mathilde Thomas 2
. end
. nwset fromid toid value, name(mynet) edgelist
```
To keep a node without ties (an isolate), give it a row of its own with the other identifier missing (`""` for string identifiers, `.` for numeric ones): the node is created, the row adds no tie. A row with both identifiers missing is ignored. For example, the rows `Anna Sophie` and `Fion ""` make a network of three nodes with one tie, *Fion* an isolate.

Numeric identifiers become node labels *n* followed by the full number (identifier 10000001 gives *n10000001*); a string identifier is its own label.

**ul:3. Declare adjacency matrix from Mata matrix**

Set a network from a *nodes x nodes* Mata matrix that holds the adjacency matrix of the new network. The option **mat()** is specified with the name of an existing Mata matrix.

For example, this generates a Mata matrix:

```stata
. nwclear
. mata: net = (0,1,0,0\1,0,0,1\1,1,0,0\1,1,1,0)
. nwset, mat(net) name(network)
```
This also generates a network called *network*. When no **name()** for a network is specified, the command makes a valid suggestion (see [nwvalidate](nwvalidate)).

Now a network called *network* exists and we can interact with it. For example, we can get a summary of the network:

```stata
. nwsummarize network, mat
--------------------------------------------------
   Network name:  network
   Network id:  1
   Directed: true
   Nodes: 4
   Arcs: 8
   Minimum value:  0
   Maximum value:  1
   Density:  .6666666666666666
     1   2   3   4
  +-----------------+
1 |  0   1   0   0  |
2 |  1   0   0   1  |
3 |  1   1   0   0  |
4 |  1   1   1   0  |
  +-----------------+
```
**ul:4. Declare a two-mode network**

A two-mode (bipartite) network has two distinct sets of nodes ("modes"), with ties running only *between* the two sets, never within either one - e.g. people and the organisations they belong to. Two-mode status is stored directly on the network object itself (queryable via [nwsummarize](nwsummarize) or [nwname](nwname)'s own **r(mode2)**/**r(nodes1)**/**r(nodes2)** results), the same as directed/valued/selfloop status - there are two ways to declare one, matching the two input shapes **nwset** already supports for one-mode networks:

**twomode** - from an edgelist of two (or three, for a valued network) id variables, one row per tie, directly analogous to **edgelist** above. This is generally the more natural form when the data already looks like a list of affiliations:

```stata
. nwclear
. use "https://nwcommands.org/examples/institutions.dta", clear
. nwset person institution, twomode name(mynet)
```
This also automatically sets each mode's own human-readable description from the variable names used (*person*/*institution* here - see **r(mode1desc)**/**r(mode2desc)** in [nwname](nwname), [nwsummarize](nwsummarize)), and (if **xvars** is given) generates a *\_mode* variable holding each node's own mode ("1" for persons, "2" for institutions - see [nw2fromedge](nw2fromedge) for the full option set this delegates to internally, including **name()**/**xvars**/**keeporiginal**). The nodes of mode 1 (the first id variable) come first, in the sort order of their identifiers, followed by the nodes of mode 2, whatever the type of the identifiers (string ones included). **twomode** cannot be combined with **bipartite** - they declare two different input shapes (an edgelist of ties vs. a wide affiliation matrix, below) that cannot be told apart from a bare `varlist` alone, so combining them is rejected as an explicit error rather than guessed at.

Like any edgelist-based declaration (**edgelist** above included), **twomode** can only ever create nodes that actually appear in the edgelist - a node with zero ties (an isolate) is never created, silently, since an edgelist has no way to record it in the first place. Use [nwaddnodes](nwaddnodes)'s own **mode()** option afterward to add any isolates the source data itself could not represent (required, not optional, on a two-mode network - it never silently assumes which of the two modes an added isolate belongs to).

**bipartite** - from a Mata matrix, or from a `varlist` interpreted as a *wide* affiliation matrix (each named variable is one mode-1 node, each observation is one mode-2 node) - the two-mode analogue of the plain adjacency-matrix forms in sections 1 and 3 above:

```stata
. nwclear
. mata: net = (1,1,0\1,0,1\0,1,1)
. nwset, mat(net) bipartite name(mynet)
```
Here **net** is a 3 (mode 1) x 3 (mode 2) matrix - **bipartite** tells **nwset** the matrix's own columns are mode-1 nodes and its rows are mode-2 nodes, rather than treating it as an ordinary square one-mode adjacency matrix.

Ordinary **nw\*** commands inspect a network's own two-mode status and behave accordingly rather than requiring a separate command family for bipartite data - see each command's own help file for whether it has a native bipartite definition, works on the raw bipartite structure directly, requires an explicit projection (see [nw2project](nw2project) - **nwset** and the rest of the package never project automatically), or does not support two-mode data at all.

**The data in memory.** A declaration from an edge list (`edgelist`, `twomode`, `time()`, `interval()` or `eventtime()`) replaces the edge list in memory with the data of the nodes. When the data have unsaved changes and hold variables other than those of the edge list (the two node variables, the tie value and the times), `nwset` stops with error 4 and changes nothing. Save the data first, or give `dropvars` to discard those variables. Data that are saved on disk, or that hold only the variables of the edge list, are replaced without a message. [nwfromedge](nwfromedge) with option `noclear` keeps the data and adds the rows of the nodes.

- **ul:5. Declare a temporal network**

Time belongs to edges/ties, not to a separate network copy per timepoint. An edgelist can carry a temporal dimension via exactly one of three options - **time()**, **interval()**, or **eventtime()** - matching three distinct semantics that are never conflated:

- **time(\*timevar\*)**
- **snapshot** semantics: each row's own *timevar* value is the single instant that tie
- was recorded (e.g. a wave number). Ties from different waves live in the same network object, each
- carrying its own recorded time. A pair listed in several rows with different times is a tie observed at
- each of those times, so ties can come and go: a tie of waves 1 and 3 is present at wave 1, absent at
- wave 2 and present again at wave 3 (see [nwattime](nwattime)). A third variable gives the value of the tie at that time;
- of several rows of a pair at the same time the last one counts
- **interval(\*startvar endvar\*)**
- **interval** semantics: each row is active for *startvar* <= *t* < *endvar* - a
- missing *endvar* means the tie is still ongoing (open-ended). A pair may have several rows, one for
- each period in which the tie exists. A third variable gives the value of the tie in that period; where periods of a
- pair overlap, the one that starts last counts (of several with the same start, the one that ends last)
- **eventtime(\*eventtimevar\*)**
- **event** semantics: each row is a timestamped relational *event*, not a persistent
- tie - e.g. a message sent at a particular instant. Event data is never silently treated as an
- ordinary graph. Every event needs a sender, a receiver and a time: a row with a missing
- *eventtimevar*, sender or receiver is refused (error 416) and nothing is changed; drop such rows
- first. A third variable gives each event a value (`nwset sender receiver value, eventtime(t)`); it
- must be numeric and not missing. Without it every event has the value 1. The event models
- (`nwdynam`) add the value of an event to the tie between its sender and receiver, as the R
- package goldfish does with the *increment* of an event

For example, this declares a snapshot network from three waves of ties:

```stata
. nwclear
. clear
. input ego alter wave
1 2 1
2 3 1
1 3 2
3 1 3
. end
. nwset ego alter, time(wave) name(mynet)
```
A temporal network is otherwise a completely ordinary **nwset**-declared network - [nwsummarize](nwsummarize) shows its temporal metadata, and [nwattime](nwattime) produces an ordinary static network containing only the ties active at a given timepoint, usable with any **nw\*** command exactly like any other network.

**time()**/**interval()**/**eventtime()** CAN be combined with **twomode** in the same call - a two-mode temporal network, declared exactly like an ordinary **twomode** edgelist with a temporal option added:

```stata
. nwclear
. clear
. input str5 person str6 organisation wave
Anna  Choir  1
Ben   Choir  1
Anna  Chess  2
. end
. nwset person organisation, twomode time(wave) name(mynet)
```
**Saving, loading, importing and exporting.** [nwsave](nwsave), [nwuse](nwuse) and [nwwebuse](nwwebuse) keep a temporal network with all its times, its type and the names of its time variables, exactly. [nwexport](nwexport) with `type(edgelist)` writes one row per event (observation, interval) with the times, and [nwimport](nwimport) with the type option `eventtime`, `time` or `interval` reads such a list back; the other export formats cannot hold times and refuse unless `aggregate` is given. [nwtoedge](nwtoedge) with `time` lists the events as a data set. [nwduplicate](nwduplicate), [nwdropnodes](nwdropnodes), [nwkeepnodes](nwkeepnodes) and [nwsubset](nwsubset) keep the times of the nodes that remain. [nwload](nwload) and [nwsync](nwsync) work on the aggregated ties. A command that derives a new network from the ties of a temporal network ([nwsym](nwsym), [nwtranspose](nwtranspose), [nwdichotomize](nwdichotomize) and the like) gives a network that is not temporal; [nwattime](nwattime) gives the static network at a time.

**bipartite**'s own wide-affiliation-matrix shape (one variable per mode-1 node, one row per mode-2 node) has no natural per-row time value to attach, so it remains explicitly unsupported with any temporal option - use **twomode**'s edgelist shape instead. This is deliberate groundwork only, per the package's own stated scope: no full temporal-network modelling subsystem (dynamic centrality, relational-event models, temporal ERGMs) is implemented or attempted here.

## Remarks

The command **nwset** without a `varlist` or **mat()** option gives a list of all networks that do currently exist in memory. A similar overview is provided by [nwds](nwds) (which is very similar to `ds`).

Although not really needed, networks can be represented with Stata variables (see [nwload](nwload)). For this purpose, each network holds some meta-information about which Stata variables should be created when a network is loaded in such a way. This meta-information can be set wit option **vars()**. When specified, it needs to have as many entries as there are nodes in the network. When not specified, the program automatically makes a suggestion for variable names.

By default, network generators (including `nwset` itself) only produce a network object - they do NOT load a network as Stata variables (see [nwload](nwload)). Many network generators allow the option **xvars**, which ADDITIONALLY loads the new network as Stata variables right away (equivalent to following the generator with a separate [nwload](nwload) call). Leaving **xvars** unspecified keeps Stata's own variable budget free when one deals with many or large networks - all commands that require a [netname](netname) still work even when no Stata variables for that network exist at all, or after  **drop \_all**. This also means that one can still deal with larger networks even when using **Small Stata**.

Each node in a network also has a node label. This is a unique name for each node. This meta-information can be set with option **labs()**. As before, there need to be as many entries as there are nodes in the network; with fewer, the remaining nodes get default names (*n**i* for node *i*; a default name that is already one of the given labels is replaced by the next unused *n**k* above the number of nodes), and extra entries are ignored (a note says so). Labels must be unique: **nwset** stops with error 198 and names the repeated label, because commands look nodes up by label. When not specified, the program automatically labels nodes according the variables that have been set.

The rows of the dataset hold the nodes' attributes, in the node order of the networks in memory (variable **\_nwnode** holds the node labels). A network declared with **mat()** and without labels is aligned with these rows: if it has *N* nodes and rows 1 to *N* are in the node order of a network in memory, node *i* of the matrix is observation *i* and gets its label. Otherwise its nodes are labelled n1, n2, .... A new network whose labels (**labs()**, **labsfromvar()**, **nodenames()**) list the nodes already in such rows in another order is reordered into the row order of the data (ties unchanged), so declaring it does not re-sort the rows under the other networks. Only a network over a different set of nodes re-sorts (and extends) the data; commands that read node attributes of an earlier network, such as `nwsaom` and `nwergm`, then sort the rows back into that network's node order (see [_nwdatasync](_nwdatasync)).

Whenever a network is set with **nwset**, it is also made the [current network](nwcurrent). The current network is always the network that has been most recently loaded or generated. Many nwcommands allow that a [netname](netname) or a [netlist](netlist) is optional. In case no network is given, all nwcommands generally refer to the current network.

Programmers can use **nwset** to write their own import routines  (see also [nwimport](nwimport)) for different network file formats that are not natively supported by the **nwcommands**.All you need to do is transform your data either in an adjacency list or an edgelist represented by Stata variables.

## Network types

**Directed:** `directed` / `undirected`. **Valued:** `valued` / `unvalued`. **Two-mode:** yes - `twomode` (edge list) and `bipartite` (rectangular matrix) declare the network and the sizes of the modes. **Signed:** negative values are stored as they are. See [nwnetworktypes](nwnetworktypes).

## Limits

Options `time()` and `interval()` keep the times as a list with one entry per row of the data (pair and time, or pair, start and end), not as *n*-by-*n* matrices, which would hold only one time per pair and take 80 GB each at 100,000 nodes.

## Stored results

`nwset` without a `varlist` or **mat()** (the list of networks) stores the following in **r()**:

- **Scalars**
- **r(networks)** --- number of networks in memory

- **Macros**
- **r(nets)** --- names of the networks in memory

## Also see

- [nwattributes](nwattributes) (node attributes and the node order), [nodeid](nodeid), [nwname](nwname), [nwds](nwds), [nwload](nwload), [nwvalidate](nwvalidate), [nwsummarize](nwsummarize), [nw2fromedge](nw2fromedge), [nw2project](nw2project) ([nwproject](nwproject)),
- [nwattime](nwattime), [feasible network sizes](nwintro)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
