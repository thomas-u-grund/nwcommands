capture program drop nwtseries
program nwtseries, rclass
	version 12
	syntax [anything(name=netname)] , WIDth(real) [STEP(real 0) FROM(string) TO(string) STATs(string) NODes NSTats(string) AGGregate(string) RULE(string) CUMulative clear]
	// _nwsyntax below overwrites the local `nodes' (number of nodes): keep the option first
	local __nodemode = ("`nodes'" != "" | "`nstats'" != "")
	local __statsgiven = ("`stats'" != "")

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
	if `__nodemode' & `__statsgiven' {
		di "{err}{p 0 0 2}Option {bf:stats()} describes the network in each window and {bf:nodes}/{bf:nstats()} the nodes in each window; they cannot be combined.{p_end}"
		exit 198
	}
	if "`stats'" == "" local stats "ties density meandegree components"
	if `__nodemode' {
		if "`nstats'" == "" local nstats "degree"
		local __nall degree indegree outdegree closeness harmonic betweenness component compsize evcent pagerank clustering constraint jaccard
		local nstats : list uniq nstats
		foreach s of local nstats {
			if !`: list s in __nall' {
				di "{err}{p 0 0 2}Option {bf:nstats()} takes {bf:degree}, {bf:indegree}, {bf:outdegree}, {bf:closeness}, {bf:harmonic}, {bf:betweenness}, {bf:component}, {bf:compsize}, {bf:evcent}, {bf:pagerank}, {bf:clustering}, {bf:constraint} and {bf:jaccard}; not {bf:`s'}.{p_end}"
				exit 198
			}
		}
		if `: list posof "indegree" in nstats' | `: list posof "outdegree" in nstats' {
			if "`directed'" != "true" {
				di "{err}{p 0 0 2}{bf:indegree} and {bf:outdegree} need a directed network; {bf:`netname'} is undirected (use {bf:degree}).{p_end}"
				exit 198
			}
		}
		local stats ""
	}
	local __change stable formed dissolved jaccard persistence
	local __all ties density meandegree maxdegree centralization components lcc communities modularity reciprocity transitivity avgpath `__change'
	local stats : list uniq stats
	foreach s of local stats {
		if !`: list s in __all' {
			di "{err}{p 0 0 2}Option {bf:stats()} takes {bf:ties}, {bf:density}, {bf:meandegree}, {bf:maxdegree}, {bf:centralization}, {bf:components}, {bf:lcc}, {bf:communities}, {bf:modularity}, {bf:reciprocity}, {bf:transitivity}, {bf:avgpath}, {bf:stable}, {bf:formed}, {bf:dissolved}, {bf:jaccard} and {bf:persistence}; not {bf:`s'}.{p_end}"
			exit 198
		}
	}
	if `: list posof "reciprocity" in stats' & "`directed'" != "true" {
		di "{err}{p 0 0 2}{bf:reciprocity} needs a directed network; {bf:`netname'} is undirected.{p_end}"
		exit 198
	}
	local __needchange : list stats & __change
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
		// cumulative: every window starts where the first one does
		if "`cumulative'" != "" local wa`nwin' = `t0'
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

	// node level: one row per node and window, long format
	if `__nodemode' {
		local __v "__nwts_view"
		local __k : word count `nstats'
		local aggopt = cond("`aggregate'" != "", "aggregate(`aggregate')", "")
		local ruleopt = cond("`rule'" != "", "rule(`rule')", "")
		local __nn = .
		preserve
		capture mata: mata drop __nwts_R
		capture mata: mata drop __nwts_L
		forvalues w = 1/`nwin' {
			quietly nwattime `srcnet', from(`wa`w'') to(`wb`w'') name(`__v') replace `aggopt' `ruleopt'
			_nwsyntax `__v'
			local __nn = `nodes'
			if `w' == 1 {
				mata: __nwts_R = J(`nwin' * `__nn', 3 + `__k', .)
				mata: __nwts_L = vec(`netobj'->get_nodenames())
			}
			// nwdegree fails on a directed window without arcs (subscript invalid): degrees there are 0
			quietly nwsummarize `__v', silent
			local __empty = (cond(`isdir', r(arcs), r(edges)) == 0)
			// jaccard compares the window with the one before it
			if `w' > 1 & `: list posof "jaccard" in nstats' {
				local p = `w' - 1
				quietly nwattime `srcnet', from(`wa`p'') to(`wb`p'') name(__nwts_prev) replace `aggopt' `ruleopt'
			}
			quietly {
				clear
				// exactly the nodes of this window, named: _nwsetobs would size the data to the largest network in memory
				set obs `__nn'
				_nwsyncrows `__v'
				local __col 3
				foreach s of local nstats {
					local ++__col
					generate double `s' = .
					capture {
						if `__empty' & inlist("`s'", "degree", "outdegree", "indegree") {
							replace `s' = 0
						}
						else if "`s'" == "degree" {
							if `isdir' {
								nwdegree `__v', generate(__nwts_o __nwts_i) replace silent
								replace `s' = __nwts_o + __nwts_i
							}
							else {
								nwdegree `__v', generate(__nwts_o) replace silent
								replace `s' = __nwts_o
							}
						}
						else if "`s'" == "outdegree" {
							nwdegree `__v', generate(__nwts_o __nwts_i) replace silent
							replace `s' = __nwts_o
						}
						else if "`s'" == "indegree" {
							nwdegree `__v', generate(__nwts_o __nwts_i) replace silent
							replace `s' = __nwts_i
						}
						else if "`s'" == "closeness" {
							nwcloseness `__v', generate(__nwts_c __nwts_f __nwts_n) replace silent
							replace `s' = __nwts_c
						}
						else if "`s'" == "harmonic" {
							nwcloseness `__v', harmonic generate(__nwts_h) replace silent
							replace `s' = __nwts_h
						}
						else if "`s'" == "betweenness" {
							nwbetween `__v', generate(__nwts_b) replace silent
							replace `s' = __nwts_b
						}
						else if "`s'" == "evcent" {
							nwevcent `__v', generate(__nwts_e) replace
							replace `s' = __nwts_e
						}
						else if "`s'" == "pagerank" {
							nwpagerank `__v', generate(__nwts_p) replace
							replace `s' = __nwts_p
						}
						else if "`s'" == "clustering" {
							nwclustering `__v', generate(__nwts_cl) replace
							replace `s' = __nwts_cl
						}
						else if "`s'" == "constraint" {
							nwburt `__v'
							replace `s' = _constraint
						}
						else if "`s'" == "jaccard" {
							if `w' > 1 {
								nwturnover __nwts_prev `__v', generate(__nwts_j) replace silent
								replace `s' = __nwts_j
							}
						}
						else {
							// component: number of the component (1 = largest); compsize: its size
							nwcomponents `__v', generate(__nwts_k) replace silent countonly
							if "`s'" == "component" replace `s' = __nwts_k
							else {
								generate long __nwts_id = _n
								bysort __nwts_k: generate double __nwts_s = _N
								replace `s' = __nwts_s
								sort __nwts_id
							}
						}
					}
				}
			}
			// the network keeps its node order; the commands write row i for node i
			local __a = (`w' - 1) * `__nn' + 1
			local __b = `w' * `__nn'
			// commands may append rows for other, larger networks: the nodes are the first rows
			mata: st_view(__nwts_V = ., (1, `__nn'), "`nstats'")
			mata: __nwts_R[(`__a'::`__b'), 1] = J(`__nn', 1, `wa`w'')
			mata: __nwts_R[(`__a'::`__b'), 2] = J(`__nn', 1, `wb`w'')
			mata: __nwts_R[(`__a'::`__b'), 3] = (1::`__nn')
			mata: __nwts_R[(`__a'::`__b'), 4..(3 + `__k')] = __nwts_V
			mata: mata drop __nwts_V
		}
		capture quietly _nwdropexact `__v'
		capture quietly _nwdropexact __nwts_prev
		quietly {
			clear
			set obs `=`nwin' * `__nn''
			generate double tfrom = .
			generate double tto = .
			generate double node = .
			mata: __nwts_len = max(strlen(__nwts_L)) + 1
			mata: st_local("__len", strofreal(__nwts_len))
			generate str`__len' label = ""
			foreach s of local nstats {
				generate double `s' = .
			}
			mata: st_store(., tokens("tfrom tto node `nstats'"), __nwts_R)
			mata: __nwts_LL = J(`nwin' * `__nn', 1, "")
			forvalues w = 1/`nwin' {
				mata: __nwts_LL[(((`w' - 1) * `__nn' + 1)::(`w' * `__nn'))] = __nwts_L
			}
			mata: st_sstore(., "label", __nwts_LL)
			mata: mata drop __nwts_R __nwts_L __nwts_LL __nwts_len
			order tfrom tto node label
			label variable tfrom "window start (included)"
			label variable tto "window end (excluded)"
			label variable node "node (number in the network)"
			label variable label "node label"
		}
		restore, not
		return scalar windows = `nwin'
		return scalar nodes = `__nn'
		return scalar width = `width'
		return scalar step = `step'
		return local nstats "`nstats'"
		return local cumulative "`cumulative'"
		di "{txt}{p 0 0 2}Node-level series of {res}`nwin'{txt} windows of width {res}`width'{txt}, step {res}`step'{txt}, for {res}`srcnet'{txt} ({res}`ttype'{txt}): {res}`__nn'{txt} nodes in each, {res}`=`nwin' * `__nn''{txt} rows; the data in memory is now the series.{p_end}"
		exit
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
		// change statistics compare the window with the one before it (as nwturnover)
		foreach s of local __change {
			local c_`s' .
		}
		if "`__needchange'" != "" & `w' > 1 {
			local p = `w' - 1
			quietly nwattime `srcnet', from(`wa`p'') to(`wb`p'') name(__nwts_prev) replace `aggopt' `ruleopt'
			preserve
			capture quietly nwturnover __nwts_prev `__v', generate(__nwts_j) replace silent
			if _rc == 0 {
				foreach s of local __change {
					local c_`s' = r(`s')
				}
			}
			restore
		}
		local col 2
		foreach s of local stats {
			local ++col
			local val .
			if "`s'" == "ties" local val = `ties'
			else if "`s'" == "density" local val = `dens'
			else if "`s'" == "meandegree" local val = `mdeg'
			else if `: list s in __change' local val = `c_`s''
			else if inlist("`s'", "reciprocity", "transitivity") {
				preserve
				capture quietly nwsummarize `__v', detail
				if _rc == 0 local val = r(`s')
				restore
			}
			else if "`s'" == "avgpath" {
				// windows are rarely connected: the mean distance of the connected pairs
				preserve
				capture quietly nwgeodesic `__v', name(__nwts_geo)
				if _rc == 0 {
					local val = r(avgpath)
					if r(avgpath) < 0 local val = r(avgpath_connected)
				}
				restore
				capture quietly _nwdropexact __nwts_geo
			}
			else if inlist("`s'", "maxdegree", "centralization") {
				preserve
				local __mx .
				local __ce .
				if `ties' == 0 {
					// nwdegree fails on a directed network without arcs: all degrees and the centralization are 0
					local __ce 0
					local __mx 0
				}
				else capture {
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
				capture quietly nwcomponents `__v', generate(__nwts_c) replace silent countonly
				if _rc == 0 {
					local val = cond("`s'" == "components", r(components), r(largest))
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
	capture quietly _nwdropexact `__v'
	capture quietly _nwdropexact __nwts_prev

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
	return local cumulative "`cumulative'"
	return matrix series = `M'
	di "{txt}{p 0 0 2}Series of {res}`nwin'{txt} windows of width {res}`width'{txt}, step {res}`step'{txt}, for {res}`srcnet'{txt} ({res}`ttype'{txt}); the data in memory is now the series.{p_end}"
end
