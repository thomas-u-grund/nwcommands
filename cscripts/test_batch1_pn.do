cscript

* nwpncent by iteration on the stored ties: equals the solution of (I + beta A) c = 1 in R on a signed undirected and a signed directed
* network (cscripts/ref/batch1_ref.R), equals the dense solution (global NW_PNDENSE) on a random signed network of 800 nodes, and runs for
* 10,000 nodes. Run from the repository root.
qui do unw_core.do

capture mata: mata drop tb1_csv()
mata:
real matrix tb1_csv(string scalar f)
{
	string colvector L
	real matrix M
	real scalar i
	L = cat(f)
	M = J(rows(L), cols(strtoreal(tokens(subinstr(L[1], ",", " ")))), .)
	for (i = 1; i <= rows(L); i++) M[i, .] = strtoreal(tokens(subinstr(L[i], ",", " ")))
	return(M)
}
end

nwclear
mata: S = tb1_csv("cscripts/batch1_fixture/pn_S.csv")
mata: SD = tb1_csv("cscripts/batch1_fixture/pn_SD.csv")
nwset, mat(S) undirected name(S) nooutput
nwset, mat(SD) directed name(SD) nooutput
nwpncent S, generate(pn_S) silent
nwpncent SD, generate(pn_SD) silent
mata: st_numscalar("__d", max(abs(st_data((1, 40), ("pn_S", "pn_SD")) :- tb1_csv("cscripts/batch1_fixture/ref_pn.csv"))))
if scalar(__d) > 1e-9 {
	di as err "FAIL: nwpncent differs from R by " scalar(__d)
	exit 9
}
di as txt "PASS: nwpncent = R (undirected and directed signed networks)"

* sparse iteration = dense solution on a random signed network
nwclear
qui nwrandom 800, prob(0.01) undirected name(r)
foreach d in undirected directed {
	qui nwrandom 800, prob(0.01) weights(0.6,0.4) `d' name(r_`d')
	qui nwrecode r_`d' (2=-1)
	nwpncent r_`d', generate(sp_`d') silent
	global NW_PNDENSE 1
	nwpncent r_`d', generate(de_`d') silent
	global NW_PNDENSE
	qui gen double __dd = abs(sp_`d' - de_`d')
	qui sum __dd
	if r(max) > 1e-9 {
		di as err "FAIL: nwpncent `d' differs from the dense solution by " r(max)
		exit 9
	}
	drop __dd
	di as txt "PASS: nwpncent `d', 800 nodes = dense solution"
}
* the counts of positive and negative tie pairs are the same
nwpncent r_undirected, generate(x) replace silent
local np = r(npos)
local nn = r(nneg)
global NW_PNDENSE 1
nwpncent r_undirected, generate(x) replace silent
global NW_PNDENSE
assert r(npos) == `np' & r(nneg) == `nn'

* strong ties (values above the convergence bound of the iteration) are solved with the dense matrix
nwclear
qui nwrandom 60, prob(0.9) weights(0,0,0,0,0,0,0,0,0,1) undirected name(strong)
nwpncent strong, generate(st) silent
global NW_PNDENSE 1
nwpncent strong, generate(st2) silent
global NW_PNDENSE
qui gen double __dd = abs(st - st2)
qui sum __dd
assert r(max) < 1e-9
drop __dd
di as txt "PASS: strong ties, dense route"

* 10,000 nodes
nwclear
qui nwrandom 10000, prob(10/9999) weights(0.6,0.4) undirected name(big)
qui nwrecode big (2=-1)
timer clear 1
timer on 1
nwpncent big, generate(bg) silent
timer off 1
qui timer list 1
di as txt "nwpncent, 10,000 nodes: " r(t1) " s"
assert r(t1) < 30
