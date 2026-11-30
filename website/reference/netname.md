---
title: "netname"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Name of an existing network"
---

# `netname`

Name of an existing network

## Description

A *netname* is one network name, such as

- `x`
- `mynet`
- `flobusiness`
- `flomarriage`
- `friendship`
- `friendship_wave2`
- `_advice`
- `_1994`

Network names may be 1 to 32 characters long and must start with `a`-`z`, `A`-`Z`, or `_`, and the remaining characters may be `a`-`z`, `A`-`Z`, `_`, or `0`-`9`. A name that breaks these rules (for example one of 33 characters) is refused with error 198 by every command that creates or renames a network.

When we use the term netname, we usually mean an existing netname -- a network that already exists in Stata, i.e. it has been setted by * [nwset](nwset)*, loaded or created by a network generator (see [[NW-1.2] Generators](nwtopical)). The alternative would be a *[newnetname](newnetname)*.

When referring to an existing netname, we can abbreviate. We can use a * [netlist](netlist)* notation, which is similar to the *`varlist`* notation, but it must identify one network:

- pin
- `flob*` might uniquely identify `flobusiness`

- pin
- `friend*2` might uniquely identify
- `friendship_wave2`.

In the netlist notation, `*` means that zero or more characters go here. Netnames are often specified inside options and then usually the netlist notation is allowed.

A list of all currently available networks is returned by * [nwset](nwset)*.

For most network commands a netname is optional. When no netname is explicitly specified the most current network is used. To find out which network is the current network and to change the current network use * [nwcurrent](nwcurrent)*. Furthermore, * [nwload](nwload)* also changes the current network.

On how commands name their results (`name()`, `generate()`, `replace`) and on loading data, see [nwoptions](nwoptions).

## Examples

```stata
. nwwebuse florentine, nwclear
. nwset
. nwdegree flobusiness, generate(deg)
. nwcomponents *marriage, generate(comp)
```

---

*nwcommands version 3.42.0, 30 November 2026* ([check your installed version](nwversion))
