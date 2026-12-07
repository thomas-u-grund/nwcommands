do unw_core.do

* Edge cases of the layouts stress, arc, chord, hive and of arcstyle(bundle): empty and tiny networks, ties of length zero, nodes
* without coordinates, invalid parameters, repeatability. Stops with an error on a mismatch; prints "edge layouts: all passed".
* The R reference of the bundling of 150 ties (clustered nodes, many compatible ties) is edgebundle 1.0.1 edge_bundle_force(g, xy * 10)
* (cscripts/nwplot_layouts_fixture/bd60_*.csv).

set graphics off
local tmp = c(tmpdir)

* ---- bundling: no ties, one node, two nodes without ties (these ended with r(111) / r(3301))
nwclear
clear
nwrandom 6, prob(0) name(empty) undirected
nwplot empty, layout(circle) arcstyle(bundle) noopen
nwplot empty, layout(stress) arcstyle(bundle) bundleopt(save("`tmp'/ed_b0.dta")) noopen
preserve
use "`tmp'/ed_b0.dta", clear
assert _N == 0
confirm variable x y tie point
restore
nwclear
clear
nwset, mat((0,0\0,0)) name(two0) undirected
nwplot two0, layout(arc) arcstyle(bundle) noopen
nwclear
clear
nwrandom 1, prob(0) name(one)
foreach L in circle stress arc chord {
	nwplot one, layout(`L') arcstyle(bundle) noopen
}

* ---- bundling: ties of length zero (nodes at one position) and nodes without coordinates give no missing points in the other ties
nwclear
clear
nwset, mat((0,1,0,0,0,0\1,0,1,0,0,0\0,1,0,1,0,0\0,0,1,0,1,0\0,0,0,1,0,1\0,0,0,0,1,0)) name(p6) undirected
gen x = ceil(_n / 2) in 1/6
gen y = ceil(_n / 2) in 1/6
nwplot p6, layout(nodexy) nodexy(x y) arcstyle(bundle) bundleopt(save("`tmp'/ed_b1.dta")) noopen
preserve
use "`tmp'/ed_b1.dta", clear
assert !missing(x, y)
assert _N == 5 * 34
* the ties between the nodes 1 and 2, 3 and 4, 5 and 6 (one position each) stay one point; the others run between the positions
bysort tie (point): gen double len = sqrt((x[1] - x[_N])^2 + (y[1] - y[_N])^2)
assert len < 1e-9 if from == 1 & to == 2
assert len > 0.1 if from == 2 & to == 3
restore
replace x = . in 3
nwplot p6, layout(nodexy) nodexy(x y) arcstyle(bundle) bundleopt(save("`tmp'/ed_b2.dta")) noopen
preserve
use "`tmp'/ed_b2.dta", clear
* the ties of the node without a coordinate are not drawn, the others are complete
assert !missing(x, y) if !inlist(2, from, to) & !inlist(3, from, to) & from != 3 & to != 3
restore

* ---- bundling: the compatibility of many ties (computed for all ties at once) agrees with edgebundle: 150 ties between three clusters of
* nodes, many compatible pairs; edge_bundle_force(g, xy * 10) at the defaults (34 points per tie) and with C = 2, I = 20 (4 points).
* The node coordinates are rounded to float in R, as nwplot keeps them in float.
mata:
void edge_cmpb(string scalar refname, real scalar np)
{
	real matrix B, CE, P, CR
	real scalar dmax, e, u, v
	real colvector idx
	CR = st_matrix(refname)
	B = st_data(., ("from", "to", "x", "y"))
	CE = st_matrix("CEL")
	dmax = 0
	for (e = 1; e <= 150; e++) {
		u = CE[e,1]
		v = CE[e,2]
		idx = selectindex((B[.,1] :== min((u,v))) :& (B[.,2] :== max((u,v))))
		if (rows(idx) != np) _error("tie not found")
		P = B[idx, 3..4] :* 10
		if (u > v) P = P[np::1, .]
		dmax = max((dmax, max(abs(P - CR[((e-1)*np+1)::(e*np), .]))))
	}
	st_numscalar("bdiff", dmax)
}
end
nwclear
clear
import delimited using cscripts/nwplot_layouts_fixture/bd60_xy.csv, clear
rename v1 px
rename v2 py
mkmat px py, mat(CXY)
import delimited using cscripts/nwplot_layouts_fixture/bd60_el.csv, clear
mkmat v1 v2, mat(CEL)
import delimited using cscripts/nwplot_layouts_fixture/bd60_ref.csv, clear
mata: st_matrix("CR1", st_data(., ("v1", "v2")))
import delimited using cscripts/nwplot_layouts_fixture/bd60_c2_i20.csv, clear
mata: st_matrix("CR2", st_data(., ("v1", "v2")))
clear
svmat double CXY, names(col)
matrix CM = J(60, 60, 0)
forvalues e = 1/150 {
	matrix CM[CEL[`e',1], CEL[`e',2]] = 1
	matrix CM[CEL[`e',2], CEL[`e',1]] = 1
}
nwset, mat(CM) name(c60) undirected
nwplot c60, nodexy(px py) layout(nodexy, norescale) arcstyle(bundle) bundleopt(save("`tmp'/ed_b3.dta")) noopen
preserve
use "`tmp'/ed_b3.dta", clear
assert _N == 150 * 34
mata: edge_cmpb("CR1", 34)
restore
di "edge bundling of 150 clustered ties, defaults: largest difference to edgebundle " %9.2e scalar(bdiff)
assert scalar(bdiff) < 1e-5
nwplot c60, nodexy(px py) layout(nodexy, norescale) arcstyle(bundle) bundleopt(save("`tmp'/ed_b4.dta") c(2) i(20)) noopen
preserve
use "`tmp'/ed_b4.dta", clear
assert _N == 150 * 4
mata: edge_cmpb("CR2", 4)
restore
di "edge bundling of 150 clustered ties, C = 2, I = 20: largest difference to edgebundle " %9.2e scalar(bdiff)
assert scalar(bdiff) < 1e-5

* ---- bundleopt(): values that are not numbers or not allowed
nwclear
clear
set seed 3
nwrandom 14, prob(.25) name(r14) undirected
foreach o in "i_rate(abc)" "i_rate(-1)" "eps(0)" "eps(-1)" "scale(0)" "k(0)" "c(0)" "p(0)" "s(0)" "i(0)" "p_rate(0)" {
	capture nwplot r14, layout(circle) arcstyle(bundle) bundleopt(`o') noopen
	assert _rc == 198
}
nwplot r14, layout(circle) arcstyle(bundle) bundleopt(i_rate(2/3)) noopen
nwplot r14, layout(circle) arcstyle(bundle) bundleopt(i_rate(0.5) scale(1e6)) noopen
nwplot r14, layout(circle) arcstyle(bundle) bundleopt(compatibility_threshold(2)) noopen

* ---- tol(): missing and negative values are refused
capture nwplot r14, layout(stress, tol(.)) noopen
assert _rc == 198
capture nwplot r14, layout(stress, tol(-1)) noopen
assert _rc == 198
nwplot r14, layout(stress, tol(1e9)) noopen
assert r(stress) > 0 & r(stress) < .

* ---- stress: a path has stress 0, the same input gives the same output, a permuted network gives about the same stress
nwclear
clear
matrix PM = J(10, 10, 0)
forvalues i = 1/9 {
	matrix PM[`i', `i'+1] = 1
	matrix PM[`i'+1, `i'] = 1
}
nwset, mat(PM) name(path10) undirected
nwplot path10, layout(stress) noopen
assert r(stress) < 1e-4
nwclear
clear
set seed 21
nwrandom 40, prob(.08) name(base) undirected
nwplot base, layout(stress) generate(sa sb) noopen
local s0 = r(stress)
nwplot base, layout(stress) generate(sc sd) noopen
assert sa == sc & sb == sd
nwtomata base, mat(Bm)
mata: rseed(3)
forvalues p = 1/5 {
	mata: pp = order(runiform(40,1),1); st_matrix("PMt", Bm[pp,pp])
	nwclear
	clear
	nwset, mat(PMt) name(pm) undirected
	nwplot pm, layout(stress) noopen
	assert abs(r(stress) - `s0') / `s0' < 0.05
}

* ---- hive with one node, one axis, an axis variable with many levels; arc, chord and stress with one node or no ties
nwclear
clear
nwrandom 40, prob(.1) name(r40) undirected
gen a1 = 1 in 1/40
gen a40 = _n in 1/40
gen sm = _n in 1/40
replace sm = . in 7/9
nwplot r40, layout(hive, axes(a1)) generate(h1x h1y) noopen
assert !missing(h1x, h1y) in 1/40
nwplot r40, layout(hive, axes(a40)) generate(h2x h2y) noopen
assert !missing(h2x, h2y) in 1/40
nwplot r40, layout(hive, axes(a1) sort(sm) sameaxis) noopen
nwplot r40, layout(arc, sort(sm)) noopen
nwplot r40, layout(chord, sort(sm)) noopen
nwplot r40 in 1/1, layout(hive, axes(a40)) noopen
nwplot r40 in 1/1, layout(stress) noopen
nwplot r40 in 1/2, layout(stress) noopen

* ---- arc diagram: the room below the line grows with the length of the labels (long labels were cut off at the edge of the picture)
gen shortl = "n" + string(_n) in 1/40
gen longl = "a label of thirty characters" + string(_n) in 1/40
nwplot r40, layout(arc) label(shortl) generate(ax1 ay1) noopen
assert abs(ay1 - 0.17) < 1e-12 in 1/40
nwplot r40, layout(arc) label(longl) generate(ax2 ay2) noopen
assert ay2 > 0.5 & ay2 <= 0.6 in 1/40
nwplot r40, layout(arc) label(longl) labelopt(mlabangle(0)) generate(ax3 ay3) noopen
assert abs(ay3 - 0.17) < 1e-12 in 1/40
nwplot r40, layout(arc) generate(ax4 ay4) noopen
assert abs(ay4 - 0.02) < 1e-12 in 1/40

di "edge layouts: all passed"
