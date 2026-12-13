---
title: "nwoptions"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Options that many commands share"
---

# `nwoptions`

Options that many commands share

## Description

Two kinds of results can come out of a command: networks, which `nwcommands` keeps beside the data, and variables, which are part of the data. Two options say what each is called:

- `generate()` names new **variables**.
- `name()` names a new **network** (in commands that draw, a new **graph**, as in Stata).

The help file of each command says which of these options it takes, and what it does when something differs from this page.

## generate()

Measures such as [nwdegree](nwdegree), [nwbetween](nwbetween), or [nwcommunity](nwcommunity) store one value for each node in Stata variables. `generate()` names these variables. When a command returns several variables, give one name for each, or leave the option out to get the default names. Most commands stop when a variable of that name exists, unless `replace` is given; where a command overwrites its variables without asking, its help file says so. ([nwbalance](nwbalance) overwrites the variables under its default names; the ones you name in `generate()` are protected.)

## name()

**Commands that create networks**, such as [nwset](nwset), [nwimport](nwimport), [nwrandom](nwrandom), or [nwreach](nwreach), name the new network with `name()`. Without it the network gets the command's default name.

**Commands that change a network** change the network itself when `name()` is not given, in the way `recode` changes a variable. With `name()` the result is a new network, and the original stays as it was:

- [nwaddnodes](nwaddnodes), [nwcollapse](nwcollapse), [nwdichotomize](nwdichotomize), [nwdropnodes](nwdropnodes), [nwkeepnodes](nwkeepnodes), [nwrecode](nwrecode),
- [nwsym](nwsym) ([nwsymmetrize](nwsymmetrize)), [nwtranspose](nwtranspose)

- For example, with a network *friends* whose ties have the values 0 to 5:

```stata
. nwclear
. mata: M = floor(6 :* runiform(8, 8))
. mata: _diag(M, 0)
. nwset, mat(M) name(friends) directed
. nwrecode friends (2/5 = 1)              changes friends
. nwrecode friends (2/5 = 1), name(any)    leaves friends, makes any
```

[nwsubset](nwsubset) and [nwduplicate](nwduplicate) always make a new network. [nwpermute](nwpermute) needs `name()` or `replace`. For the commands of the first list, `replace` without `name()` is accepted: the network is changed in place. In [nwpath](nwpath), `name()` is the stem of the names of the networks that show the paths.

**The older spelling.** `nwaddnodes`, `nwbackbone`, `nwcollapse`, `nwdichotomize`, `nwdropnodes`, `nwkeepnodes`, `nwpath`, `nwpermute`, `nwrecode`, `nwsym`, and `nwtranspose` used `generate()` for the name of a new network. This spelling still works, so existing do-files do not have to be changed. Give one of the two, not both.

## Default names

Without `name()` a new network gets the default name of the command, such as *random*, *\_reach* or *backbone*. When that name is taken, the command takes the next free one, such as *random\_1*, and what is in memory stays; with `replace` it overwrites the default name. There are two exceptions: [nwgeodesic](nwgeodesic) and the node correlations of [nwcorrelate](nwcorrelate) always write their results to *\_geodesic* and *\_corr* (with `noreplace`, [nwgeodesic](nwgeodesic) stops instead).

Only a name that matches in full counts as taken or is overwritten. A network that you refer to may be abbreviated, as a variable in Stata: with only *friends2014* in memory, `nwsummarize friends` and `nwdrop friends` act on it. A command that makes a network *friends* leaves *friends2014* alone.

## replace

`replace` allows a command to overwrite something that exists: the network named in `name()`, or the variables named in `generate()`. When a name that you give to a network is in use, the command stops and changes nothing: add `replace`, or choose another name. A name that you type is never changed to another one. (Default names are described above; with `ntimes()` the next free numbers are taken.) Renaming with [nwrename](nwrename) needs a free name. Some commands that create networks have also used `nwreplace`, which still works.

Where `replace` appears inside `saving()`, `save()`, or `export()`, it refers to a file, as in Stata.

## Loading data: nwclear, nwappend, clear, force

[nwuse](nwuse), [nwwebuse](nwwebuse), and [nwimport](nwimport) bring networks into memory together with data about their nodes. When something is already in memory that would be lost, they stop and ask for one of these options:

| Option | What it does |
|:---|:---|
| `nwclear` | remove the networks and the data in memory, then load |
| `nwappend` | keep what is in memory and add the new networks |
| `clear` | load and discard what is in memory, as `nwclear` does |
| `force` | (`nwuse` and `nwwebuse`, with `nwappend`) when a network being added has the name of one in memory, give the new one another name |

In [nwset](nwset) and [nw2set](nw2set), which create a network from what is already in memory, the words mean something narrower: `clear` removes the existing networks and keeps the data, and `nwclear` removes both.

[nwclear](nwclear) is also a command: it removes all networks and all data. Stata's own `clear` removes the data but **not** the networks. (Likewise, [nwappend](nwappend) is also a command of its own, which appends a network dataset.)

## xvars

Many commands that create or change networks take `xvars`, which also writes the new network into Stata variables (see [nwload](nwload)).

## Also see

[netname](netname), [netlist](netlist), [nwdrop](nwdrop), [nwrename](nwrename), [nwduplicate](nwduplicate), [nwsubset](nwsubset)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
