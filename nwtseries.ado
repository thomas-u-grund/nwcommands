capture program drop nwtseries
program nwtseries, rclass
	version 12
	syntax [anything(name=netname)] , WIDth(real) [STEP(real 0) FROM(string) TO(string) STATs(string) AGGregate(string) RULE(string) clear]

	_nwsyntax `netname'
	if "`istemporal'" != "true" {
		di "{err}{p 0 0 2}Network {bf:`netname'} is not temporal; nwtseries requires a network declared via {help nwset}'s {bf:time()}, {bf:interval()}, or {bf:eventtime()} options.{p_end}"
		exit 198
	}
	if `width' <= 0 {
		di "{err}Option {bf:width()} must be positive."
		exit 198
	}
	if `step' < 0 {
		di "{err}Option {bf:step()} must be positive."
		exit 198
	}
	if `step' == 0 local step = `width'
	if "`from'" != "" confirm number `from'
	if "`to'" != "" confirm number `to'
	if "`stats'" == "" local stats "ties density meandegree components"
	local __all ties density meandegree maxdegree centralization components lcc communities modularity
	local stats : list uniq stats
	foreach s of local stats {
		if !`: list s in __all' {
			di "{err}{p 0 0 2}Option {bf:stats()} takes {bf:ties}, {bf:density}, {bf:meandegree}, {bf:maxdegree}, {bf:centralization}, {bf:components}, {bf:lcc}, {bf:communities} and {bf:modularity}; not {bf:`s'}.{p_end}"
			exit 198
		}
	}
	if _N > 0 & "`clear'" == "" {
		di "{err}no; data in memory would be lost. Specify option {bf:clear}; the series replaces the data in memory."
		exit 4
	}
	local srcnet "`netname'"
	local srcobj "`netobj'"
	local ttype "`temporaltype'"
	local isdir = ("`directed'" == "true")

	// the observed time range of the network
	if "`ttype'" == "event" {
		mata: st_local("__tmin", strofreal(min((*`srcobj'->get_eventlist())[., 3]), "%18.0g"))
		mata: st_local("__tmax", strofreal(max((*`srcobj'->get_eventlist())[., 3]), "%18.0g"))
	}
	else if "`ttype'" == "snapshot" {
		mata: st_local("__tmin", strofreal(min((*`srcobj'->get_edge_time())[., 3]), "%18.0g"))
		mata: st_local("__tmax", strofreal(max((*`srcobj'->get_edge_time())[., 3]), "%18.0g"))
	}
	else {
		mata: st_local("__tmin", strofreal(min((*`srcobj'->get_edge_start())[., 3]), "%18.0g"))
		mata: st_local("__tmax", strofreal(max((*`srcobj'->get_edge_end())[., 3]), "%18.0g"))
	}
	if "`__tmin'" == "." {
		di "{err}Network {bf:`srcnet'} has no timed observations."
		exit 198
	}
	local t0 = `__tmin'
	if "`from'" != "" local t0 = `from'
	local t1 = `__tmax'
	if "`to'" != "" local t1 = `to'
	if `t0' >= `t1' & !("`to'" == "" & "`ttype'" != "interval" & `t0' == `t1') {
		di "{err}The time range is empty: {bf:from()} must be smaller than {bf:to()}."
		exit 198
	}
	// point data (events, snapshots) have their last observation AT the last time: a window starting there still counts
	local __lastin = ("`to'" == "" & "`ttype'" != "interval")
	local nwin 0
	local a = `t0'
	while (`a' < `t1' | (`__lastin' & `a' <= `t1')) {
		local ++nwin
		local wa`nwin' = `a'
		local wb`nwin' = `a' + `width'
		if "`to'" != "" local wb`nwin' = min(`a' + `width', `t1')
		local a = `t0' + `nwin' * `step'
		if `nwin' > 100000 {
			di "{err}More than 100,000 windows; choose a larger {bf:step()}."
			exit 198
		}
	}
	if `nwin' == 0 {
		di "{err}No window."
		exit 198
	}

	tempname M
	matrix `M' = J(`nwin', 2 + `: word count `stats'', .)
	local __v "__nwts_view"
	local __dirnames out in
	forvalues w = 1/`nwin' {
		matrix `M'[`w', 1] = `wa`w''
		matrix `M'[`w', 2] = `wb`w''
		local aggopt = cond("`aggregate'" != "", "aggregate(`aggregate')", "")
		local ruleopt = cond("`rule'" != "", "rule(`rule')", "")
		quietly nwattime `srcnet', from(`wa`w'') to(`wb`w'') name(`__v') replace `aggopt' `ruleopt'
		quietly nwsummarize `__v', silent
		local nn = r(nodes)
		local ties = cond(`isdir', r(arcs), r(edges))
		local dens = r(density)
		local mdeg = r(meandegree)
		local col 2
		foreach s of local stats {
			local ++col
			local val .
			if "`s'" == "ties" local val = `ties'
			else if "`s'" == "density" local val = `dens'
			else if "`s'" == "meandegree" local val = `mdeg'
			else if inlist("`s'", "maxdegree", "centralization") {
				preserve
				local __mx .
				local __ce .
				capture {
					if `isdir' quietly nwdegree `__v', generate(nwtso nwtsi) replace silent
					else quietly nwdegree `__v', generate(nwtso) replace silent
					local __ce = cond(`isdir', r(outdg_central), r(dg_central))
					quietly summarize nwtso
					local __mx = r(max)
				}
				restore
				local val = cond("`s'" == "maxdegree", `__mx', `__ce')
			}
			else if inlist("`s'", "components", "lcc") {
				preserve
				capture quietly nwcomponents `__v', generate(__nwts_c) replace silent
				if _rc == 0 {
					local val = cond("`s'" == "components", r(components), el(r(comp_sizeid), 1, 1))
				}
				restore
			}
			else if inlist("`s'", "communities", "modularity") {
				preserve
				capture quietly nwcommunity `__v', generate(__nwts_m) replace silent
				if _rc == 0 {
					local val = cond("`s'" == "communities", r(communities), r(modularity))
				}
				restore
			}
			matrix `M'[`w', `col'] = `val'
		}
	}
	capture quietly nwdrop `__v'

	clear
	quietly set obs `nwin'
	quietly generate double tfrom = .
	quietly generate double tto = .
	label variable tfrom "window start (included)"
	label variable tto "window end (excluded)"
	local col 2
	foreach s of local stats {
		local ++col
		quietly generate double `s' = .
	}
	forvalues w = 1/`nwin' {
		quietly replace tfrom = `M'[`w', 1] in `w'
		quietly replace tto = `M'[`w', 2] in `w'
		local col 2
		foreach s of local stats {
			local ++col
			quietly replace `s' = `M'[`w', `col'] in `w'
		}
	}
	return scalar windows = `nwin'
	return scalar width = `width'
	return scalar step = `step'
	return local stats "`stats'"
	return matrix series = `M'
	di "{txt}{p 0 0 2}Series of {res}`nwin'{txt} windows of width {res}`width'{txt}, step {res}`step'{txt}, for {res}`srcnet'{txt} ({res}`ttype'{txt}); the data in memory is now the series.{p_end}"
end
