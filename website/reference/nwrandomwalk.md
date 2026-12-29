---
title: "nwrandomwalk"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Random-walk hitting times and the Kemeny constant"
---

# `nwrandomwalk`

Random-walk hitting times and the Kemeny constant

## Syntax

```stata
nwrandomwalk
[netname]
,
target(nodename)
gen:erate(newvarname)
[replace
silent
bin:ary
one:mode
sym:metrize]
nwrandomwalk
[netname]
,
kem:eny
[silent
bin:ary
one:mode
sym:metrize
force]
```

| | |
|---|---|
| `kem:eny` | The Kemeny constant of the network instead of hitting times to one node |
| `target(nodename)` | The node every hitting time is measured TO |
| `gen:erate(newvarname)` | **Required.** Name of the Stata variable that stores each node's own mean hitting time to `target()` |
| `replace` | Replace existing variable |
| `silent` | Suppress display of results |
| `bin:ary` | Ignore the tie values of a valued network (by default they are used) |
| `sym:metrize` | On a directed network, walk on the symmetrized network (the larger of the two directions of a tie) instead of along the direction of the ties |
| `one:mode` | Two-mode network: read the bipartite graph as a one-mode graph (a two-mode network is refused without it, error 6088) |

## Description

`nwrandomwalk` computes the mean hitting time from every node to `target()`: the EXPECTED number of steps a simple random walk (at each step, move to a uniformly-random NEIGHBOR of the current node) starting at that node takes to first reach `target()`. `target()` itself always gets 0.

A classical random-walk characterization of network structure, closely related to effective resistance/commute time in the electrical-network analogy of a graph, and genuinely different from ordinary geodesic distance ([nwgeodesic](nwgeodesic)): an unweighted random walk routinely takes far more steps than the shortest path, especially through a low-degree "bottleneck" node it is unlikely to choose directly - the whole reason hitting time is its own separate, informative quantity rather than just a scaled version of geodesic distance.

Solved EXACTLY via the standard linear system this quantity satisfies (not simulated, and not subject to any Monte Carlo noise): for every node i other than the target, its own hitting time equals 1 plus the average of its own neighbors' hitting times; the target's own hitting time is fixed at 0. A missing tie value counts as no tie. In an undirected (or symmetrized) network with several components, the hitting time is missing for the nodes outside the component of the target. The same "solve directly, do not simulate" discipline [nwkatz](nwkatz)'s own walk-counting Katz centrality already established for an analogous exact random-walk quantity.

## Network types

**Directed:** the walk follows the direction of the ties, as `igraph::random_walk(mode = "out")` does; the hitting time is missing for a node from which the target is not reached with certainty (it can run into a node without outgoing ties or into a part of the network from which the target cannot be reached), and up to 2,000 nodes the dense system is used (the memory guard refuses what would not fit, error 484), above that the system is solved on the stored ties; `sym` symmetrizes first; the output says which was done. **Valued:** the walk steps with probability w_ij / s_i by default; `binary` ignores the values. **Two-mode:** not supported (error 6088); `onemode` uses the bipartite graph read as a one-mode network. **Signed:** not checked. See [nwnetworktypes](nwnetworktypes).

## Kemeny constant

The Kemeny constant (Kemeny and Snell 1960) is the expected number of steps of the random walk to a target drawn from its long-run (stationary) distribution. It is the same for every starting node and summarizes how quickly a walk gets around the whole network: the smaller, the better connected. `kemeny` computes it from the fundamental matrix of the walk (the sum of 1/(1 - eigenvalue) over the eigenvalues of the transition matrix other than 1) and stores it in **r(kemeny)**; it agrees with NetworkX `kemeny_constant`. The network must be connected, or, when directed and not symmetrized, strongly connected (error 498). Tie values give the step probabilities unless `binary`; self-loops are ignored. It takes a dense matrix; 2,000 nodes take TIMEKEM.

## Limits

Up to 1,500 nodes the hitting times come from the dense linear system (LU decomposition). Above that the system, which is symmetric and positive definite for the walk on an undirected or symmetrized network, is solved by conjugate gradients on the stored ties (relative residual 1e-13; the result agrees with the dense solution to better than 1e-13 relative, and the dense route is still the fallback if the iteration does not converge). The walk along the direction of the ties on a directed network is not symmetric: up to 2,000 nodes it is solved by the dense LU decomposition, above that by BiCGStab on the stored ties (relative residual 1e-12; no matrix of the size of the network, so 100,000 nodes with 40 ties per node take about 5 seconds; the result agrees with the dense solution to about 1e-14, and the command stops with r(430) if the iteration does not converge).

## Examples

```stata
. nwwebuse florentine, nwclear
. nwdropnodes flomarriage, nodes(pucci)
. nwrandomwalk flomarriage, target(medici) generate(_hitting)
. gsort _hitting
. list _nwnode _hitting in 1/5
. nwrandomwalk flomarriage, kemeny
```

## Stored results

- **Scalars**
- **r(kemeny)** --- Kemeny constant (with `kemeny`)

- **Macros**
- **r(target)** --- the target node requested
- **r(generate)** --- name of the generated hitting-time variable
- **r(directed)** --- **"true"** (directed network walked as it is), **"symmetrized"** (with `symmetrize`) or **"false"** (undirected)

## References

Kemeny, J.G. and Snell, J.L. (1960). *Finite Markov Chains*. Van Nostrand.

Lovasz, L. (1993). Random walks on graphs: A survey. *Combinatorics, Paul Erdos is Eighty* 2(1), 1-46.

## Also see

- [nwpagerank](nwpagerank), [nwgeodesic](nwgeodesic), [nwkatz](nwkatz), [nwmaxflow](nwmaxflow)

---

*nwcommands version 3.65.0, 29 December 2026* ([check your installed version](nwversion))
