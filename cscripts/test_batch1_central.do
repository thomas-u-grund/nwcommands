cscript

* Freeman centralization indices stored by nwcloseness (r(cl_central)), nwevcent (r(ev_central)) and nwbetween (r(bw_central)) equal
* igraph centr_clo, centr_eigen and centr_betw on an undirected network, an undirected one with isolates and two directed ones.
* cscripts/ref/batch1_ref.R, 1e-7. Run from the repository root.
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
mata: R = tb1_csv("cscripts/batch1_fixture/ref_centr.csv")
local i 0
foreach m in AC AU AD D2 {
	local ++i
	if "`m'" == "D2" mata: M = tb1_csv("cscripts/batch1_fixture/kc_D2.csv")
	else mata: M = tb1_csv("cscripts/batch1_fixture/`m'.csv")
	local dir = cond(inlist("`m'", "AD", "D2"), "directed", "undirected")
	nwset, mat(M) `dir' name(`m') nooutput
	nwcloseness `m', generate(c_`m' f_`m' n_`m') silent replace
	mata: st_numscalar("__d", abs(st_numscalar("r(cl_central)") - R[`i', 1]))
	assert scalar(__d) < 1e-7
	nwevcent `m', generate(e_`m') replace
	mata: st_numscalar("__d", abs(st_numscalar("r(ev_central)") - R[`i', 2]))
	assert scalar(__d) < 1e-7
	nwbetween `m', generate(b_`m') silent replace
	mata: st_numscalar("__d", abs(st_numscalar("r(bw_central)") - R[`i', 3]))
	assert scalar(__d) < 1e-7
	di as txt "PASS: centralization of closeness, eigenvector centrality and betweenness, `m' = igraph"
}
* no value for closeness with harmonic or cutoff()
nwcloseness AC, harmonic generate(h) silent replace
assert r(cl_central) == .
