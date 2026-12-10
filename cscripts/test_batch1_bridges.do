cscript

* nwbridges, type(global) on a directed network and type(local) and type(distance) on any network, from the native kernel 66:
* the alternative path of every tie equals the result of deleting the tie in igraph and measuring the distance of its ends
* (cscripts/ref/batch1_ref.R) and equals the Mata code (NW_NOFASTKERNELS) on random networks with self-loops. Run from the repository root.
qui do unw_core.do

capture mata: mata drop tb1_csv()
capture mata: mata drop tb1_nm()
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
real matrix tb1_nm(string scalar nm)
{
	real matrix X
	stata("nwtomata " + nm + ", mat(__tbx)")
	X = st_matrix("__tbx")
	return(X)
}
end

capture program drop _tb1_mat
program _tb1_mat
	args nm
	tempname T
	nwtomata `nm', mat(`T')
	mata: st_matrix("__tbm", editmissing(`T', 0))
end

nwclear
foreach m in AC AU AD {
	mata: M_`m' = tb1_csv("cscripts/batch1_fixture/`m'.csv")
	local dir = cond("`m'" == "AD", "directed", "undirected")
	nwset, mat(M_`m') `dir' name(`m') nooutput
}
foreach m in AC AU AD {
	mata: R = tb1_csv("cscripts/batch1_fixture/ref_alt_`m'.csv")
	nwbridges `m', type(distance) name(d_`m') replace
	_tb1_mat d_`m'
	mata: st_numscalar("__d", max(abs(st_matrix("__tbm") :- R)))
	assert scalar(__d) == 0
	nwbridges `m', type(global) name(g_`m') replace
	_tb1_mat g_`m'
	mata: st_numscalar("__d", max(abs(st_matrix("__tbm") :- (R :== -1))))
	assert scalar(__d) == 0
	nwbridges `m', type(local) name(l_`m') replace
	_tb1_mat l_`m'
	mata: st_numscalar("__d", max(abs(st_matrix("__tbm") :- ((R :== -1) :| (R :> 2)))))
	assert scalar(__d) == 0
	di as txt "PASS: nwbridges `m', global, local and distance = igraph (tie deleted, distance of its ends)"
}

* native = Mata code on random networks with self-loops
foreach d in directed undirected {
	qui nwrandom 120, prob(0.025) `d' name(r_`d') selfloop
	foreach t in global local distance {
		nwbridges r_`d', type(`t') name(n_`d'_`t') replace
		_tb1_mat n_`d'_`t'
		mata: __nat = st_matrix("__tbm")
		global NW_NOFASTKERNELS 1
		nwbridges r_`d', type(`t') name(m_`d'_`t') replace
		global NW_NOFASTKERNELS
		_tb1_mat m_`d'_`t'
		mata: st_numscalar("__d", max(abs(__nat :- st_matrix("__tbm"))))
		if scalar(__d) != 0 {
			di as err "FAIL: nwbridges `d' type(`t'): native differs from the Mata code"
			exit 9
		}
		di as txt "PASS: nwbridges `d' type(`t'), native = Mata"
	}
}

* a network held as stored ties (more than 2,000 nodes): the result network has the same ties as the Mata code gives
foreach d in directed undirected {
	qui nwrandom 2200, prob(0.0015) `d' name(s_`d')
	foreach t in global local distance {
		nwbridges s_`d', type(`t') name(sn_`d'_`t') replace
		local nb `r(bridges)'
		qui nwsummarize sn_`d'_`t'
		local nt = r(arcs)
		global NW_NOFASTKERNELS 1
		nwbridges s_`d', type(`t') name(sm_`d'_`t') replace
		global NW_NOFASTKERNELS
		assert `"`r(bridges)'"' == `"`nb'"'
		qui nwsummarize sm_`d'_`t'
		assert r(arcs) == `nt'
	}
	di as txt "PASS: nwbridges `d', 2,200 nodes held as ties, native = Mata"
}
