* nwkcore: onion layers and truss numbers
cscript
do unw_core.do

* a 4-clique a-b-c-d with a tail d-e-f and an isolate g
nwclear
mata: A = J(7,7,0); A[|1,1\4,4|] = J(4,4,1) - I(4); A[4,5] = A[5,4] = 1; A[5,6] = A[6,5] = 1
nwset, mat(A) name(k4) undirected labs(a,b,c,d,e,f,g)
nwkcore k4, onion(on) truss(tr)
assert r(maxonion) == 4 & r(maxtruss) == 4
assert on[7] == 1 & on[6] == 2 & on[5] == 3 & on[1] == 4 & on[4] == 4
nwtomata tr, mat(T)
mata: assert(T[1,2] == 4 & T[4,5] == 2 & T[5,6] == 2 & T[1,7] == 0)
* generate() still works as before, together with the new options
nwkcore k4, generate(core) onion(on) replace truss(tr)
assert core[1] == 3 & core[7] == 0 & r(maxcore) == 3 & r(maxtruss) == 4
capture noisily nwkcore k4, onion(on)
assert _rc == 110
capture noisily nwkcore k4, truss(tr)
assert _rc == 483
capture noisily nwkcore k4, truss(k4) replace
assert _rc == 483
capture noisily nwkcore k4, generate(x) onion(x)
assert _rc == 198
capture noisily nwkcore k4
assert _rc == 198
* directed: symmetrized
nwclear
nwset, mat((0,1,0\0,0,1\1,0,0)) name(cyc) directed
nwkcore cyc, truss(tr) onion(on)
assert r(maxtruss) == 3 & r(maxonion) == 1
* empty network and a list of networks
nwclear
nwset, mat(J(3,3,0)) name(empty) undirected
nwset, mat((0,1,1\1,0,1\1,1,0)) name(tri) undirected
nwkcore empty tri, onion(on) truss(tr)
assert on1[1] == 1 & on2[1] == 1
nwtomata tr2, mat(T)
mata: assert(T[1,2] == 3)
di "PASS test_sna2_cohesion"
