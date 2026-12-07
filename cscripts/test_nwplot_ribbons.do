cscript

do unw_core.do

* nwplot layout(chord, ribbons): chord diagram with segments sized by flow and ribbons.
* Reference: R circlize 0.4.18 chordDiagram() (directional = 1, direction.type = "diffHeight", link.sort = FALSE, big.gap = 6,
* small.gap = 1, start.degree = 90, clock.wise = TRUE) for a random 12-node flow matrix in 3 groups (script and files in
* cscripts/ribbons_ref: ref_chord.R). Sector angles, the positions of the ribbon ends inside the sectors and the polygons of 11
* ribbons (circos.link) are compared to 1e-9. Prints "ribbons: all passed" on success.

set graphics off

* load the Mata code of nwplot.ado (an autoloaded ado file loses its Mata block when the command ends)
findfile nwplot.ado
mata: mata set matastrict off
run "`r(fn)'"

* ---------------------------------------------------------------- 1. geometry against circlize
preserve
import delimited using cscripts/ribbons_ref/ref_m.csv, clear varnames(1) asdouble
mkmat n*, matrix(RM)
restore
local n = 12
mata: M = st_matrix("RM"); g = (J(5,1,1) \ J(4,1,2) \ J(3,1,3)); k = (1::12)
mata: sc = nwp_rib_geom(M, g, k, 6, 1, 0, 0, 0, 0)
matrix SEC = __nwp_chsec
matrix RIB = __nwp_chrib

