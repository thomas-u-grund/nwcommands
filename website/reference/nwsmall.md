---
title: "nwsmall"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Generate a small-world network"
---

# `nwsmall`

Generate a small-world network

## Syntax

```stata
nwsmall 
nodes
,
k(int) 
prob(float) 
[weights(p1, p2,...)
undirected
ntimes(int)
name(newnetname)
replace
labs(lab1,lab2,...)
xvars]
nwsmall 
nodes
,
k(int) 
shortcuts(integer) 
[weights(p1, p2,...)
undirected
ntimes(int)
name(newnetname)
labs(lab1,lab2,...)
xvars]
```

| | |
|---|---|
| *`nodes`* | number of nodes |
| `k(int)` | number of neighbors on ring-lattice on each side |
| `prob(float)` | probability for a tie to rewire |
| `shortcuts(int)` | exact number of ties to rewire |
| `weights(p1, p2,...)` | probabilities p_k for tie weights k |
| `undirected` | generate an undirected network; default = directed |
| `ntimes(int)` | number of small-world networks to be generated; default = 1 |
| `name`(*[newnetname](newnetname)*) | name of the new network; default = *small* |
| `replace` | overwrite a network of the name given in `name()` if it exists; see [nwoptions](nwoptions) |
| `labs`(*lab1,lab2,...*) | overwrite node labels (separated by commas) |
| `xvars` | generate Stata variables for the network |
| `noreplace` | reserved; has no effect (a network named in `name()` is only overwritten with `replace`) |

## Description

`nwsmall` generates a (un-)directed, (un-)weighted small-world network using the original Watts-Strogatz model (see Watts and Strogatz 1998). The algorithm starts with a ring-lattice where each node has *k* neighbors on each side. Next, the ties of the ring-lattice are rewired in one of two ways:

1) When option **prob()** is specified, each tie of the ring-lattice has a certain probability to get rewired. A tie is rewired to a node chosen at random among the nodes that are farther than *k* steps away on the ring (so never to the node itself or to a node inside the band of the ring-lattice) and to which the node has no tie at that moment. Ties of the original ring-lattice are therefore never rewiring targets, not even after a previous rewiring removed them; ties produced by previous rewirings already exist and are not picked again.

2) When option **shortcuts()** is specified, an exact number of ties of the ring-lattice gets rewired. In this algorithm, only ties that had not been in the original ring-lattice are valid rewirings.

Either option **prob()** or **shortcuts()** needs to be specified.

With option **weights(***p1, p2,...***)** the command generates a weighted network. Here, *p\_k* stands for the probability to sample tie weight *k*. The probabilities *p1, p2..., pn* do not necessarily have to sum up to one; they are standardized. For example, the following produces a small-world network with 20 nodes. Furthermore, each one of these sampled ties gets assigned a tie weight because of option **weights()**. In this case, **weights(0.0, 0.3,0.7)** indicates that tie weight 1 should be sampled with probability 0.0, tie weight 2 with probability 0.3 and tie weight 3 with probability 0.7.

```stata
. nwsmall 20, k(2) prob(.2) weights(0.0, 0.3, 0.7)
```

## Network types

**Directed:** directed by default; `undirected` gives an undirected network. **Valued:** `weights()` draws tie values. **Two-mode:** not applicable - the command always creates a one-mode network. **Signed:** not checked. See [nwnetworktypes](nwnetworktypes).

## Limits

Above 2,000 nodes the ties are kept in a hash and written as a list, with the same draws as the matrix version (the same seed gives the same network). `weights()` uses the matrix.

## Examples

In the first example, each tie on the ring-lattice has a probability to get rewired.

```stata
. nwclear
. nwsmall 20, k(2) prob(.2)
. nwplot, layout(circle)
```
In the second example, there are exactly three shortcuts.

```stata
. nwsmall 30, k(2) shortcuts(3) undirected
. nwplot, layout(circle)
```

## Stored results

- **nwsmall** stores the following in **r()**:

- **Macros**
- **r(netlist)** --- list of new networks

## References

Watts, D. J., Strogatz, S. H. (1998). Collective dynamics of 'small-world' networks. *Nature* 393(6684), 440-442.

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [How did it grow?](/play/growing/): Three networks, three growth rules. Which rule made which? Then read [Tutorial 7: Generating Networks](/tutorials/07-generating-networks/).
<!-- try-it-first: end -->

## Also see

- [nwpref](nwpref), [nwrandom](nwrandom), [nwlattice](nwlattice), [nwring](nwring)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
