

capture program drop _nwdatasync
program _nwdatasync
	// the r() results of the caller are left as they were on every path: the work below runs commands that set
	// r() (count, merge, nwname, ...), so the caller's results are held and restored around it
	tempname __nwds_r
	_return hold `__nwds_r'
	capture noisily _nwdatasync_work `0'
	local __nwds_rc = _rc
	// mark the data as holding node names, so that a later loss of _nwnode can be told from data that never had them
	if !`__nwds_rc' _nwmarknamed
	_return restore `__nwds_r'
	if `__nwds_rc' exit `__nwds_rc'
end

capture program drop _nwmarknamed
program _nwmarknamed
	// sets the characteristic _dta[nwnamed] when _nwnode holds names. clear and drop _all remove it; keep, drop
	// of variables, sort and save keep it. The r() results of the caller are left alone.
	capture confirm string variable _nwnode, exact
	if _rc {
		capture confirm number 0
		exit
	}
	tempname held
	_return hold `held'
	qui count if _nwnode != ""
	if r(N) > 0 char _dta[nwnamed] 1
	_return restore `held'
end

capture program drop _nwdatasync_work
program _nwdatasync_work
	syntax [anything(name=netname)] [, force overwrite generate(string) on off silent declare droprows]
	unw_defs
	if "`on'" != "" {
		di "{txt}Switching datasync on."
		mata: `nws'.set_datasync(1)
	}
	if "`off'" != "" {
		di "{txt}Switching datasync off."
		mata: `nws'.set_datasync(0)
	}
	_nwsyntax `netname'
		
	capture confirm variable `nw_nodename'
	
	// (A putmata/check_signatures() block stood here; its early `exit' never fired - it compared a string that is
	// never empty - so it only cost time. The check that is worth making is the one below.)
	
	if `datasync' == 0 {
		di "{txt}Warning! Datasync switched off. Variables might be corrupted."
		// `nwname' is itself r-class - calling it bare would clobber
		// whatever r()-results the CALLER already had posted (e.g. a
		// preceding nwset() call's own r(networks)/r(nets)), which is
		// exactly the kind of caller-visible side effect this call is
		// NOT meant to have (it exists purely to leave `_rc' clean - see
		// this file's own header note on this final stretch below) -
		// `_return hold'/`_return restore' (the same pattern already
		// used in nwgeodesic.ado for an identical "run something r-class
		// purely for a side effect, then put the caller's own r() back"
		// need) discards nwname's own r() output while keeping its
		// `_rc'-resetting effect.
		capture _return drop _nwds
		_return hold _nwds
		qui nwname `netname'
		_return restore _nwds
		exit
	}
	
	// Data of the user whose node names were removed (characteristic _dta[nwnamed] set, variable _nwnode absent or
	// blank: renamed, deleted, blanked or left out by keep). Their rows may have moved, so names are never given back
	// by position: a command that needs the rows stops, and the user brings the names back with nwsync (see help
	// nwattributes). Declaring a network still creates it, without naming the rows. Data that never had names are
	// not concerned: their rows are named by position (with a note).
	if "`overwrite'" == "" & `nodes' > 0 & _N > 0 & `"`: char _dta[nwnamed]'"' != "" {
		local __nwds_blank 1
		capture confirm string variable `nw_nodename', exact
		if _rc == 0 {
			qui count if `nw_nodename' != ""
			if r(N) > 0 local __nwds_blank 0
		}
		if `__nwds_blank' {
			mata: st_local("__nwds_own", strofreal(nw_sync_uservars(`netobj'->get_nodesvar())))
			if `__nwds_own' {
				if "`declare'" != "" {
					if substr("`netname'", 1, 2) != "__" noisily di as txt "{p 0 0 2}(note: the node names of the data were removed (variable {bf:_nwnode}), so the rows are not matched to network {bf:`netname'}. Bring the names back with {bf:nwsync}; see {help nwattributes##lost}.){p_end}"
					exit
				}
				di as err "{p 0 0 2}the node names of the data were removed (variable {bf:_nwnode} is missing or empty), so the rows cannot be matched to the nodes of network {bf:`netname'}. Bring the names back first:{p_end}"
				di as err "{p 4 8 2}{bf:nwsync `netname', id(}{it:varname}{bf:)} if a variable holds the node name of each row; this is also right after sorting{p_end}"
				di as err "{p 4 8 2}{bf:nwsync `netname', byposition} only if row {it:i} is node {it:i}: the rows were not sorted, dropped or added since they were in node order{p_end}"
				di as err "{p 0 0 2}If neither applies, load your data again and merge them by node name; see {help nwattributes##lost}.{p_end}"
				exit 459
			}
		}
	}

	set more off
	tempfile f
	tempname nodename
	tempname nodeindex

	// a local, not r(nodes): the r() results of the caller are not changed (the node count _nwsyntax just read from
	// the same network). The Mata copy of the node names is made only where it is used: the quick route below
	// needs none, and every Mata statement costs time proportional to the number of stored networks.
	local __nwds_nodes `nodes'

	if "`overwrite'" != "" {
		mata: `nodename' = (`netobj'->get_nodenames())'
		capture drop `nw_nodename'
		qui getmata `nw_nodename' = `nodename', force replace
		// the two capture mata drops right above are pure best-effort
		// cleanup (`nodeindex' in particular is only ever populated much
		// further down, past every `exit' in this program, so dropping
		// it here always "fails" - harmlessly, since it was never
		// created). Without a genuine, uncaptured command run AFTER
		// them, this branch's own final reported outcome to the caller
		// would be whichever of these two capture's own (harmless,
		// expected) failure happened to run last, not this call's real,
		// successful completion - `_rc' is NOT reset merely by reaching
		// `exit'/`exit 0' (confirmed directly: neither actually clears
		// a stale nonzero `_rc' left by an earlier capture - only a
		// genuine subsequent command execution does that), so a real,
		// always-succeeding command (`nwname', already used throughout
		// this package to report a network's own current state) is run
		// immediately before returning, purely to leave `_rc' clean.
		capture mata: mata drop `nodename'
		capture mata: mata drop `nodeindex'
		if "`generate'" == "" local generate "`nw_included'"
		capture drop `generate'
		qui gen `generate' = 1 if _n <= `__nwds_nodes'
		// see the `datasync == 0' branch above for why `nwname' is
		// wrapped in `_return hold'/`_return restore' here, not called
		// bare.
		capture _return drop _nwds
		_return hold _nwds
		qui nwname `netname'
		_return restore _nwds
		exit
	}
	
	// Fast paths (large networks pay seconds for the merge below).
	//  (1) the data already hold exactly the node names, one row per node, in node order: the merge would match
	//      every row to its node, the rows would keep their order, and only the indicator variable would be added;
	//  (2) the dataset has no observation (what nwfromedge, nwset and the generators leave): the merge would
	//      append one row per node, in node order, and add the indicator variable.
	// That is all that is done here. Anything else (other row counts, other or blank names, a two-mode network,
	// a sorted dataset, option force, a name variable that is not a plain string of type str40 where rows are
	// to be added, names longer than 40 characters) takes the full route below, unchanged.
	if "`force'" == "" & "`is2mode'" != "true" & `nodes' > 0 & "`: sortedby'" == "" {
		local __nwds_state 0
		capture confirm variable `nw_nodename'
		local __nwds_exists = (_rc == 0)
		if `__nwds_exists' {
			capture confirm string variable `nw_nodename'
			if _rc == 0 {
				local __nwds_type : type `nw_nodename'
				if "`__nwds_type'" != "strL" {
					mata: st_local("__nwds_state", strofreal(nw_sync_state(`netobj'->get_nodenames(), "`nw_nodename'", `nodes', "`__nwds_type'")))
				}
			}
		}
		else if `=_N' == 0 {
			mata: st_local("__nwds_state", strofreal(nw_sync_state(`netobj'->get_nodenames(), "", `nodes', "str40")))
		}
		if `__nwds_state' > 0 {
			if `__nwds_state' == 2 {
				if !`__nwds_exists' {
					qui gen str40 `nw_nodename' = ""
				}
				qui set obs `nodes'
				mata: st_sstore(., "`nw_nodename'", `netobj'->get_nodenames()')
			}
			if "`generate'" != "" {
				qui capture confirm new variable `generate'
				qui if _rc capture drop `generate'
				qui gen `generate' = 1
			}
			else {
				capture drop `nw_included'
				gen `nw_included' = 1
			}
			// leaves _rc clean, as the full route does (see the note at the end of this program): a capture that
			// succeeds sets _rc to 0. nwname, used for that on the full route, costs 0.06 s at 100,000 nodes
			capture confirm number 0
			exit
		}
	}

	// two rows with the name of one node: the rows cannot be matched to the nodes (keeping both would move every
	// later row down by one, so that node i would read the variables of node i-1)
	capture confirm string variable `nw_nodename', exact
	if _rc == 0 {
		mata: st_local("__nwds_dup", nw_sync_duplicate(`netobj'->get_nodenames(), "`nw_nodename'"))
		if `"`__nwds_dup'"' != "" {
			di as err `"{p 0 0 2}node {bf:`__nwds_dup'} of network {bf:`netname'} is in more than one row of the data (variable {bf:`nw_nodename'}), so the rows cannot be matched to the nodes. The data must have one row per node: drop the extra rows, or reshape the data to wide form.{p_end}"'
			exit 459
		}
	}
	// whether the data hold variables of the user, which the two notes below are about
	mata: st_local("__nwds_uservars", strofreal(nw_sync_uservars(`netobj'->get_nodesvar())))
	local __nwds_rows = _N
	// 1 when the data hold nothing but node names (no variable of the user)
	mata: st_local("__nwds_novars", strofreal(nw_sync_onlynames()))
	local __nwds_bypos 0
	// set by nw_name_rows() when the rows got their names before the new network was reordered
	if "$NW_BYPOS" == "`netname'" local __nwds_bypos 1
	macro drop NW_BYPOS

	preserve
	drop _all

	unw_defs
	tempname mode

	//if `r(nodes)' > `=_N' {
		//set obs `r(nodes)'
	//}

	mata: `nodename' = (`netobj'->get_nodenames())'
	qui getmata `nw_nodename' = `nodename', force replace
	
	_nwsyntax `netname'
	
	if ("`is2mode'" == "true") {
		mata: `mode' = (`netobj'->get_modes())'
		qui getmata `nw_mode' =  `mode'
	}
	qui gen `nodeindex' = _n
	qui save `f', replace
	restore
	
	capture confirm variable `nw_nodename'
	local __nwds_var_exists = (_rc == 0)
	local __nwds_all_blank = 1
	if `__nwds_var_exists' {
		qui count if `nw_nodename' != ""
		if r(N) > 0 {
			local __nwds_all_blank = 0
		}
	}
	// BUGFIX: this used to unconditionally create `_nwnode' as blank
	// strings whenever the variable didn't already exist, then merge it
	// (below) against the network's own real node names ("n1", "n2", ...
	// for a freshly built network with no explicit labs()) - a blank
	// string can never match a real name, so the merge was a guaranteed,
	// deterministic 0% match: every one of the network's own nodes came
	// back "using only" and got APPENDED as new rows, while every one of
	// the caller's original rows came back "master only" and was KEPT
	// rather than dropped (by original design, so a genuinely different,
	// already-synced network's own data isn't silently discarded when
	// switching between two named networks that coexist in one session)
	// - together silently DOUBLING the active dataset's row count on the
	// very first sync of any newly built network, with every one of the
	// caller's own plain variables (any attribute they had loaded)
	// missing on the network's own real rows.
	//
	// Checking "does the variable exist" alone is not enough to detect
	// this case: `create_by_name()' (unw_core.do) itself already adds
	// `_nwnode' via a bare st_addvar() - present, but entirely blank -
	// the moment ANY new network is created, before this program ever
	// runs, so `capture confirm variable' alone always finds it already
	// there. Checking whether it actually holds any real (non-blank)
	// value catches both that case and the original "doesn't exist at
	// all" one.
	//
	// Confirmed directly: nwset's own bare mat() path, nwrandom, nwpref,
	// and nwlattice (any command that creates a new, default-named
	// network) all reproduced this on the very first call in a session
	// that already had unrelated attribute data loaded. This exact
	// "no real `_nwnode' yet" case is precisely the one where there is
	// no PRIOR network's data to preserve at all - the dataset has never
	// been synced to any network before - so when the row count already
	// matches this network's own node count, attach the real node names
	// directly, by position, instead of leaving a placeholder guaranteed
	// to force a spurious append. Row counts that DON'T match are
	// genuinely ambiguous (which existing rows correspond to which
	// nodes?) and keep the original placeholder-then-merge behavior
	// unchanged.
	if (`__nwds_all_blank') {
		if (`=_N' == `__nwds_nodes' & `=_N' > 0) {
			qui getmata `nw_nodename' = `nodename', force replace
			local __nwds_bypos 1
		}
		else if (!`__nwds_var_exists') {
			qui gen str40 `nw_nodename' = ""
		}
	}

	tempvar current
	if "`generate'" != "" {
		qui capture confirm new variable `generate'
		qui if _rc capture drop `generate'
	}
	// the order the rows have now: without it the sort below leaves rows that belong to no node (equal in both
	// sort keys) in random order, so unrelated variables of the caller were shuffled
	tempvar __order
	qui gen long `__order' = _n

	qui merge n:1 (`nw_nodename') using `f', generate(`current')
	qui count if `current' == 2
	local __nwds_added = r(N)

	// The notes are about the user's networks. Not shown: for the temporary networks of other commands; with option
	// silent (nwset, when the node names were made up or come from the data themselves, so that rows can only be
	// matched by position). The note about added rows only when at least half of the nodes found their row: otherwise
	// the data are about other nodes, as when one works with several networks.
	// data of the user that held no node names and now get rows for the nodes: always said, as nothing else shows it
	local __nwds_newrows = 0
	if `__nwds_uservars' & `__nwds_all_blank' & `__nwds_rows' > 0 local __nwds_newrows = `__nwds_added'
	if "`silent'" != "" | substr("`netname'", 1, 2) == "__" local __nwds_uservars 0
	if `__nwds_added' * 2 > `__nwds_nodes' local __nwds_added 0

	if `__nwds_newrows' > 0 & !`__nwds_bypos' {
		// many commands call this inside a quietly block, which noisily cannot undo, and some call it several
		// times: inside a node command (and when output is suppressed) the note is kept, and _nwnodestats shows
		// it once when the command has finished (not when the user typed quietly)
		if c(noisily) & "$NW_NODERUN" == "" & substr("`netname'", 1, 2) != "__" _nwrownote `__nwds_newrows' `netname' `__nwds_rows'
		else global NW_ROWNOTE "`__nwds_newrows' `netname' `__nwds_rows'"
	}
	else if `__nwds_uservars' {
		if `__nwds_bypos' {
			noisily di as txt "{p 0 0 2}(note: the data had no node names, so the names of network {bf:`netname'} are given to the `__nwds_rows' rows in the order the rows have now: row i is taken to be node i. If that is not so, load your data again and add them by node name; see {help nwattributes}.){p_end}"
		}
		else if `__nwds_added' > 0 & `__nwds_rows' > 0 {
			local __nwds_s = cond(`__nwds_added' == 1, "node of network {bf:`netname'} had", "nodes of network {bf:`netname'} had")
			local __nwds_r2 = cond(`__nwds_added' == 1, "a row was added", "rows were added")
			noisily di as txt "{p 0 0 2}(note: `__nwds_added' `__nwds_s' no row in the data; `__nwds_r2', with your variables missing. Check the spelling in {bf:`nw_nodename'} if you expected a match; see {help nwattributes}.){p_end}"
		}
	}

	// Data that hold node names only and no row of which belongs to a node of this network (they are the rows of another
	// network that was synced before) are not kept: the rows would be appended to the nodes of this network, which
	// would then have more rows than nodes. When some rows match, the others are kept (two networks in one dataset).
	// Only for nwload (option droprows); the commands that build networks from the data keep their rows.
	if "`droprows'" != "" & `__nwds_novars' & `__nwds_rows' > 0 {
		qui count if `current' == 3
		if r(N) == 0 qui drop if `current' == 1
	}
	qui replace `current' = (`current' != 1)
	gsort -`current' +`nodeindex' +`__order'
	drop `__order'
	qui if "`generate'" != "" {
		capture confirm new variable `generate'
		if _rc capture drop `generate'
		gen `generate' = (`current'==1)
	}
	else {
		capture drop `nw_included'
		gen `nw_included' = (`current'==1)
	}
	
	
	// `mode' in particular is only ever populated for a two-mode network
	// (see the `is2mode' check above) - dropping it here always "fails"
	// harmlessly otherwise, since it was never created. Without a
	// genuine, uncaptured command run AFTER these three, this program's
	// own final reported outcome to the caller would be whichever of
	// them happened to run last, not this call's real, successful
	// completion - the exact bug that used to silently leak a stray
	// nonzero _rc into nwload's own `xvars'-suppress branch
	// (_nwdatasync `netname'; exit), which unlike this full var-
	// generation path has no further command of its own to mask the
	// leak. `exit'/`exit 0' do NOT themselves reset `_rc' (confirmed
	// directly - neither clears a stale nonzero `_rc' left by an
	// earlier capture), so `nwname' (a genuine, always-succeeding ado
	// call, already used throughout this package to report a network's
	// own current state) is run immediately before returning, purely to
	// leave `_rc' clean.
	capture mata: mata drop `mode'
	capture mata: mata drop `nodename'
	capture mata: mata drop `nodeindex'
	// see the `datasync == 0' branch above for why `nwname' is wrapped
	// in `_return hold'/`_return restore' here, not called bare - this
	// path in particular must preserve this program's OWN r(nodes)
	// (set near its own top), which nwload.ado's own caller reads
	// right after this call returns.
	capture _return drop _nwds
	_return hold _nwds
	qui nwname `netname'
	_return restore _nwds

end

capture mata: mata drop nw_sync_state()
capture mata: mata drop nw_sync_duplicate()
capture mata: mata drop nw_sync_uservars()
capture mata: mata drop nw_sync_onlynames()
capture mata: mata drop check_signatures()
mata:
// 1 when the dataset has exactly n rows and the string variable v holds, row by row, the n node names (none blank);
// 2 when the dataset has no row, the type of v is (or will be) str40 and no name is longer than 40 characters, so that
// n rows holding the names can be added; 0 otherwise
real scalar nw_sync_state(string rowvector names, string scalar v, real scalar n, string scalar vtype) {
	if (cols(names) != n) return(0)
	if (any(names :== "")) return(0)
	if (st_nobs() == n & v != "") return(all(st_sdata((1, n), v) :== names'))
	if (st_nobs() == 0) {
		if (vtype != "str40" | max(strlen(names)) > 40) return(0)
		return(2)
	}
	return(0)
}

// the first node name that two rows of the string variable v hold; "" when there is none
string scalar nw_sync_duplicate(string rowvector names, string scalar v) {
	string colvector id, s
	real colvector dup
	transmorphic A
	real scalar i, n
	if (st_nobs() < 2) return("")
	id = st_sdata(., v)
	id = select(id, id :!= "")
	n = rows(id)
	if (n < 2) return("")
	s = sort(id, 1)
	dup = s[(2::n)] :== s[(1::n-1)]
	if (!any(dup)) return("")
	s = select(s[(2::n)], dup)
	A = asarray_create()
	for (i = 1; i <= cols(names); i++) asarray(A, names[i], 1)
	for (i = 1; i <= rows(s); i++) {
		if (asarray_contains(A, s[i])) return(s[i])
	}
	return("")
}

// 1 when the data hold a variable of the user: not one of the package (_nw*, temporary variables, copies that
// nwload made) and not one of the network's own node variables
real scalar nw_sync_uservars(string rowvector nodesvar) {
	real scalar i
	string scalar v
	transmorphic A
	if (st_nobs() == 0) return(0)
	A = asarray_create()
	for (i = 1; i <= cols(nodesvar); i++) asarray(A, nodesvar[i], 1)
	for (i = 1; i <= st_nvar(); i++) {
		v = st_varname(i)
		if (substr(v, 1, 3) == "_nw" | substr(v, 1, 2) == "__") continue
		if (asarray_contains(A, v)) continue
		if (st_global(v + "[nwload]") != "") continue
		return(1)
	}
	return(0)
}

// 1 when the data hold no variable but those of the package (_nw*, temporary variables, copies that nwload made);
// a variable of the user, whatever its name (also one named like a node variable), makes it 0
real scalar nw_sync_onlynames() {
	real scalar i
	string scalar v
	for (i = 1; i <= st_nvar(); i++) {
		v = st_varname(i)
		if (substr(v, 1, 3) == "_nw" | substr(v, 1, 2) == "__") continue
		if (st_global(v + "[nwload]") != "") continue
		return(0)
	}
	return(1)
}

void check_signatures(real scalar nodes, string matrix nodenames, string scalar nwnode, string scalar is2mode) {
	if ((nodenames') == st_sdata((1,nodes), nwnode)) {
		if (is2mode != "") {
		   // ----- TODO ----- implement 
		}
		else {
			stata("exit")
		}
	}
}
end


