cscript

* Distance-based centralities from the native kernel 64: nwprestige (domain, proximity, lin), nwcloseness harmonic (also with reverse)
* and nwcloseness with reverse and cutoff(). References: sna::prestige, igraph harmonic_centrality / closeness(cutoff =) and the
* Mata code (NW_NOFASTKERNELS) on random networks. cscripts/ref/batch1_ref.R, 1e-9. Run from the repository root.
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
	nwprestige `m', generate(pd_`m') type(domain) silent replace
	_tb1_cmp pd_`m' 1 ref_dist_`m' "nwprestige domain `m' = sna"
	nwprestige `m', generate(pp_`m') type(proximity) silent replace
	_tb1_cmp pp_`m' 2 ref_dist_`m' "nwprestige proximity `m' = sna"
	nwprestige `m', generate(pl_`m') type(lin) silent replace
	_tb1_cmp pl_`m' 3 ref_dist_`m' "nwprestige lin `m' = Lin's index in R"
	nwcloseness `m', harmonic generate(h_`m') silent replace
	_tb1_cmp h_`m' 4 ref_dist_`m' "nwcloseness harmonic `m' = igraph"
	nwcloseness `m', harmonic reverse generate(hr_`m') silent replace
	_tb1_cmp hr_`m' 5 ref_dist_`m' "nwcloseness harmonic reverse `m' = igraph mode(in)"
}

* closeness with in-distances and with a cutoff: igraph closeness(mode = "in" / cutoff =), normalized
foreach m in AC AD {
	mata: M = tb1_csv("cscripts/batch1_fixture/`m'.csv")
	mata: st_matrix("__ref", tb1_csv("cscripts/batch1_fixture/ref_close_`m'.csv"))
	local k 0
	foreach opt in "reverse" "cutoff(2)" "cutoff(3)" "reverse cutoff(2)" {
		local ++k
		nwcloseness `m', generate(cc_`m'`k' cf_`m'`k' cn_`m'`k') `opt' silent replace
		qui gen double __r = .
		forvalues i = 1/40 {
			qui replace __r = __ref[`i', `k'] in `i'
		}
		qui gen double __dd = abs(cc_`m'`k' - __r) if __r < . & cc_`m'`k' < .
		qui count if (__r >= .) != (cc_`m'`k' >= .)
		local nmis = r(N)
		qui sum __dd
		if r(max) > 1e-9 | `nmis' > 0 {
			di as err "FAIL: nwcloseness `m', `opt' differs from igraph (max " r(max) ", " `nmis' " missing differ)"
			exit 9
		}
		drop __r __dd
		di as txt "PASS: nwcloseness `m', `opt' = igraph"
	}
}

* native = Mata on random directed and undirected networks (prestige, harmonic)
foreach d in directed undirected {
	qui nwrandom 300, prob(0.01) `d' name(r_`d')
	foreach t in domain proximity lin {
		nwprestige r_`d', generate(np_`d'_`t') type(`t') silent replace
		global NW_NOFASTKERNELS 1
		nwprestige r_`d', generate(mp_`d'_`t') type(`t') silent replace
		global NW_NOFASTKERNELS
		qui gen double __dd = abs(np_`d'_`t' - mp_`d'_`t')
		qui sum __dd
		if r(max) > 1e-9 {
			di as err "FAIL: nwprestige `t' (`d'), native differs from the Mata code by " r(max)
			exit 9
		}
		drop __dd
	}
	nwcloseness r_`d', harmonic generate(nh_`d') silent replace
	global NW_NOFASTKERNELS 1
	nwcloseness r_`d', harmonic generate(mh_`d') silent replace
	global NW_NOFASTKERNELS
	qui gen double __dd = abs(nh_`d' - mh_`d')
	qui sum __dd
	if r(max) > 1e-9 {
		di as err "FAIL: harmonic (`d') native differs from the Mata code by " r(max)
		exit 9
	}
	drop __dd
	di as txt "PASS: prestige and harmonic `d', native = Mata"
}
nwcloseness r_directed, harmonic sym generate(nhs) silent replace
global NW_NOFASTKERNELS 1
nwcloseness r_directed, harmonic sym generate(mhs) silent replace
global NW_NOFASTKERNELS
qui gen double __dd = abs(nhs - mhs)
qui sum __dd
assert r(max) < 1e-9
drop __dd
di as txt "PASS: harmonic, sym, native = Mata"

* error paths
capture nwcloseness AC, generate(a b c) cutoff(-1)
assert _rc == 198
capture nwcloseness AC, generate(a b c) cutoff(2) alpha(2)
assert _rc == 198
