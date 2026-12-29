* nwsimindex: resource allocation, preferential attachment and the evaluation of link predictions
cscript
do unw_core.do

* path a-b-c-d: hand values
nwclear
nwset, mat((0,1,0,0\1,0,1,0\0,1,0,1\0,0,1,0)) name(p4) undirected labs(a,b,c,d)
nwsimindex p4, measure(resourcealloc) name(ra)
nwtomata ra, mat(R)
mata: assert(R[1,3] == .5 & R[2,4] == .5 & R[1,4] == 0 & R[1,2] == 0)
nwsimindex p4, measure(prefattach) name(pa)
nwtomata pa, mat(P)
mata: assert(P[1,4] == 1 & P[2,3] == 4 & P[1,3] == 2)

* later network: a-c is new; candidates are (a,c), (a,d), (b,d); scores RA .5, 0, .5
nwset, mat((0,1,1,0\1,0,1,0\1,1,0,1\0,0,1,0)) name(later) undirected labs(a,b,c,d)
nwsimindex p4, measure(resourcealloc) test(later) atk(1 2 3) name(e)
assert r(candidates) == 3 & r(positives) == 1
assert reldif(r(auc), .75) < 1e-12
matrix M = r(atk)
assert reldif(M[1,2], .5) < 1e-12 & reldif(M[2,2], .5) < 1e-12 & reldif(M[3,2], 1/3) < 1e-12
assert reldif(M[1,3], .5) < 1e-12 & M[2,3] == 1
* the default k is the number of ties to predict
nwsimindex p4, measure(resourcealloc) test(later) name(e2)
assert reldif(r(precision), .5) < 1e-12 & r(recall) == r(precision)

* a test network with other node names: ties with unknown nodes are not counted
nwset, mat((0,1,1\1,0,0\1,0,0)) name(other) undirected labs(a,c,z)
nwsimindex p4, measure(common) test(other) name(e3)
assert r(positives) == 1

* holdout: the similarity network is computed without the held-out ties, reproducibly
nwwebuse florentine, nwclear
set seed 5
nwsimindex flomarriage, measure(jaccard) holdout(.25) name(h1)
assert r(positives) == 5
scalar a1 = r(auc)
set seed 5
nwsimindex flomarriage, measure(jaccard) holdout(.25) name(h2)
assert r(auc) == a1
* the holdout formulas agree with the library ones when nothing is held out (test() with an empty network)
foreach m in common jaccard dice cosine adamicadar {
	nwsimindex flomarriage, measure(`m') name(x) replace
	nwtomata x, mat(X)
	nwsimindex flomarriage, measure(`m') test(flomarriage) name(y) replace
	assert r(positives) == 0 & r(auc) == .
	nwtomata y, mat(Y)
	mata: assert(mreldif(editmissing(X, -9), editmissing(Y, -9)) < 1e-12)
}

* error paths
capture noisily nwsimindex flomarriage, test(flobusiness) holdout(.1)
assert _rc == 198
capture noisily nwsimindex flomarriage, holdout(1)
assert _rc == 198
capture noisily nwsimindex flomarriage, atk(3)
assert _rc == 198
capture noisily nwsimindex flomarriage, test(nosuchnet)
assert _rc != 0
nwwebuse davis, nwclear
capture noisily nwsimindex davis, holdout(.2)
assert _rc == 6088
* empty network
nwclear
nwset, mat(J(3,3,0)) name(empty) undirected
nwsimindex empty, measure(prefattach) holdout(.5) name(z)
assert r(candidates) == 3 & r(positives) == 0
di "PASS test_sna2_linkpred"
