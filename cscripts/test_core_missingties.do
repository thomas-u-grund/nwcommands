cscript

do unw_core.do

* Missing ties (.): nwsym, the dyad census and the symmetrized views keep a tie that is observed in one direction,
* and commands say how they treat missing ties.

* 1->2 observed, 2->1 missing; 3->4 and 4->3 missing; 5->6 missing, 6->5 no tie; 2->3 mutual
mata: M = J(6, 6, 0); M[1,2] = 2; M[2,1] = .; M[3,4] = .; M[4,3] = .; M[5,6] = .; M[2,3] = 1; M[3,2] = 3
nwset, mat(M) name(net) directed

nwsym net, generate(mx)
nwtomata mx, mat(A)
mata: assert(A[1,2] == 2 & A[2,1] == 2 & A[2,3] == 3 & A[3,2] == 3)
mata: assert(A[3,4] >= . & A[4,3] >= . & A[5,6] >= . & A[6,5] >= .)
nwsym net, mode(mean) generate(me)
nwtomata me, mat(A)
mata: assert(A[1,2] == 2 & A[2,3] == 2 & A[3,4] >= . & A[5,6] >= .)
nwsym net, mode(sum) generate(su)
nwtomata su, mat(A)
mata: assert(A[1,2] == 2 & A[2,3] == 4 & A[3,4] >= . & A[5,6] >= .)
* min is unchanged: a pair with a missing direction stays missing
nwsym net, mode(min) generate(mi)
nwtomata mi, mat(A)
mata: assert(A[1,2] >= . & A[2,3] == 1 & A[3,4] >= . & A[5,6] >= .)

* dyad census: the observed tie of the pair 1-2 counts
nwdyads net
assert r(_100) == 1 & r(_010) == 1 & r(_001) == 13

* a message when ties are missing, none on complete data
tempfile lg
log using `"`lg'"', text replace name(mt)
nwdegree net, generate(do di)
nwburt net
nwsym net, generate(mx2)
nwsym net, mode(min) generate(mi2)
log close mt
mata: L = cat(st_local("lg")); st_local("n0", strofreal(sum(strpos(L, "missing ties treated as 0") :> 0))); st_local("n1", strofreal(sum(strpos(L, "the observed tie is") :> 0)))
assert `n0' >= 2
assert `n1' == 1

mata: M = editmissing(M, 0)
nwset, mat(M) name(full) directed
log using `"`lg'"', text replace name(mt)
nwdegree full, generate(do2 di2)
nwburt full, replace
nwsym full, generate(fx)
log close mt
mata: L = cat(st_local("lg")); st_local("n2", strofreal(sum(strpos(L, "missing ties") :> 0)))
assert `n2' == 0

display "ALL OK"
