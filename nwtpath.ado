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
		di "{err}{p 0 0 2}nwtpath is not available for the two-mode network {bf:`netname'}.{p_end}"
		exit 198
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

	// the contacts: tail, head, start, end, point (1 = usable at that time only)
	_nwtemporal stash `netname', half
	tempname C
	mata: `C' = nw_tpath_contacts(`netobj', "`ttype'")
	_nwtemporal drop
	mata: st_local("ncontacts", strofreal(rows(`C'), "%18.0g"))
	if `ncontacts' == 0 {
		mata: mata drop `C'
		di "{err}Network {bf:`netname'} has no ties with a time."
		exit 2000
	}
	mata: st_local("T0", strofreal(nw_tp_bounds(`C')[1], "%21.15g"))
	mata: st_local("Tmax", strofreal(nw_tp_bounds(`C')[2], "%21.15g"))
	if `start' != -99999999999 local T0 = `start'
	local T1 .
	local closedend 1
	if `end' != -99999999999 {
		local T1 = `end'
		local Tdur = `end'
		local closedend 0
	}
	else local Tdur = `Tmax'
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

	tempname S R
	mata: `S' = nw_tp_stats(`nn', `C', `isdir', `T0', `T1', `steptime')
	if "`betweenness'" != "" mata: `R' = nw_tp_betw(`nn', `C', `isdir', `T0', `T1', `steptime')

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
		mata: st_store((1, `nn'), "`stub'_close", nw_tp_close(`S'[., 1], `S'[., 3], `nn'))
		mata: st_store((1, `nn'), "`stub'_closeback", nw_tp_close(`S'[., 2], `S'[., 4], `nn'))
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
			mata: `D' = nw_tp_dur(`nn', `C', `isdir', `T0', `Tdur', `closedend')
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
			mata: `F' = nw_tp_source(`nn', `C', `isdir', `srcn', `T0', `T1', `steptime')
			qui gen double `stub'_tdist = .
			qui gen double `stub'_steps = .
			mata: st_store((1, `nn'), ("`stub'_tdist", "`stub'_steps"), `F')
			label variable `stub'_tdist "Elapsed time of the earliest path from `from'"
			label variable `stub'_steps "Steps of the earliest path from `from'"
			mata: mata drop `F'
		}
	}
	if "`matrix'" != "" {
		mata: st_matrix("`matrix'", nw_tp_matrix(`nn', `C', `isdir', `T0', `T1', `steptime'))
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
	di "{txt}  Window: {res}`T0'{txt} to {res}`=cond(`T1' < ., "`T1'", "the end")'{txt}, step time {res}`steptime'"
	di "{txt}  Mean forward reachable set: {res}" %9.4g `mreach' "{txt} of `nn' nodes"
	if "`stub'" != "" di "{txt}  Variables: {res}`stub'_*"
end
