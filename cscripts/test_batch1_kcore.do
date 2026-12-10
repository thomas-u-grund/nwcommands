cscript

* nwkcore, mode(in|out|all) on a directed network equals igraph coreness(mode = ) on a 40-node and a 60-node digraph
* (cscripts/ref/batch1_ref.R); mode(all) is the default; on an undirected network mode() changes nothing. Run from the repository root.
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
mata: M_AD = tb1_csv("cscripts/batch1_fixture/AD.csv")
mata: M_D2 = tb1_csv("cscripts/batch1_fixture/kc_D2.csv")
nwset, mat(M_AD) directed name(AD) nooutput
nwset, mat(M_D2) directed name(D2) nooutput
local N_AD 40
local N_D2 60
foreach m in AD D2 {
	mata: R = tb1_csv("cscripts/batch1_fixture/ref_kcore_`m'.csv")
	local k 0
	foreach md in in out all {
		local ++k
		nwkcore `m', generate(k_`m'_`md') mode(`md') silent replace
		mata: st_numscalar("__d", max(abs(st_data((1, `N_`m''), "k_`m'_`md'") :- R[., `k'])))
		if scalar(__d) != 0 {
			di as err "FAIL: nwkcore `m', mode(`md') differs from igraph"
			exit 9
		}
		di as txt "PASS: nwkcore `m', mode(`md') = igraph coreness"
	}
	nwkcore `m', generate(k_def_`m') silent replace
	assert k_def_`m' == k_`m'_all in 1/`N_`m''
}
qui nwrandom 200, prob(0.03) undirected name(u)
nwkcore u, generate(ku) silent replace
nwkcore u, generate(kui) mode(in) silent replace
assert ku == kui
capture nwkcore AD, generate(z) mode(sideways)
assert _rc == 198
