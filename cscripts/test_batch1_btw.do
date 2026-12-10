cscript

* nwbetween type(stress), type(load) and cutoff() from the native kernel 65. Stress and load agree with sna (stresscent, loadcent)
* and with the Mata code (NW_NOFASTKERNELS) on random networks; betweenness with cutoff(1..3) agrees with igraph
* betweenness(cutoff =). Reference: cscripts/ref/batch1_ref.R, 1e-9. Run from the repository root.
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

capture program drop _tb1_cmp
program _tb1_cmp
	args v col ref label
	mata: st_numscalar("__d", max(abs(st_data((1, 40), "`v'") :- tb1_csv("cscripts/batch1_fixture/`ref'.csv")[., `col'])))
	if scalar(__d) > 1e-9 {
		di as err "FAIL: `label' differs from R by " scalar(__d)
		exit 9
	}
	di as txt "PASS: `label'"
end

nwclear
foreach m in AC AU AD {
	mata: M_`m' = tb1_csv("cscripts/batch1_fixture/`m'.csv")
	local dir = cond("`m'" == "AD", "directed", "undirected")
	nwset, mat(M_`m') `dir' name(`m') nooutput
}
foreach m in AC AU AD {
	nwbetween `m', generate(st_`m') type(stress) silent replace
	_tb1_cmp st_`m' 1 ref_btw_`m' "type(stress) `m' = sna stresscent"
	nwbetween `m', generate(lo_`m') type(load) silent replace
	_tb1_cmp lo_`m' 2 ref_btw_`m' "type(load) `m' = sna loadcent"
	forvalues k = 1/3 {
		nwbetween `m', generate(c`k'_`m') cutoff(`k') silent replace
		_tb1_cmp c`k'_`m' `=2+`k'' ref_btw_`m' "betweenness cutoff(`k') `m' = igraph"
	}
}

* cutoff() larger than the diameter changes nothing
nwbetween AC, generate(full) silent replace
nwbetween AC, generate(cbig) cutoff(100) silent replace
assert reldif(full, cbig) < 1e-12 | (full == 0 & cbig == 0)

* native = Mata on random networks (directed, undirected, and a directed one symmetrized)
foreach d in directed undirected {
	qui nwrandom 250, prob(0.02) `d' name(r_`d')
	foreach t in stress load {
		nwbetween r_`d', generate(n_`d'_`t') type(`t') silent replace
		global NW_NOFASTKERNELS 1
		nwbetween r_`d', generate(m_`d'_`t') type(`t') silent replace
		global NW_NOFASTKERNELS
		qui gen double __dd = abs(n_`d'_`t' - m_`d'_`t')
		qui sum __dd
		if r(max) > 1e-9 {
			di as err "FAIL: native `t' differs from the Mata code (`d') by " r(max)
			exit 9
		}
		drop __dd
		di as txt "PASS: `t' `d', native = Mata"
	}
}
nwbetween r_directed, generate(ns) type(stress) sym silent replace
global NW_NOFASTKERNELS 1
nwbetween r_directed, generate(ms) type(stress) sym silent replace
global NW_NOFASTKERNELS
qui gen double __dd = abs(ns - ms)
qui sum __dd
assert r(max) < 1e-9
drop __dd
di as txt "PASS: stress, sym, native = Mata"

* cutoff with options that do not take it
capture nwbetween AC, generate(x) cutoff(2) type(load)
assert _rc == 198
capture nwbetween AC, generate(x) cutoff(-1)
assert _rc == 198
