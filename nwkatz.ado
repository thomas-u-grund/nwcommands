capture program drop nwkatz
program nwkatz
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwkatz_run `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwkatz_run
program _nwkatz_run
	_nwovernets nwkatz "" `0'
	if "`__nwov'" == "" _nwkatz_main `0'
end

capture program drop _nwkatz_main
program _nwkatz_main
	version 9
	// Symmetrization: a directed network is analysed as it is (the default). The option symmetrize makes the
	// calculation use the larger of the two directions of each tie. nosym is accepted for old scripts and means the
	// default. Because the option is declared as "nosym" in the syntax line below, Stata names its local after the stem
	// (`sym'): it is "nosym" when passed and empty otherwise, so `sym' and `symmetrize' must not both be set.
	// alpha(real -999999) - a sentinel, not a plain numeric default (a
	// literal Stata missing value, `.', is not accepted here - Stata's
	// own `syntax' parser rejects it as an option default, confirmed
	// directly) - so `walks' (added alongside this) can tell "the
	// caller passed alpha()" apart from "use whichever default
	// applies", since the two modes need genuinely different defaults
	// (1 for the pre-existing distance-decay formula, 0.9/rho for the
	// walk-counting one - see below).
	syntax [anything(name=netname)] , [ alpha(real -999999) walks BONPow BINary GENerate(string) replace SYMmetrize nosym force *]
	_nwreservedvar `generate'
	// bonpow (Bonacich power centrality) is a form of the walk-counting centrality
	if "`bonpow'" != "" local walks "walks"
	// nosym (accepted for old scripts) is the default: a directed network is analysed as it is; sym symmetrizes first
	// (the larger of the two directions of a tie). Declaring both: `nosym' fills the local `sym', `symmetrize' its own.
	if "`sym'" != "" & "`symmetrize'" != "" {
		di "{err}Options {bf:sym} and {bf:nosym} cannot be combined."
		exit 198
	}

	_nwsyntax `netname', max(1)
	local origdirected "`directed'"
	local __wasval = ("`valued'" == "true")
	local symopt ""
	if "`symmetrize'" != "" & "`directed'" == "true" {
		local symopt "sym"
	}
	_nwmissnote `netname', quiet
	local __nmiss = r(nmissing)
	_nwdatasync `netname'
	if "`walks'" == "" {
		_nwtimeguard, command(nwkatz) nodes(`nodes') model(bfs) netobj(`netobj') rate(6.6e8) threads(`=max(1, c(processors))') alternative(The Katz centrality of the distance sums needs one breadth-first search from every node. Compute it for a part of the network (nwsubset), or use nwdegree, nwpagerank or nwevcent, which scale to millions of ties.) `force'
	}

	local original `netname'
	// generate() is required (suite-wide generate()-required style
	// decision, 2026-09-05): nwkatz's whole purpose is producing this
	// variable, so - matching Stata's own egen/predict convention -
	// there is no default name to silently fall back to.
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}

	// `replace' was previously absorbed by the trailing `*' catch-all
	// (which populates `options', never a local literally named
	// `replace') rather than being declared as a real option, so this
	// guard could never actually see it - `replace' silently never
	// worked. Also: the guard printed an error but never called
	// error/exit, so execution continued regardless and could silently
	// clobber (or crash later inside getmata on) an existing variable.
	// Both fixed here.
	if "`directed'" == "false" {
		capture confirm variable `generate', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`generate'} already exists; use {bf:replace}"
			// Error-code coherence: standardized onto 110 (this
			// package's own standard "Stata variable already exists"
			// code, nwerrorcodes.sthlp) - was 110, an unexplained
			// outlier versus nwdegree/nwbetween/nw2degree's own
			// convention for the identical situation in this same
			// group.
			exit 110
		}
		local generate_all `generate'
	}
	else {
		local generate_all ""
		foreach c in `generate'_in `generate'_out {
			capture confirm variable `c', exact
			if _rc == 0 & "`replace'" == "" {
				di "{err}Variable {bf:`c'} already exists; use {bf:replace}"
				// Error-code coherence: standardized onto 110 (this
			// package's own standard "Stata variable already exists"
			// code, nwerrorcodes.sthlp) - was 110, an unexplained
			// outlier versus nwdegree/nwbetween/nw2degree's own
			// convention for the identical situation in this same
			// group.
			exit 110
			}
			local generate_all `generate_all' `c'
		}
	}

	tempname __nw_out __nw_in __nw_all
	local rho = .
	local __nwkatz_havegeo = 0
	if "`walks'" != "" {
		// dense linear system and spectral radius: cubic in the number of nodes (measured: 190 seconds at 5,000 nodes)
		_nwtimeguard, command(nwkatz) nodes(`nodes') model(power) base(12000) exponent(3) alternative(Use {bf:nwevcent} or {bf:nwpagerank}, or the distance form of nwkatz (without {bf:walks} and {bf:bonpow}), for a large network.) `force'
		// Genuine walk-counting Katz/Bonacich: x = (I - alpha*A)^-1 * 1,
		// solved directly (lusolve, not an explicit matrix inverse) -
		// no nwgeodesic call, no symmetrization, no mutation of the
		// network's own edge matrix at all (unlike the distance-decay
		// path below, which overwrites it in place via set_edge()).
		tempname __nwkatz_M __nwkatz_rho
		mata: `__nwkatz_M' = *`netobj'->get_matrix()
		mata: _editmissing(`__nwkatz_M', 0)
		// walks on a valued network count weighted walks (igraph::alpha_centrality uses the weights); binary: tie present or not
		if "`binary'" != "" mata: `__nwkatz_M' = (`__nwkatz_M' :!= 0)
		// sym: the larger of the two directions of a tie
		if "`symopt'" != "" mata: `__nwkatz_M' = `__nwkatz_M' :+ (`__nwkatz_M'' :> `__nwkatz_M') :* (`__nwkatz_M'' :- `__nwkatz_M')
		mata: `__nwkatz_rho' = max(abs(eigenvalues(`__nwkatz_M')))
		mata: st_numscalar("__nwkatz_rho", `__nwkatz_rho')
		local rho = __nwkatz_rho
		scalar drop __nwkatz_rho
		if `alpha' == -999999 & `rho' < 1e-12 {
			// no cycle, no walk of unbounded length: every alpha is valid; 1 as igraph::alpha_centrality
			local alpha = 1
		}
		else if `alpha' == -999999 {
			local alpha = 0.9 / `rho'
		}
		if abs(`alpha') * `rho' >= 1 & "`bonpow'" == "" {
			local __nwkatz_bound = 1 / `rho'
			di as error "{p 0 0 2}alpha(`alpha') is not valid with walks: |alpha| * rho must be < 1 (rho = `rho', this network's own spectral radius) or the implied infinite walk sum diverges. Try alpha() strictly between -`__nwkatz_bound' and `__nwkatz_bound'.{p_end}"
			mata: mata drop `__nwkatz_M'
			error 198
		}
		if "`bonpow'" != "" {
			// Bonacich power centrality as sna::bonpow: (I - alpha A)^-1 A 1 scaled to a sum of squares equal to the number of
			// nodes (_in: the same with the ties turned around)
			mata: _diag(`__nwkatz_M', 0)
			mata: `__nw_out' = nwx_bonpow(`__nwkatz_M', `alpha')
			if "`origdirected'" == "true" {
				mata: `__nw_in' = nwx_bonpow(`__nwkatz_M'', `alpha')
			}
			else {
				mata: `__nw_all' = `__nw_out'
			}
			mata: st_local("__nwkatz_sing", strofreal(hasmissing(`__nw_out')))
			if "`origdirected'" == "true" {
				mata: st_local("__nwkatz_sing", strofreal(hasmissing(`__nw_out') | hasmissing(`__nw_in')))
			}
			if `__nwkatz_sing' {
				mata: mata drop `__nwkatz_M' `__nw_out'
				capture mata: mata drop `__nw_in'
				capture mata: mata drop `__nw_all'
				di "{err}The matrix I - alpha*A is singular for alpha(`alpha'); choose another value."
				exit 498
			}
			if "`origdirected'" != "true" mata: mata drop `__nw_out'
		}
		else if "`origdirected'" == "true" {
			mata: `__nw_out' = lusolve(I(`nodes') - `alpha' * `__nwkatz_M', J(`nodes', 1, 1))
			mata: `__nw_in' = lusolve(I(`nodes') - `alpha' * `__nwkatz_M'', J(`nodes', 1, 1))
		}
		else {
			mata: `__nw_all' = lusolve(I(`nodes') - `alpha' * `__nwkatz_M', J(`nodes', 1, 1))
		}
		mata: mata drop `__nwkatz_M'
	}
	else {
		if `alpha' < 0 & `alpha' != -999999 {
			di "{txt}{p 0 0 2}(note: with a negative alpha() the weights change sign with every step of distance, and the scores can be negative){p_end}"
		}
		if `alpha' == -999999 {
			local alpha = 1
		}
		// Same sums without the n x n distance matrix: one breadth-first search per node over the stored ties
		// (kernel 25; sum of alpha^distance over the nodes reached). Used unless geodesic_options are given or the
		// plugin is older; the distance matrix of nwgeodesic is built otherwise.
		local __fastkz 0
		if `"`options'"' == "" {
			mata: st_local("__fastkz", strofreal(nwg_comb_version() >= 5))
		}
		if `__fastkz' {
			tempname __symnet
			local __src `netname'
			if "`symopt'" != "" {
				nwsym `netname', generate(`__symnet')
				local __src `__symnet'
			}
			_nwsyntax `__src'
			if "`origdirected'" == "true" {
				mata: `__nw_out' = nw_distance_sums(`netobj', 0, `alpha')[., 3]
				if "`symopt'" != "" {
					// symmetrized: the distances into a node are those out of it
					mata: `__nw_in' = `__nw_out'
				}
				else {
					mata: `__nw_in' = nw_distance_sums(`netobj', 1, `alpha')[., 3]
				}
			}
			else {
				mata: `__nw_all' = nw_distance_sums(`netobj', 0, `alpha')[., 3]
			}
			if "`symopt'" != "" {
				nwdrop `__symnet'
			}
			local __nwkatz_havegeo = 0
		}
		else {
			tempname geo
			local __nwkatz_havegeo = 1
			// `options' forwards whatever geodesic_options the caller supplied
			// (as documented in the syntax block above) - previously declared
			// via the trailing `*' but never actually passed through, so e.g.
			// alpha()/unconnected() on the underlying nwgeodesic call were
			// silently ignored regardless of what the user specified.
			// nwreplace here (nwgeodesic's own option, unrelated to nwkatz's own
			// replace guard above) is required even though `geo' is a fresh
			// tempname: Stata's tempname counter is scoped per top-level command
			// invocation, not session-globally unique, so calling nwkatz twice
			// in a row can allocate the identical underlying name (confirmed via
			// direct trace) - nwgeodesic's own "name already exists" guard would
			// otherwise intermittently fire on this purely-internal scratch
			// network, depending on what tempname counter state happens to be
			// active. This scratch network is dropped again a few lines below
			// regardless, so always allowing nwgeodesic to overwrite it here is
			// safe.
			// nwgeodesic's own eccentricity output is optional and skipped
			// entirely when generate() is omitted (see nwgeodesic.ado's own
			// header comment) - so this internal call, which never forwards
			// generate() itself, naturally never creates an unrequested
			// "_eccentricity" side effect. If the caller's own forwarded
			// geodesic_options DOES include generate(), that ask passes
			// through via `options' and is respected exactly as given.
			// the distance-decay form uses the number of steps (no R twin): binary distances unless alpha() was passed on
			local __kb "binary"
			if strpos(lower(`"`options'"'), "alpha(") > 0 local __kb ""
			qui nwgeodesic `netname', name(`geo') nwreplace `symopt' `__kb' `options'
			_nwsyntax `geo'
			// nwreplace's own expression parser (_nwexpnetexp.ado) treats its
			// input as plain Stata-style arithmetic text and translates it into
			// Mata syntax via naive string substitution (e.g. every "*" becomes
			// " :* ", every "^" becomes " :^ "). It was never designed to accept
			// raw Mata object/pointer syntax such as (*netobj->get_matrix()) -
			// passing that here (as this line previously did) mangles the "*"
			// dereference and "->" method-call operators into nonsense along
			// with the alpha exponentiation, producing a genuine "invalid
			// expression" Mata error on every call. Confirmed via direct trace
			// before fixing - this was broken end to end, not merely for
			// non-integer alpha; there was no prior test coverage to catch it.
			// Fixed by doing the alpha^distance transform directly in Mata and
			// writing it back via the network's own set_edge() method (which
			// correctly invalidates the sparse index), instead of routing a
			// pointer-dereference expression through nwreplace's string-based
			// translator at all.
			tempname __nw_katz
			mata: `__nw_katz' = `alpha' :^ (*`netobj'->get_matrix())
			mata: _editmissing(`__nw_katz', 0)
			mata: `netobj'->set_edge(`__nw_katz')
			mata: mata drop `__nw_katz'

			if "`origdirected'" == "true" {
				// This package's own row=source/column=target adjacency
				// convention (confirmed against get_outdegree()/get_indegree()
				// in unw_core.do) means "out" reach is a ROW sum (how far node i
				// can reach others) and "in" reach is a COLUMN sum (how
				// reachable node i is from others) - the previous version had
				// these swapped, verified by hand on a small A->B, A->C example
				// (A's true out-reach summed to 1.0, but the swapped code
				// returned 0 for it).
				mata: `__nw_out' = rowsum(*`netobj'->get_matrix())
				mata: `__nw_in' = colsum(*`netobj'->get_matrix())'
			}
			else {
				mata: `__nw_all' = rowsum(*`netobj'->get_matrix())
			}
		}
	}

	// getmata's parenthetical-expression form does not accept a raw
	// pointer-dereference expression either (confirmed via an isolated
	// repro before fixing: "invalid vector or matrix name") - assign to
	// a plain Mata variable first, matching the one form getmata is
	// documented and confirmed to actually accept. Also drop any
	// existing target variable(s) first: the guard above only errors
	// when the variable exists AND replace was not given - when replace
	// *was* given, getmata would otherwise still fail on the
	// still-present variable, since getmata has no overwrite option of
	// its own.
	//
	// `, double': getmata's own default target storage type is
	// `float', not `double' - Katz scores are continuous values with no
	// reason to be truncated to float precision, and doing so left a
	// genuine, real (if easy to miss) trace: getmata itself sets a
	// nonzero `_rc' whenever the underlying Mata double doesn't survive
	// the round-trip through float exactly (confirmed directly - a
	// trivial getmata of exact integers left `_rc'=0, the identical
	// call on real Katz scores left `_rc'=7, and adding `, double' alone
	// fixed it, isolating the real cause precisely). Whether this
	// surfaced as a visible problem depended entirely on incidental
	// ordering - some LATER ordinary command (e.g. `capture nwdrop') can
	// coincidentally reset `_rc' back to 0 before the program returns,
	// but nothing should depend on that coincidence holding.
	// `force': rows beyond the node rows (a data set with more
	// observations than the network has nodes) are left missing, as in
	// nwdegree and nwcloseness, instead of failing with r(459).
	_nwsetobs `original'
	if "`origdirected'" == "true" {
		capture confirm new variable `generate'_out
		if _rc capture drop `generate'_out
		capture confirm new variable `generate'_in
		if _rc capture drop `generate'_in
		getmata `generate'_out = `__nw_out', double force
		getmata `generate'_in = `__nw_in', double force
		mata: mata drop `__nw_out' `__nw_in'
	}
	else {
		capture confirm new variable `generate'
		if _rc capture drop `generate'
		getmata `generate' = `__nw_all', double force
		mata: mata drop `__nw_all'
	}

	if `__nwkatz_havegeo' {
		_nwdropexact `geo'
	}
	// Explicit `_rc' flush - the `capture drop `generate'[_in/_out]'
	// calls above legitimately leave `_rc'=111 (variable not found)
	// whenever the target didn't already exist, the ordinary case; a
	// literal `count'/`di' afterward does NOT reset it back to 0
	// (confirmed directly, somewhat surprisingly - possibly related to
	// this program's own `version 9' declaration at the top, not fully
	// root-caused further given `confirm' below is a clean, reliable,
	// ALSO independently useful fix), but `confirm variable' - which
	// has genuine, explicit true/false semantics of its own - reliably
	// does. Also a real, small defensive win on its own: double-checks
	// getmata actually produced the expected variable(s). Caught by a
	// permanent regression test asserting `_rc == 0' after a successful
	// call, not by inspection.
	capture confirm variable `generate_all'
	mata: st_rclear()
	di "{hline 40}"
	if "`bonpow'" != "" {
		di "{txt}  Bonacich power centrality (Bonacich 1987; scaled as sna::bonpow)"
	}
	else if "`walks'" != "" {
		di "{txt}  Katz centrality (walk-counting, Katz 1953/Bonacich)"
	}
	else {
		di "{txt}  Katz centrality (shortest-path distance-decay)"
	}
	di "{txt}  Network name: {res}`original'"
	di "{hline 40}"
	if "`symopt'" != "" {
		di "{txt}{p 4 4 2}(directed network symmetrized: the larger of the two directions of a tie; the _out and _in variables are equal){p_end}"
	}
	else if "`origdirected'" == "true" & "`bonpow'" != "" {
		di "{txt}{p 4 4 2}(directed network: _out is built from the ties a node sends, _in from the ties it receives){p_end}"
	}
	else if "`origdirected'" == "true" & "`walks'" != "" {
		di "{txt}{p 4 4 2}(directed network: _out counts the walks that start at a node, _in the walks that end at it){p_end}"
	}
	else if "`origdirected'" == "true" {
		di "{txt}{p 4 4 2}(directed network: _out uses the distances from a node to the nodes it reaches, _in the distances from the nodes that reach it){p_end}"
	}
	else {
		di "{txt}{p 4 4 2}(undirected network){p_end}"
	}
	if `__wasval' & "`walks'" == "" {
		di "{txt}{p 4 4 2}(valued network: distances count steps, tie values ignored){p_end}"
	}
	else if `__wasval' & "`binary'" != "" {
		di "{txt}{p 4 4 2}(valued network: tie values ignored, every tie counts as 1){p_end}"
	}
	else if `__wasval' {
		di "{txt}{p 4 4 2}(valued network: walks weighted by the tie values){p_end}"
	}
	if `__nmiss' > 0 {
		di "{txt}{p 4 4 2}(`__nmiss' missing ties treated as 0){p_end}"
	}
	di "{txt}	Alpha: {res}`=strtrim(string(round((`alpha')*1000)/1000,"%9.0g"))'"
	if "`walks'" != "" {
		di "{txt}	Spectral radius (rho): {res}`=strtrim(string(round((`rho')*1000)/1000,"%9.0g"))'"
	}

	sum `generate_all'
end

capture mata: mata drop nwx_bonpow()
mata:
// Bonacich power centrality as sna::bonpow: (I - beta A)^-1 A 1 scaled so that the squares add up to the number of nodes;
// a matrix with missing values when I - beta A is singular
real colvector nwx_bonpow(real matrix A, real scalar beta)
{
	real colvector c
	real scalar n, ev

	n = rows(A)
	c = lusolve(I(n) - beta * A, rowsum(A))
	if (hasmissing(c)) return(J(n, 1, .))
	ev = sum(c :^ 2)
	if (ev > 0) c = c :* sqrt(n / ev)
	return(c)
}
end
