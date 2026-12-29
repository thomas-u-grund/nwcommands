* nwcentral: current-flow betweenness, VoteRank, trophic levels
cscript
do unw_core.do

* path a-b-c-d-e: hand values
nwclear
nwset, mat((0,1,0,0,0\1,0,1,0,0\0,1,0,1,0\0,0,1,0,1\0,0,0,1,0)) name(p5) undirected labs(a,b,c,d,e)
nwcentral p5, measure(currentflow) generate(cf)
assert reldif(cf[2], .5) < 1e-9 & reldif(cf[3], 4/6) < 1e-9 & cf[1] == 0
nwcentral p5, measure(voterank) generate(vr)
assert vr[2] == 1 & vr[4] == 2 & r(elected) == 2
nwcentral p5, measure(voterank) top(1) generate(vr) replace
assert r(elected) == 1 & vr[4] == .
capture noisily nwcentral p5, measure(voterank) generate(vr)
assert _rc == 110

* feed-forward network: levels 1, 2, 2, 3, incoherence 0
nwclear
nwset, mat((0,1,1,0\0,0,0,1\0,0,0,1\0,0,0,0)) name(dg) directed
nwcentral dg, measure(trophic) generate(tl)
assert tl[1] == 1 & reldif(tl[2], 2) < 1e-9 & reldif(tl[4], 3) < 1e-9 & abs(r(incoherence)) < 1e-9
* a long chain (the iterative solution)
nwclear
mata: A = J(400, 400, 0); for (i = 1; i < 400; i++) A[i, i + 1] = 1
nwset, mat(A) name(chain) directed
nwcentral chain, measure(trophic) generate(tl)
assert reldif(tl[400], 400) < 1e-9

* error paths
nwclear
nwset, mat((0,1,0\0,0,1\1,0,0)) name(cyc) directed
capture noisily nwcentral cyc, measure(trophic) generate(tl)
assert _rc == 498
nwset, mat((0,1,0\1,0,0\0,0,0)) name(disc) undirected
capture noisily nwcentral disc, measure(currentflow) generate(x)
assert _rc == 498
capture noisily nwcentral disc, measure(trophic) generate(x)
assert _rc == 198
capture noisily nwcentral disc, measure(currentflow) top(3) generate(x)
assert _rc == 198
capture noisily nwcentral disc, measure(voterank) top(0) generate(x)
assert _rc == 198
capture noisily nwcentral disc, measure(subgraph) top(2) generate(x)
assert _rc == 198
nwclear
nwset, mat((0,-1,1\-1,0,1\1,1,0)) name(sg) undirected
capture noisily nwcentral sg, measure(currentflow) generate(x)
assert _rc == 498
nwcentral sg, measure(currentflow) binary generate(x)
* empty network and two-mode
nwclear
nwset, mat(J(3,3,0)) name(empty) directed
nwcentral empty, measure(voterank) generate(x)
assert r(elected) == 0
nwcentral empty, measure(trophic) generate(y)
assert y[1] == 1 & r(incoherence) == .
nwwebuse davis, nwclear
capture noisily nwcentral davis, measure(voterank) generate(x)
assert _rc == 6088
* two nodes, self-loops are ignored
nwclear
nwset, mat((1,1\1,0)) name(two) undirected selfloop
nwcentral two, measure(currentflow) generate(x)
assert x[1] == 0 & x[2] == 0
di "PASS test_sna2_central"
