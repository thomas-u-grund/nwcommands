*! Date        : 24aug2014
*! Version     : 1.0.4
*! Author      : Thomas Grund, RWTH Aachen University
*! Email	   : thomas.u.grund@gmail.com

* Calculates actor closeness centrality according to Sabidussi (1966)
* See Wassermann & Faust (1994, p. 184)

capture program drop nwcloseness
program nwcloseness
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwcloseness_main `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwcloseness_main
program _nwcloseness_main
	version 9
	// BUGFIX: `nosym' used to fall through the trailing `*' catch-all
	// straight into the internal nwgeodesic call - but nwgeodesic's own
	// real toggle is opt-IN `sym' (default: never symmetrize), so
	// forwarding `nosym' (a negation of an option that was never
	// enabled to begin with) was a pure no-op - nwcloseness's default
	// output and its own documented "nosym" opt-out were identical, and
	// this package's own documented default ("the network is otherwise
	// symmetrized... unless nosym is specified") never actually
	// happened; true symmetrized results were only reachable via the
	// entirely undocumented `sym' geodesic option.
	//
	// Declaring `nosym' in the syntax line makes Stata's own parser
	// define a local named after the STEM - `sym', not `nosym' - set
	// to the literal string "nosym" when the caller passes the option,
	// empty otherwise (`nosym' itself is never populated at all) - the
	// same convention nwbetween.ado's own identical symmetrize-by-
	// default toggle already uses (see its own comment for the same
	// finding). Confirmed directly with an isolated minimal repro
	// before trusting this (an initial attempt here mistakenly checked
	// `nosym' itself, always empty, before catching the error and
	// fixing it to check `sym' instead, matching nwbetween's own
	// working pattern exactly).
	syntax [anything(name=netname)] [, GENerate(string) SYMmetrize nosym replace force silent BINary TWOmode ONEmode legacy HARMonic REVerse STANdardize CUToff(integer 0) GROUP(varname) *]
	_nwreservedvar `generate'
	// group(): the closeness of sets of nodes (Everett and Borgatti 1999), one row of r(table) per value of the variable
	if "`group'" != "" {
		if "`generate'`binary'`twomode'`onemode'`legacy'`harmonic'`standardize'`replace'" != "" | `cutoff' != 0 | `"`options'"' != "" {
			di "{err}{p 0 0 2}nwcloseness: {bf:group()} can only be combined with {bf:symmetrize}, {bf:reverse}, {bf:silent} and {bf:force}.{p_end}"
			exit 198
		}
		_nwgroupcent `netname', cmd(nwcloseness) measure(closeness) group(`group') `symmetrize' `reverse' `silent' `force'
		exit
	}
	// `nosym' (accepted so that old scripts run; it is the default) stores "nosym" in the local `sym'
	if "`sym'" != "" & "`symmetrize'" != "" {
		di "{err}Options {bf:sym} and {bf:nosym} cannot be combined."
		exit 198
	}
	// _nwsyntax is a deprecated pure wrapper around _nwsyntax (re-exports
	// only 4 of its locals) - this file's own syntax line has no option
	// named the same as any of _nwsyntax's other exports, so calling it
	// directly is a safe, direct simplification.
	_nwsyntax `netname', max(9999)
	
	if `networks' > 1 {
		local k = 1
	}
	_nwsetobs `netname'
	
	// BUGFIX: generate() silently fell back to the hardcoded default
	// names whenever it didn't contain exactly 3 words - a caller
	// supplying 1 or 2 names (a plausible attempt to just rename the
	// closeness variable) got no error and their requested name was
	// never created. Now errors clearly instead of silently discarding
	// it.
	// generate() is required (suite-wide generate()-required style
	// decision, 2026-09-05): nwcloseness's whole purpose is producing
	// these variables, so - matching Stata's own egen/predict convention
	// - there is no default name to silently fall back to.
	local gencount : word count `generate'
	if "`harmonic'" != "" {
		// harmonic centrality: one score per node, one name
		if (`gencount' == 0) {
			di "{err}{p 0 0 2}option {bf:generate()} required - needs one name with {bf:harmonic}.{p_end}"
			exit 198
		}
		if (`gencount' != 1) {
			di "{err}{p 0 0 2}Option {bf:generate()} needs exactly 1 name with {bf:harmonic}; got `gencount'.{p_end}"
			exit 198
		}
		if "`twomode'`onemode'`legacy'" != "" {
			di "{err}{p 0 0 2}Options {bf:twomode}, {bf:onemode} and {bf:legacy} do not apply to {bf:harmonic}.{p_end}"
			exit 198
		}
		if `"`options'"' != "" & !regexm(`"`options'"', "^alpha\(([^)]*)\)$") {
			di "{err}{p 0 0 2}With {bf:harmonic} the only geodesic option is {bf:alpha(#)} (step cost 1 / value^alpha on a valued network).{p_end}"
			exit 198
		}
	}
	else if "`standardize'" != "" {
		di "{err}{p 0 0 2}Option {bf:standardize} belongs to {bf:harmonic}.{p_end}"
		exit 198
	}
	if `cutoff' < 0 {
		di "{err}{p 0 0 2}Option {bf:cutoff()} must be 0 (no limit) or a positive number of steps.{p_end}"
		exit 198
	}
	// reverse (in-distances) and cutoff() on the plain closeness need the hop-count searches of the native plugin: no further geodesic options
	if "`harmonic'" == "" & ("`reverse'" != "" | `cutoff' > 0) & `"`options'"' != "" {
		di "{err}{p 0 0 2}With {bf:reverse} or {bf:cutoff()} no other geodesic options are allowed.{p_end}"
		exit 198
	}
	if "`harmonic'" == "" & (`gencount' == 0) {
		di "{err}{p 0 0 2}option {bf:generate()} required - needs exactly 3 names (closeness, farness, nearness).{p_end}"
		exit 198
	}
	if "`harmonic'" == "" & (`gencount' != 3) {
		di "{err}{p 0 0 2}Option {bf:generate()} needs exactly 3 names (closeness, farness, nearness); got `gencount'.{p_end}"
		exit 198
	}
	local generate_all ""
	if "`twomode'" != "" & "`onemode'" != "" {
		di "{err}Options {bf:twomode} and {bf:onemode} cannot be combined."
		exit 198
	}
	
	// reverse (plain closeness) and cutoff() count steps: refused for every network of the list before anything is written
	if `cutoff' > 0 | ("`reverse'" != "" & "`harmonic'" == "") {
		local __alpha 1
		if regexm(`"`options'"', "^alpha\(([^)]*)\)$") local __alpha = real(strtrim(regexs(1)))
		local __allnets "`netname'"
		foreach __n of local __allnets {
			_nwsyntax `__n'
			if "`valued'" == "true" & "`binary'" == "" & ("`harmonic'" == "" | `__alpha' != 0) {
				if "`harmonic'" != "" di "{err}{p 0 0 2}Option {bf:cutoff()} counts steps: with {bf:harmonic} on a valued network add {bf:binary}.{p_end}"
				else di "{err}{p 0 0 2}Options {bf:reverse} and {bf:cutoff()} count steps: on a valued network add {bf:binary}.{p_end}"
				exit 198
			}
		}
		if `cutoff' > 0 {
			mata: st_local("__ok", strofreal(nwb1_ok()))
			if !`__ok' {
				di "{err}{p 0 0 2}Option {bf:cutoff()} needs the native plugin of the current version, which this platform does not have.{p_end}"
				exit 198
			}
		}
		local netname "`__allnets'"
	}

	// _nwsyntax inside the loop resets netname and networks
	local __allnets "`netname'"
	local __nnets : word count `netname'
	set more off
	local __anyvalued 0
	local __notes ""
	local __lastnet ""
	qui foreach netname_temp in `netname' {
		_nwsyntax `netname_temp'
		_nwmissnote `netname_temp', quiet
		local __nmiss = r(nmissing)
		// a directed network is analysed as it is (distances follow the direction of the ties); sym takes the larger of
		// the two directions of each tie first; an undirected network needs no copy
		local __lastnet `netname_temp'
		local symopt ""
		local __lab ""
		if `__nnets' > 1 local __lab "`netname_temp': "
		if "`directed'" == "true" & "`symmetrize'" != "" {
			local symopt "sym"
			local __notes `"`__notes' "`__lab'directed network symmetrized: the larger of the two directions of a tie""'
		}
		else if "`directed'" == "true" {
			local __notes `"`__notes' "`__lab'directed network: distances follow the direction of the ties""'
		}
		else {
			local __notes `"`__notes' "`__lab'undirected network""'
		}
		if `__nmiss' > 0 {
			local __notes `"`__notes' "`__lab'`__nmiss' missing ties treated as 0""'
		}
		if "`harmonic'" != "" {
			// harmonic centrality: the sum of 1 / distance to the nodes a node can reach (igraph::harmonic_centrality)
			_nw2guard `netname_temp', cmd(nwcloseness)
			_nwsyntax `netname_temp'
			local __ha 1
			if regexm(`"`options'"', "^alpha\(([^)]*)\)$") local __ha = real(strtrim(regexs(1)))
			if `__ha' >= . {
				noi di "{err}alpha() must be a number."
				exit 198
			}
			if "`valued'" == "true" local __anyvalued 1
			local __hval = ("`valued'" == "true" & "`binary'" == "" & `__ha' != 0)
			if "`reverse'" != "" & "`directed'" == "true" & "`symopt'" == "" {
				local __notes `"`__notes' "`__lab'reverse: distances to the node, from the nodes that reach it""'
			}
			local __hrate = 5e6
			if `__hval' local __hrate = 4e5
			else {
				mata: st_local("__nat", strofreal(nwb1_ok()))
				if `__nat' local __hrate = 2e8
			}
			_nwtimeguard, command(nwcloseness) nodes(`nodes') model(bfs) netobj(`netobj') rate(`__hrate') alternative(Compute it for a part of the network (nwsubset), or use nwdegree, nwpagerank or nwevcent, which scale to millions of ties.) `force'
			if `__hval' & `nodes' > 5000 & "`force'" == "" {
				noi di "{err}Harmonic centrality of a valued network on `nodes' nodes needs a weighted search from every node and is refused above 5000 nodes; option {bf:force} runs it anyway, {bf:binary} ignores the tie values."
				exit 484
			}
			local _harm : word 1 of `generate'
			_nwsetobs `netname_temp'
			tempvar included
			_nwdatasync `netname_temp', generate(`included')
			_nwsyntax `netname_temp'
			capture confirm variable `_harm'`k', exact
			if _rc == 0 & "`replace'" == "" {
				noi di "{err}Variable {bf:`_harm'`k'} already exists; use {bf:replace}"
				exit 110
			}
			local __hdir = ("`directed'" == "true")
			// unvalued searches: native kernel 64 (plugin generation 17 or later); valued ones and older plugins: the Mata code
			mata: __nwcloseness_h = J(0, 1, .)
			if !`__hval' mata: __nwcloseness_h = nwb1_harm(`netobj', `__hdir', ("`symopt'" != ""), ("`reverse'" != ""), `cutoff')
			mata: st_local("__fast", strofreal(rows(__nwcloseness_h) == `nodes'))
			if !`__fast' {
				if `cutoff' > 0 {
					noi di "{err}{p 0 0 2}Option {bf:cutoff()} needs the native plugin of the current version, which this platform does not have.{p_end}"
					exit 198
				}
				mata: __nwcloseness_h = nwx_harmonic(`netobj', `__hdir', `__hval', ("`symopt'" != ""), ("`reverse'" != ""), `__ha')
			}
			if "`standardize'" != "" mata: __nwcloseness_h = __nwcloseness_h :/ (`nodes' - 1)
			// the variable is touched only now that the scores exist (a variable that only starts with the name survives)
			capture confirm new variable `_harm'`k'
			if _rc capture drop `_harm'`k'
			qui gen double `_harm'`k' = .
			mata: st_store((1::`nodes'), "`_harm'`k'", __nwcloseness_h)
			mata: mata drop __nwcloseness_h
			label variable `_harm'`k' "Harmonic centrality (`netname_temp')"
			local generate_all "`generate_all' `_harm'`k'"
			capture drop `included'
			local k = `k' + 1
			continue
		}
		if "`twomode'" != "" & "`is2mode'" != "true" {
			noi di "{err}Option {bf:twomode} needs a two-mode network; `netname_temp' is one-mode."
			exit 198
		}
		// tie values: a search with Dijkstra's heap, about 9 times slower per tie than the breadth-first search
		_nwtimeguard, command(nwcloseness) nodes(`nodes') model(bfs) netobj(`netobj') rate(`=cond("`valued'" == "true" & "`binary'" == "", 7e7, 6.6e8)') threads(`=max(1, c(processors))') alternative(Closeness needs one breadth-first search from every node. Compute it for a part of the network (nwsubset), or use nwdegree, nwpagerank or nwevcent, which scale to millions of ties.) `force'
		preserve
		// The farness of a node is the sum of its distances to the nodes it can reach. With a plugin of the current
		// generation it comes from one breadth-first search per node over the stored ties (kernel 25, O(nodes x ties),
		// no n x n matrix: 98 s and 6.4 GB at 20,000 nodes before); the distance matrix of nwgeodesic is still built
		// when geodesic_options are passed (alpha, unconnected, ...) or the plugin is older.
		local __fastcl 0
		// the hop-count kernel is the binary closeness: used when the network has no tie values or binary is given
		if `"`options'"' == "" & ("`binary'" != "" | "`valued'" == "false") {
			mata: st_local("__fastcl", strofreal(nwg_comb_version() >= 5))
		}
		// valued network, least-cost distances: the Dijkstra kernel (plugin generation 10 or later) gives the sums for any
		// size without the n x n distance matrix; alpha(#) is the only option it takes (alpha(0) is the hop count)
		local __wcl 0
		local __wa 1
		if `"`options'"' == "" | regexm(`"`options'"', "^alpha\(([^)]*)\)$") {
			if `"`options'"' != "" local __wa = real(strtrim(regexs(1)))
			if "`valued'" == "true" & "`binary'" == "" & `__wa' != . {
				if `__wa' == 0 {
					mata: st_local("__fastcl", strofreal(nwg_comb_version() >= 5 & st_global("NW_NOFASTKERNELS") == ""))
				}
				else {
					mata: st_local("__wcl", strofreal(nwg_comb_version() >= 10 & st_global("NW_NOFASTKERNELS") == ""))
				}
			}
		}
		// in-distances (reverse) and cutoff(): hop counts from the native kernels (25 with a reverse search; 64 with a limit on the steps)
		local __k64 0
		if "`reverse'" != "" | `cutoff' > 0 {
			if `"`options'"' != "" | ("`valued'" == "true" & "`binary'" == "") | `__wcl' {
				noi di "{err}{p 0 0 2}Options {bf:reverse} and {bf:cutoff()} count steps: on a valued network add {bf:binary}.{p_end}"
				exit 198
			}
			if `cutoff' > 0 {
				mata: st_local("__k64", strofreal(nwb1_ok()))
				if !`__k64' {
					noi di "{err}{p 0 0 2}Option {bf:cutoff()} needs the native plugin of the current version, which this platform does not have.{p_end}"
					exit 198
				}
				local __fastcl 0
			}
			else {
				mata: st_local("__fastcl", strofreal(nwg_comb_version() >= 5 & st_global("NW_NOFASTKERNELS") == ""))
				if !`__fastcl' {
					noi di "{err}{p 0 0 2}Option {bf:reverse} needs the native plugin of this version, which this platform does not have.{p_end}"
					exit 198
				}
			}
		}
		if `__fastcl' | `__wcl' | `__k64' {
			tempname __symnet
			local __src `netname_temp'
			if "`symopt'" != "" {
				nwsym `netname_temp', generate(`__symnet')
				local __src `__symnet'
			}
			_nwsyntax `__src'
			if `__wcl' {
				mata: __nwcloseness_reach = nw2_wsums(`netobj', `__wa')
			}
			else if `__k64' {
				mata: __nwcloseness_reach = nwb1_dist(`netobj', ("`reverse'" != ""), `cutoff')
			}
			else {
				mata: __nwcloseness_reach = nw_distance_sums(`netobj', ("`reverse'" != ""), 0)
			}
			mata: __nwcloseness_far = __nwcloseness_reach[., 1]
			mata: __nwcloseness_reach = __nwcloseness_reach[., 2]
			if "`symopt'" != "" {
				nwdrop `__symnet'
			}
		}
		else {
			tempname __geonet
			qui nwgeodesic `netname_temp', name(`__geonet') `symopt' `binary' `force' `options'
			nwname `__geonet'
			// PERFORMANCE FIX: nwtomata's own mat() option copies the network's
			// full n x n matrix into a second, separately-named Mata matrix
			// (confirmed via direct source inspection of _nwtomata.ado:
			// `mat' = (*`netobj'->get_matrix())`, an unavoidable full copy for
			// a NAMED handle) purely so that copy can immediately be handed to
			// min()/rowsum() and discarded - both of those are read-only
			// reductions that work identically on a dereferenced pointer
			// directly, with no copy needed at all. Same accessor
			// (`netobj'->get_matrix()) as nwtomata used internally, same
			// values, only the redundant intermediate copy is removed -
			// verified byte-identical against the prior nwtomata-based version
			// in cscripts/test_nwcloseness.do.
			_nwsyntax `__geonet'
			mata: st_numscalar("r(mindistance)", min(*`netobj'->get_matrix()))
			mata: __nwcloseness_far = rowsum(*`netobj'->get_matrix())

			// number of other nodes each node can reach (the diagonal of the
			// distance matrix is 0 or missing and is not counted)
			mata: __nwcloseness_reach = rowsum((*`netobj'->get_matrix()) :< .) :- (diagonal(*`netobj'->get_matrix()) :< .)
		}
		_nwsyntax `netname_temp'
		if "`valued'" == "true" local __anyvalued 1

		mata: __nwcloseness_nearness = J(`nodes', 1,1) :/ __nwcloseness_far
		// Closeness is the number of nodes a node can reach divided by
		// the sum of its distances to them (igraph's definition). On a
		// connected network that is (nodes - 1) * nearness; legacy keeps
		// (nodes - 1) * nearness whatever the connectedness.
		mata: st_local("__disc", strofreal(max(__nwcloseness_reach :< (`nodes' - 1))))
		if `__disc' & "`legacy'" == "" {
			mata: __nwcloseness_closeness = __nwcloseness_reach :/ __nwcloseness_far
		}
		else {
			mata: __nwcloseness_closeness = __nwcloseness_nearness :* (`nodes' - 1)
		}
		if `__disc' {
			if "`legacy'" == "" {
				local __how "uses only the nodes each node can reach (as igraph)"
			}
			else {
				local __how "is (nodes - 1) / farness and can exceed 1 (legacy)"
			}
			noi di "{txt}{p 0 0 2}Warning: network {bf:`netname_temp'} is not connected; closeness `__how'. Specify {bf:unconnected()} to give missing paths a length.{p_end}"
		}
		// a two-mode network gets the normalisation of Borgatti and Everett (1997) by default; onemode gives the one-mode closeness of the
		// bipartite graph; twomode (the earlier way to ask for it) is accepted as a synonym
		local __tm = ("`twomode'" != "" | ("`is2mode'" == "true" & "`onemode'" == ""))
		if `__tm' {
			// Borgatti and Everett (1997): the smallest possible farness of a node is reached when it is tied to every
			// node of the other mode (distance 1) and every other node of its own mode is at distance 2
			mata: __md = strtoreal(`netobj'->get_modes())'; __n1 = sum(__md :== 1); __n2 = sum(__md :== 2); __nwcloseness_closeness = ((__md :== 1) :* (__n2 + 2 * (__n1 - 1)) :+ (__md :== 2) :* (__n1 + 2 * (__n2 - 1))) :* __nwcloseness_nearness
			mata: mata drop __md __n1 __n2
		}
		local _closeness : word 1 of `generate'
		local _farness : word 2 of `generate'
		local _nearness : word 3 of `generate'
		if !`__fastcl' & !`__wcl' & !`__k64' {
			nwdrop `__geonet'
		}
		restore

		_nwsetobs `netname_temp'
		// _nwsetobs only ensures enough observations exist - it does
		// not align row i with node i of `netname_temp' specifically
		// (a real, separate bug found while adding netlist test
		// coverage: without this sync, st_store below wrote into
		// whatever rows happened to be there, silently misplacing
		// and even losing data for every network after the first).
		// _nwdatasync is this package's own established mechanism for
		// that alignment (see e.g. nwdegree's netlist support).
		tempvar included
		_nwdatasync `netname_temp', generate(`included')

		// BUGFIX: nwcloseness had no `replace' option and no
		// "already exists" guard at all, unlike every sibling command
		// in this group (nwdegree/nwbetween/nwevcent/nwkatz/nw2degree
		// all require explicit `replace' before overwriting an
		// existing output variable) - it always silently clobbered
		// _closeness/_farness/_nearness (or any generate() name) on
		// every call, with no warning.
		foreach c in `_closeness'`k' `_farness'`k' `_nearness'`k' {
			capture confirm variable `c', exact
			if _rc == 0 & "`replace'" == "" {
				noi di "{err}Variable {bf:`c'} already exists; use {bf:replace}"
				exit 110
			}
		}

		foreach c in `_closeness'`k' `_farness'`k' `_nearness'`k' {
			capture confirm variable `c', exact
			if _rc == 0 drop `c'
			qui gen double `c' = .
		}
		
		mata: st_store((1::`nodes'),"`_closeness'`k'",__nwcloseness_closeness)
		mata: st_store((1::`nodes'),"`_farness'`k'",__nwcloseness_far)
		mata: st_store((1::`nodes'),"`_nearness'`k'",__nwcloseness_nearness)
	
		local generate_all "`generate_all' `_closeness'`k' `_farness'`k' `_nearness'`k'"
		// Freeman's closeness centralization (igraph centr_clo) is stored for the plain closeness of a one-mode network without tie values
		local __clcen ""
		if !`__tm' & "`legacy'" == "" & `cutoff' == 0 & `"`options'"' == "" & ("`valued'" != "true" | "`binary'" != "") {
			local __clcen "`_closeness'`k'"
			local __cldir = ("`directed'" == "true" & "`symopt'" == "")
			local __clnodes = `nodes'
		}
		capture drop `included'
		mata: mata drop __nwcloseness_closeness __nwcloseness_far __nwcloseness_nearness __nwcloseness_reach
		
		local k = `k' + 1	
	}
	// the analysed network (the last one of a list) is the current network
	qui nwcurrent `__lastnet'
	mata: st_rclear()
	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__allnets'"
		di "{hline 40}"
		if "`harmonic'" != "" {
			di "{txt}    Harmonic centrality"
		}
		else {
			di "{txt}    Closeness centrality"
		}
		foreach __n of local __notes {
			di "{txt}{p 4 4 2}(`__n'){p_end}"
		}
		if "`standardize'" != "" di "{txt}{p 4 4 2}(divided by nodes - 1){p_end}"
		if "`__anyvalued'" == "1" {
			local __wa 1
			if regexm(`"`options'"', "alpha\(([^)]*)\)") local __wa = strtrim(regexs(1))
			if "`binary'" != "" | "`__wa'" == "0" {
				di "{txt}  (valued network, tie values not used: distances are numbers of steps)"
			}
			else {
				di "{txt}{p 2 2 2}(valued network: distances are least-cost, step cost 1/value^alpha, alpha = `__wa'; {bf:binary} counts steps){p_end}"
			}
		}
		sum `generate_all'
	}
	// Freeman's closeness centralization of the last network: the sum of the differences between the largest closeness and every
	// closeness (nodes without a closeness left out) divided by its largest possible value, (n - 1) (n - 2) / (2 n - 3) for an
	// undirected network and (n - 1)^2 / n for a directed one
	local __clnodes = real("`__clnodes'")
	if "`harmonic'" == "" & "`__clcen'" != "" & `__clnodes' > 2 {
		mata: __nwcl_x = st_data((1::`__clnodes'), "`__clcen'"); __nwcl_x = select(__nwcl_x, __nwcl_x :< .)
		mata: st_numscalar("r(cl_central)", rows(__nwcl_x) == 0 ? . : sum(max(__nwcl_x) :- __nwcl_x) / (`__cldir' ? (`__clnodes' - 1)^2 / `__clnodes' : (`__clnodes' - 1) * (`__clnodes' - 2) / (2 * `__clnodes' - 3)))
	}
	capture mata: mata drop __nwcloseness_*
	capture mata: mata drop __nwcl_x
	capture confirm number 0
end
*! v1.5.0 __ 17 Sep 2015 __ 13:09:53
*! v1.5.1 __ 17 Sep 2015 __ 14:54:23

capture mata: mata drop nw2_wsums()
mata:
// Weighted distance sums (kernel 48 of the nwgraph plugin): n x 2 = (sum of the least-cost distances to the nodes a node
// can reach, number of those nodes), cost 1/w^alpha
real matrix nw2_wsums(pointer(class nw_def scalar) scalar p, real scalar alpha)
{
	real rowvector aux
	real scalar st
	real matrix r

	r = nwg_comb(48, p->get_nodes(), p->edgelist(), J(0, 1, .), (alpha, max((1, st_numscalar("c(processors)")))), aux, st)
	if (st != 0 | rows(r) != p->get_nodes() | cols(r) != 2) nwg_fail(st, "nwcloseness")
	return(r)
}
end

capture mata: mata drop nwx_harmonic()
capture mata: mata drop nwb1_ok()
capture mata: mata drop nwb1_dist()
capture mata: mata drop nwb1_harm()
mata:
// true when the plugin of this platform has kernel 64 (generation 17 or later) and the fast kernels are not switched off
real scalar nwb1_ok()
{
	if (st_global("NW_NOFASTKERNELS") != "") return(0)
	return(nwg_comb_version() >= 17)
}

// kernel 64 on the stored ties (every tie above 0 is a step, self-loops are not): n x 4 = sum of the distances, number of nodes
// reached, sum of 0.5^distance, sum of 1/distance; reverse = distances from the other nodes to the node; cutoff = longest path in
// steps (0 = none). A 0 x 0 matrix when the kernel is not available.
real matrix nwb1_dist(pointer(class nw_def scalar) scalar p, real scalar reverse, real scalar cutoff)
{
	real matrix el, r
	real rowvector aux
	real scalar n, st

	if (!nwb1_ok()) return(J(0, 0, .))
	n = p->get_nodes()
	el = p->edgelist()
	if (rows(el) > 0) el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :> 0))
	if (rows(el) == 0) return(J(n, 4, 0))
	r = nwg_comb(64, n, uniqrows(el[., (1, 2)]), J(0, 1, .), (reverse, cutoff, 0.5), aux, st)
	if (st != 0 | rows(r) != n | cols(r) != 4) return(J(0, 0, .))
	return(r)
}

