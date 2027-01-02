
capture program drop nwkcore
program nwkcore
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwkcore_main `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwkcore_main
program _nwkcore_main, rclass
	version 12
	syntax [anything(name=netname)][, GENerate(string) replace silent MODE(string) ONion(string) TRuss(string)]
	set more off

	_nwsyntax `netname', max(9999)
	// mode(): all (the default: in- and out-neighbours together), in (the in-degree must be at least k) or out (the out-degree)
	if "`mode'" == "" local mode "all"
	local mode = lower("`mode'")
	if !inlist("`mode'", "all", "in", "out") {
		di "{err}mode() must be {bf:all}, {bf:in} or {bf:out}."
		exit 198
	}

	if `networks' > 1 {
		local k = 1
	}
	if "`onion'" != "" {
		capture confirm name `onion'
		if _rc {
			di "{err}onion() must be a valid variable name."
			exit 198
		}
		_nwreservedvar `onion'
		if "`onion'" == "`generate'" {
			di "{err}{bf:generate()} and {bf:onion()} need different names."
			exit 198
		}
	}
	if "`truss'" != "" _nwreservedname `"`truss'"'
	if "`onion'`truss'" != "" {
		mata: st_local("__ver", strofreal(nwg_comb_version()))
		if `__ver' < 20 {
			di "{err}{p 0 0 2}{bf:onion()} and {bf:truss()} need the compiled plugin of this version of nwcommands; the plugin found for this platform is older or missing. Update it with {bf:nwinstall, all}.{p_end}"
			exit 198
		}
	}

	local __vnquiet = cond(c(noisily) == 0 | "`silent'" != "", "quiet", "")
	local __vndone 0
	qui foreach netname_temp in `netname' {
		_nwsyntax `netname_temp'
		_nwmissnote `netname_temp', quiet
		local __nmiss = r(nmissing)
		if `__vndone' == 0 {
			_nwvaluednote `netname_temp', `__vnquiet'
			if r(shown) == 1 {
				noi di `"`r(msg)'"'
				local __vndone 1
			}
		}

		if "`generate'`onion'`truss'" == "" {
			noi di "{err}option {bf:generate()} required."
			exit 198
		}
		// all names are checked before anything is made
		if "`onion'" != "" {
			capture confirm variable `onion'`k', exact
			if _rc == 0 & "`replace'" == "" {
				noi di "{err}Variable {bf:`onion'`k'} already exists; specify {bf:replace}"
				exit 110
			}
		}
		if "`truss'" != "" {
			_nwexists `truss'`k'
			if `__nwexists' & ("`replace'" == "" | "`truss'`k'" == "`netname_temp'") {
				noi di "{err}Network {bf:`truss'`k'} already exists; choose another name in {bf:truss()} or specify {bf:replace}"
				exit 483
			}
		}
		if "`generate'" == "" {
			// only onion() and/or truss()
			noi _nwkcore_more `netname_temp', onion(`onion') truss(`truss') suffix(`k') `silent' nmiss(`__nmiss')
			return add
			local k = `=`k' + 1'
			continue
		}
		local netgenerate "`generate'"

		// BUGFIX: this used to check the bare stem `netgenerate' with no
		// iteration suffix at all, so a netlist call with 2+ networks
		// always false-errored on the second (and every later) network,
		// even though its own target variable (`netgenerate'`k') was
		// never actually created - checking the exact suffixed name
		// matches every sibling command in this group (nwclique,
		// nwkcomponents, nwkplex, nwnclan, nwnclique, nwcohesion,
		// nwcomponents).
		capture confirm variable `netgenerate'`k', exact
		if _rc == 0 & "`replace'" == "" {
			noi di "{err}Variable {bf:`netgenerate'`k'} already exists; specify {bf:replace}"
			exit 110
		}

		capture confirm new variable `netgenerate'`k'
		if _rc capture drop `netgenerate'`k'
		gen `netgenerate'`k' = .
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

		tempname __nw_core
		if "`mode'" != "all" & "`directed'" == "true" {
			mata: `__nw_core' = nwkc_mode(`netobj'->edgelist(), `nodes', ("`mode'" == "in"))
		}
		else {
			mata: `__nw_core' = `netobj'->calculate_kcore()
		}
		mata: st_store((1::`nodes'),"`netgenerate'`k'", `__nw_core')
		tempname __t1 __t2 __t3 __t4 __t5
		mata: st_numscalar("`__t1'", max(`__nw_core'))
		mata: mata drop `__nw_core'

		qui tab `netgenerate'`k', matrow(`__t2') matcell(`__t3')

		mata: __nwkcore_core_id = st_matrix("`__t2'")
		mata: __nwkcore_core_number = rows(__nwkcore_core_id)
		mata: __nwkcore_core_size = st_matrix("`__t3'")
		mata: __nwkcore_core_share = __nwkcore_core_size :/ (sum(__nwkcore_core_size))
		mata: __nwkcore_core_sizeid = J(__nwkcore_core_number, 3, 0)
		mata: __nwkcore_core_sizeid[.,1] = __nwkcore_core_size
		mata: __nwkcore_core_sizeid[.,2] = __nwkcore_core_id
		mata: __nwkcore_core_sizeid[.,3] = __nwkcore_core_share
		// ties in size: ascending id (a sort on the size alone orders equal sizes by the state of the random-number generator)
		mata: __nwkcore_core_sizeid = sort(__nwkcore_core_sizeid, (-1, 2))
		mata: st_matrix("`__t4'", __nwkcore_core_sizeid)
		mata: st_numscalar("`__t5'", __nwkcore_core_number)

		matrix colnames `__t4' = size coreid share

		return scalar maxcore = `__t1'
		local lmax = `__t1'
		local lcorelevels = `__t5'

		local rowlabs ""
		forvalues i = 1/`lcorelevels'{
			local rowlabs "`rowlabs' core`i'"
		}
		matrix rownames `__t4' = `rowlabs'
		return matrix core_sizeid = `__t4'
		mata: mata drop __nwkcore_core_number __nwkcore_core_share __nwkcore_core_id __nwkcore_core_size __nwkcore_core_sizeid

		if "`silent'" == "" {
			noi di "{hline 40}"
			noi di "{txt}  Network name: {res}`netname_temp'"
			if "`directed'" == "true" & "`mode'" == "in" {
				noi di "{txt}{p 4 4 2}(directed network, mode(in): the in-degree of a node within the core is at least k){p_end}"
			}
			else if "`directed'" == "true" & "`mode'" == "out" {
				noi di "{txt}{p 4 4 2}(directed network, mode(out): the out-degree of a node within the core is at least k){p_end}"
			}
			else if "`directed'" == "true" {
				noi di "{txt}{p 4 4 2}(directed network: the neighbours of a node are the nodes it sends ties to and the nodes it receives ties from){p_end}"
			}
			else {
				noi di "{txt}{p 4 4 2}(undirected network){p_end}"
			}
			if `__nmiss' > 0 {
				noi di "{txt}{p 4 4 2}(`__nmiss' missing ties treated as 0){p_end}"
			}
			noi di "{txt}  Max coreness (degeneracy): {res}`lmax'"
			noi tab `netgenerate'`k'
			noi di " "
		}
		if "`onion'`truss'" != "" {
			noi _nwkcore_more `netname_temp', onion(`onion') truss(`truss') suffix(`k') `silent' nmiss(`__nmiss')
			return add
		}
		local k = `=`k' + 1'
	}
	capture mata: mata drop __nwkcore_*
	capture confirm number 0
