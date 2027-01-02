
capture program drop nwcomponents
program nwcomponents
	// r(varnames) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwcomponents_main `0'
	_nwnodestats `=_rc' "`__nwtop'" nostats
end

capture program drop _nwcomponents_main
program _nwcomponents_main, rclass
	version 9
	// countonly (used by nwtseries): r(components) and r(largest) only; the matrix r(comp_sizeid) has one row per component, and
	// Stata matrices with thousands of rows are slow to build and to return
	syntax [anything(name=netname)][, lgc GENerate(string) replace silent listall WEAK CUTPoints(string) COUNTonly]
	set more off

	_nwsyntax `netname', max(9999)

	// generate() is required (suite-wide generate()-required style
	// decision, 2026-09-05): nwcomponents' whole purpose is producing
	// this variable, so - matching Stata's own egen/predict convention -
	// there is no default name to silently fall back to. Checked once
	// here rather than inside the netlist loop below, since that loop
	// reassigns `generate' in place on its first iteration - checking
	// inside it would only ever catch an omitted generate() on network 1.
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}

	if `networks' > 1 {
		local k = 1
	}
	if "`cutpoints'" != "" {
		capture confirm name `cutpoints'
		if _rc {
			di "{err}Option {bf:cutpoints()} needs a valid variable name."
			exit 198
		}
	}
	
	local __vnquiet = cond(c(noisily) == 0 | "`silent'" != "", "quiet", "")
	local __vndone 0
	qui foreach netname_temp in `netname' {
		nwname `netname_temp'
		local nodes = r(nodes)

		// Checks the exact suffixed name this iteration is about to
		// create, not the bare stem - Stata's own variable-name
		// abbreviation would otherwise let `confirm variable
		// _component' match an already-existing `_component1' on a
		// later netlist iteration, falsely blocking that iteration
		// even though its own target name is still free. Found while
		// building nwconcor.ado's netlist support (same underlying
		// bug in the same copy-pasted pattern - see its own certified
		// row).
		capture confirm variable `generate'`k', exact
		if _rc == 0 & "`replace'" == "" {
			noi di "{err}Variable {bf:`generate'`k'} already exists; specify {bf:replace}"
			exit 110
		}
		
		capture confirm new variable `generate'`k'
		if _rc capture drop `generate'`k'
		gen `generate'`k' = .
		mata: st_rclear()
		qui if _N < `nodes' {
			set obs `nodes'
		}
		// align row i of the data set with node i of this network before the
		// positional st_store() below (a data set that was sorted or reordered, or
		// synced to another network such as a two-mode projection, would otherwise
		// receive the values on the wrong rows)
		_nwsyncrows `netname_temp'
		mata: st_rclear()
		_nwsyntax `netname_temp'
		if `__vndone' == 0 {
			_nwvaluednote `netname_temp', `__vnquiet'
			if r(shown) == 1 {
				noi di `"`r(msg)'"'
				local __vndone 1
			}
		}
		// a directed network is analysed as it is: strongly connected components (mutual reachability along the
		// direction of the ties; igraph::components(mode = "strong"), sna::component.dist(connected = "strong")).
		// Option weak ignores the direction of the ties (weakly connected components).
		local __dirdo = ("`directed'" == "true" & "`weak'" == "")
		if `__dirdo' {
			mata: st_store((1::`nodes'),"`generate'`k'", nw_strongcomp(`netobj'))
		}
		else {
			mata: st_store((1::`nodes'),"`generate'`k'", `netobj'->calculate_components())
		}
		local __wasdir = ("`directed'" == "true")
		_nwmissnote `netname_temp', quiet
		local __nmiss = r(nmissing)

		// Stata's tabulate stops at 1,000 distinct values (r(134)) and a matrix row-name list of thousands of
		// tokens blows the command-line limit, so a network with more components than that (any sparse network of
		// a few thousand nodes) made this command fail after the components had been found: the sizes are now
		// counted in Mata and the row names set through the matrix API.
		mata: __nwcc_vals = st_data((1::`nodes'), "`generate'`k'")
		mata: __nwcc_sorted = sort(__nwcc_vals, 1)
		mata: __nwcc_info = panelsetup(__nwcc_sorted, 1)
		mata: __nwcomponents_comp_number = rows(__nwcc_info)
		mata: __nwcomponents_comp_id = __nwcc_sorted[__nwcc_info[.,1]]
		mata: __nwcomponents_comp_size = __nwcc_info[.,2] :- __nwcc_info[.,1] :+ 1
		mata: __nwcomponents_comp_share = __nwcomponents_comp_size :/ (sum(__nwcomponents_comp_size))
		mata: __nwcomponents_comp_sizeid = J(__nwcomponents_comp_number, 3, 0)
		mata: __nwcomponents_comp_sizeid[.,1] = __nwcomponents_comp_size
		mata: __nwcomponents_comp_sizeid[.,2] = __nwcomponents_comp_id
		mata: __nwcomponents_comp_sizeid[.,3] = __nwcomponents_comp_share
		mata: __nwcomponents_comp_sizeid = sort(__nwcomponents_comp_sizeid, (-1, 2))
		tempname __nwcc_m __nwcc_n
		mata: st_numscalar("`__nwcc_n'", __nwcomponents_comp_number)
		if "`countonly'" == "" mata: st_matrix("`__nwcc_m'", __nwcomponents_comp_sizeid)
		// the (first) largest component, for the lgc option
		mata: st_numscalar("__nwcc_lgc", __nwcomponents_comp_id[selectindex(__nwcomponents_comp_size :== max(__nwcomponents_comp_size))[1]])

		if "`countonly'" == "" matrix colnames `__nwcc_m' = size compid share
		else {
			mata: st_local("__nwcc_largest", strofreal(__nwcomponents_comp_sizeid[1, 1], "%18.0g"))
			return scalar largest = `__nwcc_largest'
		}

		return scalar components = `__nwcc_n'
		return local connected = cond(`__dirdo', "strong", cond("`directed'" == "true", "weak", "undirected"))
		local lcomp = `__nwcc_n'

		if "`countonly'" == "" {
			mata: __nwcc_stripe = J(__nwcomponents_comp_number, 2, "")
			mata: __nwcc_stripe[., 2] = "comp" :+ strofreal((1::__nwcomponents_comp_number))
			mata: st_matrixrowstripe("`__nwcc_m'", __nwcc_stripe)
			return matrix comp_sizeid = `__nwcc_m'
			mata: mata drop __nwcc_stripe
		}
		mata: mata drop __nwcomponents_comp_number __nwcomponents_comp_share __nwcomponents_comp_id __nwcomponents_comp_size __nwcomponents_comp_sizeid __nwcc_vals __nwcc_sorted __nwcc_info

		// Consistency (moderate-severity pass, cohesion_subgroups group):
		// every sibling command in this group (nwclique/nwkcomponents/
		// nwkcore/nwkplex/nwnclan/nwnclique/nwcohesion) already offers
		// `silent' to suppress this same per-network display; nwcomponents
		// was the only one that didn't.
		if "`silent'" == "" {
			noi di "{hline 40}"
			noi di "{txt}  Network name: {res}`netname_temp'"
			noi di "{txt}  Components: {res}`lcomp'"
			if `__dirdo' noi di "{txt}{p 4 4 2}(directed network: strongly connected components, nodes that reach each other along the direction of the ties){p_end}"
			else if `__wasdir' noi di "{txt}{p 4 4 2}(directed network: weakly connected components, the direction of the ties is ignored){p_end}"
			else noi di "{txt}{p 4 4 2}(undirected network){p_end}"
			if `__nmiss' > 0 noi di "{txt}{p 4 4 2}(`__nmiss' missing ties treated as 0){p_end}"
		}

		// cutpoints(): articulation points (cut vertices) and biconnected components of the network with its directions ignored
		// (Hopcroft and Tarjan 1973; igraph articulation_points(), biconnected_components())
		if "`cutpoints'" != "" {
			capture confirm variable `cutpoints'`k', exact
			if _rc == 0 & "`replace'" == "" {
				noi di "{err}Variable {bf:`cutpoints'`k'} already exists; specify {bf:replace}"
				exit 110
			}
			capture drop `cutpoints'`k'
			qui gen byte `cutpoints'`k' = .
			mata: nwcc_cutpoints(`netobj'->edgelist(), `nodes', "`cutpoints'`k'")
			qui count if `cutpoints'`k' == 1
			return scalar n_cutpoints = r(N)
			return scalar biconnected = scalar(__nwcc_nbic)
			if "`silent'" == "" {
				noi di "{txt}  Articulation points: {res}" r(N) "{txt}   Biconnected components (with at least one tie): {res}" scalar(__nwcc_nbic)
			}
			scalar drop __nwcc_nbic
		}

		qui if "`lgc'" != "" {
			local comps_lgc = scalar(__nwcc_lgc)
			replace `generate'`k' = 0 if `generate'`k' != `comps_lgc' & `generate'`k' != .
			replace `generate'`k' = 1 if `generate'`k' == `comps_lgc' & `generate'`k' != .	
		}
		if "`silent'" == "" {
			if `lcomp' <= 30 | (`lcomp' <= 1000 & "`listall'" != "") {
				noi tab `generate'`k'
			}
			else if `lcomp' <= 1000 {
				noi tab `generate'`k' if `generate'`k' <= 30
				noi di "{txt}{p 2 2 2}(first 30 of `lcomp' components shown; use {bf:listall} for the full table){p_end}"
			}
			else {
				local __where "sizes are in r(comp_sizeid)"
				if "`countonly'" != "" local __where "without {bf:countonly}, their sizes are in r(comp_sizeid)"
				noi di "{txt}{p 2 2 2}(the table of the `lcomp' components is not shown; `__where'){p_end}"
			}
			noi di " "
			noi di " "
		}
		local k = `=`k' + 1'
		
	}
	capture mata: mata drop __nwcomponents_*
	capture confirm number 0
