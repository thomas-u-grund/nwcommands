* Cross-check of the group centrality, efficiency, small-world, rich-club, Girvan-Newman and k-clique options against
* reference values (networkx 3.7 and exact enumeration of the shortest paths, cscripts/sna1_fixture)
clear all
set more off
local fx "cscripts/sna1_fixture"

capture program drop chk
program chk
	args value expected label
	global sna1_n = $sna1_n + 1
	if !(reldif(`value', `expected') < 1e-9 | (`expected' == -999 & `value' >= .)) {
		global sna1_bad = $sna1_bad + 1
		if $sna1_bad <= 25 di "MISMATCH `label': got " `value' " expected " `expected'
	}
end
global sna1_n 0
global sna1_bad 0

import delimited using "`fx'/expected.csv", clear varnames(1) case(preserve) asdouble
tempfile exp
save `exp'

foreach g in er ws karate dir disc plc comm {
	nwclear
	clear
	import delimited using "`fx'/nodes.csv", clear varnames(1) asdouble
	keep if graph == "`g'"
	sort node
	local n = _N
	mata: nwsna1_grp = st_data(., "grp")
	use `exp', clear
	keep if graph == "`g'"
	qui su value if measure == "directed", meanonly
	local dir = r(mean)
	import delimited using "`fx'/edges.csv", clear varnames(1) asdouble
	keep if graph == "`g'"
	mata: nwsna1_E = st_data(., ("from", "to"))
	mata: nwsna1_A = J(`n', `n', 0)
	mata: for (i = 1; i <= rows(nwsna1_E); i++) nwsna1_A[nwsna1_E[i, 1], nwsna1_E[i, 2]] = 1
	if !`dir' mata: nwsna1_A = (nwsna1_A + nwsna1_A') :> 0
	clear
	if `dir' nwset, mat(nwsna1_A) name(`g') directed
	else nwset, mat(nwsna1_A) name(`g') undirected
	qui set obs `n'
	qui gen grp = .
	mata: nwsna1_g = editvalue(nwsna1_grp, 0, .)
	mata: st_store((1::`n'), "grp", nwsna1_g)
	tempfile base
	qui save `base'

	* expected values of this graph
	preserve
	use `exp', clear
	keep if graph == "`g'"
	local N = _N
	forvalues i = 1/`N' {
		local m = measure[`i']
		local k = key[`i']
		local v`m'_`k' = value[`i']
	}
	restore

	* group centrality
	qui nwdegree `g', group(grp)
	matrix T = r(table)
	forvalues j = 1/3 {
		chk T[`j',2] `vgdeg_out_`j'' "`g' degree out `j'"
		if `dir' chk T[`j',4] `vgdeg_in_`j'' "`g' degree in `j'"
	}
	qui nwcloseness `g', group(grp)
	matrix T = r(table)
	forvalues j = 1/3 {
		chk T[`j',2] `vclo_far_`j'' "`g' farness `j'"
		chk T[`j',4] `vclo_`j'' "`g' closeness `j'"
	}
	if `dir' {
		qui nwcloseness `g', group(grp) reverse
		matrix T = r(table)
		forvalues j = 1/3 {
			chk T[`j',2] `vclorev_far_`j'' "`g' rev farness `j'"
			chk T[`j',4] `vclorev_`j'' "`g' rev closeness `j'"
		}
	}
	qui nwbetween `g', group(grp)
	matrix T = r(table)
	forvalues j = 1/3 {
		chk T[`j',2] `vbtw_`j'' "`g' betweenness `j'"
	}

	* efficiency
	qui nwsummarize `g', efficiency
	chk r(global_efficiency) `vgeff_0' "`g' global efficiency"
	chk r(local_efficiency) `vleff_0' "`g' local efficiency"

	if !`dir' {
		qui nwsummarize `g', smallworld reps(2) niter(3) seed(7)
		chk r(sw_transitivity) `vsw_c_0' "`g' transitivity"
		chk r(sw_clustering) `vsw_cavg_0' "`g' average clustering"
		chk r(sw_pathlength) `vsw_l_0' "`g' path length"

		qui nwassortativity `g', richclub
		matrix T = r(table)
		chk rowsof(T) `vrich_n_0' "`g' rich club rows"
		forvalues i = 1/`=rowsof(T)' {
			chk T[`i',4] `vrich_`=`i'-1'' "`g' rich club `i'"
		}

		qui nwcommunity `g', algorithm(girvannewman) generate(gn) replace
		chk r(modularity) `vgn_q_0' "`g' GN modularity"
		chk r(communities) `vgn_n_0' "`g' GN communities"

		foreach k in 3 4 {
			qui nwcommunity `g', algorithm(kclique) k(`k') generate(kc) overlap replace
			local C = r(communities)
			chk `C' `vkc_n_`k'' "`g' `k'-clique communities"
			forvalues v = 1/`n' {
				chk kc_n[`v'] `vkc_m`k'_`v'' "`g' `k'-clique memberships of node `v'"
			}
			* the communities themselves: sum of the node numbers against size (the key)
			forvalues c = 1/`C' {
				qui gen long __ni = _n * (kc_`c' == 1) if _n <= `n'
				qui su __ni, meanonly
				local s = r(sum)
				qui count if kc_`c' == 1
				local size = r(N)
				drop __ni
				capture confirm number `vkc_c`k'_`s''
				if _rc local vkc_c`k'_`s' .
				chk `size' `vkc_c`k'_`s'' "`g' `k'-clique community `c'"
				drop kc_`c'
			}
			capture drop kc_*
			capture drop kc kc_n
		}
	}
	di "done `g': $sna1_n checks, $sna1_bad mismatches"
}
di "cross-check: $sna1_n checks, $sna1_bad mismatches"
if $sna1_bad == 0 di "PASS test_sna1_crosscheck"
else {
	di "FAIL test_sna1_crosscheck"
	exit 9
}
