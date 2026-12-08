*! nwplotevents 1.0.0  Plot the sequence of relational events of an event network (timeline or arc diagram)
* Copyright (C) 2026 Thomas U. Grund; part of nwcommands, free software under the GNU General Public License, version 3 (file LICENSE).
capture program drop nwplotevents
program nwplotevents, rclass
	version 16
	syntax [anything(name=netname)] [, ARC ORDer(string) FROM(string) TO(string) TOP(string) TYPE EVENTOrder ///
		MAXLabels(integer 40) LINes DOTSonly NOArrows NAME(string) SAVing(string asis) EXPort(string asis) * ]

	_nw_gfinish check, always name(`name') saving(`saving') export(`export') default(nwplotevents) cmd(nwplotevents)
	local __gn `"`r(name)'"'
	local __sv `"`r(saving)'"'
	local __ex `"`r(export)'"'

	// ---- the network: must be an event network
	_nwsyntax `netname', max(1)
	if "`istemporal'" != "true" | "`temporaltype'" != "event" {
		di "{err}{p 0 0 2}Network {bf:`netname'} is not an event network; nwplotevents needs a network declared with {help nwset}'s {bf:eventtime()} option.{p_end}"
		exit 198
	}
	local __dir = ("`directed'" == "true")
	local __net "`netname'"

	// ---- options
	if "`order'" == "" local order "activity"
	local __ords "activity first name id"
	local __oc : list posof "`order'" in __ords
	if `__oc' == 0 {
		di "{err}{p 0 0 2}order(): {bf:`order'} is not allowed; use one of {bf:activity}, {bf:first}, {bf:name}, {bf:id}.{p_end}"
		exit 198
	}
	foreach o in from to {
		if "``o''" != "" {
			capture confirm number ``o''
			if _rc {
				di "{err}{p 0 0 2}`o'(): {bf:``o'''} is not a number.{p_end}"
				exit 198
			}
		}
	}
	if "`from'" != "" & "`to'" != "" {
		if real("`from'") > real("`to'") {
			di "{err}{p 0 0 2}from() must not be larger than to().{p_end}"
			exit 198
		}
	}
	local __topk = .
	if "`top'" != "" {
		capture confirm integer number `top'
		if _rc | real("`top'") < 1 {
			di "{err}{p 0 0 2}top(): {bf:`top'} is not a positive integer.{p_end}"
			exit 198
		}
		local __topk = real("`top'")
	}
	if `maxlabels' < 0 {
		di "{err}{p 0 0 2}maxlabels() must not be negative.{p_end}"
		exit 198
	}
	if "`lines'" != "" & "`dotsonly'" != "" {
		di "{err}{p 0 0 2}lines and dotsonly cannot be combined.{p_end}"
		exit 198
	}
	local __lay = cond("`arc'" != "", "arc", "timeline")
	if "`arc'" != "" & "`eventorder'" != "" {
		di "{err}{p 0 0 2}eventorder applies to the timeline only, not to the arc diagram.{p_end}"
		exit 198
	}

	// ---- the events, as variables of a scratch data set (the data in memory come back at the end)
	preserve
	capture noisily {
		quietly clear
		capture mata: mata drop __nwpe_*
		mata: __nwpe_nm = (`netobj'->get_nodenames())'
		mata: __nwpe_E = *`netobj'->get_eventlist()
		mata: st_addobs(rows(__nwpe_E))
		mata: st_store(., st_addvar("double", ("_s", "_r", "_t", "_v")), __nwpe_E)
		quietly gen long _seq = _n
		local __ntot = _N
		if "`from'" != "" quietly drop if _t < `from'
		if "`to'" != "" quietly drop if _t > `to'
		local __nwin = _N
		if `__nwin' == 0 {
			di "{err}{p 0 0 2}No event of network {bf:`__net'} lies in the window.{p_end}"
			exit 2000
		}
		capture mata: mata which nwpe_prep()
		if _rc {
			capture mata: mata drop nwpe_*()
			quietly findfile _nwplotevents_mata.ado
			quietly run `"`r(fn)'"'
		}
		mata: nwpe_prep(`__oc', `__topk', `maxlabels', __nwpe_nm)
		local __na = real("`nact'")
		quietly drop if !_ok
		local __nev = _N
		if `__nev' == 0 {
			di "{err}{p 0 0 2}No event is left to draw.{p_end}"
			exit 2000
		}
		quietly summarize _t
		local __tmin = r(min)
		local __tmax = r(max)
		// events that share their time with another event
		quietly bysort _t: gen byte _tie = (_N > 1)
		quietly count if _tie
		local __ntie = r(N)
		quietly sort _t _seq

		// ---- groups: the value of the event (type) or, for arcs, the time
		local __nb 12
		local __typed = ("`type'" != "")
		local __types ""
		if `__typed' {
			quietly levelsof _v, local(__types)
			local __nt : word count `__types'
			if `__nt' > 12 {
				di "{err}{p 0 0 2}type: the events have `__nt' different values; at most 12 can be told apart by colour. Drop the option.{p_end}"
				exit 198
			}
			quietly egen long _g = group(_v)
		}
		else if "`arc'" != "" {
			if `__tmax' > `__tmin' quietly gen long _g = 1 + min(`__nb' - 1, floor((_t - `__tmin') / (`__tmax' - `__tmin') * `__nb'))
			else quietly gen long _g = 1
		}
		else quietly gen long _g = 1
		quietly levelsof _g, local(__glev)

		// ---- colours and sizes
		local __alpha = cond(`__nev' <= 200, 70, cond(`__nev' <= 1000, 45, cond(`__nev' <= 5000, 28, 16)))
		if "`arc'" != "" local __alpha = cond(`__nev' <= 100, 70, cond(`__nev' <= 300, 50, cond(`__nev' <= 1000, 35, 22)))
		local __pal `""0 114 178" "213 94 0" "0 158 115" "204 121 167" "230 159 0" "86 180 233" "190 190 0" "110 110 110" "150 50 50" "50 150 150" "120 80 160" "180 120 60""'
		local __lw = cond(`__nev' <= 200, "thin", "vthin")
		if "`arc'" != "" local __lw = cond(`__nev' <= 200, "medthin", cond(`__nev' <= 1000, "thin", "vthin"))
		local __ms = cond(`__nev' <= 200, "small", cond(`__nev' <= 1000, "vsmall", "tiny"))

		local __plots ""
		local __leg ""
		local __np 0
		local __first : word 1 of `__glev'
		local __last : word `: word count `__glev'' of `__glev'

		if "`arc'" == "" {
			// ================================================================= timeline
			if "`eventorder'" != "" {
				quietly gen double _x = _n
				local __xt "Event number (events in time order)"
			}
			else {
				quietly gen double _x = _t
				local __xt "Time"
			}
			local __lines = ("`dotsonly'" == "" & ("`lines'" != "" | `__nev' <= 1500))
			local __arrow = (`__dir' & "`noarrows'" == "" & `__nev' <= 300 & `__lines')
			local __k 0
			foreach g of local __glev {
				local ++__k
				if `__typed' local col : word `__k' of `__pal'
				else local col "0 114 178"
				local c `""`col'%`__alpha'""'
				local cs `""`col'""'
				if `__arrow' local pl `"(pcarrow _ps _x _pr _x if _g == `g', lcolor(`c') mcolor(`c') lwidth(`__lw') barbsize(vsmall) msize(small))"'
				else local pl `"(pcspike _ps _x _pr _x if _g == `g', lcolor(`c') lwidth(`__lw'))"'
				if `__lines' {
					local __plots `"`__plots' `pl'"'
					local ++__np
				}
				local __plots `"`__plots' (scatter _ps _x if _g == `g', msymbol(O) mcolor(`c') msize(`__ms') mlwidth(none))"'
				local ++__np
				if `__dir' local __plots `"`__plots' (scatter _pr _x if _g == `g', msymbol(Oh) mcolor(`cs') mlcolor(`c') msize(`__ms') mlwidth(vthin))"'
				else local __plots `"`__plots' (scatter _pr _x if _g == `g', msymbol(O) mcolor(`c') msize(`__ms') mlwidth(none))"'
				local ++__np
			}
			if `__typed' {
				local __k 0
				foreach g of local __glev {
					local ++__k
					local col : word `__k' of `__pal'
					local v : word `__k' of `__types'
					local __plots `"`__plots' (scatter _ps _x if _g < 0, msymbol(O) mcolor("`col'") msize(small))"'
					local ++__np
					local __leg `"`__leg' `__np' "`v'""'
				}
				local legopt `"legend(order(`__leg') rows(1) position(6) size(small) title("Event value", size(small)))"'
			}
			else local legopt "legend(off)"
			local ysz = max(4, min(9, 1.5 + 0.14 * `__na'))
			local grid = cond(`__na' <= 60, "grid glcolor(gs14) glwidth(vthin)", "nogrid")
			local ylb `"ylabel(`ylab', angle(0) labsize(vsmall) tlength(*0.5) `grid')"'
			if `maxlabels' == 0 local ylb "ylabel(none)"
			local axopt `"`ylb' yscale(reverse range(0.5 `=`__na' + 0.5') noline) ytitle("") xtitle("`__xt'", size(small)) xlabel(, labsize(small)) xsize(8) ysize(`ysz')"'
			local ttl "Events in `__net': `__nev' events, `__na' actors"
		}
		else {
			// ================================================================= arc diagram
			quietly count if _ps == _pr
			local __nloop = r(N)
			quietly drop if _ps == _pr
			if _N == 0 {
				di "{err}{p 0 0 2}All events are loops (sender equals receiver); nothing to draw as arcs.{p_end}"
				exit 2000
			}
			local __nev = _N
			quietly gen sign = cond(`__dir' & _pr < _ps, -1, 1)
			quietly gen double rad = abs(_pr - _ps) / 2
			quietly summarize rad if sign > 0
			local __ymax = cond(r(N) > 0, r(max), 0) * 1.04
			quietly summarize rad if sign < 0
			local __ymin = cond(r(N) > 0, -r(max) * 1.04, 0)
			local __ymax = max(`__ymax', 0.6)
			local __ymin = min(`__ymin', -0.4)
			sort _g _t _seq
			quietly gen long _k = _n
			quietly expand 22
			sort _k
			quietly by _k: gen int _j = _n - 1
			quietly gen double _th = _j / 20 * _pi
			quietly gen double _ax = _ps + (_pr - _ps) * (1 - cos(_th)) / 2
			quietly gen double _ay = sign * rad * sin(_th)
			quietly replace _ax = . if _j == 21
			quietly replace _ay = . if _j == 21
			sort _g _k _j
			// the actors on the line
			local __N0 = _N
			quietly set obs `=`__N0' + `__na''
			quietly gen double _bx = _n - `__N0' in `=`__N0' + 1'/L
			quietly gen double _by = 0 in `=`__N0' + 1'/L
			// colours: a gradient from early to late, or one colour per value
			local __k 0
			local __ng : word count `__glev'
			foreach g of local __glev {
				local ++__k
				if `__typed' {
					local col : word `__k' of `__pal'
				}
				else {
					local f = (`g' - 1) / (`__nb' - 1)
					// anchors: dark violet - magenta - orange
					if `f' <= 0.5 {
						local u = `f' / 0.5
						local r = round(60 + (180 - 60) * `u')
						local gg = round(15 + (55 - 15) * `u')
						local b = round(110 + (120 - 110) * `u')
					}
					else {
						local u = (`f' - 0.5) / 0.5
						local r = round(180 + (245 - 180) * `u')
						local gg = round(55 + (140 - 55) * `u')
						local b = round(120 + (30 - 120) * `u')
					}
					local col "`r' `gg' `b'"
				}
				local c `""`col'%`__alpha'""'
				local __plots `"`__plots' (scatter _ay _ax if _g == `g', connect(l) msymbol(none) cmissing(n) lcolor(`c') lwidth(`__lw'))"'
				local ++__np
				local __cols `"`__cols' "`col'""'
			}
			// legend keys: separate opaque lines (the arcs themselves are transparent)
			local __k 0
			foreach g of local __glev {
				local ++__k
				local col : word `__k' of `__cols'
				local show = (`__typed' | `__k' == 1 | `__k' == `__ng')
				if `show' {
					local __plots `"`__plots' (scatter _ay _ax if _g < 0, connect(l) msymbol(none) lcolor("`col'") lwidth(medthick))"'
					local ++__np
					if `__typed' {
						local v : word `__k' of `__types'
						local __leg `"`__leg' `__np' "`v'""'
					}
					else if `__k' == 1 local __leg `"`__leg' `__np' "`: di %9.4g `__tmin''""'
					else local __leg `"`__leg' `__np' "`: di %9.4g `__tmax''""'
				}
			}
			local __plots `"`__plots' (scatter _by _bx, connect(l) msymbol(O) mcolor(gs5) lcolor(gs11) lwidth(thin) msize(`=cond(`__na' <= 60, "small", "tiny")'))"'
			if `__typed' local legopt `"legend(order(`__leg') rows(1) position(6) size(small) title("Event value", size(small)))"'
			else if `__ng' > 1 local legopt `"legend(order(`__leg') rows(1) position(6) size(small) title("Time (early to late)", size(small)))"'
			else local legopt "legend(off)"
			local xlb `"xlabel(`ylab', angle(90) labsize(vsmall) noticks nogrid)"'
			if `maxlabels' == 0 local xlb "xlabel(none)"
			local asp = (`__ymax' - `__ymin') / `__na'
			local asp = max(0.12, min(1.4, `asp'))
			local ysz = max(3, min(9, 10 * `asp' + 1.8))
			local axopt `"`xlb' xscale(range(0.5 `=`__na' + 0.5') noline) xtitle("") yscale(off range(`__ymin' `__ymax')) ylabel(none) ytitle("") aspectratio(`asp') xsize(10) ysize(`ysz')"'
			local ttl "Events in `__net': `__nev' events, `__na' actors"
		}

		_nw_gfinish title "`ttl'", size(medium) gopts(`"`options'"')
		local ttlopt `"`r(t)'"'
		twoway `__plots', `axopt' `legopt' `ttlopt' graphregion(color(white)) plotregion(margin(small)) name(`__gn', replace) `options'
	}
	local __rc = _rc
	capture mata: mata drop __nwpe_*
	restore
	if `__rc' exit `__rc'
	_nw_gfinish save, name(`__gn') saving(`"`__sv'"') export(`"`__ex'"')

	return scalar N = `__nev'
	return scalar N_total = `__ntot'
	return scalar N_window = `__nwin'
	return scalar N_actors = `__na'
	return scalar N_nodes = real("`nnodes'")
	return scalar N_tied = `__ntie'
	if "`arc'" != "" return scalar N_loops = `__nloop'
	return scalar tmin = `__tmin'
	return scalar tmax = `__tmax'
	return scalar directed = `__dir'
	return local layout "`__lay'"
	return local order "`order'"
	return local netname "`__net'"
	return local graph "`__gn'"
	return local types "`__types'"
	return local actors "`alist'"
end
