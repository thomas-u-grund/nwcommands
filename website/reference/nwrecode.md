---
title: "nwrecode"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Recode a network"
---

# `nwrecode`

Recode a network

## Syntax

```stata
nwrecode [netlist] (rule) 
[(rule) ...]
[, name(newnetlist) replace prefix(str) test]
where the most common forms for rule are
+----------------+-------------+---------------------------+
| rule           | Example     | Meaning                   |
|----------------+-------------+---------------------------|
| # = #          | 3 = 1       | 3 recoded to 1            |
| # # = #        | 2 . = 9     | 2 and . recoded to 9      |
| #/# = #        | 1/5 = 4     | 1 through 5 recoded to 4  |
| nonm:issing = # | nonmiss = 8 | all other nonmissing to 8 |
| mis:sing = #    | miss = 9    | all other missings to 9   | 
| else  = #      | else = 44   | all other to 44           |
+----------------+-------------+---------------------------+
The keyword rules missing, nonmissing, and else must be the
last rules specified.  else may not be combined with missing or 
nonmissing.
```

## Description

`nwrecode` changes the dyad values of networks according to the specified rules. It works almost exactly as `recode`, but for networks. Dyad values that do not meet any of the conditions of the rules are left unchanged, unless an *otherwise* rule is specified. Rules are matched against the exact tie value; a value stored with float precision only (a network made from a float variable) is matched as typed, so `(0.1=5)` changes it.

`min` and `max` provide a convenient way to refer to the minimum and maximum for each dyad value in [netlist](netlist) and may be used in both the from-value and the to-value parts of the specification.

**Common recipe: dichotomizing at a single cutoff.** A frequent special case is turning a valued network binary at one threshold - values at or above the cutoff become 1, everything else becomes 0. The first lines make a small valued network *trade*:

```stata
. nwclear
. mata: M = (0,150,40 \ 90,0,220 \ 60,30,0)
. nwset, mat(M) name(trade) directed labs(A,B,C)
. nwrecode trade (100/max=1) (min/max=0)
```
For exactly this case, [nwdichotomize](nwdichotomize) is a thin, more directly discoverable wrapper around the same rule shown above: `nwdichotomize trade, threshold(100)`. Reach for `nwrecode` directly whenever you need something [nwdichotomize](nwdichotomize) does not offer - multiple bands, an *otherwise* rule, or `missing`/`nonmissing` handling.

## Options

- dlgtab:Options

`name`(*[newnetlist](newnetname)*) specifies the names of the network(s) that will contain the transformed dyads. A name that is in use is an error: add `replace` to overwrite that network, or choose another name. The same holds for the names made with `prefix()`. `generate()` and `into()` are older spellings of `name()` (see [nwoptions](nwoptions)).

If `name()` is not specified, the input networks are overwritten. Overwriting networks is dangerous (you cannot undo changes), so we strongly recommend specifying `name()`.

`prefix(str)` specifies that the recoded networks be returned in new networks formed by prefixing the names of the original networks with *str*.

`test` specifies that Stata test whether rules are ever invoked or that rules overlap; for example, `(1/5=1) (3=2)`.

## Network types

**Directed:** yes. **Valued:** the command recodes the tie values by a rule. **Two-mode:** yes - the flag, the modes and the level labels are kept. **Signed:** negative values are recoded like any value. See [nwnetworktypes](nwnetworktypes).

## Limits

The recode is applied to the distinct tie values and then to the stored ties, so the time depends on the number of ties. A rule that gives the empty dyads a value, or turns ties into missing values, recodes the whole matrix (guarded at 20,000 nodes).

## Examples

**Setup**

```stata
. nwwebuse gang, nwclear
```
List the network adjacency matrix

```stata
. nwsummarize gang, mat
```
For *gang*, change 1 to 5, leave all other values unchanged, and store the results in `nx`

```stata
. nwrecode gang (1 = 5), name(nx)
```
List the network adjacency matrix

```stata
. nwsummarize gang nx, mat
```
For *gang*, swap 1 and 2, and store the results in `nx1`

```stata
. nwrecode gang (1 = 2) (2 = 1), name(nx1)
```
List the network adjacency matrix

```stata
. nwsummarize gang nx1, mat
```
For *gang*, collapse 1 and 2 into 1, change 3 through 4 to 2, and store the results in `nx2`

```stata
. nwrecode gang (1 2 = 1) (3/4 = 2), name(nx2)
```
List the network adjacency matrix

```stata
. nwsummarize gang nx2, mat
```
For *glasgow1*, *glasgow2*, and *glasgow3*, change dyad values 1 to 99 and store the transformed networks in *new\_glasgow1*, *new\_glasgow2*, and *new\_glasgow3*.

```stata
. nwwebuse glasgow, nwclear
. nwrecode glasgow1-glasgow3 (1=99), prefix(new) test
```
List the network adjacency matrices

```stata
. nwsummarize glasgow1-glasgow3 newglasgow1-newglasgow3, mat
```

## Also see

- [nwreplace](nwreplace), `recode`, [nwdichotomize](nwdichotomize) (a thin wrapper around this command for the common single-cutoff case)

---

*nwcommands version 3.64.1, 26 December 2026* ([check your installed version](nwversion))
