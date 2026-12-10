cscript

* nwpagerank, personalized(): equals igraph page_rank(personalized = ) on an undirected, a directed (with nodes without ties out) and a
* valued directed network, and equals the plain PageRank when the restart vector is uniform. cscripts/ref/batch1_ref.R, 1e-8.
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
foreach m in AU AD WD {
	mata: M_`m' = tb1_csv("cscripts/batch1_fixture/`m'.csv")
	local dir = cond("`m'" == "AU", "undirected", "directed")
	nwset, mat(M_`m') `dir' name(`m') nooutput
}
mata: st_matrix("__pers", tb1_csv("cscripts/batch1_fixture/pr_pers.csv"))
qui gen double pers = .
forvalues i = 1/40 {
	qui replace pers = __pers[`i', 1] in `i'
}
foreach m in AU AD WD {
	mata: R = tb1_csv("cscripts/batch1_fixture/ref_pr_`m'.csv")
	nwpagerank `m', generate(pp_`m') personalized(pers) silent replace
	mata: st_numscalar("__d", max(abs(st_data((1, 40), "pp_`m'") :- R[., 1])))
	assert scalar(__d) < 1e-8
	nwpagerank `m', generate(pb_`m') personalized(pers) binary silent replace
	mata: st_numscalar("__d", max(abs(st_data((1, 40), "pb_`m'") :- R[., 2])))
	assert scalar(__d) < 1e-8
	* a constant restart vector is the ordinary PageRank
	qui gen double one = 1
	nwpagerank `m', generate(pu_`m') personalized(one) silent replace
	nwpagerank `m', generate(pn_`m') silent replace
	qui gen double __dd = abs(pu_`m' - pn_`m')
	qui sum __dd
	assert r(max) < 1e-8
	drop one __dd
	di as txt "PASS: nwpagerank `m', personalized() = igraph (valued, binary) and uniform = plain"
}
* errors
qui gen double neg = -1
capture nwpagerank AU, generate(x) personalized(neg) replace
assert _rc == 198
qui gen double zero = 0
capture nwpagerank AU, generate(x) personalized(zero) replace
assert _rc == 198
