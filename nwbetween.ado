
capture program drop nwbetween
program nwbetween
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwbetween_main `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwbetween_main
program _nwbetween_main
	syntax [anything(name=netname)], [replace GENerate(string) SYMmetrize nosym standardize silent weighted BINary alpha(real 1) force TWOmode ONEmode Type(string) CUToff(integer 0) EDGE(string) GROUP(varname)]
	_nwreservedvar `generate'
	// group(): the betweenness of sets of nodes (Everett and Borgatti 1999), one row of r(table) per value of the variable
	if "`group'" != "" {
		if "`generate'`binary'`weighted'`twomode'`onemode'`type'`edge'`standardize'`replace'" != "" | `cutoff' != 0 | `alpha' != 1 {
			di "{err}{p 0 0 2}nwbetween: {bf:group()} can only be combined with {bf:symmetrize}, {bf:silent} and {bf:force}.{p_end}"
			exit 198
		}
		_nwgroupcent `netname', cmd(nwbetween) measure(betweenness) group(`group') `symmetrize' `silent' `force'
		exit
	}

	// This command's own doc has always described netlist (multi-network)
	// behavior ("In case, betweenness centrality is calculated for z
	// networks at the same time... the command generates the variables
	// varname_z, one for each network"), but the code never actually
	// implemented it: _nwsyntax was called with no max() override (so
	// it defaulted to exactly one network), and "local k = 1" /
	// "local generate_all """ were vestigial scaffolding from an
	// abandoned attempt, referenced nowhere else in the body. Finished
	// rather than just documented as unsupported, matching the same
	// fix already made to nwdegree (NWCOMMANDS_COMMAND_STYLE.md's own
	// canonical netlist example). Single-network calls are unaffected:
	// default output variable names have no suffix, exactly as before.
	//
	// Separately, the pre-existing "already exists" guard was dead
	// code: "capture drop `generate'*" unconditionally deleted any
	// matching variable *before* the confirm check ran, so the check
	// could never fire, and there was no actual "replace" option in
	// syntax despite the error text telling users to pass one - the
	// command always silently overwrote existing variables regardless.
	// Fixed by adding a real replace option and making the guard gate
	// the drop, matching the working convention used elsewhere in this
	// package (e.g. nwdegree, nwkatz).
	// `nosym' (the default since the measure follows the direction of ties; accepted so that old scripts run) stores
	// "nosym" in the local `sym'; `symmetrize' (abbreviation sym) asks for the symmetrised network
	local __nosym = ("`sym'" != "")
	local __sym = ("`symmetrize'" != "")
	if `__nosym' & `__sym' {
		di "{err}Options {bf:sym} and {bf:nosym} cannot be combined."
		exit 198
	}
	_nwsyntax `netname', max(9999)
	local totalnetworks = `networks'
	if "`binary'" != "" & "`weighted'" != "" {
		di "{err}Options {bf:binary} and {bf:weighted} cannot be combined."
		exit 198
	}

	// generate() is required (suite-wide generate()-required style
	// decision, 2026-09-05): nwbetween's whole purpose is producing this
	// variable, so - matching Stata's own egen/predict convention -
	// there is no default name to silently fall back to; a hidden
	// default is exactly how an existing variable gets unexpectedly
	// clobbered.
	// edge(): the betweenness of the ties, as a network
	if "`edge'" != "" {
		if "`generate'" != "" | "`type'" != "" | "`standardize'`weighted'`twomode'`onemode'" != "" {
			di "{err}Option {bf:edge()} cannot be combined with {bf:generate()}, {bf:type()}, {bf:standardize}, {bf:weighted}, {bf:twomode} or {bf:onemode}."
			exit 198
		}
		nwbetween_edge `netname', edge(`edge') `replace' `symmetrize' `binary' cutoff(`cutoff') `silent'
		exit
	}
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	if "`twomode'" != "" & "`onemode'" != "" {
		di "{err}Options {bf:twomode} and {bf:onemode} cannot be combined."
		exit 198
	}
	// type(): betweenness (the default), or the other two path-counting centralities, stress and load
	if "`type'" == "" local type "betweenness"
	local type = lower("`type'")
	local __kind = 1
	if "`type'" == "stress" local __kind = 2
	if "`type'" == "load" local __kind = 3
	if !inlist("`type'", "betweenness", "stress", "load") {
		di "{err}type() must be {bf:betweenness}, {bf:stress} or {bf:load}."
		exit 198
	}
	if `cutoff' < 0 {
		di "{err}Option {bf:cutoff()} must be 0 (no limit) or a positive number of steps."
		exit 198
	}
	if `cutoff' > 0 & (`__kind' > 1 | "`weighted'" != "" | "`twomode'`onemode'" != "") {
		di "{err}Option {bf:cutoff()} belongs to type(betweenness) on shortest paths counted in steps; it cannot be combined with {bf:type(stress)}, {bf:type(load)}, {bf:weighted}, {bf:twomode} or {bf:onemode}."
		exit 198
	}
	// cutoff(): refused before anything is written (with edge() nwbetween_edge checks its one network itself)
	if `cutoff' > 0 & "`edge'" == "" {
		local __allnets "`netname'"
		foreach __n of local __allnets {
			_nwsyntax `__n'
			if "`valued'" == "true" & "`binary'" == "" {
				di "{err}{p 0 0 2}Option {bf:cutoff()} counts steps: on a valued network add {bf:binary}.{p_end}"
				exit 198
			}
		}
		mata: st_local("__ok", strofreal(nwb1_ok()))
		if !`__ok' {
			di as err "{p 0 0 2}Option {bf:cutoff()} needs the native plugin of the current version, which this platform does not have.{p_end}"
			exit 198
		}
		local netname "`__allnets'"
	}
	if `__kind' > 1 & "`standardize'`weighted'`twomode'`onemode'" != "" {
		di "{err}With type(`type') the options {bf:standardize}, {bf:weighted}, {bf:twomode} and {bf:onemode} do not apply."
		exit 198
	}

	qui foreach netname_temp in `netname' {
		_nwsyntax `netname_temp'
		_nwmissnote `netname_temp', quiet
		local __nmiss = r(nmissing)
		if `__kind' > 1 {
			_nw2guard `netname_temp', cmd(nwbetween)
			_nwsyntax `netname_temp'
		}
		if "`twomode'" != "" & "`is2mode'" != "true" {
			noi di "{err}Option {bf:twomode} needs a two-mode network; `netname_temp' is one-mode."
			exit 198
		}
		// tie values: shortest paths with step cost 1/value^alpha on a valued network (weighted is redundant there);
		// binary ignores the values
		local __wtd = ("`weighted'" != "" | ("`valued'" == "true" & "`binary'" == ""))
		if `__kind' == 1 {
			_nwtimeguard, command(nwbetween) nodes(`nodes') model(bfs) netobj(`netobj') rate(`=cond(`__wtd', 7e7, 2.2e8 / max(1, (`nodes' / 20000)^.45))') threads(`=max(1, c(processors))') alternative(Betweenness needs one shortest-path search from every node. Compute it for a part of the network (nwsubset), or use nwdegree, nwpagerank or nwevcent, which scale to millions of ties.) `force'
		}
		else {
			// stress and load run in Mata (about 3 and 2 million tie visits per second)
			local __srate = cond(`__kind' == 2, 3e6, 2e6)
			mata: st_local("__nat", strofreal(nwb1_ok()))
			if `__nat' local __srate 2.2e8
			_nwtimeguard, command(nwbetween) nodes(`nodes') model(bfs) netobj(`netobj') rate(`__srate') alternative(Stress and load need one shortest-path search from every node. Compute it for a part of the network (nwsubset), or use nwdegree, nwpagerank or nwevcent, which scale to millions of ties.) `force'
		}
		local oldnetname `netname_temp'

		local netgenerate "`generate'"
		if `totalnetworks' > 1 {
			local netgenerate "`netgenerate'_`netname_temp'"
		}

		// BUGFIX: nwbetween never synced the active dataset to the
		// target network before st_store()-ing into it below, unlike
		// every sibling command in this group (nwcloseness/nwdegree/
		// nwevcent all call `_nwsetobs'/`_nwdatasync' first) - a fresh
		// or differently-sized dataset (e.g. right after `clear', or
		// after working with a different network) crashed with a raw
		// "argument out of range" (r3300) the instant st_store() tried
		// to write into row `nodes' of a dataset with fewer rows than
		// that. Confirmed directly via an adversarial-input probe: a
		// bare `clear' followed immediately by `nwbetween' on any
		// network reproduced this every time.
		_nwsetobs `netname_temp'
		tempvar included
		_nwdatasync `netname_temp', generate(`included')

		capture confirm variable `netgenerate', exact
		if _rc == 0 & "`replace'" == "" {
			noi di "{err}Variable {bf:`netgenerate'} already exists; use {bf:replace} or {bf:generate()}"
			exit 110
		}
		capture confirm new variable `netgenerate'
		if _rc capture drop `netgenerate'
		generate double `netgenerate' = .

		if `__kind' > 1 {
			// stress (sna::stresscent) and load (sna::loadcent): shortest paths without tie values; a directed network follows
			// the direction of the ties unless sym is given
			local __wasdir = ("`directed'" == "true")
			local __symdo = (`__sym' & `__wasdir')
			// native kernel 65 (plugin generation 17 or later) on the stored ties; an older plugin keeps the Mata code
			mata: __nw_sl = nwb1_btw(`netobj', `__kind' - 1, `__wasdir', `__symdo', `cutoff')
			mata: st_local("__fast", strofreal(rows(__nw_sl) == `nodes'))
			if !`__fast' {
				if `cutoff' > 0 {
					mata: mata drop __nw_sl
					di as err "{p 0 0 2}Option {bf:cutoff()} needs the native plugin of the current version, which this platform does not have.{p_end}"
					exit 198
				}
				mata: __nw_sl = nwx_stressload(`netobj', `__kind', `__wasdir', `__symdo')
			}
			mata: st_store((1::`nodes'), "`netgenerate'", __nw_sl)
			mata: mata drop __nw_sl
			label variable `netgenerate' "`=proper("`type'")' centrality (`netname_temp')"
			nwcurrent `oldnetname'
			mata: st_rclear()
			noi di "{hline 40}"
			noi di "{txt}  Network name: {res}`netname_temp'"
			noi di "{hline 40}"
			noi di "{txt}    `=proper("`type'")' centrality"
			if `__symdo' {
				noi di "{txt}{p 4 4 2}(directed network symmetrized: the larger of the two directions of a tie){p_end}"
			}
			else if `__wasdir' {
				noi di "{txt}{p 4 4 2}(directed network: shortest paths follow the direction of the ties){p_end}"
			}
			else {
				noi di "{txt}{p 4 4 2}(undirected network){p_end}"
			}
			if "`valued'" == "true" {
				noi di "{txt}{p 4 4 2}(valued network: shortest paths are numbers of steps, tie values ignored){p_end}"
			}
			if `__nmiss' > 0 {
				noi di "{txt}{p 4 4 2}(`__nmiss' missing ties treated as 0){p_end}"
			}
			if "`silent'" == "" {
				noi sum `netgenerate'
			}
			continue
		}

		// a directed network is analysed as it is (shortest paths follow the direction of the ties); sym asks for the
		// larger of the two directions of each tie first. An undirected network needs no copy.
		local __wasdir = ("`directed'" == "true")
		local __symdo = (`__sym' & `__wasdir')
		if `__symdo' {
			tempname __symnet
			nwsym `netname_temp', generate(`__symnet')
			_nwsyntax
		}

		if `__wtd' {
			// weighted (Dijkstra-based) betweenness has no native
			// backend yet - a documented follow-on, see
			// docs/NATIVE_GRAPH_LIBRARIES.md.
			// native Brandes/Dijkstra (plugin generation 10 or later) on the stored ties; an older plugin or a failure
			// leaves the Mata routine (a dense n x n work space per source, hopeless beyond a few hundred nodes)
			mata: __nw_bw = nw2_fastbtw(`netobj', `alpha')
			mata: st_local("__fast", strofreal(rows(__nw_bw) == `nodes'))
			if `__fast' {
				mata: st_store((1::`nodes'),"`netgenerate'", __nw_bw)
			}
			else {
				mata: st_store((1::`nodes'),"`netgenerate'", `netobj'->calculate_betweenness_weighted(`alpha'))
			}
			mata: mata drop __nw_bw
		}
		else {
			// NativeGraphAvailable() (unw_core.do) transparently falls
			// back to the Mata implementation on any platform without a
			// compiled nwgraph.plugin/nwgraph_unix.plugin (currently:
			// everywhere except macOS) - see docs/NATIVE_GRAPH_LIBRARIES.md
			// and native/nwgraph.c's own header for the full account.
			if `cutoff' > 0 {
				// only shortest paths of at most cutoff() steps count (igraph betweenness(cutoff=)); native kernel 65
				mata: __nw_bw = nwb1_btw(`netobj', 0, ("`directed'" == "true"), 0, `cutoff')
				mata: st_local("__fast", strofreal(rows(__nw_bw) == `nodes'))
				if !`__fast' {
					mata: mata drop __nw_bw
					di as err "{p 0 0 2}Option {bf:cutoff()} needs the native plugin of the current version, which this platform does not have.{p_end}"
					exit 198
				}
				mata: st_store((1::`nodes'),"`netgenerate'", __nw_bw)
				mata: mata drop __nw_bw
			}
			else {
				mata: st_store((1::`nodes'),"`netgenerate'", NativeGraphAvailable() ? `netobj'->calculate_betweenness_native() : `netobj'->calculate_betweenness())
			}
		}

		// a two-mode network gets the standardisation of Borgatti and Everett (1997) by default; onemode gives the one-mode betweenness
		// (with standardize as for any graph); twomode (the earlier way to ask for it) is accepted as a synonym
		local __tm = ("`twomode'" != "" | ("`is2mode'" == "true" & "`onemode'" == ""))
		// Freeman's centralisation is computed from the raw scores
		tempvar __rawbtw
		qui gen double `__rawbtw' = `netgenerate'
		if `__tm' {
			// Borgatti and Everett (1997): the largest possible betweenness of a node of a mode with n nodes, the other
			// mode having m nodes (a node that lies on every path between the other nodes of its mode): with
			// s = floor((n - 1) / m) and t = n - 1 - s m, (m^2 (s+1)^2 + m (s+1) (2t - s - 1) - t (2s - t + 3)) / 2
			mata: __md = strtoreal(`netobj'->get_modes())'; __n1 = sum(__md :== 1); __n2 = sum(__md :== 2); st_store((1::`nodes'), "`netgenerate'", st_data((1::`nodes'), "`netgenerate'") :/ ((__md :== 1) :* nw_be_maxbetween(__n1, __n2) :+ (__md :== 2) :* nw_be_maxbetween(__n2, __n1)))
			mata: mata drop __md __n1 __n2
		}
		else if "`standardize'" != "" {
			if "`directed'" == "true" {
				qui replace `netgenerate'  = `netgenerate'  / ((`nodes' - 1) * (`nodes' - 2))
			}
			else {
				qui replace `netgenerate'   = `netgenerate' / ((`nodes' - 1) * (`nodes' - 2) / 2)
			}
		}

		if `__symdo' {
			nwdrop `__symnet'
		}
		nwcurrent `oldnetname'

		mata: st_rclear()

		noi di "{hline 40}"
		noi di "{txt}  Network name: {res}`netname_temp'"
		noi di "{hline 40}"
		noi di "{txt}    Betweenness centrality"
		if `__symdo' {
			noi di "{txt}{p 4 4 2}(directed network symmetrized: the larger of the two directions of a tie){p_end}"
		}
		else if `__wasdir' {
			noi di "{txt}{p 4 4 2}(directed network: shortest paths follow the direction of the ties){p_end}"
		}
		else {
			noi di "{txt}{p 4 4 2}(undirected network){p_end}"
		}
		if `__nmiss' > 0 {
			noi di "{txt}{p 4 4 2}(`__nmiss' missing ties treated as 0){p_end}"
		}
		if `__wtd' {
			noi di "{txt}{p 4 4 2}(shortest paths weighted by tie values: step cost 1/value^alpha, alpha = `alpha'){p_end}"
		}
		if `__tm' {
			noi di "{txt}{p 4 4 2}(standardized by the largest possible value in a two-mode network, Borgatti and Everett 1997){p_end}"
		}
		else if "`standardize'" != "" {
			noi di "{txt}    (standardized)"
		}
		if "`silent'" == "" {
			noi sum `netgenerate'
		}
		// Freeman's betweenness centralisation: sum(max - b_i) divided by
		// its maximum, (n-1)^2 (n-2) for raw directed scores (ordered
		// pairs) and (n-1)^2 (n-2) / 2 for raw undirected scores
		// (unordered pairs). `directed' describes the network that was
		// actually analysed (the symmetrised copy with sym).
		// The centralisation is taken from the raw scores, so undo
		// standardize if it was requested.
		local bwdiv = 1
		if "`directed'" != "true" local bwdiv = 2
		// __rawbtw holds the raw scores whatever standardisation was applied to the stored variable
		local bwscale = 1
		mata: st_numscalar("r(bw_central)", sum(J(`nodes',1,max(st_data((1::`nodes'), "`__rawbtw'"))) :- st_data((1::`nodes'), "`__rawbtw'")) * `bwscale' / ((`nodes' - 2) * (`nodes' - 1) * (`nodes' - 1) / `bwdiv'))
	}
end

// The betweenness of the ties (Brandes 2001; igraph edge_betweenness): for every tie the number of shortest paths that run along it,
// each path weighted by the share of the shortest paths between its ends; a tie of an undirected network (or of a symmetrized one)
// counts the paths of both ends once. The result is a network with the ties of the source and these values.
capture program drop nwbetween_edge
program nwbetween_edge
	syntax [anything(name=netname)], edge(string) [replace SYMmetrize BINary CUToff(integer 0) silent]
	_nwsyntax `netname', max(1)
	local __src `netname'
	local __wasdir = ("`directed'" == "true")
	if `cutoff' < 0 {
		di "{err}Option {bf:cutoff()} must be 0 (no limit) or a positive number of steps."
		exit 198
	}
	if "`valued'" == "true" & "`binary'" == "" {
		di "{err}{p 0 0 2}{bf:edge()} counts shortest paths in steps: on a valued network add {bf:binary}.{p_end}"
		exit 198
	}
	if "`is2mode'" == "true" {
		di "{err}{p 0 0 2}{bf:edge()} needs a one-mode network; project the two-mode network first (nw2project).{p_end}"
		exit 6088
	}
	_nwtargetcheck `edge', source(`__src') given(1) `replace'
	_nwexists `edge'
	if `__nwexists' & "`replace'" == "" {
		di "{err}Network {bf:`edge'} already exists; specify option {bf:replace} or a different name."
		exit 483
	}
	_nwdropexact `edge'
	nwduplicate `__src', name(`edge')
	_nwsyntax `edge'
	local __sym = ("`symmetrize'" != "" & `__wasdir')
	mata: nwb1_edgebtw(`netobj', `__wasdir', `__sym', `cutoff')
	if `__wasdir' & `__sym' {
		nwsym `edge', mode(max)
	}
	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__src'"
		di "{hline 40}"
		di "{txt}    Edge betweenness stored in the network {res}`edge'"
		if `__sym' {
			di "{txt}{p 4 4 2}(directed network symmetrized: the larger of the two directions of a tie){p_end}"
		}
		else if `__wasdir' {
			di "{txt}{p 4 4 2}(directed network: shortest paths follow the direction of the ties){p_end}"
		}
		else {
			di "{txt}{p 4 4 2}(undirected network){p_end}"
		}
		if `cutoff' > 0 di "{txt}{p 4 4 2}(only shortest paths of at most `cutoff' steps){p_end}"
	}
	nwcurrent `__src'
end


capture mata: mata drop nwb1_edgebtw()
capture mata: mata drop nwb1_ok()
capture mata: mata drop nwb1_btw()
mata:
// true when the plugin of this platform has kernel 65 (generation 17 or later) and the fast kernels are not switched off
real scalar nwb1_ok()
{
	if (st_global("NW_NOFASTKERNELS") != "") return(0)
	return(nwg_comb_version() >= 17)
}

// Native betweenness (kind 0), stress (kind 1) or load (kind 2) from the stored ties, kernel 65: n x 1, or a 0 x 1 vector when the
// kernel is not available. Ties of value 0 or missing and self-loops are not followed; tie values are ignored. A directed
// network follows the direction of the ties unless sym is 1 (the larger of the two directions); an undirected network's
// ties are stored in both directions. cutoff = longest path in steps that counts (0 = no limit).
real colvector nwb1_btw(pointer(class nw_def scalar) scalar p, real scalar kind, real scalar directed, real scalar sym, real scalar cutoff)
{
	real matrix el, arcs, r
	real rowvector aux
	real scalar n, st

	if (!nwb1_ok()) return(J(0, 1, .))
	n = p->get_nodes()
	el = p->edgelist()
	if (rows(el) == 0) return(J(n, 1, 0) :+ (kind == 2))
	el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :!= 0) :& (el[., 3] :< .))
	if (rows(el) == 0) return(J(n, 1, 0) :+ (kind == 2))
	arcs = el[., (1, 2)]
	if (!directed | sym) arcs = arcs \ arcs[., (2, 1)]
	arcs = uniqrows(arcs)
	r = nwg_comb(65, n, arcs, J(0, 1, .), (kind, directed & !sym, cutoff, 0), aux, st)
	if (st != 0 | rows(r) != n | cols(r) != 1) return(J(0, 1, .))
	return(r)
}
end

capture mata: mata drop nw2_fastbtw()
mata:
// Edge betweenness from kernel 65 written as the ties of the network p (self-loops and ties of value 0 are dropped)
void nwb1_edgebtw(pointer(class nw_def scalar) scalar p, real scalar directed, real scalar sym, real scalar cutoff)
{
	real matrix el, arcs, r, M, T
	real rowvector aux
	real colvector v, o, k2
	real scalar n, st, m, k

	if (!nwb1_ok()) {
		errprintf("{p 0 2 2}nwbetween, edge(): needs the native plugin of the current version, which this platform does not have.{p_end}\n")
		exit(198)
	}
	n = p->get_nodes()
	el = p->edgelist()
	if (rows(el) > 0) el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :!= 0))
	if (rows(el) == 0) {
		T = J(0, 3, 0)
	}
	else {
		arcs = el[., (1, 2)]
		if (!directed | sym) arcs = arcs \ arcs[., (2, 1)]
		arcs = uniqrows(arcs)
		r = nwg_comb(65, n, arcs, J(0, 1, .), (0, 0, cutoff, 1), aux, st)
		if (st != 0 | rows(r) != rows(arcs) | cols(r) != 1) nwg_fail(st, "nwbetween")
		v = r[., 1]
		if (!directed | sym) {
			// both arcs of a tie: sorted by (smaller, larger) the two arcs of a tie are neighbours; the tie gets the mean of the two
			k2 = rowmin(arcs) :* (n + 1) :+ rowmax(arcs)
			o = order((k2, arcs[., 1]), (1, 2))
			m = rows(arcs)
			for (k = 1; k < m; k = k + 2) {
				v[o[k]] = (v[o[k]] + v[o[k + 1]]) / 2
				v[o[k + 1]] = v[o[k]]
			}
		}
		T = (arcs, v)
	}
	if (nw_ties_only(p)) nw_set_ties(p, T)
	else {
		M = J(n, n, 0)
		for (k = 1; k <= rows(T); k++) M[T[k, 1], T[k, 2]] = T[k, 3]
		p->set_edge(M)
	}
}

// Native weighted betweenness (kernel 47 of the nwgraph plugin); a 0 x 1 vector when the kernel is not available
real colvector nw2_fastbtw(pointer(class nw_def scalar) scalar p, real scalar alpha)
{
	real rowvector aux
	real scalar st
	real matrix r

	if (st_global("NW_NOFASTKERNELS") != "") return(J(0, 1, .))
	if (nwg_comb_version() < 10) return(J(0, 1, .))
	r = nwg_comb(47, p->get_nodes(), p->edgelist(), J(0, 1, .), (alpha, p->isdirect, max((1, st_numscalar("c(processors)")))), aux, st)
	if (st != 0 | rows(r) != p->get_nodes() | cols(r) != 1) return(J(0, 1, .))
	return(r)
}
end

capture mata: mata drop nwx_stressload()
mata:
// Stress (kind 2, sna::stresscent: the number of shortest paths through the node as an intermediate; ordered pairs for a
// directed network, unordered pairs for an undirected one) and load (kind 3, sna::loadcent: Goh et al. 2001 packet load,
// counting all ordered pairs and the endpoints, every reached node holding one packet of its own). Breadth-first search
// from every node (stress) or to every node (load); tie values are ignored. sym takes the larger of the two directions of a tie.
real colvector nwx_stressload(pointer(class nw_def scalar) scalar p, real scalar kind, real scalar directed, real scalar sym)
{
	real matrix el, tmp
	real colvector eu, ev, ew, keep, rp, rrp, rci, res, dist, sig, qu, cc, o
	real scalar n, m, s, h, tl, u, k, v, w, e, npred, q

	n = p->get_nodes()
	el = p->edgelist()
	if (rows(el) == 0) return(J(n, 1, 0) :+ (kind == 3))
	eu = el[., 1]; ev = el[., 2]; ew = el[., 3]
	keep = selectindex((eu :!= ev) :& (ew :!= 0) :& (ew :< .))
	if (rows(keep) == 0) return(J(n, 1, 0) :+ (kind == 3))
	eu = eu[keep]; ev = ev[keep]; ew = ew[keep]
	if (!directed | sym) {
		tmp = (eu, ev, ew) \ (ev, eu, ew)
		tmp = sort(tmp, (1, 2, -3))
		keep = J(rows(tmp), 1, 1)
		if (rows(tmp) > 1) keep[|2 \ rows(tmp)|] = (tmp[|2, 1 \ rows(tmp), 1|] :!= tmp[|1, 1 \ rows(tmp) - 1, 1|]) :| (tmp[|2, 2 \ rows(tmp), 2|] :!= tmp[|1, 2 \ rows(tmp) - 1, 2|])
		tmp = tmp[selectindex(keep), .]
		eu = tmp[., 1]; ev = tmp[., 2]
	}
	m = rows(eu)
	tmp = sort((eu, ev), (1, 2))
	eu = tmp[., 1]; ev = tmp[., 2]
	rp = J(n + 1, 1, 0)
	for (k = 1; k <= m; k++) rp[eu[k] + 1] = rp[eu[k] + 1] + 1
	for (k = 1; k <= n; k++) rp[k + 1] = rp[k + 1] + rp[k]
	// reverse CSR (tails of arcs into each node), needed by load
	rrp = J(n + 1, 1, 0)
	rci = J(m, 1, 0)
	if (kind == 3) {
		for (k = 1; k <= m; k++) rrp[ev[k] + 1] = rrp[ev[k] + 1] + 1
		for (k = 1; k <= n; k++) rrp[k + 1] = rrp[k + 1] + rrp[k]
		o = rrp[|1 \ n|]
		for (k = 1; k <= m; k++) {
			o[ev[k]] = o[ev[k]] + 1
			rci[o[ev[k]]] = eu[k]
		}
	}
	res = J(n, 1, 0)
	dist = J(n, 1, .)
	sig = J(n, 1, 0)
	qu = J(n, 1, 0)
	cc = J(n, 1, 0)
	for (s = 1; s <= n; s++) {
		dist[.] = J(n, 1, .)
		dist[s] = 0
		sig[.] = J(n, 1, 0)
		sig[s] = 1
		h = 1; tl = 1; qu[1] = s
		if (kind == 3) {
			// load: s is the target. Breadth-first search along the reversed ties gives the distance of every node TO s; a packet that
			// is sent by a node and goes to s is divided in equal shares among the successors that are one step closer to s
			// (Goh et al. 2001, as sna::loadcent), which does not depend on where the packet started
			while (h <= tl) {
				u = qu[h]; h++
				for (e = rrp[u] + 1; e <= rrp[u + 1]; e++) {
					v = rci[e]
					if (dist[v] >= .) {
						dist[v] = dist[u] + 1
						qu[++tl] = v
					}
				}
			}
			cc[.] = J(n, 1, 0)
			for (k = tl; k >= 1; k--) {
				u = qu[k]
				cc[u] = cc[u] + 1
				res[u] = res[u] + cc[u]
				if (u == s) continue
				npred = 0
				for (e = rp[u] + 1; e <= rp[u + 1]; e++) {
					if (dist[ev[e]] == dist[u] - 1) npred++
				}
				for (e = rp[u] + 1; e <= rp[u + 1]; e++) {
					q = ev[e]
					if (dist[q] == dist[u] - 1) cc[q] = cc[q] + cc[u] / npred
				}
			}
			continue
		}
		while (h <= tl) {
			u = qu[h]; h++
			for (e = rp[u] + 1; e <= rp[u + 1]; e++) {
				v = ev[e]
				if (dist[v] >= .) {
					dist[v] = dist[u] + 1
					sig[v] = sig[u]
					qu[++tl] = v
				}
				else if (dist[v] == dist[u] + 1) sig[v] = sig[v] + sig[u]
			}
		}
		cc[.] = J(n, 1, 0)
		// c(u): number of shortest-path continuations from u to nodes beyond it; the paths from s through u: sig(u) c(u)
		for (k = tl; k >= 1; k--) {
			u = qu[k]
			for (e = rp[u] + 1; e <= rp[u + 1]; e++) {
				w = ev[e]
				if (dist[w] == dist[u] + 1) cc[u] = cc[u] + 1 + cc[w]
			}
			if (u != s) res[u] = res[u] + sig[u] * cc[u]
		}
	}
	// an undirected network counts every pair twice in the ordered-pair sums of stress
	if (kind == 2 & (!directed | sym)) res = res :/ 2
	return(res)
}
end
