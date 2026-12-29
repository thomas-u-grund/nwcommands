---
title: "nwsimindex"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Similarity indices between all node pairs and link prediction"
---

# `nwsimindex`

Similarity indices between all node pairs and link prediction

## Syntax

```stata
nwsimindex
[netname]
[,
measure(string)
name(newnetname)
xvars
replace
force
test(netname)
hold:out(#)
atk(numlist)]
```

| | |
|---|---|
| `measure(string)` | **common**, **jaccard** (default), **dice**, **cosine**, **adamicadar**, **resourcealloc** or **prefattach** |
| `test(netname)` | evaluate the scores as predictions of the ties of this later (or held-out) network |
| `hold:out(#)` | set aside this share of the ties at random, compute the scores without them and evaluate how well they are found |
| `atk(numlist)` | values of *k* for precision and recall at *k*; default = the number of ties to be predicted |
| `name(newnetname)` | Name of the new similarity network; default = *simindex* |
| `xvars` | Generate Stata variables for the new network |
| `replace` | overwrite a network of the name given in `name()` if it exists; without it a name in use is an error |
| `force` | Run the command although its matrices would not fit in memory (it stops with r(484) above about 17,300 nodes otherwise) |

## Description

`nwsimindex` computes a common-neighbor similarity index (Liben-Nowell and Kleinberg 2007) for every pair of nodes and stores the result as a new, valued, undirected network [newnetname](newnetname) (default: *simindex*). These indices measure how much two nodes' neighborhoods overlap - a standard building block for link prediction, structural-equivalence/role analysis, and as an input to blockmodeling or one-mode projection (see [nw2project](nw2project)).

All calculations use the undirected neighbor sense: for directed networks, a node's neighbor set is the union of its out- and in-neighbors (the same convention [nwkcore](nwkcore) uses), since neighborhood overlap is a direction-agnostic question. *measure* is one of:

- **common**
- the raw count of shared neighbors, *|N(i) intersect N(j)|*
- **jaccard** (default)
- *|N(i) intersect N(j)| / |N(i) union N(j)|*
- **dice**
- the Sorensen-Dice coefficient, *2|N(i) intersect N(j)| / (|N(i)| + |N(j)|)*
- **cosine**
- the Salton cosine similarity, *|N(i) intersect N(j)| / sqrt(|N(i)| \* |N(j)|)*
- **adamicadar**
- Adamic-Adar, *sum over shared neighbors k of 1/log(degree(k))* - weights rare
- (low-degree) shared neighbors more heavily than common ones
- **resourcealloc**
- resource allocation (Zhou, Lu and Zhang 2009), *sum over shared neighbors k of 1/degree(k)*
- **prefattach**
- preferential attachment, *degree(i) \* degree(j)*, which needs no shared neighbor

The similarity of a node with itself is not defined and is set to missing, as are any pairs where the underlying formula is undefined - most notably **cosine** between two isolate nodes (0/0). This mirrors how [nwgeodesic](nwgeodesic) reports an undefined diameter/radius rather than silently coercing an undefined value to 0.

## Link prediction

With `test()` or `holdout()` the command also says how well the scores predict ties. The candidates are all pairs of nodes that have no tie in the training network (the network given, or with `holdout()` the network without the ties set aside). With `test()` a candidate is positive when the two nodes are tied, in either direction, in the test network; nodes are matched by name, and tied pairs of the test network with a node that the network does not have are not counted. With `holdout()` the positives are the ties set aside; `holdout(.1)` sets aside 10% of the tied pairs, drawn with Stata's random numbers (`set seed`), and the similarity network then holds the scores computed without them.

**r(auc)** is the area under the ROC curve: the share of (positive, negative) candidate pairs in which the positive has the higher score, a tie in the scores counting one half. It uses all candidate pairs, not a sample. Precision at *k* is the share of positives among the *k* candidates with the highest scores, recall at *k* the share of all positives among them; when equal scores straddle place *k* the expected value over a random order of the tied pairs is given. A score that is not defined (cosine or Jaccard of two isolates) counts as 0. The command ignores tie values; it does not take two-mode networks here.

For example, `nwsimindex net1, measure(resourcealloc) test(net2) atk(10 50)` asks how many of the pairs that are new in *net2* are among the 10 and 50 pairs ranked highest on *net1*.

## Network types

**Directed:** the neighbours of a node are its out- and in-neighbours (the output says so). **Valued:** tie values are ignored (every tie counts as present; the command prints a note). **Two-mode:** same as for the bipartite graph read as a one-mode network. **Signed:** not applicable. See [nwnetworktypes](nwnetworktypes).

## Limits

The result is a dense *n*-by-*n* valued network. At 5,000 nodes it needs about 1.3 GB.

The result is a dense *n*-by-*n* valued network. About 5 matrices of that size are held at once (10,000 nodes: 4 GB). Above about 17,300 nodes the command stops at once with r(484) and a message with the memory needed (16 GB at 20,000 nodes); option `force` runs it anyway.

## Examples

```stata
. nwwebuse florentine, nwclear
. nwsimindex flomarriage, measure(jaccard)
. nwsummarize simindex, matonly
. nwsimindex flomarriage, measure(resourcealloc) holdout(.2) atk(5 10) name(predicted)
. nwsimindex flomarriage, measure(prefattach) test(flobusiness) name(marriage_pa)
```

## Stored results

- **Scalars**
- **r(nodes)** --- number of nodes
- **r(auc)** --- area under the ROC curve (with `test()` or `holdout()`)
- **r(precision)** **r(recall)** --- precision and recall at the first *k*
- **r(candidates)** **r(positives)** --- number of candidate pairs and of positives

- **Matrices**
- **r(atk)** --- one row per *k*: *k*, precision, recall

- **Macros**
- **r(measure)** --- the measure used
- **r(netname)** --- name of the new similarity network

## References

Liben-Nowell, D., Kleinberg, J. (2007). The link-prediction problem for social networks. *Journal of the American Society for Information Science and Technology* 58(7), 1019-1031.

Zhou, T., Lu, L. and Zhang, Y.-C. (2009). Predicting missing links via local information. *European Physical Journal B* 71, 623-630.

Adamic, L.A., Adar, E. (2003). Friends and neighbors on the Web. *Social Networks* 25(3), 211-230.

## Also see

- [nwsimilar](nwsimilar), [nw2project](nw2project), [nwkcore](nwkcore), [nwburt](nwburt)

---

*nwcommands version 3.65.0, 29 December 2026* ([check your installed version](nwversion))
