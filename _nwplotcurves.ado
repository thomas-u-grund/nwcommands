*! _nwplotcurves: the ties of nwplot layout(arc), layout(chord) and layout(hive) as curves (internal helper)
capture program drop _nwplotcurves
// Ties as cubic Bezier curves, drawn as splines segments in the variables sx sy ex ey (and arrow, which is 1 for the
// last segment of a tie): geom(arc) is ggraph's geom_edge_arc() on a linear layout (the two control points stand at
// half the length of the tie, at right angles to it, on its left), geom(chord) the same on a circular layout (the control
// points are pulled to the centre by half the length of the tie over the radius rs), geom(hive) is geom_edge_hive()
// (control points at the radii of the end points and a quarter and three quarters of the way round between the axes; a
// tie between two nodes of one axis stays straight). cx, cy: centre; rs: radius (chord), or the plot units of the unit
// radius (hive).
program _nwplotcurves
	version 9.0
	syntax, geom(string) splines(integer) cx(real) cy(real) rs(real) [sameaxis vscale(real 1)]
	tempvar th b1x b1y b2x b2y a1 a2 ff m1 m2 r1 r2 d lid llid t0 t1 hh
	gen double `d' = sqrt((ex - sx)^2 + (ey - sy)^2) / 2
	if "`geom'" == "arc" {
		gen double `th' = atan2(ey - sy, ex - sx) + _pi / 2
		gen double `b1x' = sx + cos(`th') * `d'
		gen double `b1y' = sy + sin(`th') * `d' * `vscale'
		gen double `b2x' = ex + cos(`th') * `d'
		gen double `b2y' = ey + sin(`th') * `d' * `vscale'
	}
	if "`geom'" == "chord" {
		gen double `b1x' = `cx' + (sx - `cx') * (1 - `d' / `rs')
		gen double `b1y' = `cy' + (sy - `cy') * (1 - `d' / `rs')
		gen double `b2x' = `cx' + (ex - `cx') * (1 - `d' / `rs')
		gen double `b2y' = `cy' + (ey - `cy') * (1 - `d' / `rs')
	}
	if "`geom'" == "hive" {
		gen double `a1' = atan2(sy - `cy', sx - `cx')
		replace `a1' = `a1' + 2 * _pi if `a1' < 0
		gen double `a2' = atan2(ey - `cy', ex - `cx')
		replace `a2' = `a2' + 2 * _pi if `a2' < 0
		gen byte `ff' = cond(`a1' < `a2', `a2' - `a1' < _pi, `a2' - `a1' < -_pi)
		gen double `m1' = cond(`ff', `a1', `a2')
		gen double `m2' = cond(`ff', `a2', `a1')
		replace `m2' = `m2' + 2 * _pi if `m2' < `m1'
		gen double `hh' = (`m2' - `m1') / 2
		replace `m1' = `m1' + `hh' / 2
		replace `m2' = `m2' - `hh' / 2
		gen double `r1' = sqrt((sx - `cx')^2 + (sy - `cy')^2)
		gen double `r2' = sqrt((ex - `cx')^2 + (ey - `cy')^2)
		gen double `b1x' = `cx' + `r1' * cos(cond(`ff', `m1', `m2'))
		gen double `b1y' = `cy' + `r1' * sin(cond(`ff', `m1', `m2'))
		gen double `b2x' = `cx' + `r2' * cos(cond(`ff', `m2', `m1'))
		gen double `b2y' = `cy' + `r2' * sin(cond(`ff', `m2', `m1'))
		// both ends on one axis: ggraph leaves such a tie out; with sameaxis they are straight lines
		if "`sameaxis'" == "" drop if abs(`a1' - `a2') < 0.02 | abs(abs(`a1' - `a2') - 2 * _pi) < 0.02
		replace `b1x' = sx + (ex - sx) / 3 if abs(`a1' - `a2') < 0.02 | abs(abs(`a1' - `a2') - 2 * _pi) < 0.02
		replace `b1y' = sy + (ey - sy) / 3 if abs(`a1' - `a2') < 0.02 | abs(abs(`a1' - `a2') - 2 * _pi) < 0.02
		replace `b2x' = sx + 2 * (ex - sx) / 3 if abs(`a1' - `a2') < 0.02 | abs(abs(`a1' - `a2') - 2 * _pi) < 0.02
		replace `b2y' = sy + 2 * (ey - sy) / 3 if abs(`a1' - `a2') < 0.02 | abs(abs(`a1' - `a2') - 2 * _pi) < 0.02
	}
	if _N == 0 exit
	gen long `lid' = _n
	expand `splines'
	bysort `lid': gen int `llid' = _n
	// segment j (2 ... splines) runs from t = (j-2)/(splines-1) to (j-1)/(splines-1); the rows 1 are dropped
	gen double `t0' = (`llid' - 2) / (`splines' - 1)
	gen double `t1' = (`llid' - 1) / (`splines' - 1)
	tempvar sx0 sy0 ex0 ey0
	gen double `sx0' = sx
	gen double `sy0' = sy
	gen double `ex0' = ex
	gen double `ey0' = ey
	replace sx = (1-`t0')^3 * `sx0' + 3*(1-`t0')^2*`t0' * `b1x' + 3*(1-`t0')*`t0'^2 * `b2x' + `t0'^3 * `ex0'
	replace sy = (1-`t0')^3 * `sy0' + 3*(1-`t0')^2*`t0' * `b1y' + 3*(1-`t0')*`t0'^2 * `b2y' + `t0'^3 * `ey0'
	replace ex = (1-`t1')^3 * `sx0' + 3*(1-`t1')^2*`t1' * `b1x' + 3*(1-`t1')*`t1'^2 * `b2x' + `t1'^3 * `ex0'
	replace ey = (1-`t1')^3 * `sy0' + 3*(1-`t1')^2*`t1' * `b1y' + 3*(1-`t1')*`t1'^2 * `b2y' + `t1'^3 * `ey0'
	replace arrow = (`llid' == `splines')
	drop if `llid' == 1
end
