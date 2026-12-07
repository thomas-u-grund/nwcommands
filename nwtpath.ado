*! nwtpath: time-respecting paths, reachable sets, temporal closeness and betweenness, tie durations of a temporal network
capture program drop nwtpath
program nwtpath, rclass
	version 12
	syntax [anything(name=netname)] [, GENerate(string) REPlace Start(real -99999999999) End(real -99999999999) ///
		STEPtime(real 0) FROM(string) BETWeenness DURation MATrix(name) ]
	set more off

	_nwsyntax `netname'
	local netname "`netname'"
	if "`istemporal'" != "true" {
		di "{err}{p 0 0 2}Network {bf:`netname'} is not temporal; nwtpath requires a network declared with the {bf:time()}, {bf:interval()} or {bf:eventtime()} option of {help nwset}.{p_end}"
		exit 198
	}
	if "`is2mode'" == "true" {
		_nw2guard `netname', cmd(nwtpath)
	}
	local ttype "`temporaltype'"
	local nn = `nodes'
	local isdir = ("`directed'" == "true")
	if `steptime' < 0 {
		di "{err}Option {bf:steptime()} must not be negative."
		exit 198
	}
	if "`generate'" == "" & "`from'" == "" & "`matrix'" == "" {
		di "{err}Option {bf:generate()} required."
		exit 198
	}
	if "`betweenness'" != "" {
		if `steptime' <= 0 {
			di "{err}{p 0 0 2}Option {bf:betweenness} needs a positive {bf:steptime()}: a path leaves a node only after it has arrived, and the counting of paths needs this order.{p_end}"
			exit 198
		}
		if "`ttype'" == "interval" {
			di "{err}{p 0 0 2}Option {bf:betweenness} is defined for contacts at single times (event and snapshot networks); {bf:`netname'} has intervals. Use {help nwattime} for the ties at chosen times.{p_end}"
			exit 198
		}
	}
	if "`matrix'" != "" {
		if `nn' > c(matsize) {
			di "{err}{p 0 0 2}Option {bf:matrix()}: the network has `nn' nodes, more than {bf:matsize} (`c(matsize)').{p_end}"
			exit 908
		}
	}
	local stub "`generate'"
	if "`stub'" != "" {
		if `: word count `stub'' != 1 {
			di "{err}Option {bf:generate()} takes one name (the start of the names of the new variables)."
			exit 198
		}
		local newvars "`stub'_reach `stub'_reachback `stub'_close `stub'_closeback"
		if "`betweenness'" != "" local newvars "`newvars' `stub'_betw"
		if "`duration'" != "" {
			if `isdir' local newvars "`newvars' `stub'_tiedout `stub'_tiedin `stub'_spellsout `stub'_spellsin"
			else local newvars "`newvars' `stub'_tied `stub'_spells"
		}
		if "`from'" != "" local newvars "`newvars' `stub'_tdist `stub'_steps"
		foreach v of local newvars {
			capture confirm variable `v', exact
			if _rc == 0 & "`replace'" == "" {
				di "{err}Variable {bf:`v'} already exists; use {bf:replace} or another {bf:generate()}."
				exit 110
			}
		}
	}
	else if "`from'" != "" | "`duration'" != "" | "`betweenness'" != "" {
		di "{err}Options {bf:from()}, {bf:betweenness} and {bf:duration} need {bf:generate()}."
		exit 198
	}

	// the contacts: tail, head, start, end (the end is the start for events and snapshots)
	_nwtemporal stash `netname', half
	tempname C
	mata: st_local("__nwtp_rows", strofreal(rows(__nwt_l1), "%18.0g"))
	if `__nwtp_rows' == 0 mata: `C' = J(0, 4, .)
	else {
		mata: `C' = (nw_label_positions((`netobj'->get_nodenames()), __nwt_l1), nw_label_positions((`netobj'->get_nodenames()), __nwt_l2), __nwt_t1, ("`ttype'" == "interval" ? __nwt_t2 : __nwt_t1))
		mata: `C' = select(`C', (`C'[., 1] :> 0) :& (`C'[., 2] :> 0))
	}
	_nwtemporal drop
	mata: st_local("ncontacts", strofreal(rows(`C'), "%18.0g"))
	if `ncontacts' == 0 {
		mata: mata drop `C'
		di "{err}Network {bf:`netname'} has no ties with a time."
		exit 2000
	}
	// the times travel as text with 17 significant digits (a time must come back as the same double in the plugin)
	mata: st_local("T0", strofreal(min(select(`C'[., 3], `C'[., 3] :< .)), "%21.17g"))
	mata: st_local("Tmax", strofreal(max((max(select(`C'[., 3], `C'[., 3] :< .)), max(select(`C'[., 4], `C'[., 4] :< .)))), "%21.17g"))
	if `start' != -99999999999 local T0 = strtrim(strofreal(`start', "%21.17g"))
	local T1 .
	local T1p 1e300
	local closedend 1
	if `end' != -99999999999 {
		local T1 = strtrim(strofreal(`end', "%21.17g"))
		local T1p `T1'
		local Tdur `T1'
		local closedend 0
	}
	else local Tdur `Tmax'
	if `T1' < . & `T1' <= `T0' {
		di "{err}Option {bf:end()} must be larger than {bf:start()}."
		exit 198
	}

	local srcn 0
	if "`from'" != "" {
		mata: st_local("srcn", strofreal(nw_label_positions(`netobj'->get_nodenames(), "`from'"), "%18.0g"))
		if `srcn' < 1 {
			mata: mata drop `C'
			di "{err}Node {bf:`from'} is not in network {bf:`netname'}."
			exit 198
		}
	}

	local isint = ("`ttype'" == "interval")
	local common "in(`C') n(`nn') interval(`isint') directed(`isdir') t0(`T0') t1(`T1p') delta(`steptime')"
	tempname S R
	_nwtpath_plugin, `common' task(1) out(`S') betw(`=("`betweenness'" != "")')
	if "`betweenness'" != "" {
		mata: `R' = `S'[., 5]
		mata: `S' = `S'[., 1..4]
	}

	if "`stub'" != "" {
		tempvar included
		_nwdatasync `netname', generate(`included')
		foreach v of local newvars {
			capture confirm variable `v', exact
			if _rc == 0 drop `v'
		}
		foreach v in `stub'_reach `stub'_reachback `stub'_close `stub'_closeback {
			qui gen double `v' = .
		}
		mata: st_store((1, `nn'), "`stub'_reach", `S'[., 1])
		mata: st_store((1, `nn'), "`stub'_reachback", `S'[., 2])
		// closeness: share of the other nodes reached times the inverse of their mean elapsed time (missing when no node is reached or all are reached at once)
		mata: st_store((1, `nn'), "`stub'_close", ((`S'[., 1] :- 1) :/ (`nn' - 1)) :* ((`S'[., 1] :- 1) :/ `S'[., 3]))
		mata: st_store((1, `nn'), "`stub'_closeback", ((`S'[., 2] :- 1) :/ (`nn' - 1)) :* ((`S'[., 2] :- 1) :/ `S'[., 4]))
		label variable `stub'_reach "Forward reachable set (size, node included)"
		label variable `stub'_reachback "Backward reachable set (size, node included)"
		label variable `stub'_close "Temporal closeness (forward)"
		label variable `stub'_closeback "Temporal closeness (backward)"
		if "`betweenness'" != "" {
			qui gen double `stub'_betw = .
			mata: st_store((1, `nn'), "`stub'_betw", `R')
			label variable `stub'_betw "Temporal betweenness"
		}
		if "`duration'" != "" {
			tempname D
			_nwtpath_plugin, in(`C') n(`nn') interval(`isint') directed(`isdir') t0(`T0') t1(`Tdur') delta(0) task(4) closed(`closedend') out(`D')
			if `isdir' {
				foreach v in `stub'_tiedout `stub'_tiedin `stub'_spellsout `stub'_spellsin {
					qui gen double `v' = .
				}
				mata: st_store((1, `nn'), ("`stub'_tiedout", "`stub'_tiedin", "`stub'_spellsout", "`stub'_spellsin"), `D')
				label variable `stub'_tiedout "Total duration of the ties sent"
				label variable `stub'_tiedin "Total duration of the ties received"
				label variable `stub'_spellsout "Number of tie spells sent"
				label variable `stub'_spellsin "Number of tie spells received"
			}
			else {
				foreach v in `stub'_tied `stub'_spells {
					qui gen double `v' = .
				}
				mata: st_store((1, `nn'), ("`stub'_tied", "`stub'_spells"), `D'[., (1, 3)])
				label variable `stub'_tied "Total duration of the ties"
				label variable `stub'_spells "Number of tie spells"
			}
			mata: st_numscalar("__nwtp_dur", sum(`D'[., 1]))
			mata: st_numscalar("__nwtp_spl", sum(`D'[., 3]))
			if `isdir' == 0 {
				scalar __nwtp_dur = scalar(__nwtp_dur) / 2
				scalar __nwtp_spl = scalar(__nwtp_spl) / 2
			}
			return scalar duration = scalar(__nwtp_dur)
			return scalar spells = scalar(__nwtp_spl)
			return scalar mean_duration = scalar(__nwtp_dur) / scalar(__nwtp_spl)
			scalar drop __nwtp_dur __nwtp_spl
			mata: mata drop `D'
		}
		if "`from'" != "" {
			tempname F
			_nwtpath_plugin, `common' task(2) src(`srcn') out(`F')
			qui gen double `stub'_tdist = .
			qui gen double `stub'_steps = .
			mata: st_store((1, `nn'), ("`stub'_tdist", "`stub'_steps"), `F')
			label variable `stub'_tdist "Elapsed time of the earliest path from `from'"
			label variable `stub'_steps "Steps of the earliest path from `from'"
			mata: mata drop `F'
		}
	}
	if "`matrix'" != "" {
		tempname MM
		_nwtpath_plugin, `common' task(3) out(`MM')
		mata: st_matrix("`matrix'", `MM')
		mata: mata drop `MM'
		mata: st_matrixrowstripe("`matrix'", (J(`nn', 1, ""), (`netobj'->get_nodenames())'))
		mata: st_matrixcolstripe("`matrix'", (J(`nn', 1, ""), (`netobj'->get_nodenames())'))
	}
	mata: st_local("mreach", strofreal(mean(`S'[., 1]), "%21.15g"))
	return scalar start = `T0'
	return scalar end = `Tdur'
	return scalar steptime = `steptime'
	return scalar contacts = `ncontacts'
	return scalar nodes = `nn'
	return scalar mean_reach = `mreach'
	mata: mata drop `C' `S'
	capture mata: mata drop `R'

	di "{hline 40}"
	di "{txt}  Temporal paths in {res}`netname'{txt} (`ttype', `ncontacts' contacts)"
	local T0d = strtrim(strofreal(`T0', "%21.12g"))
	local T1d "the end"
	if `T1' < . local T1d = strtrim(strofreal(`T1', "%21.12g"))
	di "{txt}  Window: {res}`T0d'{txt} to {res}`T1d'{txt}, step time {res}`steptime'"
	di "{txt}  Mean forward reachable set: {res}" %9.4g `mreach' "{txt} of `nn' nodes"
	if "`stub'" != "" di "{txt}  Variables: {res}`stub'_*"
end

// one call of the nwgraph plugin (kernel 56): the contacts of the Mata matrix in(), the result in the Mata matrix out()
capture program drop _nwtpath_plugin
program _nwtpath_plugin
	syntax , in(name) out(name) task(integer) n(integer) interval(integer) directed(integer) t0(string) t1(string) delta(string) ///
		[betw(integer 0) src(integer 0) closed(integer 0)]
	mata: st_local("__pp", NativeGraphAvailable() ? NativeGraphPluginPath() : "")
	if `"`__pp'"' == "" {
		di "{err}{p 0 0 2}nwtpath needs the compiled plugin of the core for your platform, which is not installed. See {help nwinstall}.{p_end}"
		exit 601
	}
	mata: st_local("__nties", strofreal(rows(`in'), "%18.0g"))
	local __nobs = max(`n', `__nties', 1)
	local __orig = c(frame)
	capture frame drop __nwtpath
	frame create __nwtpath
	frame change __nwtpath
	capture noisily {
		qui set obs `__nobs'
		forvalues __j = 1/4 {
			qui gen double v`__j' = .
		}
		if `__nties' > 0 mata: st_store((1::`__nties'), ("v1", "v2", "v3", "v4"), `in')
		capture program nwgraph_native, plugin using(`"`__pp'"')
		scalar __nwg_ver = .
		capture plugin call nwgraph_native v1 v2 v3 v4, "100 0 0 0 0"
		if scalar(__nwg_ver) >= . | scalar(__nwg_ver) < 14 {
			di "{err}{p 0 0 2}nwtpath needs the compiled plugin of this version of nwcommands for your platform; the installed one is older. See {help nwinstall}.{p_end}"
			exit 601
		}
		scalar __nwg_status = .
		scalar __nwg_rows = .
		scalar __nwg_cols = .
		plugin call nwgraph_native v1 v2 v3 v4, "56 `n' `__nties' `interval' `directed' `t0' `t1' `delta' `task' `betw' `src' `closed'"
		if scalar(__nwg_status) != 0 {
			di "{err}nwtpath: not enough memory for the computation."
			exit 900
		}
		local __nr = scalar(__nwg_rows)
		local __nc = scalar(__nwg_cols)
		local __vl "v1 v2 v3 v4"
		local __ov ""
		forvalues __j = 1/`__nc' {
			local __v = 4 + `__j'
			qui gen double v`__v' = .
			local __vl "`__vl' v`__v'"
			local __ov "`__ov' v`__v'"
		}
		if `__nr' > _N qui set obs `__nr'
		plugin call nwgraph_native `__vl', "99 0 0 `__nc'"
		mata: `out' = st_data((1::`__nr'), tokens("`__ov'"))
	}
	local __rc = _rc
	frame change `__orig'
	capture frame drop __nwtpath
	capture scalar drop __nwg_ver __nwg_status __nwg_rows __nwg_cols
	if `__rc' exit `__rc'
end
