cscript

* nwcomponents, cutpoints(): articulation points and the number of biconnected components equal igraph articulation_points() and
* biconnected_components() on an undirected 40-node network (a few isolates), a directed one (directions ignored) and a sparse 80-node
* network (cscripts/ref/batch1_ref.R). Run from the repository root.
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
mata: CC = tb1_csv("cscripts/batch1_fixture/ref_bic_counts.csv")
local i 0
foreach m in AU AD SP {
	local ++i
	if "`m'" == "SP" mata: M_`m' = tb1_csv("cscripts/batch1_fixture/bic_SP.csv")
	else mata: M_`m' = tb1_csv("cscripts/batch1_fixture/`m'.csv")
	local dir = cond("`m'" == "AD", "directed", "undirected")
	nwset, mat(M_`m') `dir' name(`m') nooutput
	nwcomponents `m', generate(cc_`m') cutpoints(ap_`m') silent replace
	mata: st_local("nn", strofreal(rows(M_`m')))
	mata: R = tb1_csv("cscripts/batch1_fixture/ref_artic_`m'.csv")
	mata: st_numscalar("__d", max(abs(st_data((1, `nn'), "ap_`m'") :- R)))
	assert scalar(__d) == 0
	local nb = r(biconnected)
	local nc = r(n_cutpoints)
	mata: st_local("eb", strofreal(CC[`i', 1])); st_local("ec", strofreal(CC[`i', 2]))
	assert `nb' == `eb' & `nc' == `ec'
	di as txt "PASS: nwcomponents `m', cutpoints() = igraph (`nc' articulation points, `nb' blocks)"
}
capture nwcomponents AU, generate(cc_AU) cutpoints(ap_AU) silent
assert _rc == 110
