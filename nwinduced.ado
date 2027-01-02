capture program drop nwinduced
program nwinduced
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwinduced_main `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwinduced_main
program _nwinduced_main, rclass
	version 12
	syntax [anything(name=netname)], MEASURE(string) [GENerate(string) replace silent BINary SYMmetrize]

	_opts_oneof "degree betweenness closeness evcent" "measure" "`measure'" 6556

	_nwsyntax `netname', max(1)
	_nwmissnote `netname'
	_nw2guard `netname', cmd(nwinduced)

	// A directed network is analysed as it is, exactly as the command of the chosen measure does it:
	// nwbetween and nwcloseness follow the direction of the ties, nwevcent uses the in-ties (nwbetween,
	// nwcloseness and nwevcent are called on the network and on every network without one node; the
	// result for the full network equals the direct call). Option sym passes sym to that command: the
	// directed network is symmetrized (the larger of the two directions of a tie) before the measure is
	// computed, which gives the result of 3.34.0 and earlier. measure(degree) is refused for a directed
	// network: nwdegree gives two variables (_outdegree, _indegree) and induced degree would need a
	// choice between them.
	if "`directed'" == "true" & "`measure'" == "degree" {
		di as err "{p 0 0 2}nwinduced, measure(degree) does not support directed networks - nwdegree itself splits into separate outdegree/indegree variables when directed, and induced degree would need a choice between them with no single obviously-right answer. measure(betweenness/closeness/evcent) all support directed networks directly. Use the undirected version, or one of these measures.{p_end}"
		exit 198
	}

	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	local endogvar "`generate'_endog"
	local inducedvar "`generate'_induced"
	local exogvar "`generate'_exog"

	foreach v in `endogvar' `inducedvar' `exogvar' {
		capture confirm variable `v', exact
		if _rc == 0 & "`replace'" == "" {
			di as err "{err}Variable {bf:`v'} already exists; specify {bf:replace}"
			exit 110
		}
	}

	// Map measure() to the real command + the single output variable
	// name that command uses under an explicit generate() - all four
	// candidates confirmed to produce exactly ONE variable under
	// generate() on an undirected network (nwdegree splits into two,
	// out/in, only when directed - excluded above; nwcloseness's own
	// generate() takes 3 names, closeness/farness/nearness together -
	// only the first, closeness itself, is used here).
	if "`measure'" == "degree" {
		local measurecmd "nwdegree"
		local measureopt "generate(__nwind_c)"
	}
	if "`measure'" == "betweenness" {
		local measurecmd "nwbetween"
		local measureopt "generate(__nwind_c)"
	}
	if "`measure'" == "closeness" {
		local measurecmd "nwcloseness"
		local measureopt "generate(__nwind_c __nwind_f __nwind_n)"
	}
	if "`measure'" == "evcent" {
		local measurecmd "nwevcent"
		local measureopt "generate(__nwind_c)"
	}

	// tie values: betweenness, closeness and evcent use the values of a valued network (as the commands do);
	// binary ignores them.  The degree measure is the number of ties.
	if "`binary'" != "" | "`measure'" == "degree" {
		local measureopt "`measureopt' binary"
	}
	if "`symmetrize'" != "" & "`measure'" != "degree" {
		local measureopt "`measureopt' symmetrize"
	}
	local origname `netname'
	local n `nodes'

	// --- endogenous(v) = C(v) itself, on the full network as-is.
	preserve
	nwload `origname', xvars
	capture drop __nwind_c __nwind_f __nwind_n
	// `silent' is deliberately NOT passed here - not every candidate
	// command supports it (nwcloseness/nwevcent do not, confirmed
	// directly: nwcloseness raises "option silent not allowed" if
	// given one). `qui' already suppresses all display output
	// regardless, so this is not needed for suppression, only for
	// commands that happen to support it - simpler and more robust to
	// rely on `qui' alone uniformly across all four candidates.
	qui `measurecmd' `origname', `measureopt'
	tempname endogvals
	mata: `endogvals' = st_data((1::`n'), "__nwind_c")
	// BUGFIX (caught before this ever shipped): a bare Mata identifier
	// does NOT automatically see a same-named Stata scalar - Mata has
	// its own separate namespace, and `st_numscalar("name", value)'
	// only WRITES a Stata scalar, it doesn't also make that name
	// visible as a Mata variable. Using `st_local()' instead - which
	// writes an actual STATA LOCAL MACRO - lets `` `fullsum' '' expand
	// to a literal number via ordinary Stata macro substitution before
	// Mata ever parses the line, avoiding the cross-namespace
	// confusion entirely (confirmed the bare-scalar-name version fails
	// with "not found" the first time this file was run).
	mata: st_local("fullsum", strofreal(sum(`endogvals')))
	restore

	// --- induced(v) = fullsum(C) - sum(C on the network with v removed),
	// looped over every node. Each iteration builds a fresh, temporary
	// subgraph network (copy_subgraph_into(), the same primitive
	// nwneighbor's own subnet() option already uses), runs the chosen
	// measure command on it, sums the result over the remaining n-1
	// nodes, then drops the temporary network before the next
	// iteration - `preserve'/`restore' around each iteration keeps the
	// Stata dataset itself from accumulating state across iterations;
	// the temporary network registration is cleaned up explicitly
	// (preserve/restore does not touch the separate Mata network
	// registry at all).
	tempname inducedvals
	mata: `inducedvals' = J(`n', 1, .)

	// measure(degree) has a closed form: removing node v deletes its own degree and one tie
	// from each of its neighbours, so the sum of degrees drops by 2*degree(v) (minus 1 for a
	// self-tie, which is counted once). That is exact and needs no loop - the loop below
	// (preserve, copy the subnetwork, rerun the measure, restore, n times) took about 50 s at
	// 1,000 nodes. The other measures have no such shortcut and keep the loop.
	local __nwind_closed = ("`measure'" == "degree" & `n' >= 3)
	if `__nwind_closed' {
		_nwsyntax `origname', max(1)
		mata: `inducedvals' = nwg_induced_degree(`netobj'->edgelist(), `n')
	}
	local __nwind_last = cond(`__nwind_closed', 0, `n')
	forvalues v = 1/`__nwind_last' {
		preserve
		// BUGFIX (caught before this ever ran, not after): `netobj' is
		// just this program's own local macro, set by the LAST
		// `_nwsyntax' call - by the end of the PREVIOUS loop iteration
		// it still points at that iteration's own (already-dropped)
		// `__nwind_sub' network, not back at the real source network.
		// `preserve'/`restore' only save/restore the Stata DATASET, not
		// this ado program's own local macros or Mata's separate
		// network registry, so `netobj' does not revert on its own -
		// must re-resolve the real source network explicitly at the
		// TOP of every iteration, before capturing it as `__nwind_src'.
		_nwsyntax `origname', max(1)
		tempname __nwind_src __nwind_sel
		mata: `__nwind_src' = `netobj'
		mata: `__nwind_sel' = J(1, `n', 1)
		mata: `__nwind_sel'[`v'] = 0
		mata: __nw.nws.add("__nwind_sub")
		_nwsyntax __nwind_sub
		mata: `__nwind_src'->copy_subgraph_into(`netobj', `__nwind_sel')
		mata: `netobj'->set_name("__nwind_sub")
		mata: mata drop `__nwind_sel' `__nwind_src'
		nwload __nwind_sub, xvars
		capture drop __nwind_c __nwind_f __nwind_n
		capture qui `measurecmd' __nwind_sub, `measureopt'
		if _rc == 0 {
			mata: st_local("subsum", strofreal(sum(st_data((1::(`n'-1)), "__nwind_c"))))
		}
		else {
			// A leave-one-out subgraph with fewer than 2 nodes (n<=2
			// originally), or one the chosen measure itself cannot run
			// on (e.g. betweenness needs at least 2 nodes to have any
			// path at all) - reported as missing for this node, not a
			// hard failure for the whole command, matching this
			// package's own "insufficient structure -> missing, not an
			// error" convention (e.g. nwclustering's degree-undefined
			// case).
			local subsum = .
		}
		nwdrop __nwind_sub
		mata: `inducedvals'[`v'] = `fullsum' - `subsum'
		restore
	}

	// --- exogenous(v) = induced(v) - endogenous(v).
	nwload `origname', xvars
	capture drop `endogvar' `inducedvar' `exogvar'
	qui gen `endogvar' = .
	qui gen `inducedvar' = .
	qui gen `exogvar' = .
	mata: st_store((1::`n'), "`endogvar'", `endogvals')
	mata: st_store((1::`n'), "`inducedvar'", `inducedvals')
	mata: st_store((1::`n'), "`exogvar'", `inducedvals' :- `endogvals')
	mata: mata drop `endogvals' `inducedvals'
	capture drop __nwind_c __nwind_f __nwind_n

	return local measure "`measure'"
	return local name "`origname'"
	return local endogenous "`endogvar'"
	return local induced "`inducedvar'"
	return local exogenous "`exogvar'"

	// _rc left stale from the "capture drop"/"capture confirm" calls
	// above - reset explicitly (see nwbrokerage.ado's own header
	// comment for the general pattern this follows).
	capture confirm number 1

	if "`silent'" == "" {
		di ""
		di "{hline 40}"
		di "{txt}  Network name: {res}`origname'"
		di "{txt}  Measure: {res}`measure'"
		di "{hline 40}"
		di "{txt}    Endogenous: {res}`endogvar'"
		di "{txt}    Induced:    {res}`inducedvar'"
		di "{txt}    Exogenous:  {res}`exogvar'"
		noi sum `endogvar' `inducedvar' `exogvar'
	}
end
