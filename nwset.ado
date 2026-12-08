
capture program drop nwset	
program nwset
syntax [varlist (default=none)][, valued unvalued nodenames(string) overwrite REPLACE bipartite TWOmode biprownames(varname) selfloop labs(string) vars(string) keeporiginal xvars clear nwclear nooutput edgelist name(string) labsfromvar(string) edgelabs(string asis) detail mat(string) undirected directed time(varname) interval(varlist min=2 max=2) eventtime(varname) dropvars nwgenerated]
	// _nwsyntax (called below) redefines the locals valued/directed: keep the options
	local __optvalued "`valued'"
	// a network name must be a valid Stata name of at most 32 characters (refused before anything is changed)
	if `"`name'"' != "" _nwreservedname `"`name'"'
	// (the quick route for mat() below makes this check itself, inside its one compiled function)
	local __nwset_quick = (`"`mat'"' != "" & `"`name'"' != "" & `"`varlist'`nodenames'`bipartite'`twomode'`biprownames'`labs'`vars'`keeporiginal'`xvars'`clear'`nwclear'`edgelist'`labsfromvar'`edgelabs'`detail'`time'`interval'`eventtime'"' == "")
	if `"`name'"' != "" & !`__nwset_quick' mata: nw_assert_netname(st_local("name"))
	local __optunvalued "`unvalued'"
// `overwrite' was declared here but never actually connected to any
// check anywhere in this file (confirmed directly: it was the ONLY
// occurrence of the word in the whole file) - a network name
// collision has always silently auto-picked a different valid name
// via nwvalidate below and warned, regardless of whether `overwrite'
// was given. `replace' is the real, now-wired option (matching this
// package's own naming convention elsewhere, e.g. nwgenerate's
// `replace'); `overwrite' is kept as a backward-compatible alias for
// any existing caller already passing it (it did nothing before, so
// no prior behavior is lost by finally giving it one).
if "`overwrite'" != "" local replace "replace"

	// An edge list is replaced by the data of the nodes. When the data have unsaved changes and hold variables that do
	// not go into the network, those would be lost: stop, before anything is changed, unless dropvars allows it.
	if "`varlist'" != "" & "`edgelist'`twomode'`time'`interval'`eventtime'" != "" & "`dropvars'" == "" & c(changed) & c(k) > 0 {
		unab __nws_all : _all
		local __nws_used `varlist' `time' `interval' `eventtime' _nwnode _nwinclude
		local __nws_lost : list __nws_all - __nws_used
		if "`__nws_lost'" != "" {
			local __nws_n : word count `__nws_lost'
			local __nws_show ""
			forvalues __nws_i = 1/`=min(`__nws_n', 8)' {
				local __nws_show `__nws_show' `: word `__nws_i' of `__nws_lost''
			}
			if `__nws_n' > 8 local __nws_show "`__nws_show' ..."
			di "{err}{p 0 0 2}The data have unsaved changes, and {bf:nwset} replaces the edge list in memory with the data of the nodes: `=cond(`__nws_n' == 1, "variable", "variables")' {bf:`__nws_show'} would be lost. Save the data first ({bf:save}), or add option {bf:dropvars} to discard `=cond(`__nws_n' == 1, "it", "them")'. ({help nwfromedge} with option {bf:noclear} keeps the data.){p_end}"
			exit 4
		}
	}

	// twomode is a genuinely different declaration shape from
	// bipartite, not a synonym for it - bipartite (long-established,
	// left completely unchanged) takes a Mata matrix or a *wide*
	// affiliation-matrix varlist (each named variable is one mode-1
	// node, each observation is one mode-2 node); twomode instead
	// takes exactly the same "two (or three, for a valued network) ID
	// variables, one row per tie" edgelist shape nwset's own one-mode
	// edgelist option already uses (see edgelist below) - the two-mode
	// analogue of it, and the literal syntax requested when this
	// option was added: nwset person organisation, twomode. That exact
	// shape already existed as the separate nw2fromedge command
	// (unchanged, still directly callable, and still what this
	// delegates to internally - not reimplemented a second time here)
	// - twomode's only job is making it reachable through nwset itself
	// too, matching how nwfromedge is reachable both directly and via
	// nwset's own edgelist option. Kept as a clearly distinct option
	// name (not folded into bipartite) specifically to avoid any
	// ambiguity between "these variables are wide-format mode-1 nodes"
	// and "these variables are a two-column edgelist" - the two shapes
	// cannot be told apart from the variable list alone.
	if "`twomode'" != "" & "`bipartite'" != "" {
		di "{err}{p 0 0 2}options {bf:twomode} and {bf:bipartite} cannot be combined - they declare two different input shapes (an edgelist of ties vs. a wide affiliation matrix); use whichever one matches your data.{p_end}"
		exit 198
	}
	if "`twomode'" != "" {
		if "`varlist'" == "" {
			di "{err}{p 0 0 2}option {bf:twomode} requires exactly two (or three, for a valued network) variables: the mode-1 id, the mode-2 id, and optionally a tie value.{p_end}"
			exit 198
		}
		local twomode_nvars : word count `varlist'
		if `twomode_nvars' < 2 | `twomode_nvars' > 3 {
			di "{err}{p 0 0 2}option {bf:twomode} requires exactly two (or three, for a valued network) variables; got `twomode_nvars'.{p_end}"
			exit 198
		}
		if "`name'" == "" {
			local name "network"
		}

		local ntemporal_opts = ("`time'" != "") + ("`interval'" != "") + ("`eventtime'" != "")
		if `ntemporal_opts' > 1 {
			di "{err}{p 0 0 2}options {bf:time}, {bf:interval}, and {bf:eventtime} are mutually exclusive - a network has exactly one temporal semantics (snapshot, interval, or event).{p_end}"
			exit 198
		}

		if `ntemporal_opts' == 0 {
			// nwset's own syntax line takes no [if] qualifier at all (see
			// above) - a bare "if ..." after the comma would already have
			// been rejected by the "syntax" command itself, before this
			// code ever runs, so none is threaded through here.
			nw2fromedge `varlist', name(`name') `xvars' `keeporiginal'
			exit
		}

		// Two-mode + temporal composability (two-mode/temporal
		// architecture initiative, closing the item this file's own
		// "Composability with twomode/bipartite is intentionally NOT
		// attempted" comment below originally left open). nw2fromedge
		// itself does two things beyond a plain nwfromedge call that
		// matter here, both confirmed directly by reading its own source
		// (not assumed): (1) if both mode-1/mode-2 id variables are
		// numeric with OVERLAPPING ranges, it permanently offsets the
		// mode-2 variable so "id 3" in each mode maps to a genuinely
		// distinct node; (2) if both are string with an overlapping
		// VALUE actually used by both modes, it permanently prefixes
		// them "m1_"/"m2_". A REAL bug found while building this (not
		// just theorized): nw2fromedge's own internal nwfromedge call
		// REPLACES the current dataset with the network's own internal
		// representation, so the mode-1/mode-2/time variables no longer
		// exist in the calling dataset once nw2fromedge returns -
		// confirmed directly ("person not found" on the very first end-
		// to-end trial run, not caught by inspection). Fixed by
		// capturing every row-level value needed here into Mata BEFORE
		// calling nw2fromedge at all, replicating its own two collision-
		// handling rules on this captured copy (mirrored, not shared
		// code - matches this file's own general style elsewhere) so the
		// labels built here still exactly match what nw2fromedge's own
		// (now-vanished) internal nwfromedge call actually used.
		local mode1id : word 1 of `varlist'
		local mode2id : word 2 of `varlist'
		local ivstart ""
		local ivend ""
		if "`time'" != "" {
			confirm numeric variable `time'
		}
		if "`eventtime'" != "" {
			confirm numeric variable `eventtime'
			local tm_value : word 3 of `varlist'
			_nwset_eventcheck `mode1id' `mode2id' `eventtime' `tm_value'
		}
		if "`interval'" != "" {
			local ivstart : word 1 of `interval'
			local ivend : word 2 of `interval'
			confirm numeric variable `ivstart' `ivend'
		}

		capture confirm numeric variable `mode1id'
		local mode1numeric = (_rc == 0)
		capture confirm numeric variable `mode2id'
		local mode2numeric = (_rc == 0)
		tempvar tm_lab1 tm_lab2
		if `mode1numeric' & `mode2numeric' {
			// mirrors nw2fromedge.ado's own numeric-overlap offset
			// exactly: if mode-2's own minimum falls within mode-1's own
			// range, shift mode-2 up by mode-1's own max so the two id
			// spaces cannot collide.
			tempvar mode2adj
			qui gen double `mode2adj' = `mode2id'
			qui sum `mode1id'
			local __g1max = r(max)
			qui sum `mode2id'
			local __g2min = r(min)
			if (`__g1max' >= `__g2min') {
				qui replace `mode2adj' = `mode2adj' + `__g1max'
			}
			qui gen `tm_lab1' = "n" + strofreal(`mode1id', "%18.0g")
			qui gen `tm_lab2' = "n" + strofreal(`mode2adj', "%18.0g")
		}
		else if `mode1numeric' & !`mode2numeric' {
			qui gen `tm_lab1' = strofreal(`mode1id', "%18.0g")
			qui gen `tm_lab2' = trim(`mode2id')
		}
		else if !`mode1numeric' & `mode2numeric' {
			qui gen `tm_lab1' = trim(`mode1id')
			qui gen `tm_lab2' = strofreal(`mode2id', "%18.0g")
		}
		else {
			// mirrors nw2fromedge.ado's own string-overlap check exactly:
			// if the SAME string value is actually used by both modes,
			// prefix both with "m1_"/"m2_" to disambiguate.
			tempvar __tm_id
			tempfile __tm_g1 __tm_g2
			preserve
			keep `mode1id'
			rename `mode1id' `__tm_id'
			save `__tm_g1'
			restore
			preserve
			keep `mode2id'
			rename `mode2id' `__tm_id'
			qui merge m:n `__tm_id' using `__tm_g1'
			qui sum _merge
			local __tm_needprefix = (r(max) == 3)
			restore
			if `__tm_needprefix' {
				qui gen `tm_lab1' = "m1_" + trim(`mode1id')
				qui gen `tm_lab2' = "m2_" + trim(`mode2id')
			}
			else {
				qui gen `tm_lab1' = trim(`mode1id')
				qui gen `tm_lab2' = trim(`mode2id')
			}
		}

		tempname tm_lab1m tm_lab2m tm_tval tm_tval2 tm_tie
		// snapshots and intervals keep the tie value of every row (third variable)
		mata: `tm_tie' = J(0,1,.)
		local __tm_v3 : word 3 of `varlist'
		if "`eventtime'" == "" & "`__tm_v3'" != "" {
			capture confirm numeric variable `__tm_v3'
			if _rc == 0 mata: `tm_tie' = st_data(., "`__tm_v3'")
			capture confirm number 0
		}
		mata: `tm_lab1m' = st_sdata(., "`tm_lab1'")
		mata: `tm_lab2m' = st_sdata(., "`tm_lab2'")
		mata: `tm_tval2' = J(0,1,.)
		if "`time'" != "" {
			mata: `tm_tval' = st_data(., "`time'")
		}
		if "`eventtime'" != "" {
			mata: `tm_tval' = st_data(., "`eventtime'")
			// the value of each event (third variable; 1 without one): the event models add it to the tie
			if "`tm_value'" != "" {
				mata: `tm_tval2' = st_data(., "`tm_value'")
			}
			else {
				mata: `tm_tval2' = J(rows(`tm_tval'), 1, 1)
			}
		}
		if "`interval'" != "" {
			mata: `tm_tval' = st_data(., "`ivstart'")
			mata: `tm_tval2' = st_data(., "`ivend'")
		}

		// Every row-level value needed below is now safely captured in
		// Mata, independent of whatever nw2fromedge does to the current
		// dataset - safe to call it (and let it replace the dataset)
		// now.
		qui nw2fromedge `varlist', name(`name') `xvars' `keeporiginal'
		_nwsyntax `name'
		mata: st_local("symmetric", strofreal(!(`netobj'->is_directed_boolean())))

		if "`time'" != "" {
			mata: nw_set_temporal_values(`netobj', `tm_lab1m', `tm_lab2m', `tm_tval', J(0,1,.), `symmetric', 0, `tm_tie')
			mata: `netobj'->set_temporal_type("snapshot")
			mata: `netobj'->set_timevar("`time'")
		}
		else if "`eventtime'" != "" {
			mata: `netobj'->set_eventlist(build_eventlist(`netobj'->get_nodenames(), `tm_lab1m', `tm_lab2m', `tm_tval', `tm_tval2'))
			mata: `netobj'->set_temporal_type("event")
			mata: `netobj'->set_eventtimevar("`eventtime'")
		}
		else {
			mata: nw_set_temporal_values(`netobj', `tm_lab1m', `tm_lab2m', `tm_tval', `tm_tval2', `symmetric', 1, `tm_tie')
			mata: `netobj'->set_temporal_type("interval")
			mata: `netobj'->set_startvar("`ivstart'")
			mata: `netobj'->set_endvar("`ivend'")
		}
		mata: `netobj'->set_temporal(1)
		mata: mata drop `tm_lab1m' `tm_lab2m' `tm_tval' `tm_tval2' `tm_tie'
		exit
	}
	// Temporal metadata declaration (two-mode/temporal architecture
	// initiative, Part II) - groundwork only: distinguishes snapshot
	// (time()), interval (interval()), and event (eventtime())
	// semantics per the user's own specification, storing per-edge
	// time value(s) alongside the ordinary edgelist topology rather
	// than pretending a network has no temporal dimension at all.
	// Composability with `twomode' is now supported (see that option's
	// own branch above, which handles the temporal case itself and
	// always `exit's - this point in the file is only ever reached when
	// `twomode' is empty). `bipartite' composability is NOT attempted
	// (tracked in docs/ROADMAP.md) - its own wide-affiliation-matrix
	// input shape (one variable per mode-1 node, one row per mode-2
	// node) has no natural per-row time value to attach the way an
	// edgelist-shaped input (twomode's own shape, and this one-mode
	// branch's own) does - errors clearly below rather than silently
	// doing something wrong.
	if "`time'" != "" | "`interval'" != "" | "`eventtime'" != "" {
		local ntemporal_opts = ("`time'" != "") + ("`interval'" != "") + ("`eventtime'" != "")
		if `ntemporal_opts' > 1 {
			di "{err}{p 0 0 2}options {bf:time}, {bf:interval}, and {bf:eventtime} are mutually exclusive - a network has exactly one temporal semantics (snapshot, interval, or event).{p_end}"
			exit 198
		}
		if "`bipartite'" != "" {
			di "{err}{p 0 0 2}combining temporal declaration ({bf:time}/{bf:interval}/{bf:eventtime}) with {bf:bipartite} is not supported - {bf:bipartite}'s own wide-affiliation-matrix shape has no per-row time value to attach. Use {bf:twomode} instead (an edgelist shape: mode-1 id, mode-2 id, optional value) - two-mode + temporal composability is supported there.{p_end}"
			exit 198
		}
		if "`varlist'" == "" {
			di "{err}declaring temporal metadata requires an edgelist varlist: {it:ego alter} [{it:value}]."
			exit 198
		}
		local temporal_nvars : word count `varlist'
		if `temporal_nvars' < 2 | `temporal_nvars' > 3 {
			di "{err}{p 0 0 2}temporal edgelist declaration requires exactly two (or three, for a valued network) variables; got `temporal_nvars'.{p_end}"
			exit 198
		}
		if "`name'" == "" {
			local name "network"
		}

		local ego : word 1 of `varlist'
		local alter : word 2 of `varlist'
		local ivstart ""
		local ivend ""
		if "`time'" != "" {
			confirm numeric variable `time'
		}
		if "`eventtime'" != "" {
			confirm numeric variable `eventtime'
			local evvalue : word 3 of `varlist'
			_nwset_eventcheck `ego' `alter' `eventtime' `evvalue'
		}
		if "`interval'" != "" {
			local ivstart : word 1 of `interval'
			local ivend : word 2 of `interval'
			confirm numeric variable `ivstart' `ivend'
		}

		// Resolve ego/alter to the exact string LABELS nwfromedge
		// (called below) will end up using as node names, mirroring
		// its own top-of-file numeric/string harmonization exactly
		// (see nw2fromedge.ado's near-identical comment for the fuller
		// explanation of why this must match: numeric-only pairs get
		// an "n"-prefix, mixed numeric/string pairs do not) - captured
		// as Mata state (survives past nwfromedge's own internal
		// dataset manipulation, unlike Stata variables) before calling
		// it, then used afterward to resolve each row's node-label
		// pair to indices by LABEL, not position.
		capture confirm numeric variable `ego'
		local egonumeric = (_rc == 0)
		capture confirm numeric variable `alter'
		local alternumeric = (_rc == 0)
		tempvar egolab alterlab
		if `egonumeric' & `alternumeric' {
			qui gen `egolab' = "n" + strofreal(`ego', "%18.0g")
			qui gen `alterlab' = "n" + strofreal(`alter', "%18.0g")
		}
		else if `egonumeric' & !`alternumeric' {
			qui gen `egolab' = strofreal(`ego', "%18.0g")
			qui gen `alterlab' = trim(`alter')
		}
		else if !`egonumeric' & `alternumeric' {
			qui gen `egolab' = trim(`ego')
			qui gen `alterlab' = strofreal(`alter', "%18.0g")
		}
		else {
			qui gen `egolab' = trim(`ego')
			qui gen `alterlab' = trim(`alter')
		}

		tempname __lab1 __lab2 __tval __tval2
		mata: `__lab1' = st_sdata(., "`egolab'")
		mata: `__lab2' = st_sdata(., "`alterlab'")
		// `__tval2' is only actually populated on the interval() branch
		// below - given a harmless placeholder value here unconditionally
		// so the unconditional (non-capture) cleanup drop near the end of
		// this block always has something real to drop. An earlier
		// version used `capture mata: mata drop `__tval2'' instead,
		// which is the wrong fix: capture swallows the "not found" error
		// on the time()/eventtime() branches (where `__tval2' was never
		// created) but leaves Stata's own `_rc' polluted with that
		// failure's return code, since nothing runs afterward to reset
		// it - so the CALLER of nwset would see a stray nonzero _rc even
		// though nwset itself succeeded. Found via a direct probe: the
		// exact same nwset call reported _rc==0 under `set trace on'
		// (trace happens to touch _rc as a side effect) but _rc==111
		// without it - a real, confusing bug, not a flaky test.
		mata: `__tval2' = J(0,1,.)
		tempname __ttie
		mata: `__ttie' = J(0,1,.)
		local __v3 : word 3 of `varlist'
		if "`eventtime'" == "" & "`__v3'" != "" {
			capture confirm numeric variable `__v3'
			if _rc == 0 mata: `__ttie' = st_data(., "`__v3'")
			capture confirm number 0
		}
		if "`time'" != "" {
			mata: `__tval' = st_data(., "`time'")
		}
		if "`eventtime'" != "" {
			mata: `__tval' = st_data(., "`eventtime'")
			// the value of each event (third variable; 1 without one): the event models add it to the tie
			if "`evvalue'" != "" {
				mata: `__tval2' = st_data(., "`evvalue'")
			}
			else {
				mata: `__tval2' = J(rows(`__tval'), 1, 1)
			}
		}
		if "`interval'" != "" {
			mata: `__tval' = st_data(., "`ivstart'")
			mata: `__tval2' = st_data(., "`ivend'")
		}

		qui nwfromedge `varlist', name(`name') `xvars' `keeporiginal' `directed' `undirected' `replace'
		_nwsyntax `name'
		mata: st_local("symmetric", strofreal(!(`netobj'->is_directed_boolean())))

		if "`time'" != "" {
			mata: nw_set_temporal_values(`netobj', `__lab1', `__lab2', `__tval', J(0,1,.), `symmetric', 0, `__ttie')
			mata: `netobj'->set_temporal_type("snapshot")
			mata: `netobj'->set_timevar("`time'")
		}
		else if "`eventtime'" != "" {
			// event ties are NOT folded into the ordinary edge matrix
			// at all - raw sender/receiver/eventtime triplets only,
			// resolved to node indices here so eventlist() consumers
			// don't have to repeat the label lookup - see unw_core.do's
			// own comment on `eventlist' for the full rationale (this
			// package must not silently pretend a raw event stream is
			// an ordinary persistent-tie graph). build_eventlist() is a
			// standalone Mata function (unw_core.do), not an inline
			// for-loop here, after confirming (during the unit-41
			// mode-assignment fix) that Stata's one-line interactive
			// `mata:' command form does not reliably parse a for-loop
			// with a braced multi-statement body.
			mata: `netobj'->set_eventlist(build_eventlist(`netobj'->get_nodenames(), `__lab1', `__lab2', `__tval', `__tval2'))
			mata: `netobj'->set_temporal_type("event")
			mata: `netobj'->set_eventtimevar("`eventtime'")
		}
		else {
			mata: nw_set_temporal_values(`netobj', `__lab1', `__lab2', `__tval', `__tval2', `symmetric', 1, `__ttie')
			mata: `netobj'->set_temporal_type("interval")
			mata: `netobj'->set_startvar("`ivstart'")
			mata: `netobj'->set_endvar("`ivend'")
		}
		mata: `netobj'->set_temporal(1)
		mata: mata drop `__lab1' `__lab2' `__tval' `__tval2' `__ttie'
		exit
	}
	set more off
	unw_defs

	// Quick route for the commonest call, nwset, mat(M) name(N) [undirected selfloop valued unvalued replace] (nwrandom and the
	// generators use it for every network): registered by one compiled function (nwf_nwset_mat_all() in unw_core.do) instead of
	// about thirty Mata statements, each of which costs time proportional to the number of stored networks. The function
	// changes nothing and returns a code when anything is unusual (name in use without replace, not square, ...): then the general
	// route below runs.
	if `"`mat'"' != "" & `"`name'"' != "" & `"`varlist'`nodenames'`bipartite'`twomode'`biprownames'`labs'`vars'`keeporiginal'`xvars'`clear'`nwclear'`edgelist'`labsfromvar'`edgelabs'`detail'`time'`interval'`eventtime'"' == "" {
		capture confirm matrix `mat'
		if _rc != 0 {
			local __nwset_fast 9
			local __nwset_valmode 0
			if "`__optvalued'" != "" local __nwset_valmode 1
			if "`__optunvalued'" != "" local __nwset_valmode 2
			mata: st_local("__nwset_fast", strofreal(nwf_nwset_mat_all(`mat', "`name'", "`cDftNodepref'", "`undirected'" == "", "`selfloop'" == "selfloop", "`nw_nodename'", "`replace'" != "", `__nwset_valmode')))
			if "`__nwset_fast'" == "0" | "`__nwset_fast'" == "6" {
				// 6: the data hold variables with the names of the nodes, which nwsym rewrites
				if "`__nwset_fast'" == "6" {
					nwsym `name'
					mata: nwf_create_finish(`id', `__nwset_valmode', 1, "`nw_nodename'")
				}
				// the names of this route are made up. Variables of the user get them by position: say so, unless
				// a generator of the package declares the network (option nwgenerated)
				if "`nwgenerated'" == "" {
					_nwdatasync, declare
				}
				else {
					_nwdatasync, silent declare
				}
				exit
			}
		}
		// the quick route declined (a matrix of Stata, name in use, ...): the check that was left to it
		mata: nw_assert_netname(st_local("name"))
	}

	// `clear'/`nwclear' used to `exit' unconditionally, even when the
	// same call also carried a creation request (a non-empty varlist -
	// edgelist/twomode/bipartite/temporal forms - or mat()). That made
	// e.g. "nwset ego alter, edgelist name(mini) nwclear" silently wipe
	// the registry and return without ever creating "mini" - nwset
	// itself reported no error, since from its own point of view it
	// successfully executed the "clear" form; the failure only
	// surfaced later, when something else referenced "mini" and hit
	// the emptied registry (a confusing "type mismatch:
	// exp.exp: transmorphic found where struct expected" instead of a
	// clean "network not found"). The .sthlp only documents clear/
	// nwclear as standalone forms, but nothing in the syntax line
	// stopped a caller from combining one onto a creation call as a
	// natural "clear anything old, then set this" shorthand. Now only
	// exits early when clearing is the ONLY thing being requested;
	// otherwise the clear happens as a side effect BEFORE the
	// `nws_create()' step below (not after - `nwclear' itself drops
	// the whole `nw' Mata registry object, so running it after
	// `nws_create()' had already built a fresh one would immediately
	// destroy it again) and execution falls through into the normal
	// creation path. Combining `nwclear' with a varlist-based creation
	// form (edgelist/twomode/temporal) is not made to work by this fix
	// - `nwclear' wipes the Stata dataset those forms read their own
	// source columns from, so the two are inherently in tension; that
	// combination surfaces as an ordinary "variable not found"-style
	// error now instead of a silent no-op, which is the actual bug
	// this fixes. `mat()' is unaffected (its input is a Mata
	// expression, not dataset columns) and works correctly combined
	// with either `clear' or `nwclear'.
	if "`clear'" != "" & "`varlist'`mat'" == "" {
		// `nwdrop' has never accepted a `netonly' option (confirmed
		// directly: `nwdrop.ado's own syntax line only declares
		// `clean') - this call has always errored ("option netonly not
		// allowed", r(198)), meaning `nwset, clear' was completely
		// broken before this fix, not merely a corner case. Plain
		// `nwdrop _all' already does exactly what `clear' is
		// documented to do (drop all networks, leave the Stata dataset
		// untouched) - confirmed directly - so `netonly' was pure
		// vestigial cruft, not a missing feature to add.
		// with no network loaded there is nothing to drop (nwdrop _all stops with "not found")
		capture nwdrop _all
		exit
	}
	if "`nwclear'" != "" & "`varlist'`mat'" == "" {
		nwclear
		exit
	}
	if "`clear'" != "" {
		// same fix as the standalone-form branch above (`netonly' was
		// never a real nwdrop option).
		// with no network loaded there is nothing to drop (nwdrop _all stops with "not found")
		capture nwdrop _all
	}
	if "`nwclear'" != "" {
		nwclear
	}

	capture mata: `nw'
	if (_rc != 0) {
		if ("`varlist'" != "" | "`mat'" != ""){
			mata: `nw' = nws_create()
		}
	}

	if "`edgelist'" != "" {
		local labsfromvar ""
	}

	local numnets = 0
	mata: st_rclear()
	local max_nodes = 0
	local allnames ""
	
	qui if "`edgelist'" != "" {
		qui nwfromedge `varlist', name(`name') `xvars' `keeporiginal' `directed' `undirected' `replace'
		exit
	}
	
	// display information about network
	if ("`varlist'" == "" & "`mat'" == "") {
		capture mata: `nw'
		if _rc == 0 {
			mata: st_numscalar("r(networks)", `nws'.get_number())
			mata: st_global("r(nets)", `nws'.get_names())
			if  ("`output'" == "") {
				di "{txt}(`r(networks)' networks)"
				di "{hline 20}"
				forvalues  i = 1/`r(networks)' {
					local onename : word `i' of `r(nets)'
					di "      {res}`onename'"
				}
			}
		}
		else {
			di "{txt}(0 networks)"
			mata: st_numscalar("r(networks)", 0)
			mata: st_global("r(nets)", "")	
		}
		exit
	}
	
	// set a new network
	else {
		tempname __nwnew
		tempname __nwnodenames
		tempname __modes

		// Captured BEFORE the "network" default below, so the
		// collision check right after can tell an explicit name(foo)
		// apart from an unspecified one - only an explicit, caller-
		// chosen name is held to the create/replace convention used
		// elsewhere in the package (nwgenerate's own `replace' guard);
		// letting the anonymous "network"/"network_1"/... default keep
		// auto-numbering on collision matches nwfromedge's own
		// documented behavior for the same unspecified-name case and
		// is not something the caller expressed any intent about.
		local name_given = ("`name'" != "")

		if "`name'" == "" {
			local name "network"
		}

		nwvalidate `name'
		if "`r(exists)'"=="true" {
			if "`replace'" != "" {
				// keep the caller's own requested name; the existing
				// network under it is dropped only after every check of
				// the new one has passed (shape, labels, vars(),
				// nodenames()), right before the new one is registered,
				// so that a refused replace leaves it in place.
				local __nwset_dorep 1
			}
			else if `name_given' {
				// An explicit name(foo) collision must not silently
				// diverge to foo_1 - that left "foo" itself untouched
				// while the caller's later references to "foo" kept
				// hitting stale data, exactly the silent-destructive-
				// operation trap the create/replace convention exists
				// to prevent. Errors instead, matching nwgenerate's own
				// message shape for the same situation.
				// Error-code coherence pass: consolidated onto
				// `errNWsExists' (483, unw_defs.ado) - see
				// nwsimmelian.ado's own fix for the history of this
				// convention's drift onto an undocumented `6099'.
				di "{err}{p 0 0 2}Network `name' already exists. Specify option {bf:replace} to overwrite it.{p_end}"
				exit `errNWsExists'
			}
			else {
				di "{txt}{p 0 0 2}Warning! Switched to netname {res}`r(validname)'{txt} because {res}`name'{txt} already in use.{p_end}"
				local name = r(validname)
			}
		}

		// set network from varlist
		if ("`varlist'" != "") {
			// matrix columns are numeric; a string variable became a column of missing ties
			capture confirm numeric variable `varlist'
			if _rc {
				di "{err}{p 0 0 2}The variables of an adjacency matrix must be numeric (for a list of ties use option {bf:edgelist}).{p_end}"
				exit 109
			}
			mata: `__nwnew' = check_bipartite(st_data(.,"`varlist'"), "`bipartite'")
			mata: `__modes' = J(rows(`__nwnew'), 1, 2)
			
			if "`bipartite'"  != "" {
				local mode1 : word count `varlist'
				mata: `__modes'[(1::`mode1'),1] = J(`mode1', 1, 1)
			}
			mata: `__modes'=strofreal(`__modes')'
		}
		
		// set network from mata matrix
		if ("`mat'" != "") {
			// mat() has always evaluated its own argument as a bare
			// Mata expression - a literal expression like `(0,1\1,0)'
			// parses directly as an anonymous Mata matrix constant
			// regardless, but a bare NAME referring to an existing
			// STATA matrix does not auto-import into Mata (Mata has no
			// such convenience) - confirmed directly: `matrix define X
			// = (0,1\1,0)' then `nwset, mat(X)' failed with "X not
			// found" (r(3499)) before this fix. Every existing internal
			// caller of `nwset, mat(...)' in this package happens to
			// always pass either a literal expression or an existing
			// MATA variable name (both already work, since Mata
			// variables ARE directly usable as bare expressions) -
			// only a genuine Stata matrix name was ever unsupported.
			// Detected via `confirm matrix', then copied into Mata
			// explicitly via `st_matrix()' first; a literal expression
			// or Mata variable name fails `confirm matrix' harmlessly
			// (it is not a valid/existing Stata matrix name) and falls
			// through to the original, unchanged behavior.
			capture confirm matrix `mat'
			if _rc == 0 {
				tempname __nwmatcopy
				mata: `__nwmatcopy' = st_matrix("`mat'")
				local mat "`__nwmatcopy'"
			}

			// BUGFIX: a non-square matrix passed to mat() for a plain
			// (non-bipartite) one-mode network used to crash uncleanly
			// two different ways depending on shape - check_bipartite()'s
			// own non-bipartite branch first SILENTLY TRUNCATES to the
			// smaller-dimension square submatrix (m=min(rows,cols),
			// edge[1::m,1::m]) with no warning, discarding real data the
			// caller likely did not intend to lose; then the modes-vector
			// sizing just below (`__modes' sized off the TRUNCATED
			// matrix's own column count, but indexed via `mode1' from the
			// ORIGINAL untruncated one) indexes out of bounds and crashes
			// with a raw, low-level "subscript invalid" (r3301) with no
			// nwcommands-style message at all. An empty (0x0) matrix hit
			// the identical crash one function earlier, inside
			// check_bipartite() itself (min(0,0)=0, `edge[1::0,1::0]' is
			// itself the actual trigger there). Both confirmed via a
			// direct adversarial-input probe, not merely inspection.
			// Fixed by validating BEFORE any of this runs: a non-bipartite
			// mat() needs a genuinely square, non-empty matrix; a
			// bipartite one only needs at least one row and column
			// (rectangular is the whole point there).
			mata: st_numscalar("__nwset_mat_rows", rows(`mat'))
			mata: st_numscalar("__nwset_mat_cols", cols(`mat'))
			if "`bipartite'" == "" {
				if `=__nwset_mat_rows' != `=__nwset_mat_cols' | `=__nwset_mat_rows' == 0 {
					di "{err}{p 0 0 2}mat() must be a square, non-empty matrix for a one-mode network (got `=__nwset_mat_rows' x `=__nwset_mat_cols'); use the {bf:bipartite} option for a rectangular affiliation matrix.{p_end}"
					exit 198
				}
			}
			else {
				if `=__nwset_mat_rows' == 0 | `=__nwset_mat_cols' == 0 {
					di "{err}mat() must have at least one row and one column."
					exit 198
				}
			}

			mata: __nwset_mode1 = cols(`mat')
			mata: st_local("mode1", strofreal(__nwset_mode1))
			// a square matrix of a one-mode network needs no cut-down: one copy, not two
			if "`bipartite'" == "" {
				mata: `__nwnew' = `mat'
			}
			else {
				mata: `__nwnew' = check_bipartite(`mat',"`bipartite'")
			}
			mata: `__modes' = J(cols(`__nwnew'), 1, 2)
			mata: `__modes'[(1::__nwset_mode1),1] = J(__nwset_mode1, 1, 1)
			mata: `__modes'=strofreal(`__modes')'
		}
				
		// generate nodenames if not specified
		if "`varlist'" != "" {
			local labs = ""
			foreach var of varlist `varlist' {
				local labs = "`labs'`var',"
			}
		}

		local notvalid 0
		
		if "`labs'" != "" & "`labsfromvar'" == "" {
			// get_nodenames_from_string() replaces repeated labels by
			// n1, n2, ... without a word; refuse them instead, and say
			// when the number of labels does not match the nodes
			mata: __nwset_lv = tokens(`"`labs'"', ","); __nwset_lv = select(__nwset_lv, __nwset_lv :!= ",")'
			mata: __nwset_d = nw_set_duplabels(__nwset_lv)
			mata: st_local("__nwset_dups", rows(__nwset_d) ? invtokens(__nwset_d') : "")
			capture mata: mata drop __nwset_d
			mata: st_local("__nwset_nlab", strofreal(rows(__nwset_lv))); st_local("__nwset_nnod", strofreal(rows(`__nwnew')))
			capture mata: mata drop __nwset_lv
			if `"`__nwset_dups'"' != "" {
				di "{err}node labels must be unique; repeated: `__nwset_dups'"
				capture mata: mata drop `__nwnew'
				exit 198
			}
			if `__nwset_nlab' != `__nwset_nnod' & "`varlist'" == "" {
				di "{txt}(`__nwset_nlab' labels for `__nwset_nnod' nodes; " _c
				if `__nwset_nlab' < `__nwset_nnod' di "{txt}the remaining nodes get default names)"
				else di "{txt}the extra labels are ignored)"
			}
			mata: `__nwnodenames' = (get_nodenames_from_string(`"`labs'"', rows(`__nwnew'),"`cDftNodepref'"))'
			mata: `__nwnodenames' = nwset_padlabs(`__nwnodenames', `__nwset_nlab', "`cDftNodepref'")
		}
		if "`labsfromvar'" != "" {
			// read the labels from a string copy; the user's variable keeps its type
			confirm variable `labsfromvar', exact
			tempvar __nwset_lfv
			capture confirm string variable `labsfromvar', exact
			if _rc == 0 qui gen strL `__nwset_lfv' = `labsfromvar'
			else qui gen strL `__nwset_lfv' = strtrim(string(`labsfromvar', "%18.0g"))
			mata: st_local("__nwset_nlfv", strofreal(rows(`__nwnew')))
			if "`bipartite'" == "" {
				if _N < `__nwset_nlfv' {
					di "{err}labsfromvar(): `labsfromvar' has `=_N' observations for `__nwset_nlfv' nodes"
					capture mata: mata drop `__nwnew'
					exit 198
				}
				mata: `__nwnodenames' = (st_sdata((1::rows(`__nwnew')),"`__nwset_lfv'"))'
			}
			else {
				mata: `__nwnodenames' = (st_sdata(.,"`__nwset_lfv'"))'
			}
			
			if("`varlist'" != "" & "`bipartite'" != ""){
				mata: `__nwnodenames' = (tokens("`varlist'"),`__nwnodenames')
			}
			if("`varlist'" != "" & "`bipartite'" == ""){
				mata: `__nwnodenames' = `__nwnodenames'[(1::rows(`__nwnew'))] 
			}
			mata: st_local("notvalid", strofreal(cols(`__nwnodenames') != cols(`__nwnew')))
		}

		local __nwset_named = 1
		if (("`labs'" == "" & "`labsfromvar'" == "") | `notvalid' != 0) {
			if "`nodenames'" == "" local __nwset_named = 0
			mata: `__nwnodenames' = (J(rows(`__nwnew'),1,"`cDftNodepref'") + get_node_suffix(rows(`__nwnew')))'
			// An unlabelled network whose size matches the node set
			// already in the data takes that node set's labels in row
			// order (node i = observation i) instead of n1, n2, ...
			// Before, it got n1, n2, ..., and _nwdatasync then sorted
			// the rows into that order under all existing networks
			// (e.g. glasgow's n1, n10, n11, ...), silently misaligning
			// node attributes; see nw_rowlabels() in unw_core.do.
			if "`bipartite'" == "" & "`nodenames'" == "" {
				// with replace, the network about to be replaced does not count
				tempname __nwset_oth
				if "`__nwset_dorep'" == "" mata: `__nwset_oth' = `nws'.pdefs
				else mata: `__nwset_oth' = `nws'.pdefs[selectindex(tokens(`nws'.get_names()) :!= "`name'")]
				mata: `__nwnodenames' = nw_rowlabels_or(`__nwnodenames', "`nw_nodename'", `__nwset_oth')
				capture mata: mata drop `__nwset_oth'
			}
		}
		
		// node labels identify nodes (nwload, nwreplace, the node data
		// and many commands look nodes up by label), so two nodes with
		// the same label used to give silently merged or wrong results
		mata: st_local("__nwset_ndup", strofreal(cols(`__nwnodenames') - rows(uniqrows(vec(`__nwnodenames')))))
		if `__nwset_ndup' > 0 {
			mata: __nwset_d = nw_set_duplabels(vec(`__nwnodenames'))
			mata: st_local("__nwset_dups", rows(__nwset_d) ? invtokens(__nwset_d') : "")
			capture mata: mata drop __nwset_d
			di "{err}node labels must be unique; repeated: `__nwset_dups'"
			capture mata: mata drop `__nwnew' `__nwnodenames'
			exit 198
		}

		// vars() and nodenames() must fit the number of nodes; checked
		// before anything is registered or replaced
		mata: st_local("__nwset_nnew", strofreal(rows(`__nwnew')))
		if "`vars'" != "" {
			local varscount : word count `vars'
			if `varscount' != `__nwset_nnew' {
				di "{err}{p 0 0 2}option {bf:vars()} needs to have as many entries as there are nodes in the network ({bf:`__nwset_nnew'}).{p_end}"
				capture mata: mata drop `__nwnew' `__nwnodenames'
				error 198
			}
		}
		if "`nodenames'" != "" {
			capture mata: st_local("__nwset_nnn", strofreal(length(`nodenames')))
			if _rc {
				di "{err}nodenames(): `nodenames' is not a Mata string vector"
				capture mata: mata drop `__nwnew' `__nwnodenames'
				exit 198
			}
			capture mata: st_local("__nwset_nnu", strofreal(eltype(`nodenames') == "string" ? rows(uniqrows(vec(`nodenames'))) : -1))
			if "`__nwset_nnu'" == "-1" {
				di "{err}nodenames(): `nodenames' is not a Mata string vector"
				capture mata: mata drop `__nwnew' `__nwnodenames'
				exit 198
			}
			if `__nwset_nnn' != `__nwset_nnew' {
				di "{err}nodenames() has `__nwset_nnn' names for `__nwset_nnew' nodes"
				capture mata: mata drop `__nwnew' `__nwnodenames'
				exit 198
			}
			if `__nwset_nnu' != `__nwset_nnn' {
				di "{err}node labels must be unique; nodenames() repeats a name"
				capture mata: mata drop `__nwnew' `__nwnodenames'
				exit 198
			}
		}

		// every check has passed: now replace the existing network
		if "`__nwset_dorep'" != "" {
			// nwdrop drops the registry object with the last network:
			// rebuild it as the top of this program does
			nwdrop `name'
			capture mata: `nw'
			if (_rc != 0) mata: `nw' = nws_create()
		}

		// registry statements batched into compiled functions (nwf_add(), nwf_create_edge(), nwf_create_finish() in
		// unw_core.do): each interactive Mata statement costs time proportional to the number of stored networks
		mata: nwf_add("`name'")
		
		_nwsyntax `name'
		mata: nwf_create_edge(`id', `__nwnodenames', `__nwnew', "`name'", "`undirected'" == "", "`selfloop'" == "selfloop")
	
		if "`nodenames'" != "" {
			mata: `netobj'->set_nodenames(`nodenames')
			// the Stata variable names that nwload gives the nodes follow the names (as create_by_name() does for labs())
			mata: `netobj'->update_nodesvar()
		}

		// vars() lets a caller explicitly name the Stata variables
		// nwload will later materialize this network into, overriding
		// update_nodesvar()'s own auto-derived-from-node-names default
		// (called internally by create_by_name() above). Documented
		// since at least this file's own doc header ("can be set wit
		// option vars()"), but the option itself had been silently
		// dropped from this syntax line at some point - confirmed via
		// direct probe that nwlattice.ado's own `` nwset, vars(...) ``
		// call crashed with "option vars() not allowed" before this
		// fix, the actual root cause behind nwlattice's own long-open
		// Pending item (previously misdiagnosed as a missing
		// nwvalidvars.ado, which turned out to be a red herring - see
		// docs/CERTIFICATION.md).
		if "`vars'" != "" {
			mata: `netobj'->set_nodesvar(tokens("`vars'"))
		}

		if "`undirected'" != "" | "`bipartite'" != "" {
			nwsym `name'
		}

		if "`bipartite'" != "" {
			mata: `netobj'->set_2mode(1)
			mata: `netobj'->set_modes(`__modes')
			mata: `netobj'->set_nodes_mode1(`mode1')
		}
		
		// check if network is valued or not
		local __nwset_valmode 0
		if "`__optvalued'" != "" local __nwset_valmode 1
		if "`__optunvalued'" != "" local __nwset_valmode 2

		// If the new network lists the nodes already in the data in a
		// different order (labs(), nodenames(), varlist), reorder the
		// network's nodes into the row order of the data, so that
		// _nwdatasync does not re-sort the rows under the networks
		// already in memory.  Ties are unchanged (nodes keep their
		// labels).  See nw_align_to_rows() in unw_core.do.
		// set_valued(check_valued()), the valued()/unvalued() override and (one-mode) the alignment, in one statement
		// it then takes the node order of a network with the same names (nw_align_to_networks() in unw_core.do)
		mata: nwf_create_finish(`id', `__nwset_valmode', "`bipartite'" == "", "`nw_nodename'")
		
		// a note about the rows for a network declared apart from the data's variables: with names of its own, or
		// from a matrix without names unless a generator of the package declares it (option nwgenerated)
		if (`__nwset_named' | (`"`mat'"' != "" & "`nwgenerated'" == "")) & "`varlist'`labsfromvar'" == "" {
			_nwdatasync, declare
		}
		else {
			_nwdatasync, silent declare
		}
	}
	
	 capture mata: mata drop __nwset_mode1
	 capture mata: mata drop `__modes'
	 capture mata: mata drop `__nwnew' 
	 capture mata: mata drop `__nwnodenames'
end

capture mata: mata drop check_bipartite()
capture mata: mata drop get_2mode_edge()

// get_node_suffix()/get_nodenames_from_string()/get_nodenames_from_var()
// moved to unw_core.do (sparse-backend migration, nwfromedge.ado's own
// rewiring) - shared with nwfromedge.ado's sparse-native construction,
// which cannot safely depend on this file's own Mata block having
// already been loaded first. This file's own callers below are
// unaffected - the functions are still callable by the same names,
// just defined in the always-loaded core file now instead of here.

mata:
real matrix get_2mode_edge(real matrix edge){
	real scalar r, c, n
	real matrix edge2
	
	r = rows(edge)
	c = cols(edge)
	n = r + c
	
	edge2 = J(n,n, .)
	edge2[((c + 1)::n), (1::c)]= edge
	edge2[(1::c),((c+1)::n)] = edge'
	return(edge2)
}


real matrix check_bipartite(real matrix input, string scalar bip){
	real scalar m
	real matrix edge

	// a copy: Mata passes arguments by reference, and assigning to the argument changed the caller's own matrix
	edge = input
	if (bip == "bipartite"){
		edge = get_2mode_edge(edge)
	}
	else {
		m = min((rows(edge), cols(edge)))
		if (rows(edge) != m | cols(edge) != m) edge = edge[(1::m),(1::m)]
	}
	return(edge)
}
end

capture mata: mata drop nw_set_duplabels()
mata:
string colvector nw_set_duplabels(string colvector v)
{
	string colvector s
	real colvector d
	s = sort(v, 1)
	if (rows(s) < 2) return(J(0, 1, ""))
	d = (s[|2 \ rows(s)|] :== s[|1 \ rows(s)-1|])
	if (!any(d)) return(J(0, 1, ""))
	return(uniqrows(select(s[|2 \ rows(s)|], d)))
}
end

capture mata: mata drop nwset_padlabs()
mata:
// fewer labels than nodes: the nodes without a label get default names
// (def + position) that are not already used; a name that is used is
// replaced by the next unused def + number above the number of nodes
string rowvector nwset_padlabs(string rowvector l, real scalar k, string scalar def)
{
	transmorphic A
	real scalar i, j, z

	z = cols(l)
	if (k >= z | k < 1) return(l)
	A = asarray_create()
	for (i = 1; i <= k; i++) asarray(A, l[i], 1)
	j = z
	for (i = k + 1; i <= z; i++) {
		if (asarray_contains(A, l[i])) {
			do {
				j++
			} while (asarray_contains(A, def + strofreal(j)))
			l[i] = def + strofreal(j)
		}
		asarray(A, l[i], 1)
	}
	return(l)
}
end

// Event data: every row is one event and needs a sender, a receiver and an event time. A row without one is refused
// (r(416)) before anything is changed: an event without a time cannot be ordered, and one without a sender or receiver
// is not an event between two nodes (unlike a static edge list, where such a row declares an isolate).
capture program drop _nwset_eventcheck
program _nwset_eventcheck
	args snd rcv t val
	if "`val'" != "" {
		capture confirm numeric variable `val'
		if _rc {
			di "{err}{p 0 0 2}eventtime(): the event value {bf:`val'} must be a numeric variable.{p_end}"
			exit 109
		}
		quietly count if missing(`val')
		if r(N) > 0 {
			di "{err}{p 0 0 2}eventtime(): `r(N)' event(s) have a missing value in {bf:`val'}; every event of a valued event network needs a value. Drop these rows (or give them a value) first.{p_end}"
			exit 416
		}
	}
	quietly count if missing(`t')
	if r(N) > 0 {
		di "{err}{p 0 0 2}eventtime(): `r(N)' event(s) have a missing event time in {bf:`t'}; every event needs a time. Drop these rows (or give them a time) first.{p_end}"
		exit 416
	}
	foreach v in `snd' `rcv' {
		capture confirm string variable `v'
		if _rc == 0 quietly count if trim(`v') == ""
		else quietly count if missing(`v')
		if r(N) > 0 {
			di "{err}{p 0 0 2}eventtime(): `r(N)' event(s) have a missing id in {bf:`v'}; every event needs a sender and a receiver. Drop these rows first.{p_end}"
			exit 416
		}
	}
end
