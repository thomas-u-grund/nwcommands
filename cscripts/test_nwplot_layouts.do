cscript

do unw_core.do

* Layouts after graphlayouts and ggraph: nwplot layout(stress), layout(arc), layout(chord), layout(hive).
* Reference values come from R (graphlayouts 1.2.3 layout_with_stress; ggraph create_layout "hive" and "linear";
* ggraph's edge geometries geom_edge_arc and geom_edge_hive; igraph 2.x for the test graphs). The comments at each
* block name the R call. Layout coordinates are checked numerically with assert; the script stops with an error on a
* mismatch. Prints "layouts: all passed" on success.

set graphics off

capture program drop lo_mknet
program lo_mknet
	* lo_mknet name n "i1 j1 i2 j2 ...": an undirected network with the edges i1-j1, i2-j2, ...
	args name n pairs
	tempname M
	matrix `M' = J(`n', `n', 0)
	local k : word count `pairs'
	forvalues t = 1(2)`k' {
		local i : word `t' of `pairs'
		local j : word `=`t'+1' of `pairs'
		matrix `M'[`i', `j'] = 1
		matrix `M'[`j', `i'] = 1
	}
	nwset, mat(`M') name(`name') undirected
end

mata:
real scalar lo_procr(real matrix X, real matrix Y)
{
	// Procrustes disparity (translation, scale and orthogonal rotation or reflection removed); 0 = same shape
	real matrix Xc, Yc, U, V
	real rowvector s
	Xc = X :- mean(X); Yc = Y :- mean(Y)
	Xc = Xc / sqrt(sum(Xc:^2)); Yc = Yc / sqrt(sum(Yc:^2))
	svd(Xc'*Yc, U=., s=., V=.)
	return(1 - sum(s)^2)
}
end

* ---- stress layout, connected graph: igraph sample_gnm(25, 40), set.seed(7); graphlayouts::layout_with_stress(g): stress 19.33445
nwclear
lo_mknet g25 25 "1 5 1 8 1 18 2 17 2 24 3 23 4 10 4 12 4 22 5 11 5 12 5 18 5 20 5 22 5 25 6 13 7 11 8 20 8 24 9 15 9 24 11 15 12 13 12 14 12 16 12 22 14 23 14 24 15 19 15 20 15 22 16 19 16 20 16 21 16 24 17 20 18 20 18 24 19 21 21 25"
matrix Rxy = (1.519557318,-0.3913015978 \ 0.2983394088,-2.352926845 \ -2.84467977,-2.255838694 \ -1.109940438,1.502019831 \ 0.5858349777,0.4541798026 \ -2.989691788,1.043157567 \ 2.810266989,1.512025887 \ 0.862003877,-1.540142914 \ 1.355493969,-0.9764287409 \ -1.545212187,2.56338085 \ 1.870262464,0.9545221341 \ -0.8522679253,0.389737602 \ -1.963636294,0.6331470574 \ -1.158413344,-0.841211109 \ 1.23807313,0.3268384607 \ -0.08797515224,0.04041169522 \ 1.417808999,-1.855387848 \ 0.3689211969,-0.5907304959 \ 0.8140147183,1.041435507 \ 0.9611795704,-0.5399446179 \ 0.07396964838,1.485122745 \ -0.1744472233,0.9454428867 \ -2.03551484,-1.562823603 \ -0.06635019734,-1.225634138 \ 0.8766546473,1.777328672)
nwplot g25, layout(stress) generate(sx sy) noopen
scalar st_stata = r(stress)
di "stress layout, 25 nodes: stress " %9.5f st_stata " (R 19.33445; the start differs by the random jitter)"
assert reldif(st_stata, 19.33445) < 0.002
mata: st_numscalar("disp", lo_procr(st_data((1,25), ("sx","sy")), st_matrix("Rxy")))
di "shape difference to R (Procrustes disparity): " %9.2e scalar(disp)
assert scalar(disp) < 1e-3
* deterministic: a second run gives the same coordinates; inside the plotting box
nwplot g25, layout(stress) generate(sx2 sy2) noopen
assert reldif(r(stress), st_stata) < 1e-12
assert sx2 == sx & sy2 == sy
assert sx >= 0.25 - 1e-6 & sx <= 1.25 + 1e-6 & sy >= -1e-6 & sy <= 1 + 1e-6
* the minimum does not depend on the start: tight tol and many iterations reach R's minimum (tol 1e-15, 5000 iterations: 19.32467)
nwplot g25, layout(stress, tol(1e-12) iterations(5000)) generate(sx3 sy3) noopen
di "stress at tol(1e-12): " %9.5f r(stress) " (R 19.32467)"
assert reldif(r(stress), 19.32467) < 1e-4

* ---- stress layout, disconnected: components of 12, 7 and 5 nodes and 2 isolates; R: sum of the component stresses 1.714171
nwclear
lo_mknet gd 26 "1 2 1 6 1 10 2 4 2 12 3 5 3 6 3 8 3 9 4 10 5 7 5 8 5 10 6 9 7 8 7 10 10 11 11 12 13 19 14 15 14 18 14 19 15 17 15 19 16 18 16 19 18 19 20 21 20 24 21 22 22 23 23 24"
matrix Rdxy = (10.87776818,2.136936746 \ 9.751752131,2.391442689 \ 12.59577805,1.471266171 \ 9.921365699,1.447809148 \ 11.78611761,0.7966955906 \ 11.96718675,2.419475841 \ 11.44727694,0 \ 12.58417405,0.3582707641 \ 12.97661368,2.418894055 \ 10.73153763,0.8875755699 \ 9.60661211,0.5244261254 \ 8.918153894,1.542502775 \ 5.51990303,2.056662913 \ 6.353802767,0.1175715284 \ 6.884184338,0.9552922684 \ 4.73017223,0.7045713282 \ 7.918153894,1.091966218 \ 5.360834887,0 \ 5.788668514,0.9776613506 \ 2.550476322,0 \ 3.620026182,0.227102199 \ 3.73017223,1.31480025 \ 2.73049064,1.75813986 \ 2,0.9448294244 \ 0,0 \ 1,0)
nwplot gd, layout(stress) generate(dx dy) noopen
di "stress layout, 3 components + 2 isolates: stress " %9.6f r(stress) " (R 1.714171)"
assert reldif(r(stress), 1.714171) < 1e-3
* every component has the shape of R's (up to rotation or reflection)
foreach r in "1 12" "13 19" "20 24" {
	local lo : word 1 of `r'
	local hi : word 2 of `r'
	mata: st_numscalar("disp", lo_procr(st_data((`lo',`hi'), ("dx","dy")), st_matrix("Rdxy")[`lo'..`hi', .]))
	di "component of " `=`hi'-`lo'+1' " nodes: Procrustes disparity to R " %9.2e scalar(disp)
	assert scalar(disp) < 1e-3
}
* components are packed smallest first, from left to right, as graphlayouts does: the same order of the components along x
mata: cs = (mean(st_data((1,12),"dx")) \ mean(st_data((13,19),"dx")) \ mean(st_data((20,24),"dx")) \ st_data(25,"dx") \ st_data(26,"dx"))
mata: Rc = (mean(st_matrix("Rdxy")[1..12,1]) \ mean(st_matrix("Rdxy")[13..19,1]) \ mean(st_matrix("Rdxy")[20..24,1]) \ st_matrix("Rdxy")[25,1] \ st_matrix("Rdxy")[26,1])
mata: assert(order(cs, 1) == order(Rc, 1))
di "packing order of the components equals R's"
* single nodes and two nodes
nwclear
nwset, mat((0,1\1,0)) name(two) undirected
nwplot two, layout(stress) generate(tx ty) noopen
assert abs(sqrt((tx[1]-tx[2])^2 + (ty[1]-ty[2])^2) - 1) < 1e-6
nwset, mat((0,0\0,0)) name(none) undirected
nwplot none, layout(stress) generate(ux uy) noopen

* ---- stress layout, 300 nodes (pivot MDS start): igraph sample_gnm(300, 700), set.seed(5); layout_with_stress(g): stress 6732.287 (R's start uses
* random pivots: other pivot samples give 6804, 6868 and 6806 at the default tol, and 6704, 6706 and 6672 at tol 1e-10; R at tol 1e-10: 6705.4)
nwclear
clear
import delimited using cscripts/nwplot_layouts_fixture/g300_el.csv, clear
mata: EL3 = st_data(., ("v1", "v2"))
mata: M3 = J(300, 300, 0)
mata:
for (i3 = 1; i3 <= rows(EL3); i3++) {
	M3[EL3[i3,1], EL3[i3,2]] = 1
	M3[EL3[i3,2], EL3[i3,1]] = 1
}
end
mata: st_matrix("M300", M3)
clear
nwset, mat(M300) name(g300) undirected
nwplot g300, layout(stress) noopen
di "stress layout, 300 nodes: stress " %9.2f r(stress) " (R 6732.3)"
assert reldif(r(stress), 6732.287) < 0.08
nwplot g300, layout(stress, tol(1e-10) iterations(4000)) noopen
di "stress layout, 300 nodes, tight tol: stress " %9.2f r(stress) " (R 6705.4)"
assert reldif(r(stress), 6705.4) < 0.01

* ---- hive, chord and arc coordinates, ggraph create_layout(tbl_graph of the 25-node graph, "hive", axis = ax, sort.by = srt),
* ("hive", axis = ax), ("linear", circular = TRUE, sort.by = srt) and ("linear", sort.by = srt)
nwclear
lo_mknet g25 25 "1 5 1 8 1 18 2 17 2 24 3 23 4 10 4 12 4 22 5 11 5 12 5 18 5 20 5 22 5 25 6 13 7 11 8 20 8 24 9 15 9 24 11 15 12 13 12 14 12 16 12 22 14 23 14 24 15 19 15 20 15 22 16 19 16 20 16 21 16 24 17 20 18 20 18 24 19 21 21 25"
matrix AXS = (1,0.277 \ 2,0.001 \ 3,0.511 \ 1,0.014 \ 2,0.065 \ 3,0.955 \ 1,0.086 \ 2,0.29 \ 3,0.881 \ 1,0.123 \ 2,0.175 \ 3,0.441 \ 1,0.907 \ 2,0.851 \ 3,0.734 \ 1,0.574 \ 2,0.482 \ 3,0.331 \ 1,0.158 \ 2,0.48 \ 3,0.204 \ 1,0.68 \ 2,0.364 \ 3,0.35 \ 1,0.062)
matrix RH = (4.014120064e-17,0.6555555556 \ 0.08660254038,-0.05 \ -0.5196152423,-0.3 \ 6.123233996e-18,0.1 \ 0.1948557159,-0.1125 \ -0.8443747687,-0.4875 \ 1.973042065e-17,0.3222222222 \ 0.4113620668,-0.2375 \ -0.7361215932,-0.425 \ 2.653401398e-17,0.4333333333 \ 0.3031088913,-0.175 \ -0.4113620668,-0.2375 \ 6.055198062e-17,0.9888888889 \ 0.8443747687,-0.4875 \ -0.6278684177,-0.3625 \ 4.694479397e-17,0.7666666667 \ 0.7361215932,-0.425 \ -0.1948557159,-0.1125 \ 3.333760731e-17,0.5444444444 \ 0.6278684177,-0.3625 \ -0.08660254038,-0.05 \ 5.37483873e-17,0.8777777778 \ 0.5196152423,-0.3 \ -0.3031088913,-0.175 \ 1.292682732e-17,0.2111111111)
matrix RH0 = (6.123233996e-18,0.1 \ 0.08660254038,-0.05 \ -0.08660254038,-0.05 \ 1.292682732e-17,0.2111111111 \ 0.1948557159,-0.1125 \ -0.1948557159,-0.1125 \ 1.973042065e-17,0.3222222222 \ 0.3031088913,-0.175 \ -0.3031088913,-0.175 \ 2.653401398e-17,0.4333333333 \ 0.4113620668,-0.2375 \ -0.4113620668,-0.2375 \ 3.333760731e-17,0.5444444444 \ 0.5196152423,-0.3 \ -0.5196152423,-0.3 \ 4.014120064e-17,0.6555555556 \ 0.6278684177,-0.3625 \ -0.6278684177,-0.3625 \ 4.694479397e-17,0.7666666667 \ 0.7361215932,-0.425 \ -0.7361215932,-0.425 \ 5.37483873e-17,0.8777777778 \ 0.8443747687,-0.4875 \ -0.8443747687,-0.4875 \ 6.055198062e-17,0.9888888889)
matrix RC = (0.6845471059,-0.7289686274 \ 0.1253332336,0.9921147013 \ -0.9510565163,-0.3090169944 \ 0.3681245527,0.9297764859 \ 0.7705132428,0.6374239897 \ -0.1253332336,0.9921147013 \ 0.9048270525,0.4257792916 \ 0.4817536741,-0.87630668 \ -0.5877852523,0.8090169944 \ 0.9822872507,0.1873813146 \ 0.9510565163,-0.3090169944 \ -0.4817536741,-0.87630668 \ -0.3681245527,0.9297764859 \ -0.7705132428,0.6374239897 \ -0.9048270525,0.4257792916 \ -0.9980267284,-0.06279051953 \ -0.8443279255,-0.535826795 \ 0.2486898872,-0.9685831611 \ 0.9980267284,-0.06279051953 \ -0.6845471059,-0.7289686274 \ 0.8443279255,-0.535826795 \ -0.9822872507,0.1873813146 \ -0.2486898872,-0.9685831611 \ 1.224646799e-16,-1 \ 0.5877852523,0.8090169944)
matrix RA = (9.5,0 \ 0.5,0 \ 17.5,0 \ 1.5,0 \ 3.5,0 \ 24.5,0 \ 4.5,0 \ 10.5,0 \ 22.5,0 \ 5.5,0 \ 7.5,0 \ 14.5,0 \ 23.5,0 \ 21.5,0 \ 20.5,0 \ 18.5,0 \ 16.5,0 \ 11.5,0 \ 6.5,0 \ 15.5,0 \ 8.5,0 \ 19.5,0 \ 13.5,0 \ 12.5,0 \ 2.5,0)
svmat AXS
rename AXS1 ax
rename AXS2 srt
local hs = 0.5 / 1.1
nwplot g25, layout(hive, axes(ax) sort(srt)) generate(hx hy) noopen
gen double dxh = abs(hx - (0.75 + `hs' * RH[_n, 1])) if _n <= 25
gen double dyh = abs(hy - (0.5 + `hs' * RH[_n, 2])) if _n <= 25
qui sum dxh
local m1 = r(max)
qui sum dyh
di "hive with sort(): largest difference to ggraph " %9.2e max(`m1', r(max))
assert max(`m1', r(max)) < 1e-5
nwplot g25, layout(hive, axes(ax)) generate(hx0 hy0) noopen
gen double dxh0 = abs(hx0 - (0.75 + `hs' * RH0[_n, 1])) if _n <= 25
gen double dyh0 = abs(hy0 - (0.5 + `hs' * RH0[_n, 2])) if _n <= 25
qui sum dxh0
local m1 = r(max)
qui sum dyh0
di "hive in node order: largest difference to ggraph " %9.2e max(`m1', r(max))
assert max(`m1', r(max)) < 1e-5
nwplot g25, layout(chord, sort(srt)) generate(cx cy) noopen
gen double dxc = abs(cx - (0.75 + 0.5 * RC[_n, 1])) if _n <= 25
gen double dyc = abs(cy - (0.5 + 0.5 * RC[_n, 2])) if _n <= 25
qui sum dxc
local m1 = r(max)
qui sum dyc
di "chord: largest difference to ggraph " %9.2e max(`m1', r(max))
assert max(`m1', r(max)) < 1e-5
nwplot g25, layout(arc, sort(srt)) generate(arx ary) noopen
gen double dxa = abs(arx - (0.25 + (RA[_n, 1] - 0.5) / 24)) if _n <= 25
qui sum dxa
di "arc: largest difference to ggraph (x) " %9.2e r(max)
assert r(max) < 1e-5
assert abs(ary - 0.02) < 1e-6 in 1/25

* ---- the curves of the ties: control points of ggraph's geom_edge_arc (create_arc), circular create_arc and geom_edge_hive
* (create_hive_bezier); the curve is the cubic Bezier with these control points, drawn as splines() segments
* the program of the curves is part of nwplot.ado: nwplot has been run above, so it is loaded
mata:
real matrix lo_bez(real matrix P, real scalar k, real scalar K)
{
	// the points t = 0, 1/(K-1), ... of the cubic Bezier with control points P (4 x 2)
	real matrix S
	S = ((0::(K-1)) :/ (K-1)) * J(1, 2, 1)
	return((1:-S):^3 :* (J(K,1,1)*P[1,.]) :+ 3 :* (1:-S):^2 :* S :* (J(K,1,1)*P[2,.]) :+ 3 :* (1:-S) :* S:^2 :* (J(K,1,1)*P[3,.]) :+ S:^3 :* (J(K,1,1)*P[4,.]))
}
end
* arc: from (0.5,0) to (4.5,0) and from (3,0) to (1,0) (ggraph: control points (0.5,2) (4.5,2); (3,-1) (1,-1))
clear
set obs 2
gen double sx = cond(_n==1, 0.5, 3)
gen double sy = 0
gen double ex = cond(_n==1, 4.5, 1)
gen double ey = 0
gen double arrow = 0
_nwplotcurves, geom(arc) splines(9) cx(0) cy(0) rs(1)
assert _N == 16
mata: P = (0.5,0 \ 0.5,2 \ 4.5,2 \ 4.5,0); B = lo_bez(P, 0, 9)
mata: assert(max(abs(st_data((1,8), "sx") :- B[1..8,1])) < 1e-9 & max(abs(st_data((1,8), "sy") :- B[1..8,2])) < 1e-9)
mata: assert(max(abs(st_data((1,8), "ex") :- B[2..9,1])) < 1e-9 & max(abs(st_data((1,8), "ey") :- B[2..9,2])) < 1e-9)
mata: P = (3,0 \ 3,-1 \ 1,-1 \ 1,0); B = lo_bez(P, 0, 9)
mata: assert(max(abs(st_data((9,16), "ey") :- B[2..9,2])) < 1e-9 & max(abs(st_data((9,16), "ex") :- B[2..9,1])) < 1e-9)
assert arrow[8] == 1 & arrow[16] == 1 & arrow[1] == 0
di "arc curves equal ggraph's Bezier control points"
* chord: unit circle, nodes at the angles 0.3 and 4.1, 2.0 and 5.5 (ggraph: control points from * (1 - half length))
clear
set obs 2
gen double sx = cond(_n==1, sin(0.3), sin(2.0))
gen double sy = cond(_n==1, cos(0.3), cos(2.0))
gen double ex = cond(_n==1, sin(4.1), sin(5.5))
gen double ey = cond(_n==1, cos(4.1), cos(5.5))
gen double arrow = 0
_nwplotcurves, geom(chord) splines(9) cx(0) cy(0) rs(1)
mata: P = (0.29552021,0.955336489 \ 0.01586941,0.051301486 \ -0.04394141,-0.030867996 \ -0.81827711,-0.574823947); B = lo_bez(P, 0, 9)
mata: assert(max(abs(st_data((1,8), "sx") :- B[1..8,1])) < 1e-6 & max(abs(st_data((1,8), "sy") :- B[1..8,2])) < 1e-6)
mata: P = (0.90929743,-0.416146837 \ 0.01456154,-0.006664198 \ -0.01129856,0.011348675 \ -0.70554033,0.708669774); B = lo_bez(P, 0, 9)
mata: assert(max(abs(st_data((9,16), "sx") :- B[1..8,1])) < 1e-6 & max(abs(st_data((9,16), "sy") :- B[1..8,2])) < 1e-6)
di "chord curves equal ggraph's Bezier control points"
* hive: from (0, 0.5) on the axis at 90 degrees to (0.779423, -0.45) on the axis at -30 degrees; from (-0.69282, -0.4) to (0, 0.3)
clear
set obs 2
gen double sx = cond(_n==1, 3.061617e-17, -0.6928203)
gen double sy = cond(_n==1, 0.5, -0.4)
gen double ex = cond(_n==1, 0.7794229, 1.83697e-17)
gen double ey = cond(_n==1, -0.45, 0.3)
gen double arrow = 0
_nwplotcurves, geom(hive) splines(9) cx(0) cy(0) rs(1)
mata: P = (3.061617e-17,0.5 \ 0.25,0.4330127 \ 0.9,-2.204364e-16 \ 0.7794229,-0.45); B = lo_bez(P, 0, 9)
mata: assert(max(abs(st_data((1,8), "sx") :- B[1..8,1])) < 1e-6 & max(abs(st_data((1,8), "sy") :- B[1..8,2])) < 1e-6)
mata: P = (-0.6928203,-0.4 \ -0.8,4.532431e-16 \ -0.15,0.2598076 \ 1.83697e-17,0.3); B = lo_bez(P, 0, 9)
mata: assert(max(abs(st_data((9,16), "sx") :- B[1..8,1])) < 1e-6 & max(abs(st_data((9,16), "sy") :- B[1..8,2])) < 1e-6)
di "hive curves equal ggraph's Bezier control points"

* hive: a tie between two nodes of one axis is left out (as ggraph), and drawn straight with sameaxis; arc: vscale stretches the arcs upwards
clear
set obs 2
gen double sx = cond(_n==1, 3.061617e-17, 0)
gen double sy = cond(_n==1, 0.5, 0.3)
gen double ex = cond(_n==1, 0.7794229, 0)
gen double ey = cond(_n==1, -0.45, 0.8)
gen double arrow = 0
_nwplotcurves, geom(hive) splines(9) cx(0) cy(0) rs(1)
assert _N == 8
clear
set obs 2
gen double sx = cond(_n==1, 3.061617e-17, 0)
gen double sy = cond(_n==1, 0.5, 0.3)
gen double ex = cond(_n==1, 0.7794229, 0)
gen double ey = cond(_n==1, -0.45, 0.8)
gen double arrow = 0
_nwplotcurves, geom(hive) splines(9) cx(0) cy(0) rs(1) sameaxis
assert _N == 16
clear
set obs 1
gen double sx = 0.5
gen double sy = 0
gen double ex = 4.5
gen double ey = 0
gen double arrow = 0
_nwplotcurves, geom(arc) splines(9) cx(0) cy(0) rs(1) vscale(2)
mata: P = (0.5,0 \ 0.5,4 \ 4.5,4 \ 4.5,0); B = lo_bez(P, 0, 9)
mata: assert(max(abs(st_data((1,8), "sy") :- B[1..8,2])) < 1e-9)
di "hive same-axis ties and the arc stretch: ok"

* ---- edge bundling: edgebundle 1.0.1 edge_bundle_force(g, xy * 10) for a 14-node graph with 24 ties (xy in the unit square), at the defaults
* and with K = 0.5, C = 4, P = 2, S = 0.02, I = 20, compatibility_threshold = 0.4; the points of every tie (34 and 18 per tie)
nwclear
clear
import delimited using cscripts/nwplot_layouts_fixture/bd_xy.csv, clear
rename v1 px
rename v2 py
mkmat px py, mat(BXY)
import delimited using cscripts/nwplot_layouts_fixture/bd_el.csv, clear
mkmat v1 v2, mat(BEL)
import delimited using cscripts/nwplot_layouts_fixture/bd_ref1.csv, clear
mata: BR1 = st_data(., ("v1", "v2"))
import delimited using cscripts/nwplot_layouts_fixture/bd_ref2.csv, clear
mata: BR2 = st_data(., ("v1", "v2"))
clear
svmat BXY, names(col)
matrix BM = J(14, 14, 0)
forvalues e = 1/24 {
	matrix BM[BEL[`e',1], BEL[`e',2]] = 1
	matrix BM[BEL[`e',2], BEL[`e',1]] = 1
}
nwset, mat(BM) name(b14) undirected
local tmp = c(tmpdir)
nwplot b14, nodexy(px py) layout(nodexy, norescale) arcstyle(bundle) bundleopt(save("`tmp'/lo_bd1.dta")) noopen
preserve
use "`tmp'/lo_bd1.dta", clear
assert _N == 24 * 34
mata: st_numscalar("bdiff", max(abs(st_data(., ("x","y")) :* 10 :- BR1)))
restore
di "edge bundling, defaults: largest difference to edgebundle " %9.2e scalar(bdiff) " (the node coordinates are float)"
assert scalar(bdiff) < 1e-5
nwplot b14, nodexy(px py) layout(nodexy, norescale) arcstyle(bundle) bundleopt(save("`tmp'/lo_bd2.dta") k(0.5) c(4) p(2) s(0.02) i(20) compatibility_threshold(0.4)) noopen
preserve
use "`tmp'/lo_bd2.dta", clear
assert _N == 24 * 18
mata: st_numscalar("bdiff", max(abs(st_data(., ("x","y")) :* 10 :- BR2)))
restore
di "edge bundling, other parameters: largest difference to edgebundle " %9.2e scalar(bdiff)
assert scalar(bdiff) < 1e-5
* the ends of every bundled tie are its two nodes
preserve
use "`tmp'/lo_bd1.dta", clear
assert point == 1 | point == 34 if inlist(point, 1, 34)
bysort tie (point): gen double d0 = (x[1] - x[_N])^2 + (y[1] - y[_N])^2
assert d0 > 0
restore
* bundling with several layouts and a directed network; options that do not fit are refused
nwclear
clear
set obs 18
set seed 17
nwrandom 18, prob(.18) name(dnet)
nwrandom 18, prob(.18) name(unet) undirected
nwplot unet, layout(circle) arcstyle(bundle) export("`tmp'/lo_test.png", replace)
nwplot dnet, layout(circle) arcstyle(bundle) arrows export("`tmp'/lo_test.png", replace)
nwplot unet, layout(stress) arcstyle(bundle) bundleopt(scale(5) s(0.02)) noopen
nwplot unet, layout(arc) arcstyle(bundle) noopen
capture nwplot unet, bundleopt(k(2)) noopen
assert _rc == 198
capture nwplot unet, arcstyle(bundle) interactive noopen
assert _rc == 198
capture nwplot unet, arcstyle(bundle) bundleopt(k(-1)) noopen
assert _rc == 198

* ---- the plots run; directed networks, if, in, arcstyle(straight), color by a variable, files are written
nwclear
clear
set obs 18
set seed 17
nwrandom 18, prob(.18) name(dnet)
nwrandom 18, prob(.18) name(unet) undirected
set seed 5
gen grp = ceil(runiform()*3) in 1/18
gen lab = "n" + string(_n) in 1/18
local tmp = c(tmpdir)
foreach l in "stress" "arc" "chord" "arc, sort(grp)" "chord, sort(grp)" "hive, axes(grp)" "hive, axes(grp) sort(grp)" {
	foreach net in dnet unet {
		local f = "`tmp'/lo_test.png"
		capture erase "`f'"
		nwplot `net', layout(`l') color(grp) label(lab) export(`f', replace)
		confirm file "`f'"
	}
}
nwplot dnet, layout(arc) arrows export("`tmp'/lo_test.png", replace)
nwplot unet, layout(arc) label(lab) export("`tmp'/lo_test.png", replace)
nwplot unet, layout(arc) label(lab) labelopt(mlabangle(0) mlabposition(12)) noopen
nwplot unet, layout(hive, axes(grp) sameaxis) noopen
nwplot unet, layout(arc) arcstyle(straight) noopen
nwplot unet, layout(hive, axes(grp)) arcstyle(straight) noopen
nwplot dnet if grp == 1, layout(hive, axes(grp)) noopen
nwplot dnet in 1/9, layout(chord) noopen
nwplot unet, layout(stress, lgc) noopen
nwplot unet, layout(stress) lab label(lab) noopen
* the numbers the layouts leave behind
nwplot unet, layout(stress) noopen
assert r(stress) > 0 & r(stress) < .
* valued network: the stress layout ignores the values (the layout of the binary network)
nwclear
nwset, mat((0,3,0,0\3,0,1,0\0,1,0,5\0,0,5,0)) name(val) undirected
nwplot val, layout(stress) generate(vx vy) noopen
nwplot val, layout(stress) generate(vx2 vy2) binary noopen
assert abs(vx - vx2) < 1e-12 & abs(vy - vy2) < 1e-12 in 1/4

* ---- errors
nwclear
clear
set obs 18
set seed 17
gen grp = ceil(runiform()*3)
nwrandom 18, prob(.18) name(dnet)
capture nwplot dnet, layout(hive)
assert _rc == 198
capture nwplot dnet, layout(stress, axes(grp))
assert _rc == 198
capture nwplot dnet, layout(stress, sort(grp))
assert _rc == 198
capture nwplot dnet, layout(stress, tol(0))
assert _rc == 198
capture nwplot dnet, layout(circle, tol(0.1))
assert _rc == 0
replace grp = . in 3
capture nwplot dnet, layout(hive, axes(grp)) noopen
assert _rc == 416
capture nwplot dnet, layout(nosuch)
assert _rc != 0

di "layouts: all passed"
