// nwtseries: change statistics, further statistics and cumulative windows, checked window by window
clear all
adopath ++ "`c(pwd)'"
adopath ++ "`c(pwd)'/lib"
adopath ++ "`c(pwd)'/lib/plugins/macos"
set seed 11

// a random directed contact network with 12 nodes over 40 time points, and a gap without any tie (20 to 29)
set obs 150
gen s = "n" + string(1 + mod(_n, 12))
gen r = "n" + string(1 + floor(runiform() * 12))
gen t = floor(runiform() * 40)
drop if s == r
drop if t >= 20 & t < 30
nwset s r, eventtime(t) name(ev)

local net ties stable formed dissolved jaccard persistence reciprocity transitivity avgpath
foreach cum in "" cumulative {
	nwtseries ev, width(10) from(0) to(40) stats(`net') `cum' clear
	assert r(windows) == 4
	assert "`r(cumulative)'" == "`cum'"
	matrix S = r(series)
	forvalues w = 1/4 {
		local a = cond("`cum'" == "", 10 * (`w' - 1), 0)
		local b = 10 * `w'
		assert S[`w', 1] == `a' & S[`w', 2] == `b'
		qui nwattime ev, from(`a') to(`b') name(now) replace
		qui nwsummarize now, silent
		local ties = r(arcs)
		assert S[`w', 3] == `ties'
		if `w' == 1 {
			// nothing to compare the first window with
			forvalues k = 4/8 {
				assert missing(S[1, `k'])
			}
		}
		else {
			local pa = cond("`cum'" == "", `a' - 10, 0)
			local pb = `b' - 10
			qui nwattime ev, from(`pa') to(`pb') name(before) replace
			qui nwturnover before now, generate(x) replace silent
			local k 3
			foreach s in stable formed dissolved jaccard persistence {
				local ++k
				local want = r(`s')
				assert reldif(S[`w', `k'], `want') < 1e-12 | (missing(S[`w', `k']) & missing(`want'))
			}
		}
		if `ties' > 0 {
			qui nwsummarize now, detail
			local rc = r(reciprocity)
			local tr = r(transitivity)
			assert reldif(S[`w', 9], `rc') < 1e-12
			assert reldif(S[`w', 10], `tr') < 1e-12 | (missing(S[`w', 10]) & missing(`tr'))
			qui nwgeodesic now, name(geo)
			local L = cond(r(avgpath) < 0, r(avgpath_connected), r(avgpath))
			assert reldif(S[`w', 11], `L') < 1e-12
			capture nwdrop geo
		}
		else {
			assert missing(S[`w', 9]) & missing(S[`w', 10]) & missing(S[`w', 11])
		}
	}
	// no temporary network is left
	foreach tmp in __nwts_view __nwts_prev __nwts_geo {
		capture nwname `tmp'
		assert _rc
	}
}
di "PASS network statistics"

// node statistics
local node evcent pagerank clustering constraint jaccard
nwtseries ev, width(10) from(0) to(40) nstats(`node') clear
assert _N == 4 * 12
tempfile series
save `series'
forvalues w = 1/4 {
	local a = 10 * (`w' - 1)
	local b = `a' + 10
	clear
	qui nwattime ev, from(`a') to(`b') name(now) replace
	qui nwsummarize now, silent
	local ties = r(arcs)
	local have
	if `ties' > 0 {
		capture drop _all
		qui nwevcent now, generate(a_evcent) replace
		qui nwpagerank now, generate(a_pagerank) replace
		qui nwclustering now, generate(a_clustering) replace
		qui nwburt now
		gen double a_constraint = _constraint
		local have evcent pagerank clustering constraint
		if `w' > 1 {
			local pa = `a' - 10
			qui nwattime ev, from(`pa') to(`a') name(before) replace
			qui nwturnover before now, generate(a_jaccard) replace silent
			local have `have' jaccard
		}
		keep a_*
		keep in 1/12
		gen node = _n
		tempfile hand
		qui save `hand', replace
		use `series', clear
		qui keep if tfrom == `a'
		assert _N == 12
		qui merge 1:1 node using `hand', nogen assert(match)
		foreach s of local have {
			assert reldif(`s', a_`s') < 1e-6 | (missing(`s') & missing(a_`s'))
		}
		di "window `w' compared: `have'"
	}
	else {
		use `series', clear
		qui keep if tfrom == `a'
		assert missing(evcent) & missing(clustering)
		di "window `w' has no ties"
	}
}
use `series', clear
assert missing(jaccard) if tfrom == 0
qui count if !missing(evcent) & tfrom == 0
assert r(N) == 12
di "PASS node statistics"

// errors
qui nwrandom 5, prob(.5) name(u) undirected
clear
set obs 30
gen s = "n" + string(1 + mod(_n, 6))
gen r = "n" + string(1 + mod(_n + 2, 6))
gen t = _n
nwset s r, eventtime(t) name(und) undirected
capture noisily nwtseries und, width(10) stats(reciprocity) clear
assert _rc == 198
capture noisily nwtseries und, width(10) stats(nosuch) clear
assert _rc == 198
nwtseries und, width(10) cumulative stats(jaccard persistence) clear
assert jaccard < . if _n > 1
assert persistence == 1 if _n > 1
di "PASS errors"

// a larger network in memory must not change the node series (up to 3.67.1: "subscript invalid")
qui nwclear
clear
qui nwrandom 30, prob(.1) name(big)
clear
set obs 2
gen s = cond(_n == 1, "x", "z")
gen r = cond(_n == 1, "y", "x")
gen t = _n
nwset s r, eventtime(t) name(small)
nwtseries small, width(1) nstats(degree betweenness component compsize evcent pagerank clustering constraint jaccard) clear
assert _N == 2 * 3
assert label == "x" if node == 1
assert degree == 1 if label == "x"
assert degree == 0 if tfrom == 1 & label == "z"
assert degree == 1 if tfrom == 2 & label == "z"
assert jaccard < . if tfrom == 2 & label == "x"
di "PASS test_nwtseries_change"
