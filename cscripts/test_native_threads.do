cscript

clear mata
do unw_core.do
set more off

* The compiled kernels for betweenness, distance sums (closeness) and breadth-first distances take an optional number of
* threads as their last argument. The result on 8 threads must equal the serial one: exactly for the distance sums and the
* distances, up to rounding (1e-9 relative) for betweenness (a different order of summation). A plugin of an older
* release ignores the argument, so the test then compares the serial result with itself.

mata: st_local("pl", NativeGraphPluginPath())
mata: st_local("plok", strofreal(NativeGraphAvailable()))
if `plok' == 0 {
	di as txt "no native plugin for this platform: nothing to compare"
	exit
}

set seed 20260102
local n 600
set obs 6000
gen double v1 = ceil(runiform() * `n')
gen double v2 = ceil(runiform() * `n')
drop if v1 == v2
local nt = _N
set obs `=max(`n', `nt')'
gen double v3 = 1 in 1/`nt'
gen double v4 = .
program nwgraph_native, plugin using("`pl'")

* --- betweenness (kernel 1): arguments alg n directed nties threads; scores in variable 3
foreach T in 1 8 {
	replace v3 = .
	plugin call nwgraph_native v1 v2 v3, "1 `n' 1 `nt' `T'"
	mata: BC`T' = st_data((1::`n'), "v3")
	replace v3 = 1 in 1/`nt'
	replace v3 = . if _n > `nt'
}
mata: st_numscalar("bcdiff", max(abs(BC1 - BC8) :/ (1 :+ abs(BC1))))
assert scalar(bcdiff) < 1e-9
mata: st_numscalar("bcmax", max(BC1))
assert scalar(bcmax) > 0 & scalar(bcmax) < .
di "=== native betweenness: 8 threads equal the serial result REGRESSION VERIFIED ==="

* --- distance sums (kernel 25): arguments alg n nties reverse alpha threads; fetched with "99 0 0 3" into variables 5..7
gen double v5 = .
gen double v6 = .
gen double v7 = .
foreach T in 1 8 {
	plugin call nwgraph_native v1 v2 v3 v4, "25 `n' `nt' 0 .85 `T'"
	plugin call nwgraph_native v1 v2 v3 v4 v5 v6 v7, "99 0 0 3"
	mata: DS`T' = st_data((1::`n'), ("v5", "v6", "v7"))
}
mata: st_numscalar("dsdiff", max(abs(DS1 - DS8)))
assert scalar(dsdiff) == 0
mata: st_numscalar("dsreach", min(DS1[., 2]))
assert scalar(dsreach) > 0
di "=== native distance sums: 8 threads equal the serial result REGRESSION VERIFIED ==="

* --- breadth-first distances of a block of sources (kernel 2): arguments alg n directed nties source nblock threads
keep v1 v2
local nb 32
forvalues j = 1/`nb' {
	gen double b`j' = .
}
foreach T in 1 8 {
	plugin call nwgraph_native v1 v2 b1-b`nb', "2 `n' 1 `nt' 1 `nb' `T'"
	mata: BF`T' = st_data((1::`n'), "b1-b`nb'")
}
mata: st_numscalar("bfdiff", sum((BF1 :!= BF8) :& (BF1 :< .) :& (BF8 :< .)) + sum(missing(BF1) :!= missing(BF8)))
assert scalar(bfdiff) == 0
mata: st_numscalar("bfn", sum(BF1 :< .))
assert scalar(bfn) > `nb' * (`n' - 1) / 2
di "=== native breadth-first distances: 8 threads equal the serial result REGRESSION VERIFIED ==="

* --- weighted searches on a valued network (Dijkstra): kernel 47 weighted betweenness (arguments alpha directed threads), kernel 48
*     weighted distance sums (alpha threads) and kernel 49 weighted distances of a block of sources (alpha start count threads), each
*     through nwg_comb(). Betweenness on 8 threads equals the serial one up to rounding, the distances exactly.
mata:
real matrix wnet(real scalar n, real scalar m)
{
	return((ceil(runiform(m, 1) :* n), ceil(runiform(m, 1) :* n), 1 :+ floor(runiform(m, 1) :* 5)))
}
end
mata: WEL = wnet(500, 3000)
foreach dir in 0 1 {
	foreach T in 1 8 {
		mata: WB`T' = nwg_comb(47, 500, WEL, J(0, 1, .), (1, `dir', `T'), aux = ., st = .)
		mata: st_numscalar("wst", st)
		assert scalar(wst) == 0
	}
	mata: st_numscalar("wbdiff", max(abs(WB1 - WB8) :/ (1 :+ abs(WB1))))
	assert scalar(wbdiff) < 1e-9
	mata: st_numscalar("wbmax", max(WB1))
	assert scalar(wbmax) > 0 & scalar(wbmax) < .
}
foreach T in 1 8 {
	mata: WS`T' = nwg_comb(48, 500, WEL, J(0, 1, .), (1, `T'), aux = ., st = .)
	mata: st_numscalar("wst", st)
	assert scalar(wst) == 0
	mata: WD`T' = nwg_comb(49, 500, WEL, J(0, 1, .), (1, 11, 60, `T'), aux = ., st = .)
	mata: st_numscalar("wst", st)
	assert scalar(wst) == 0
}
mata: st_numscalar("wsdiff", max(abs(WS1 - WS8)))
assert scalar(wsdiff) == 0
mata: st_numscalar("wddiff", sum((WD1 :!= WD8) :& (WD1 :< .) :& (WD8 :< .)) + sum(missing(WD1) :!= missing(WD8)))
assert scalar(wddiff) == 0
mata: st_numscalar("wsreach", min(WS1[., 2]))
assert scalar(wsreach) > 0
mata: st_numscalar("wdn", sum(WD1 :< .))
assert scalar(wdn) > 60 * 250
di "=== native weighted betweenness and distances: 8 threads equal the serial result REGRESSION VERIFIED ==="