end

capture mata: mata drop nw_strongcomp()
mata:
// strongly connected components of a directed network (iterative Tarjan); components are numbered in the order of
// their lowest node, as the weakly connected components are
real colvector nw_strongcomp(pointer(class nw_def scalar) scalar p)
{
	real scalar n, v, w, k, idx, ncomp, sp, cp, top, m
	real colvector index, low, onstk, comp, stk, cs, ptr, lab, rp, ci
	real matrix nb

	n = p->get_nodes()
	// out-neighbour lists (compressed rows)
	rp = J(n + 1, 1, 1)
	for (v = 1; v <= n; v++) rp[v + 1] = rp[v] + rows(p->neighbors(v))
	ci = J(rp[n + 1] - 1, 1, .)
	for (v = 1; v <= n; v++) {
		nb = p->neighbors(v)
		if (rows(nb) > 0) ci[|rp[v] \ rp[v + 1] - 1|] = nb[., 1]
	}
	index = J(n, 1, 0); low = J(n, 1, 0); onstk = J(n, 1, 0); comp = J(n, 1, 0)
	stk = J(n, 1, 0); cs = J(n, 1, 0); ptr = rp[1::n]
	idx = 0; ncomp = 0; sp = 0
	for (v = 1; v <= n; v++) {
		if (index[v] != 0) continue
		cp = 1; cs[1] = v
		idx = idx + 1; index[v] = idx; low[v] = idx; sp = sp + 1; stk[sp] = v; onstk[v] = 1
		while (cp > 0) {
			top = cs[cp]
			if (ptr[top] < rp[top + 1]) {
				w = ci[ptr[top]]; ptr[top] = ptr[top] + 1
				if (index[w] == 0) {
					idx = idx + 1; index[w] = idx; low[w] = idx; sp = sp + 1; stk[sp] = w; onstk[w] = 1
					cp = cp + 1; cs[cp] = w
				}
				else if (onstk[w]) low[top] = min((low[top], index[w]))
			}
			else {
				if (low[top] == index[top]) {
					ncomp = ncomp + 1
					do {
						w = stk[sp]; sp = sp - 1; onstk[w] = 0; comp[w] = ncomp
					} while (w != top)
				}
				cp = cp - 1
				if (cp > 0) low[cs[cp]] = min((low[cs[cp]], low[top]))
			}
		}
	}
	// relabel by lowest node
	lab = J(ncomp, 1, 0); k = 0
	for (v = 1; v <= n; v++) {
		w = comp[v]
		if (lab[w] == 0) {
			k = k + 1
			lab[w] = k
		}
	}
	for (v = 1; v <= n; v++) comp[v] = lab[comp[v] ]
	return(comp)
}
end

