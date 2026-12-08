
capture program drop nwattime
program nwattime, rclass
	version 12
	syntax [anything(name=netname)] [, AT(string) FROM(string) TO(string) AGGregate(string) RULE(string) name(string) xvars replace]

	// a single time point (at) or a window (from and/or to); at() alone behaves as in every earlier version
	local __window = ("`from'" != "" | "`to'" != "")
	if "`at'" == "" & !`__window' {
		di "{err}option {bf:at()} required (or a window with {bf:from()} and {bf:to()})"
		exit 100
	}
	if "`at'" != "" & (`__window' | "`aggregate'" != "" | "`rule'" != "") {
		di "{err}{p 0 0 2}Option {bf:at()} cannot be combined with {bf:from()}, {bf:to()}, {bf:aggregate()} or {bf:rule()}.{p_end}"
		exit 198
	}
	if "`at'" != "" {
		confirm number `at'
	}
	if !`__window' & ("`aggregate'" != "" | "`rule'" != "") {
		di "{err}Options {bf:aggregate()} and {bf:rule()} need a window ({bf:from()} and/or {bf:to()})."
		exit 198
	}
	local __from = -8e307
	local __to = 8e307
	if "`from'" != "" {
		confirm number `from'
		local __from = `from'
	}
	if "`to'" != "" {
		confirm number `to'
		local __to = `to'
	}
	if `__window' & `__from' >= `__to' {
		di "{err}{p 0 0 2}The window is empty: {bf:from()} must be smaller than {bf:to()}.{p_end}"
		exit 198
	}
	local __agg 1
	if "`aggregate'" != "" {
		local __aggs binary count first last
		local __agg : list posof "`aggregate'" in __aggs
		if `__agg' == 0 {
			di "{err}{p 0 0 2}Option {bf:aggregate()} takes {bf:binary}, {bf:count}, {bf:first} or {bf:last}.{p_end}"
			exit 198
		}
	}
	local __rule 1
	if "`rule'" != "" {
		if !inlist("`rule'", "any", "all") {
			di "{err}{p 0 0 2}Option {bf:rule()} takes {bf:any} or {bf:all}.{p_end}"
			exit 198
		}
		local __rule = cond("`rule'" == "all", 2, 1)
	}
	_nwsyntax `netname'

	if "`rule'" != "" & "`temporaltype'" != "interval" & "`istemporal'" == "true" {
		di "{err}{p 0 0 2}Option {bf:rule()} applies to interval networks only.{p_end}"
		exit 198
	}

	if "`istemporal'" != "true" {
		di "{err}{p 0 0 2}Network {bf:`netname'} is not temporal; nwattime requires a network declared via {help nwset}'s {bf:time()}, {bf:interval()}, or {bf:eventtime()} options.{p_end}"
		exit 198
	}

	// a name the user gives is never changed; the default name gives way to a free one
	local __given = ("`name'" != "")
	if "`name'" == "" {
		local name "atview"
	}
	// the input cannot receive the result: it would be dropped before or while the result is formed
	_nwtargetcheck `name', source(`netname') given(0)
	local __replacing 0
	nwvalidate `name'
	if "`r(exists)'" == "true" {
		local __replacing = ("`replace'" != "")
		if "`replace'" == "" & `__given' {
			di "{err}{p 0 0 2}Network {bf:`name'} already exists. Specify option {bf:replace} to overwrite it, or choose another name.{p_end}"
			exit 483
		}
		if "`replace'" == "" {
			di "{txt}{p 0 0 2}Warning! Switched to netname {res}`r(validname)'{txt} because {res}`name'{txt} already in use.{p_end}"
			local name = r(validname)
		}
	}

	// captured from the SOURCE network's own netobj/name before both
	// are reassigned to the newly-created static-view network below -
	// mirrors nw2project.ado's own established pattern for exactly the
	// same reason (the second _nwsyntax call below overwrites `netname'
	// itself, not just `netobj' - confirmed via a direct probe: without
	// this capture, the display and provenance note both silently
	// showed the NEW network's own name instead of the source's).
	local srcnetname "`netname'"
	local srctemporaltype "`temporaltype'"
	tempname __srcnames __edges
	mata: `__srcnames' = `netobj'->get_nodenames()
	mata: st_local("srcdirected", strofreal(`netobj'->is_directed_boolean()))
	mata: st_local("srcvalued", strofreal(`netobj'->is_valued_boolean()))
	// a two-mode source keeps its modes and level labels in the slice
	local __at2 = ("`is2mode'" == "true")
	tempname __atmodes __atd1 __atd2
	if `__at2' {
		mata: `__atmodes' = `netobj'->get_modes()
		mata: `__atd1' = `netobj'->get_description_mode1()
		mata: `__atd2' = `netobj'->get_description_mode2()
	}

	local __nobs .
	if `__window' {
		tempname __nobsm
		mata: `__nobsm' = 0
		mata: `__edges' = nwattime_window(`netobj', "`temporaltype'", `__from', `__to', `__agg', `__rule', `srcdirected', `__nobsm')
		mata: st_local("__nobs", strofreal(`__nobsm', "%18.0g"))
		mata: mata drop `__nobsm'
	}
	else if "`temporaltype'" == "snapshot" {
		mata: `__edges' = nwattime_slice_snapshot(`netobj', `at')
	}
	else if "`temporaltype'" == "interval" {
		mata: `__edges' = nwattime_slice_interval(`netobj', `at')
	}
	else {
		mata: `__edges' = nwattime_slice_event(`netobj', `at')
	}

	mata: st_local("__at_ties", strofreal(rows(`__edges'), "%18.0g"))

	// The old network under replace is dropped only here, after everything has been read from the source: a drop moves
	// the stored networks, so that netobj would point to another network (and a failed computation keeps the old one).
	if `__replacing' _nwdropexact `name'
	mata: __nw.nws.add("`name'")
	_nwsyntax `name'
	mata: `netobj'->create_by_name_sparse(`__srcnames')
	// BUGFIX (see docs/CERTIFICATION.md unit 42): create_by_name_sparse()
	// wipes `name' via its own internal zap() call - nwset.ado's own
	// create_by_name() caller already re-sets it immediately afterward
	// for exactly this reason, mirrored here.
	mata: `netobj'->set_name("`name'")
	mata: `netobj'->set_directed(`srcdirected')
	mata: `netobj'->set_edge_from_triplets(`__edges'[.,1], `__edges'[.,2], `__edges'[.,3], `srcdirected')
	mata: `netobj'->set_valued(`srcvalued' | (rows(`__edges') ? any(`__edges'[.,3] :!= 1) : 0))
	if `__at2' {
		mata: `netobj'->set_2mode(1)
		mata: `netobj'->set_modes(`__atmodes')
		mata: `netobj'->set_description_mode1(`__atd1')
		mata: `netobj'->set_description_mode2(`__atd2')
		mata: mata drop `__atmodes' `__atd1' `__atd2'
	}
	if `__window' {
		local __wtxt "in the window [`from', `to') (`srctemporaltype')"
		if "`from'" == "" local __wtxt "before t=`to' (`srctemporaltype')"
		if "`to'" == "" local __wtxt "from t=`from' on (`srctemporaltype')"
		if "`from'" != "" & "`to'" != "" local __wtxt "in the window [`from', `to') (`srctemporaltype')"
		mata: `netobj'->set_provenance("static graph view of `srcnetname' `__wtxt'")
	}
	else {
		mata: `netobj'->set_provenance("static graph view of `srcnetname' at t=`at' (`srctemporaltype')")
	}

	// displayed count: an undirected tie is stored as two triplet rows
	// (i,j) and (j,i); r(ties) keeps counting rows (documented convention),
	// the printed line shows true ties.
	mata: st_local("tiesshown", strofreal(`srcdirected' ? rows(`__edges') : sum(`__edges'[.,1] :<= `__edges'[.,2])))
	mata: mata drop `__srcnames' `__edges'

	return scalar ties = `__at_ties'
	if `__window' {
		return scalar from = cond("`from'" == "", ., `__from')
		return scalar to = cond("`to'" == "", ., `__to')
		return scalar nobs = `__nobs'
	}
	else return scalar at = `at'

	di "{hline 40}"
	di "{txt}  Static graph view: {res}`name'"
	di "{txt}  Source network: {res}`srcnetname'{txt} ({res}`srctemporaltype'{txt})"
	if `__window' {
		di "{txt}  Window: {res}[`=cond("`from'"=="","-inf","`from'")', `=cond("`to'"=="","inf","`to'")')"
		di "{txt}  Observations in the window: {res}`__nobs'"
	}
	else di "{txt}  At: {res}`at'"
	di "{txt}  Ties: {res}`tiesshown'"

	if "`xvars'" != "" {
		nwload `name', keepuser
	}
end