end

// onion layers (node variable) and truss numbers (network) of one network, on the symmetrized network
capture program drop _nwkcore_more
program _nwkcore_more, rclass
	version 12
	syntax anything(name=netname) [, ONion(string) TRuss(string) SUFfix(string) silent NMIss(integer 0)]
	_nwsyntax `netname', max(1)
	local __isdir = ("`directed'" == "true")
	if "`onion'" != "" {
		local var `onion'`suffix'
		capture confirm new variable `var'
		if _rc capture drop `var'
		qui if _N < `nodes' set obs `nodes'
		_nwsyncrows `netname'
		_nwsyntax `netname', max(1)
		qui gen `var' = .
		tempname __nw_on
		mata: `__nw_on' = nwkc_onion(`netobj')
		mata: st_store((1::`nodes'), "`var'", `__nw_on')
		mata: st_numscalar("r(maxonion)", max(`__nw_on'))
		return scalar maxonion = r(maxonion)
		local maxonion = r(maxonion)
		mata: mata drop `__nw_on'
		label variable `var' "Onion layer (`netname')"
	}
	if "`truss'" != "" {
		local tnet `truss'`suffix'
		_nwsyntax `netname', max(1)
		tempname __nw_tr __nw_names
		mata: `__nw_tr' = nwkc_truss(`netobj')
		mata: `__nw_names' = `netobj'->get_nodenames()
		mata: st_numscalar("r(maxtruss)", rows(`__nw_tr') > 0 ? max(`__nw_tr'[., 3]) : 0)
		return scalar maxtruss = r(maxtruss)
		local maxtruss = r(maxtruss)
		local nn `nodes'
		_nwexists `tnet'
		if `__nwexists' _nwdropexact `tnet'
		qui _nwsetsparse, triplets(`__nw_tr') nodes(`nn') name(`tnet') nodenames(`__nw_names') undirected
		mata: mata drop `__nw_tr' `__nw_names'
		_nwsyntax `tnet', max(1)
		mata: `netobj'->set_valued(1)
		return local truss "`tnet'"
	}
	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`netname'"
		if `__isdir' di "{txt}{p 4 4 2}(directed network symmetrized: a tie in either direction){p_end}"
		if `nmiss' > 0 di "{txt}{p 4 4 2}(`nmiss' missing ties treated as 0){p_end}"
		if "`onion'" != "" di "{txt}  Onion layers: {res}`maxonion'{txt} (variable {res}`var'{txt})"
		if "`truss'" != "" di "{txt}  Largest truss number: {res}`maxtruss'{txt} (network {res}`tnet'{txt}: tie value = truss number)"
	}
end

capture mata: mata drop nwkc_pairs()
capture mata: mata drop nwkc_onion()
capture mata: mata drop nwkc_truss()
mata:
// the tied pairs (i < j) of the symmetrized network without self-loops
real matrix nwkc_pairs(pointer(class nw_def scalar) scalar p)
{
	real matrix E
	E = p->edgelist()
	if (rows(E) > 0) E = select(E, (E[., 1] :!= E[., 2]) :& (E[., 3] :< .) :& (E[., 3] :!= 0))
	if (rows(E) == 0) return(J(0, 2, .))
	return(uniqrows((rowmin(E[., (1, 2)]), rowmax(E[., (1, 2)]))))
}

real colvector nwkc_onion(pointer(class nw_def scalar) scalar p)
{
	real matrix E, res
	E = nwkc_pairs(p)
	res = nwg_comb(76, p->get_nodes(), (rows(E) > 0 ? E \ E[., (2, 1)] : E), J(0, 1, .), J(1, 0, .), aux = ., status = .)
	if (status != 0) _error("nwkcore: the onion decomposition failed")
	return(res[., 1])
}

// ties of the truss network in both directions: (i, j, truss number)
real matrix nwkc_truss(pointer(class nw_def scalar) scalar p)
{
	real matrix E, res
	E = nwkc_pairs(p)
	if (rows(E) == 0) return(J(0, 3, .))
	res = nwg_comb(77, p->get_nodes(), E, J(0, 1, .), J(1, 0, .), aux = ., status = .)
	if (status != 0) _error("nwkcore: the truss decomposition failed")
	return((E, res) \ (E[., (2, 1)], res))
}
end

capture mata: mata drop nwkc_mode()
mata:
// Coreness of a directed network by in-degree (inmode = 1) or out-degree (inmode = 0): the largest k such that the node lies in a
// subgraph in which every node has in-degree (out-degree) at least k within it (igraph coreness(mode = "in" / "out")); the peeling of
// Batagelj and Zaversnik (2003): removing a node lowers the in-degree of the nodes it sends ties to (the out-degree of the nodes
// that send ties to it). Self-loops are ignored. el = edgelist() (rows i, j, w).
real colvector nwkc_mode(real matrix el, real scalar n, real scalar inmode)
{
	real colvector deg, vert, pos, bin, core, fp, fc, from, to, o
	real scalar m, k, v, u, du, pw, w, i, d, md, start

	if (rows(el) > 0) el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :!= 0))
	m = rows(el)
	if (m == 0) return(J(n, 1, 0))
	// the arcs along which a removed node lowers a degree: v -> u for the in-degree, u -> v for the out-degree
	from = (inmode ? el[., 1] : el[., 2])
	to = (inmode ? el[., 2] : el[., 1])
	o = order((from, to), (1, 2))
	from = from[o]; to = to[o]
	fp = J(n + 2, 1, 0)
	for (k = 1; k <= m; k++) fp[from[k] + 1] = fp[from[k] + 1] + 1
	fp[1] = 0
	for (k = 1; k <= n; k++) fp[k + 1] = fp[k + 1] + fp[k]
	// fp[v] arcs before v; the arcs of v are fp[v] + 1 .. fp[v + 1]
	fc = to
	deg = J(n, 1, 0)
	for (k = 1; k <= m; k++) deg[to[k]] = deg[to[k]] + 1
	md = max(deg)
	bin = J(md + 1, 1, 0)
	for (v = 1; v <= n; v++) bin[deg[v] + 1] = bin[deg[v] + 1] + 1
	start = 1
	for (d = 0; d <= md; d++) {
		k = bin[d + 1]
		bin[d + 1] = start
		start = start + k
	}
	pos = J(n, 1, 0)
	vert = J(n, 1, 0)
	for (v = 1; v <= n; v++) {
		pos[v] = bin[deg[v] + 1]
		vert[pos[v]] = v
		bin[deg[v] + 1] = bin[deg[v] + 1] + 1
	}
	// bin[d + 1] again the first position of degree d
	for (d = md; d >= 1; d--) bin[d + 1] = bin[d]
	bin[1] = 1
	for (i = 1; i <= n; i++) {
		v = vert[i]
		for (k = fp[v] + 1; k <= fp[v + 1]; k++) {
			u = fc[k]
			if (deg[u] > deg[v]) {
				du = deg[u]
				pw = bin[du + 1]
				w = vert[pw]
				if (u != w) {
					vert[pos[u]] = w
					pos[w] = pos[u]
					pos[u] = pw
					vert[pw] = u
				}
				bin[du + 1] = bin[du + 1] + 1
				deg[u] = deg[u] - 1
			}
		}
	}
	core = deg
	return(core)
}
end