preserve
import delimited using cscripts/ribbons_ref/ref_sectors.csv, clear varnames(1) asdouble
assert _N == 12
* circlize's angle is 90 - clockwise angle (start.degree = 90)
gen double cs = mod(90 - start, 360)
gen double ce = mod(90 - end, 360)
gen double ms = .
gen double me = .
gen double mw = .
forvalues i = 1/12 {
	replace ms = SEC[`i', 4] in `i'
	replace me = mod(SEC[`i', 5], 360) in `i'
	replace mw = SEC[`i', 3] in `i'
}
* the end of the last sector wraps; compare with mod 360
gen double d1 = min(abs(cs - ms), 360 - abs(cs - ms))
gen double d2 = min(abs(ce - me), 360 - abs(ce - me))
qui summ d1
assert r(max) < 1e-9
qui summ d2
assert r(max) < 1e-9
assert abs(mw - xmax) < 1e-12
di "sector angles equal circlize's (max difference " %9.2e max(r(max), 0) ")"
restore

* ribbon ends: positions in the sectors
preserve
import delimited using cscripts/ribbons_ref/ref_links.csv, clear varnames(1) asdouble
local nl = _N
gen int from = real(substr(rn, 2, .))
gen int to = real(substr(cn, 2, .))
gen double mlo1 = .
gen double mlo2 = .
gen double mval = .
forvalues j = 1/`nl' {
	local f = from[`j']
	local t = to[`j']
	local found 0
	forvalues r = 1/`=rowsof(RIB)' {
		if RIB[`r', 1] == `f' & RIB[`r', 2] == `t' {
			qui replace mlo1 = RIB[`r', 5] in `j'
			qui replace mlo2 = RIB[`r', 7] in `j'
			qui replace mval = RIB[`r', 3] in `j'
			local found 1
		}
	}
	assert `found' == 1
}
assert rowsof(RIB) == `nl'
assert mval == value1
assert mlo1 == x1
assert mlo2 == x2
di "positions of the " `nl' " ribbon ends equal circlize's"
restore

* polygons of 11 ribbons (every sixth link of ref_links.csv)
preserve
import delimited using cscripts/ribbons_ref/ref_links.csv, clear varnames(1) asdouble
gen int from = real(substr(rn, 2, .))
gen int to = real(substr(cn, 2, .))
mkmat from to, matrix(LK)
restore
tempname P
scalar mx = 0
preserve
import delimited using cscripts/ribbons_ref/ref_radii.csv, clear varnames(1) asdouble
local rou = rou[1]
local dh = dh[1]
restore
preserve
import delimited using cscripts/ribbons_ref/ref_polys.csv, clear varnames(1) asdouble
tempfile pol
save `pol'
restore
forvalues id = 1(6)66 {
	local f = LK[`id', 1]
	local t = LK[`id', 2]
	forvalues r = 1/`=rowsof(RIB)' {
		if RIB[`r', 1] == `f' & RIB[`r', 2] == `t' local rr = `r'
	}
	mata: P = nwp_rib_poly(90 - st_matrix("RIB")[`rr', 8], 90 - st_matrix("RIB")[`rr', 9], 90 - st_matrix("RIB")[`rr', 10], 90 - st_matrix("RIB")[`rr', 11], `rou' - `dh', `rou', 0.5, 0, 0)
	mata: st_numscalar("np", rows(P))
	preserve
	use `pol', clear
	qui keep if id == `id'
	assert _N == scalar(np)
	mata: Q = st_data(., ("x", "y")); st_numscalar("md", max(abs(Q :- P)))
	restore
	scalar mx = max(scalar(mx), scalar(md))
	assert scalar(md) < 1e-9
}
di "11 ribbon polygons equal circos.link() (max difference " %9.2e scalar(mx) ")"

* getQuadraticPoints
preserve
import delimited using cscripts/ribbons_ref/ref_quad.csv, clear varnames(1) asdouble
tempfile qd
save `qd'
restore
forvalues id = 1/5 {
	preserve
	use `qd', clear
	qui keep if id == `id'
	local th1 = th1[1]
	local th2 = th2[1]
	local r1 = r1[1]
	local r2 = r2[1]
	mata: P = nwp_rib_quad(`th1', `th2', `r1', `r2', 0.5, 0)
	mata: st_numscalar("np", rows(P))
	assert _N == scalar(np)
	mata: Q = st_data(., ("x", "y")); st_numscalar("md", max(abs(Q :- P)))
	restore
	assert scalar(md) < 1e-9
}
di "getQuadraticPoints equal for 5 angle pairs"


* ---------------------------------------------------------------- 2. the command
* a small flow table: 6 nodes, 3 groups (the matrix of the first picture of the help file)
nwclear
matrix FM = (0,10,5,2,0,0 \ 8,0,3,1,4,0 \ 4,6,0,9,0,2 \ 1,2,7,0,5,3 \ 0,5,0,6,0,8 \ 2,0,1,4,7,0)
nwset, mat(FM) name(mig) labs(A,B,C,D,E,F) directed
gen str2 grp = cond(_n <= 3, "g1", cond(_n <= 5, "g2", "g3"))
gen byte ord = 7 - _n

* the plain call: r() results, widths in proportion to the flow
nwplot mig, layout(chord, ribbons group(grp)) lab name(rb1, replace)
assert r(ribbons) == 23
matrix S = r(sectors)
matrix R = r(ribbonlist)
assert rowsof(S) == 6 & colsof(S) == 7 & rowsof(R) == 23
forvalues i = 1/6 {
	local out = 0
	local in = 0
	forvalues j = 1/6 {
		if `j' != `i' {
			local out = `out' + FM[`i', `j']
			local in = `in' + FM[`j', `i']
		}
	}
	assert S[`i', 3] == `out' + `in'
	assert S[`i', 6] == `out' & S[`i', 7] == `in'
	* the angle of the segment is the width times the scale
	assert abs((S[`i', 5] - S[`i', 4]) - S[`i', 3] * r(scale)) < 1e-9
}
* 360 degrees = the segments plus the gaps (2 small gaps in g1, 1 in g2, 3 big gaps between three groups)
local tot = 0
forvalues i = 1/6 {
	local tot = `tot' + S[`i', 5] - S[`i', 4]
}
assert abs(`tot' + 6 * 3 + 1 * 3 - 360) < 1e-9
* the first segment starts at the top, groups are contiguous
assert S[1, 4] == 0
assert S[1, 1] == 1 & S[3, 1] == 1 & S[4, 1] == 2 & S[6, 1] == 3
* every ribbon is as wide at both ends as its value
forvalues r = 1/23 {
	assert abs((R[`r', 5] - R[`r', 4]) - R[`r', 3]) < 1e-12
	assert abs((R[`r', 7] - R[`r', 6]) - R[`r', 3]) < 1e-12
	assert R[`r', 3] == FM[R[`r', 1], R[`r', 2]]
}
graph drop rb1

* start(), gap(), sgap()
nwplot mig, layout(chord, ribbons group(grp) start(90) gap(10) sgap(0)) name(rb2, replace)
matrix S2 = r(sectors)
assert S2[1, 4] == 90
assert abs(S2[2, 4] - S2[1, 5]) < 1e-12
assert abs(S2[4, 4] - S2[3, 5] - 10) < 1e-12
graph drop rb2

* sort(): the order of the nodes inside a group (ord = 7 - node number reverses the nodes, the groups stay in order)
nwplot mig, layout(chord, ribbons group(grp) sort(ord)) name(rb3, replace)
matrix S3 = r(sectors)
assert S3[3, 2] == 1 & S3[2, 2] == 2 & S3[1, 2] == 3
assert S3[6, 2] == 6
graph drop rb3

* minflow(): ties below the value are left out and the segments get narrower
nwplot mig, layout(chord, ribbons group(grp) minflow(5)) name(rb4, replace)
local cnt = 0
forvalues i = 1/6 {
	forvalues j = 1/6 {
		if `i' != `j' & FM[`i', `j'] >= 5 local cnt = `cnt' + 1
	}
}
assert `cnt' == 11
assert r(ribbons) == `cnt'
matrix S4 = r(sectors)
local w1 = 0
forvalues j = 2/6 {
	if FM[1, `j'] >= 5 local w1 = `w1' + FM[1, `j']
	if FM[`j', 1] >= 5 local w1 = `w1' + FM[`j', 1]
}
assert S4[1, 3] == `w1'
graph drop rb4

* direction, colours, track, options without effect on the numbers
foreach o in "direction(arrows)" "direction(none)" "ribboncolor(target)" "ribboncolor(group)" "ribbonalpha(0.3)" "outertrack" "noshades" "nogrouplabels" "sortflow" "palette(set2)" "palette(dark2)" "ringwidth(0.1)" {
	nwplot mig, layout(chord, ribbons group(grp) `o') name(rbx, replace)
	assert r(ribbons) == 23
	graph drop rbx
}
* without a group variable and with a threshold that removes everything but one tie
nwplot mig, layout(chord, ribbons minflow(10)) lab name(rbx, replace)
assert r(ribbons) == 1
graph drop rbx
nwplot mig, layout(chord, ribbons) name(rbx, replace)
assert r(ribbons) == 23
graph drop rbx

* an undirected network: every tie once, the segment as wide as the strength
matrix UM = (0,3,1 \ 3,0,2 \ 1,2,0)
nwset, mat(UM) name(und) undirected
nwplot und, layout(chord, ribbons) name(rbx, replace)
assert r(ribbons) == 3
matrix S5 = r(sectors)
assert S5[1, 3] == 4 & S5[2, 3] == 5 & S5[3, 3] == 3
graph drop rbx

* export
nwplot mig, layout(chord, ribbons group(grp)) export(rb_test.svg) replace
confirm file rb_test.svg
erase rb_test.svg
graph drop _all

* errors
capture nwplot mig, layout(circle, ribbons)
assert _rc == 198
capture nwplot mig, layout(chord, group(grp))
assert _rc == 198
capture nwplot mig, layout(chord, minflow(2))
assert _rc == 198
capture nwplot mig, layout(chord, ribbons ribboncolor(group))
assert _rc == 198
capture nwplot mig, layout(chord, ribbons ribboncolor(foo))
assert _rc != 0
capture nwplot mig, layout(chord, ribbons direction(foo))
assert _rc != 0
capture nwplot mig, layout(chord, ribbons ribbonalpha(2))
assert _rc == 198
capture nwplot mig, layout(chord, ribbons ringwidth(0.7))
assert _rc == 198
capture nwplot mig, layout(chord, ribbons minflow(100))
assert _rc == 198
capture nwplot mig, layout(chord, ribbons group(nosuchvar))
assert _rc == 111
capture nwplot mig, layout(chord, ribbons palette(foo))
assert _rc != 0

* generate() still works with the plain chord layout
nwplot mig, layout(chord) generate(cx cy) name(rbx, replace)
assert cx[1] < .
graph drop _all

di "ribbons: all passed"
