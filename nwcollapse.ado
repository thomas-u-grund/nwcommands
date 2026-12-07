
capture program drop nwcollapse
program nwcollapse
	// when the command stops, the data, the networks and the current network are as before
	unw_defs
	local __nwc_before ""
	local __nwc_cur ""
	capture mata: st_local("__nwc_before", invtokens(`nws'.get_names()))
	capture mata: st_local("__nwc_cur", `nws'.get_current_name())
	preserve
	capture noisily _nwcollapse_main `0'
	local __nwc_rc = _rc
	if `__nwc_rc' {
		local __nwc_after ""
		capture mata: st_local("__nwc_after", invtokens(`nws'.get_names()))
		local __nwc_new : list __nwc_after - __nwc_before
		foreach __nwc_n of local __nwc_new {
			_nwdropexact `__nwc_n'
		}
		if "`__nwc_cur'" != "" capture mata: `nws'.make_current_from_name("`__nwc_cur'")
		exit `__nwc_rc'
	}
	restore, not
	capture confirm number 0
end

capture program drop _nwcollapse_main
program _nwcollapse_main
	syntax [anything] [, generate(string) name(string) replace by(varname) label(varname) *]
	_nwnameopt, name(`name') generate(`generate') replace(`replace')
	// without name(), the network is changed in place: replace is accepted and has nothing to overwrite
	if !`__byname' local replace ""
	
	preserve
	gettoken stat netname : anything, parse(")")
	if "`netname'" == "" {
		local netname "`stat'"
		local stat = "" 
	}
	else {
		local netname = substr("`netname'", 3,.)
		local stat = substr("`stat'",2,.)
	}

	if "`stat'" == "" {
		local stat = "max"
	}
	if "`label'" != "" & "`by'" == "" {
		di "{err}option label() needs option by()"
		exit 198
	}
	_nwsyntax `netname'
	// BUGFIX: collapsing a two-mode network used to silently produce a
	// result reported as an ordinary one-mode network (mode2 flipped
	// from true to false, with no error, warning, or documented
	// behavior) - the row-grouping logic below has no notion of mode at
	// all, so it freely collapsed mode-1 and mode-2 nodes together.
	// Rejected outright with a clear error instead, matching how
	// commands elsewhere in the package that are not meaningful for
	// two-mode networks refuse them explicitly (`errTwoModeUnsupported',
	// 6088, unw_defs.ado - declared package-wide but, until now, never
	// actually used anywhere).
	_nw2guard `netname', cmd(nwcollapse)
	local original `netname'

	// Stata's collapse is applied to the list of ALL dyads (one row per ordered pair of nodes, the zero cells
	// included, since a group's mean or median depends on them); nwtoedge refuses more than 50,000,000 rows.
	// Say so here, before the network is copied.
	if `nodes' * `nodes' > 5e7 {
		di "{err}{p 0 0 2}nwcollapse applies Stata's collapse to every pair of nodes (`=`nodes'*`nodes'' rows for the `nodes' nodes of {bf:`netname'}, zero cells included) and is refused above 50,000,000 rows (7,071 nodes).{p_end}"
		di "{err}{p 0 0 2}Collapse a part of the network (nwsubset, nwkeepnodes) or count the ties between the groups from the edge list ({bf:nwtoedge, compress}) with Stata's {bf:collapse}.{p_end}"
		exit 484
	}

	
	// the working copy has a temporary name (it cannot clash with a network of the user) and is dropped at the end
	tempname __nwcolcopy
	nwduplicate `original', name(`__nwcolcopy')
	_nwdatasync `__nwcolcopy'
	_nwsyntax `__nwcolcopy'
	local __srcvalued "`valued'"
	// the collapsed network keeps the directedness of the original (nwfromedge
	// would otherwise guess it from whether the collapsed list is symmetric)
	local __dirflag "forcedirected"
	if "`directed'" == "false" local __dirflag "undirected"
	tempvar by_group by_dummy
	gen `by_dummy' = 1
	qui replace `by_dummy' = . if _n > `nodes'
	tempvar running
	gen `running' = _n
	bys `by': egen `by_group' = total(`by_dummy')
	sort `running'
	qui replace _nwnode = "new_" + _nwnode if `by_group' > 1
	// label(): the merged nodes get the value of a node variable as their label; the map from the by()
	// value to the new label is kept in two files and applied to the collapsed edge list below
	tempfile __nwc_mapf __nwc_mapt
	if "`label'" != "" {
		tempvar __nwc_lab __nwc_first __nwc_def __nwc_new __nwc_dup
		capture confirm string variable `label'
		if _rc == 0 {
			qui gen strL `__nwc_lab' = strtrim(`label')
		}
		else {
			local __nwc_vl : value label `label'
			if "`__nwc_vl'" != "" {
				qui decode `label', generate(`__nwc_lab')
			}
			else {
				qui gen strL `__nwc_lab' = string(`label', "%18.0g") if !missing(`label')
			}
			qui replace `__nwc_lab' = strtrim(`__nwc_lab')
		}
		qui replace `__nwc_lab' = "" if `running' > `nodes'
		qui bys `by' (`running'): gen strL `__nwc_first' = `__nwc_lab'[1] if `running' <= `nodes'
		// the default label (first node of the group, prefix new_ for a merged node) where the label variable is empty
		qui bys `by' (`running'): gen strL `__nwc_def' = _nwnode[1] if `running' <= `nodes'
		qui gen strL `__nwc_new' = cond(`__nwc_first' != "", `__nwc_first', `__nwc_def') if `running' <= `nodes'
		sort `running'
		tempname __nwc_fr
		qui frame put `by' `__nwc_new' if `running' <= `nodes', into(`__nwc_fr')
		frame `__nwc_fr' {
			qui bys `by': keep if _n == 1
			qui bys `__nwc_new': gen byte `__nwc_dup' = _N > 1 & _n == 1
			qui count if `__nwc_dup'
			local __nwc_ndup = r(N)
			if `__nwc_ndup' > 0 qui levelsof `__nwc_new' if `__nwc_dup', local(__nwc_dups) clean
			rename `by' `by'_fromid
			rename `__nwc_new' __nwc_nl_from
			qui drop `__nwc_dup'
			qui save `"`__nwc_mapf'"'
			rename `by'_fromid `by'_toid
			rename __nwc_nl_from __nwc_nl_to
			qui save `"`__nwc_mapt'"'
		}
		frame drop `__nwc_fr'
		if `__nwc_ndup' > 0 {
			di "{err}{p 0 0 2}label(`label') gives the same label to more than one group of by(`by'): `__nwc_dups'. Node labels must be unique; use a label variable that differs between the groups.{p_end}"
			exit 198
		}
		sort `running'
	}
	nwname `__nwcolcopy', newlabsfromvar(_nwnode)
	
	nwtoedge `__nwcolcopy', egovars(`by') altervars(`by') ego(_fromid) alter(_toid) aggregate
	// Isolate preservation (#5) is for a genuine round trip back to the
	// SAME node set nwtoedge started from - wrong here, where the whole
	// point is collapsing several original nodes into fewer new ones.
	// Left attached, nwfromedge below would "restore" every original
	// node the collapse() step deliberately merged away as if they were
	// lost isolates. Clear it so nwfromedge treats this edgelist as it
	// would any other with no such history.
	char _dta[nwtoedge_nodes] ""

	tempvar _newfrom _newto

	keep _fromid _toid `__nwcolcopy' `by'_fromid `by'_toid
	capture noisily collapse (`stat') `__nwcolcopy' (firstnm) _fromid _toid , by(`by'_fromid `by'_toid) `options'
	if _rc {
		local __nwcrc = _rc
		qui nwdrop `__nwcolcopy'
		exit `__nwcrc'
	}
	if "`label'" != "" {
		qui merge m:1 `by'_fromid using `"`__nwc_mapf'"', keep(1 3) nogenerate
		qui merge m:1 `by'_toid using `"`__nwc_mapt'"', keep(1 3) nogenerate
		qui replace _fromid = __nwc_nl_from if __nwc_nl_from != ""
		qui replace _toid = __nwc_nl_to if __nwc_nl_to != ""
		drop __nwc_nl_from __nwc_nl_to
	}
	
	// name() with the network's own name and replace is the change in place
	if "`generate'" == "`original'" & "`replace'" != "" local generate ""
	if "`generate'" != "" {
		if "`replace'" != "" {
			_nwdropexact `generate'
		}
		qui nwfromedge _fromid _toid `__nwcolcopy', name(`generate') `__dirflag'
	}
	else {
		nwdrop `original'
		qui nwfromedge _fromid _toid `__nwcolcopy', name(`original') `__dirflag'
	}
	// the collapsed network keeps the Valued flag of the original; it becomes valued if the collapse creates values
	// other than 0 and 1 (for example (sum) of a binary network)
	local __tgt "`original'"
	if "`generate'" != "" local __tgt "`generate'"
	_nwsyntax `__tgt', max(1)
	mata: `netobj'->set_valued(("`__srcvalued'" == "true") | `netobj'->check_valued())
	nwdrop `__nwcolcopy'
	restore
end

