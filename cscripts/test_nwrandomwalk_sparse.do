cscript

clear mata
do unw_core.do
set more off

* nwrandomwalk on a directed network above 2,000 nodes is solved on the stored ties (BiCGStab, nw_hitting_directed_sparse());
* up to 2,000 nodes the dense system is solved (nw_hitting_directed()). The two must agree, also where some nodes
* cannot reach the target with certainty (missing hitting time) and for valued networks.

* load the Mata functions of nwrandomwalk.ado (a Mata block of an ado-file is compiled when the file is run)
run nwrandomwalk.ado

* --- 1. random directed network of 400 nodes with 20 ties per node on average (strongly connected)
set seed 20260101
nwrandom 400, prob(.05) name(rwsp1)
_nwsyntax rwsp1
qui nwnode rwsp1, ego(n1)
local tid `r(nodeid)'
mata: hd = nw_hitting_directed(`netobj', `tid', 0)
mata: hs = nw_hitting_directed_sparse(`netobj', `tid', 0)
mata: st_numscalar("rwdiff", max(abs(hd - hs) :/ (1 :+ abs(hd))))
mata: st_numscalar("rwmiss", sum(missing(hd) :!= missing(hs)))
assert scalar(rwdiff) < 1e-9
assert scalar(rwmiss) == 0
di "=== nwrandomwalk sparse = dense, 400 nodes REGRESSION VERIFIED ==="

* --- 2. missing hitting times: A -> B, B -> C (target), B -> A, D -> A, E <-> F (a closed pair that never reaches C),
*        G -> E and G -> A (G can end up in the closed pair). Missing for E, F, G; h(A) = 3, h(B) = 2, h(D) = 4
nwset, mat((0,1,0,0,0,0,0\1,0,1,0,0,0,0\0,0,0,0,0,0,0\1,0,0,0,0,0,0\0,0,0,0,0,1,0\0,0,0,0,1,0,0\1,0,0,0,1,0,0)) name(rwmiss) labs(A,B,C,D,E,F,G)
_nwsyntax rwmiss
qui nwnode rwmiss, ego(C)
local tid `r(nodeid)'
mata: hd = nw_hitting_directed(`netobj', `tid', 0)
mata: hs = nw_hitting_directed_sparse(`netobj', `tid', 0)
mata: st_numscalar("rwmiss", sum(missing(hd) :!= missing(hs)))
mata: st_numscalar("rwnmiss", sum(missing(hs)))
mata: st_numscalar("hA", hs[1]); st_numscalar("hB", hs[2]); st_numscalar("hD", hs[4])
assert scalar(rwmiss) == 0
assert scalar(rwnmiss) == 3
assert reldif(scalar(hA), 4) < 1e-9
assert reldif(scalar(hB), 3) < 1e-9
assert reldif(scalar(hD), 5) < 1e-9
di "=== nwrandomwalk sparse = dense, missing hitting times in the same places REGRESSION VERIFIED ==="

* --- 3. a small valued network by hand: 4 nodes, directed, target D
*       A -> B (1), A -> C (3); B -> D (1), B -> A (1); C -> D (1)
*       h(B) = 1 + 0.5 h(A);  h(A) = 1 + 0.25 h(B) + 0.75 h(C);  h(C) = 1  =>  h(A) = 1.75 + .25 h(B), h(B) = 1 + .5 h(A)
*       h(A) = 1.75 + .25 + .125 h(A) => h(A) = 2/(0.875) = 2.285714..., h(B) = 2.142857..., h(C) = 1
nwset, mat((0,1,3,0\1,0,0,1\0,0,0,1\0,0,0,0)) name(rwval) labs(A,B,C,D)
* D has no ties out: a dead end that is the target itself, which is fine
_nwsyntax rwval
qui nwnode rwval, ego(D)
local tid `r(nodeid)'
mata: hs = nw_hitting_directed_sparse(`netobj', `tid', 1)
mata: hd = nw_hitting_directed(`netobj', `tid', 1)
mata: st_numscalar("hA", hs[1]); st_numscalar("hB", hs[2]); st_numscalar("hC", hs[3])
mata: st_numscalar("rwdiff", max(abs(hd - hs)))
assert reldif(scalar(hA), 16/7) < 1e-9
assert reldif(scalar(hB), 15/7) < 1e-9
assert reldif(scalar(hC), 1) < 1e-9
assert scalar(rwdiff) < 1e-9
di "=== nwrandomwalk sparse, valued network by hand REGRESSION VERIFIED ==="
