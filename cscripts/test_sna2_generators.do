* nwrandom: planted partition / block models and LFR benchmark networks
cscript
do unw_core.do
set seed 101
nwclear
* all or nothing
nwrandom 9, blocks(3 3 3) pin(1) pout(0) undirected generate(b)
assert r(blocks) == 3
nwtomata sbm, mat(A)
mata: _diag(A, 0)
mata: assert(sum(A) == 18 & A[1,2] == 1 & A[1,4] == 0)
assert b[1] == 1 & b[9] == 3
nwrandom 6, blocks(2 4) pin(1) pout(1) name(full)
nwtomata full, mat(A)
mata: _diag(A, 0)
mata: assert(sum(A) == 30)
matrix P = (0, 1 \ 0, 0)
nwrandom 5, blocks(2 3) blockprob(P) name(one)
nwtomata one, mat(A)
mata: _diag(A, 0)
mata: assert(sum(A) == 6 & sum(A[|1,3\2,5|]) == 6)
* densities of the blocks (within 6 standard errors)
nwclear
matrix P = (.2, .05 \ .05, .1)
nwrandom 2000, blocks(800 1200) blockprob(P) undirected
nwtomata sbm, mat(A)
mata: _diag(A, 0)
mata: d = (sum(A[|1,1\800,800|])/(800*799), sum(A[|1,801\800,2000|])/(800*1200), sum(A[|801,801\2000,2000|])/(1200*1199)); d
mata: assert(abs(d[1]-.2) < .006 & abs(d[2]-.05) < .002 & abs(d[3]-.1) < .004 & issymmetric(A))
* reproducible
nwclear
set seed 7
nwrandom 300, blocks(150 150) pin(.1) pout(.01)
nwtomata sbm, mat(A)
mata: _diag(A, 0)
nwclear
set seed 7
nwrandom 300, blocks(150 150) pin(.1) pout(.01)
nwtomata sbm, mat(B)
mata: _diag(B, 0)
mata: assert(A == B)

* LFR
nwclear
set seed 8
nwrandom 1000, lfr mu(.1) tau1(2.5) tau2(1.5) avgdegree(10) mincommunity(20) maxcommunity(100) generate(com)
scalar T = r(ties)
assert abs(2 * r(ties) / 1000 - 10) < 1 & abs(r(mixing) - .1) < .02 & r(communities) > 5 & r(capped) == 0
bysort com: gen size = _N
summarize size
assert r(min) >= 20 & r(max) <= 100
drop size
nwtomata lfr, mat(A)
mata: _diag(A, 0)
mata: assert(issymmetric(A) & max(A) == 1)
set seed 8
nwrandom 1000, lfr mu(.1) tau1(2.5) tau2(1.5) avgdegree(10) mincommunity(20) maxcommunity(100) name(again)
assert r(ties) == T
nwrandom 500, lfr mu(.4) tau1(3) tau2(1.5) mindegree(4) maxdegree(30) name(m4)
assert abs(r(mixing) - .4) < .05

* error paths
nwclear
foreach bad in "blocks(3 3) pin(.5)" "blocks(3 3) pin(2) pout(0)" "blocks(3 4) pin(.5) pout(0)" "pin(.5) pout(0)" ///
	"lfr mu(.1)" "lfr mu(2) tau1(3) tau2(2) avgdegree(2)" "lfr mu(.1) tau1(3) tau2(2)" "lfr mu(.1) tau1(3) tau2(2) avgdegree(9)" "blocks(6) pin(.5) pout(.5) prob(.2)" {
	capture noisily nwrandom 6, `bad'
	assert _rc != 0
}
matrix Q = (.1, .2 \ .3, .1)
capture noisily nwrandom 6, blocks(3 3) blockprob(Q) undirected
assert _rc == 198
capture noisily nwrandom 10, lfr mu(.1) tau1(3) tau2(2) avgdegree(3) mincommunity(6) maxcommunity(7)
assert _rc == 498
nwrandom 6, blocks(3 3) pin(.5) pout(.5) name(n1)
capture noisily nwrandom 6, blocks(3 3) pin(.5) pout(.5) name(n1)
assert _rc == 483
nwrandom 6, blocks(3 3) pin(.5) pout(.5) name(n1) replace
di "PASS test_sna2_generators"
