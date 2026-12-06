---
title: "nwwebuse"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Load network data over the web"
---

# `nwwebuse`

Load network data over the web

## Syntax

```stata
Load network data over the web
nwwebuse ["]filename["] [, nwclear]
Load a network from the networkdata collection (R package by David Schoch; no R needed)
nwwebuse name [, options]
nwwebuse networkdata list
nwwebuse networkdata describe name
nwwebuse networkdata name [, options] (for macaque, s50, sampson)
nwwebuse name, networkdata [options] (same)
Report URL from which datasets will be obtained
nwwebuse query
Specify URL from which network dataset will be obtained
nwwebuse set [http://]url[/]
Reset URL to default
nwwebuse set
```

## Description

`nwwebuse` *filename* loads the specified network dataset, obtaining it over the web and [sets all networks](nwset) in this dataset. By default, datasets are obtained from *https://nwcommands.org/examples*, a copy of the `data` folder of the nwcommands repository on GitHub. If the website cannot be reached, `nwwebuse` loads the same file from GitHub (*https://raw.githubusercontent.com/thomas-u-grund/nwcommands/main/data*).

Several [network datasets](netexample) are available from this source. If *filename* is specified without a suffix, `.dta` is assumed.

`nwwebuse` *name* also loads the network data sets of the R package *networkdata* by David Schoch (*https://github.com/schochastics/networkdata*), for example `nwwebuse karate` or `nwwebuse southern_women`: a name that nwcommands has no data set of, but the collection does, is loaded from the collection. The data are not part of nwcommands: `nwnetworkdata` downloads them from the author's repository the first time you ask for a data set and keeps them in a cache, and reads them with Stata alone (**no R is needed**; the option `withr` of `nwnetworkdata` converts with R and the package igraph instead). Every load prints which network was loaded and where the data come from. Cite the collection and the original source of each data set; see [nwnetworkdata](nwnetworkdata) and [nwcommands.org/datasets/schoch](https://nwcommands.org/datasets/schoch/). Options (for example `name()`, `element()`) are passed to `nwnetworkdata`.

The data sets of nwcommands come first: `macaque`, `s50` and `sampson` are in both and `nwwebuse sampson` loads the file of nwcommands; `nwwebuse networkdata sampson` (or `nwwebuse sampson, networkdata`) loads the collection's. The word `networkdata` is needed only for these three names and for the overview: `nwwebuse networkdata list` lists all data sets and `nwwebuse networkdata describe` *name* shows one; `nwwebuse networkdata` alone gives a short overview. The earlier spelling `schoch` is still accepted in place of `networkdata`. After `nwwebuse set`, names are looked up at your address only.

`nwwebuse` `query` reports the URL from which network datasets will be obtained.

`nwwebuse` `set` allows you to specify the URL to be used as the source for network datasets.

`nwwebuse` `set` without arguments resets the source to *https://nwcommands.org/examples*.

## Option

`nwclear` specifies that it is okay to replace all network data in memory, even though the current network data have not been saved to disk.

## Network types

The command works the same for every network type (see [nwnetworktypes](nwnetworktypes)).

## Examples

Report URL from which network datasets will be obtained

```stata
. nwwebuse query
```
Change URL from which datasets will be obtained

```stata
. nwwebuse set http://www.zzz.edu/users/~sue
```
Reset URL to the default

```stata
. nwwebuse set
```
Load the [Florentine network dataset](netexample) that is stored at https://nwcommands.org/examples

```stata
. nwwebuse florentine, nwclear
```
Equivalent to above command

```stata
. nwwebuse https://nwcommands.org/examples/florentine, nwclear
```

## Also see

- [nwuse](nwuse), [nwimport](nwimport), `webuse`

---

*nwcommands version 3.47.0, 6 December 2026* ([check your installed version](nwversion))