capture mata: mata drop nwcc_cutpoints()
mata:
// Articulation points (stored 0/1 in the variable vn, rows 1..n) and the number of biconnected components (blocks with at least one tie,
// the scalar __nwcc_nbic) of the network with the directions of el ignored; iterative depth-first search, low-point method.
void nwcc_cutpoints(real matrix el, real scalar n, string scalar vn)
{
	real matrix a
	real colvector fp, adj, disc, low, par, it, isart, stk, ord, kids
	real scalar m, i, k, v, u, t, nb, sp, root, time, nbic
	real scalar e

	if (rows(el) > 0) el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :!= 0))
	m = rows(el)
	a = m > 0 ? uniqrows((el[., (1, 2)] \ el[., (2, 1)])) : J(0, 2, .)
	m = rows(a)
	fp = J(n + 2, 1, 0)
	for (k = 1; k <= m; k++) fp[a[k, 1] + 1] = fp[a[k, 1] + 1] + 1
	for (k = 1; k <= n; k++) fp[k + 1] = fp[k + 1] + fp[k]
	adj = m > 0 ? a[., 2] : J(0, 1, .)
	disc = J(n, 1, 0); low = J(n, 1, 0); par = J(n, 1, 0); it = J(n, 1, 0); isart = J(n, 1, 0); kids = J(n, 1, 0)
	stk = J(n, 1, 0)
	time = 0; nbic = 0
	for (root = 1; root <= n; root++) {
		if (disc[root] > 0) continue
		time = time + 1; disc[root] = time; low[root] = time; it[root] = fp[root]
		sp = 1; stk[1] = root
		while (sp > 0) {
			v = stk[sp]
			if (it[v] < fp[v + 1]) {
				it[v] = it[v] + 1
				u = adj[it[v]]
				if (disc[u] == 0) {
					par[u] = v; time = time + 1; disc[u] = time; low[u] = time; it[u] = fp[u]
					kids[v] = kids[v] + 1
					sp = sp + 1; stk[sp] = u
				}
				else if (u != par[v]) {
					if (disc[u] < low[v]) low[v] = disc[u]
				}
			}
			else {
				sp = sp - 1
				if (sp > 0) {
					t = stk[sp]
					if (low[v] < low[t]) low[t] = low[v]
					if (low[v] >= disc[t]) {
						nbic = nbic + 1
						if (par[t] != 0) isart[t] = 1
					}
				}
			}
		}
		if (kids[root] > 1) isart[root] = 1
	}
	st_store((1::n), vn, isart)
	st_numscalar("__nwcc_nbic", nbic)
}
end
