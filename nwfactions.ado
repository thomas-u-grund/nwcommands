
capture program drop nwfactions
program nwfactions
	// r(varnames) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwfactions_main `0'
	_nwnodestats `=_rc' "`__nwtop'" nostats
end

capture program drop _nwfactions_main
program _nwfactions_main, rclass
	// temporary names: no scalar or matrix is left behind
	tempname __faction_fitness
	version 12
	syntax [anything(name=netname)][, GROUPS(int 2) GENerate(string) replace measure(string) maxiter(int 100) silent SYMmetrize]
	set more off

	if `groups' < 2 {
		di "{err}groups() must be at least 2 - a 1-group partition is not a factions solution."
		exit 198
	}
	if `maxiter' < 1 {
		di "{err}maxiter() must be a positive integer."
		exit 198
	}

	_nwsyntax `netname'
	_nwmissnote `netname'
	_nw2guard `netname', cmd(nwfactions)
	_nwsymguard `netname', cmd(nwfactions) `symmetrize'
	local __symmsg `"`r(msg)'"'

	if `groups' > `nodes' {
		di "{err}groups(`groups') exceeds the number of nodes (`nodes')."
		exit 198
	}

	local netmeasure "`measure'"
	if "`netmeasure'" == "" {
		if "`valued'" == "true" {
			local netmeasure "valued"
		}
		else {
			local netmeasure "binary"
		}
	}
	_opts_oneof "binary valued" "measure" "`netmeasure'" 6556

	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	local netgenerate "`generate'"

	capture confirm variable `netgenerate', exact
	if _rc == 0 & "`replace'" == "" {
		di "{err}Variable {bf:`netgenerate'} already exists; specify {bf:replace}"
		exit 110
	}

	local val = ("`netmeasure'" == "valued")

	// BUGFIX: the active dataset was never synced to the target network
	// before st_store() below - see nwpagerank.ado's identical fix and
	// comment for the full account; confirmed to crash the same way
	// here via the same adversarial-input probe.
	_nwsetobs `netname'
	tempvar __nw_fac_included
	_nwdatasync `netname', generate(`__nw_fac_included')

	capture confirm new variable `netgenerate'
	if _rc capture drop `netgenerate'
	qui gen `netgenerate' = .
	mata: st_rclear()

	tempname __nw_fac
	capture noisily mata: `__nw_fac' = `netobj'->calculate_factions(`groups', `val', `maxiter')
	if _rc != 0 {
		exit _rc
	}
	mata: st_store((1::`nodes'),"`netgenerate'", `__nw_fac'[1::`nodes',1])
	mata: st_numscalar("`__faction_fitness'", `__nw_fac'[`nodes'+1,1])
	mata: mata drop `__nw_fac'

	return scalar fitness = `__faction_fitness'
	return scalar groups = `groups'
	return local netgenerate "`netgenerate'"
	local lfit = `__faction_fitness'

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`netname'"
		if `"`__symmsg'"' != "" {
			di `"`__symmsg'"'
		}
		di "{txt}  Groups: {res}`groups'{txt}   Fitness: {res}`=strtrim(string(round((`lfit')*1000)/1000,"%9.0g"))'"
		tab `netgenerate'
		di " "
	}
end
