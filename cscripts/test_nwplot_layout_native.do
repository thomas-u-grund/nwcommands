cscript

do unw_core.do

* nwplot layout(frucht) and layout(stress): the native kernel (plugin generation 16 or newer) gives the same coordinates as the Mata code, for an
* unvalued and a valued network, from the same random-number seed; with the plugin unusable (NW_NOFASTKERNELS) the Mata code runs
* and gives the same picture.  (The force-directed iteration amplifies rounding differences, about a factor 1e3 per ten iterations,
* so the comparison uses 15 iterations; the native routine itself is checked against a plain loop in native/test/test_kernels.c.)  Prints "layout native: all passed" on success.  Without a plugin of generation 16 the native part is
* reported as NOT TESTED (the comparison needs the CI-built binary of the platform).

set graphics off

mata:
real scalar lnt_gen()
{
	return(nwg_comb_version())
}
end

capture program drop lnt_cmp
program lnt_cmp
	* lnt_cmp netname opts: coordinates with the plugin and without it, same seed
	args net opts
	capture drop __lx1 __ly1 __lx2 __ly2
	global NW_NOFASTKERNELS ""
	set seed 4711
	nwplot `net', layout(frucht, iterations(15)) `opts' generate(__lx1 __ly1) replace
	global NW_NOFASTKERNELS "1"
	set seed 4711
	nwplot `net', layout(frucht, iterations(15)) `opts' generate(__lx2 __ly2) replace
	global NW_NOFASTKERNELS ""
	qui gen double __ld = max(abs(__lx1 - __lx2), abs(__ly1 - __ly2)) in 1/40
	qui summ __ld
	di as txt "  largest difference of the coordinates: " r(max)
	assert r(max) < 1e-8
	qui count in 1/40 if missing(__lx1)
	assert r(N) == 0
	drop __lx1 __ly1 __lx2 __ly2 __ld
end

capture program drop lnt_cmps
program lnt_cmps
	* lnt_cmps netname: layout(stress) with the plugin and without it
	args net n
	capture drop __lx1 __ly1 __lx2 __ly2
	global NW_NOFASTKERNELS ""
	nwplot `net', layout(stress) generate(__lx1 __ly1) replace
	local s1 = r(stress)
	global NW_NOFASTKERNELS "1"
	nwplot `net', layout(stress) generate(__lx2 __ly2) replace
	local s2 = r(stress)
	global NW_NOFASTKERNELS ""
	qui gen double __ld = max(abs(__lx1 - __lx2), abs(__ly1 - __ly2)) in 1/`n'
	qui summ __ld
	di as txt "  stress: largest difference of the coordinates " r(max) ", stress " `s1' " and " `s2'
	assert r(max) < 1e-6
	assert abs(`s1' - `s2') < 1e-6 * (1 + abs(`s2'))
	drop __lx1 __ly1 __lx2 __ly2 __ld
end

clear
nwclear
set seed 12
qui nwrandom 40, prob(0.1) name(g1) undirected
qui nwrandom 40, prob(0.1) weights(0.5, 0.3, 0.2) name(g2) undirected

qui nwrandom 60, prob(0.07) name(g3) undirected
qui nwsmall 150, k(2) prob(0.1) name(g4) undirected

mata: st_numscalar("__lnt_gen", lnt_gen())
local gen = scalar(__lnt_gen)
di as txt "plugin generation: `gen'"

* the fallback alone (also the case of an old or missing plugin): the Mata code draws the picture
global NW_NOFASTKERNELS "1"
set seed 4711
nwplot g1, layout(frucht, iterations(30)) generate(__fx __fy) replace
global NW_NOFASTKERNELS ""
qui count in 1/40 if missing(__fx)
assert r(N) == 0
drop __fx __fy
di as txt "fallback (plugin not used): ok"

if `gen' >= 16 {
	lnt_cmp g1 ""
	lnt_cmp g2 ""
	lnt_cmps g3 60
	lnt_cmps g4 150
	* the plugin hidden: the same call still works and gives the same picture
	di as txt "native equals Mata: ok"
}
else {
	di as err "NOT TESTED: the plugin of this platform is older than generation 16 (build it with make -C native macos)"
}
di as txt "layout native: all passed"