// harmonic centrality of an unvalued network from kernel 64: the sum of 1 / distance to the nodes a node reaches (directed networks
// follow the ties unless sym is 1: the larger of the two directions; reverse = distances from the nodes that reach it)
real colvector nwb1_harm(pointer(class nw_def scalar) scalar p, real scalar directed, real scalar sym, real scalar reverse, real scalar cutoff)
{
	real matrix el, arcs, r
	real rowvector aux
	real scalar n, st

	if (!nwb1_ok()) return(J(0, 1, .))
	n = p->get_nodes()
	el = p->edgelist()
	if (rows(el) > 0) el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :!= 0))
	if (rows(el) == 0) return(J(n, 1, 0))
	arcs = el[., (1, 2)]
	if (!directed | sym) arcs = arcs \ arcs[., (2, 1)]
	r = nwg_comb(64, n, uniqrows(arcs), J(0, 1, .), (reverse, cutoff, 0.5), aux, st)
	if (st != 0 | rows(r) != n | cols(r) != 4) return(J(0, 1, .))
	return(r[., 4])
}
end

capture mata: mata drop nwx_harmonic()
mata:
// Harmonic centrality, igraph::harmonic_centrality: the sum over the other nodes of 1 / distance (0 for a node that cannot be
// reached). Breadth-first search from every node; a valued network gets least-cost distances with step cost 1 / value^alpha
// (Dijkstra with a plain scan, for networks of up to a few thousand nodes). rev turns the ties around, sym takes the
// larger of the two directions of a tie.
real colvector nwx_harmonic(pointer(class nw_def scalar) scalar p, real scalar directed, real scalar valued,
	real scalar sym, real scalar rev, real scalar alpha)
{
	real matrix el, tmp
	real colvector eu, ev, ew, keep, rp, res, dist, qu, done
	real scalar n, m, s, h, tl, u, k, v, e, dn, best, bi

	n = p->get_nodes()
	el = p->edgelist()
	if (rows(el) == 0) return(J(n, 1, 0))
	eu = el[., 1]; ev = el[., 2]; ew = el[., 3]
	keep = selectindex((eu :!= ev) :& (ew :!= 0) :& (ew :< .))
	if (rows(keep) == 0) return(J(n, 1, 0))
	eu = eu[keep]; ev = ev[keep]; ew = ew[keep]
	if (!directed | sym) {
		tmp = (eu, ev, ew) \ (ev, eu, ew)
		tmp = sort(tmp, (1, 2, -3))
		keep = J(rows(tmp), 1, 1)
		if (rows(tmp) > 1) keep[|2 \ rows(tmp)|] = (tmp[|2, 1 \ rows(tmp), 1|] :!= tmp[|1, 1 \ rows(tmp) - 1, 1|]) :| (tmp[|2, 2 \ rows(tmp), 2|] :!= tmp[|1, 2 \ rows(tmp) - 1, 2|])
		tmp = tmp[selectindex(keep), .]
		eu = tmp[., 1]; ev = tmp[., 2]; ew = tmp[., 3]
	}
	if (rev) {
		tmp = eu
		eu = ev
		ev = tmp
	}
	if (valued) ew = 1 :/ abs(ew) :^ alpha
	else ew = J(rows(eu), 1, 1)
	m = rows(eu)
	tmp = sort((eu, ev, ew), (1, 2))
	eu = tmp[., 1]; ev = tmp[., 2]; ew = tmp[., 3]
	rp = J(n + 1, 1, 0)
	for (k = 1; k <= m; k++) rp[eu[k] + 1] = rp[eu[k] + 1] + 1
	for (k = 1; k <= n; k++) rp[k + 1] = rp[k + 1] + rp[k]
	res = J(n, 1, 0)
	dist = J(n, 1, .)
	qu = J(n, 1, 0)
	for (s = 1; s <= n; s++) {
		dist[.] = J(n, 1, .)
		dist[s] = 0
		if (valued) {
			done = J(n, 1, 0)
			while (1) {
				best = .; bi = 0
				for (k = 1; k <= n; k++) {
					if (!done[k] & dist[k] < best) {
						best = dist[k]
						bi = k
					}
				}
				if (bi == 0) break
				done[bi] = 1
				if (bi != s) res[s] = res[s] + 1 / best
				for (e = rp[bi] + 1; e <= rp[bi + 1]; e++) {
					v = ev[e]
					if (!done[v]) {
						dn = best + ew[e]
						if (dist[v] >= . | dn < dist[v]) dist[v] = dn
					}
				}
			}
			continue
		}
		h = 1; tl = 1; qu[1] = s
		while (h <= tl) {
			u = qu[h]; h++
			for (e = rp[u] + 1; e <= rp[u + 1]; e++) {
				v = ev[e]
				if (dist[v] >= .) {
					dist[v] = dist[u] + 1
					qu[++tl] = v
				}
			}
		}
		for (k = 2; k <= tl; k++) res[s] = res[s] + 1 / dist[qu[k]]
	}
	return(res)
}
end
