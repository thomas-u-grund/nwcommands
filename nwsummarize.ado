
capture program drop nwsummarize
program nwsummarize
	version 9
	syntax [anything(name=netname)][, mat matonly detail KRACKhardt save(string) silent force EFFiciency SMALLworld reps(integer 10) niter(integer 10) seed(integer -1)]
	set more off
	if "`smallworld'" == "" & (`reps' != 10 | `niter' != 10 | `seed' != -1) {
		di "{err}Options {bf:reps()}, {bf:niter()} and {bf:seed()} need {bf:smallworld}."
		exit 198
	}
	// one seed for a list of networks (the random graphs of each network follow from it)
	if "`smallworld'" != "" & `seed' != -1 set seed `seed'
	_nwsyntax `netname', max(100000)

	
	if "`detail'" != "" {
		local add "indg_central outdg_central dg_central transitivity reciprocity"
	}
	// krackhardt: Krackhardt's measures of hierarchy, opt-in because they need the reachability of every pair
	local kv ""
	if "`krackhardt'" != "" local kv "connectedness hierarchy hierarchy_recip efficiency lubness"
	if "`efficiency'" != "" local kv "`kv' global_efficiency local_efficiency"
	if "`smallworld'" != "" local kv "`kv' sw_transitivity sw_clustering sw_pathlength sigma omega"
	tempname memhold
	// save(filename [, replace]): the file name alone goes to postfile. The whole string used to, so that
	// save(x, replace) wrote a file named "x, replace.dta" and no x.dta, without a message. The file is
	// replaced with or without replace (as before); replace is accepted because it is Stata's usual form.
	if `"`save'"' != "" {
		local __nws_0 `"`0'"'
		local 0 `"`save'"'
		capture syntax anything(name=__nws_file id="file name") [, REPlace]
		if _rc {
			di "{err}{p 0 0 2}option {bf:save()}: specify a file name, optionally followed by {bf:, replace}; for example {bf:save(results, replace)}{p_end}"
			exit 198
		}
		local save `__nws_file'
		local 0 `"`__nws_0'"'
	}
	if `"`save'"' != "" {
		postfile `memhold' str20 name str10 directed id nodes minval maxval edges arcs density `add' `kv' using `"`save'"', replace
	}
	foreach onenet in `netname' {
		nwinf `onenet', `mat' `matonly' `detail' `krackhardt' `silent' `force' `efficiency' `smallworld' reps(`reps') niter(`niter')
		local kp ""
		if "`krackhardt'" != "" local kp "(`r(connectedness)') (`r(hierarchy)') (`r(hierarchy_recip)') (`r(efficiency)') (`r(lubness)')"
		if "`efficiency'" != "" local kp "`kp' (r(global_efficiency)) (r(local_efficiency))"
		if "`smallworld'" != "" local kp "`kp' (r(sw_transitivity)) (r(sw_clustering)) (r(sw_pathlength)) (r(sigma)) (r(omega))"
		if `"`save'"' != "" {
			if "`r(directed)'" == "false" {
				if "`detail'" == "" {
					post `memhold' ("`r(name)'") ("`r(directed)'") (`r(id)') (`r(nodes)') (`r(minval)') (`r(maxval)') (`r(edges)') (.) (`r(density)') `kp'
				}
				else {
					post `memhold' ("`r(name)'") ("`r(directed)'") (`r(id)') (`r(nodes)') (`r(minval)') (`r(maxval)') (`r(edges)') (.) (`r(density)') (.) (.) (`r(dg_central)') (`r(transitivity)') (`r(reciprocity)') `kp'
				}
			}
			else {
				if "`detail'" == "" {
					post `memhold' ("`r(name)'") ("`r(directed)'") (`r(id)') (`r(nodes)') (`r(minval)') (`r(maxval)') (.) (`r(arcs)') (`r(density)') `kp'
				}
				else {
					post `memhold' ("`r(name)'") ("`r(directed)'") (`r(id)') (`r(nodes)') (`r(minval)') (`r(maxval)') (.) (`r(arcs)') (`r(density)') (`r(indg_central)') (`r(outdg_central)') (.) (`r(transitivity)') (`r(reciprocity)') `kp'
				}
			}
		}
	}
	
	if `"`save'"' != "" {
		postclose `memhold'
	}
end
	

capture program drop nwinf
program nwinf
	version 9
	syntax [anything(name=netname)], [id(string) mat matonly detail KRACKhardt silent force EFFiciency SMALLworld reps(integer 10) niter(integer 10)]
	_nwsyntax `netname', max(1)
	local localdirected `directed'
	_nwmissnote `netname', quiet
	local __nmiss = r(nmissing)
	
	// BUGFIX: was `thisname' throughout - undefined anywhere in this
	// file (confirmed via grep), so it was always empty, and each of
	// these three calls silently fell back to operating on whichever
	// network happened to be CURRENT rather than the actual requested
	// target (`netname', captured by this program's own syntax line
	// above) - reciprocity/transitivity/centralization came back
	// silently wrong (matching the current network's own values, not
	// the target's) whenever the target wasn't already current. Basic
	// stats (nodes/arcs/density) were unaffected, since those don't go
	// through this block.
	if "`krackhardt'" != "" {
		// the measures are defined for one-mode networks; reachability needs about five n x n matrices
		_nw2guard `netname', cmd(nwsummarize, krackhardt)
		_nwsyntax `netname', max(1)
		_nwdenseguard, command(nwsummarize) nodes(`nodes') copies(5)
		tempname __kr
		unw_defs
		mata: st_matrix("`__kr'", nwx_krack(`netobj'))
		if "`__nwk_toolong'" != "" {
			if `__nwk_toolong' < 5400 local __est "`=round(`__nwk_toolong'/60)' minutes"
			else if `__nwk_toolong' < 1e7 local __est "`=round(`__nwk_toolong'/360)/10' hours"
			else local __est "very many hours"
			di "{err}{p 0 0 2}{bf:nwsummarize, krackhardt} on this network would take about `__est' (estimated from the number of groups of nodes that reach each other) and is refused above `=round(`nw_max_seconds'/60, .1)' minutes.{p_end}"
			di "{err}Option {bf:force} runs it anyway."
			exit 484
		}
		local localdirected `directed'
	}
	if "`detail'" != "" {
		qui nwdyads `netname'
		local reciprocity = `r(reciprocity)'
		qui nwtriads `netname'
		local transitivity = `r(transitivity)'
		// nwdegree's own generate() is now required (suite-wide
		// generate()-required style decision, 2026-09-05) - only r()
		// scalars are read here, so a tempvar is all that's needed.
		if ("`localdirected'"=="false"){
			tempvar nwsumdeg1
			qui nwdegree `netname', silent binary generate(`nwsumdeg1')
		}
		else {
			tempvar nwsumdeg1 nwsumdeg2
			qui nwdegree `netname', silent binary generate(`nwsumdeg1' `nwsumdeg2')
		}
		if ("`localdirected'"=="false"){
			// nwdegree returns no centralization for a two-mode network
			local central "`r(dg_central)'"
			if "`central'" == "" local central .
		}
		else {
			local incentral "`r(indg_central)'"
			local outcentral "`r(outdg_central)'"
			if "`incentral'" == "" local incentral .
			if "`outcentral'" == "" local outcentral .
		}
	}
	
	if "`efficiency'`smallworld'" != "" {
		tempname __ns
		_nwnetstats `netname', result(`__ns') `efficiency' `smallworld' reps(`reps') niter(`niter') `force'
		_nwsyntax `netname', max(1)
	}
	mata: st_rclear()
	
	_nwname `netname'
	
	mata: st_global("r(name)", "`netname'")
	mata: st_global("r(netname)", "`netname'")
	mata: st_numscalar("r(minval)", `netobj'->get_minimum())
	mata: st_numscalar("r(maxval)", `netobj'->get_maximum())
	mata: st_global("r(mode2)", `netobj'->is_2mode())
	mata: st_global("r(valued)", `netobj'->is_valued())
	
	if (r(directed)=="false"){
		mata: st_numscalar("r(edges)", `netobj'->get_edges_count())
		mata: st_numscalar("r(edges_sum)", `netobj'->get_edges_sum())
		if "`detail'" != "" mata: st_numscalar("r(dg_central)", `central')
	}
	else {
		mata: st_numscalar("r(arcs)", `netobj'->get_arcs_count())
		mata: st_numscalar("r(arcs_value)", `netobj'->get_arcs_sum())
		if "`detail'" != "" {
			mata: st_numscalar("r(indg_central)", `incentral')
			mata: st_numscalar("r(outdg_central)", `outcentral')
		}
	}
	mata: st_numscalar("r(density)", `netobj'->get_density())
	if "`krackhardt'" != "" {
		mata: st_numscalar("r(connectedness)", st_matrix("`__kr'")[1, 1])
		mata: st_numscalar("r(hierarchy)", st_matrix("`__kr'")[1, 2])
		mata: st_numscalar("r(hierarchy_recip)", st_matrix("`__kr'")[1, 3])
		mata: st_numscalar("r(efficiency)", st_matrix("`__kr'")[1, 4])
		mata: st_numscalar("r(lubness)", st_matrix("`__kr'")[1, 5])
	}
	if "`efficiency'" != "" {
		mata: st_numscalar("r(global_efficiency)", st_matrix("`__ns'")[1, 1])
		mata: st_numscalar("r(local_efficiency)", st_matrix("`__ns'")[1, 2])
	}
	if "`smallworld'" != "" {
		local __j 2
		foreach __s in sw_transitivity sw_clustering sw_pathlength sw_transitivity_random sw_pathlength_random sw_clustering_lattice sigma omega sw_nodes {
			local ++__j
			mata: st_numscalar("r(`__s')", st_matrix("`__ns'")[1, `__j'])
		}
	}
	// the measures of detail are stored only with detail
	if "`detail'" != "" {
		mata: st_numscalar("r(transitivity)", `transitivity')
		mata: st_numscalar("r(reciprocity)", `reciprocity')
	}
	mata: st_numscalar("r(nodes)", `netobj'->get_nodes())	
	// cells of the adjacency matrix without a value (as nwname): the diagonal when self-loops are off, and the
	// pairs within a mode of a two-mode network, count as missing
	mata: st_numscalar("r(missing_edges)", `netobj'->get_missing_edges())
	// mean degree: ties per node (directed: arcs per node, the mean outdegree, which equals the mean
	// indegree; undirected: twice the edges per node). Not for two-mode networks, where the two modes
	// have different means.
	if "`r(mode2)'" != "true" & r(nodes) > 0 {
		if (r(directed) == "false") mata: st_numscalar("r(meandegree)", 2 * `netobj'->get_edges_count() / `netobj'->get_nodes())
		else mata: st_numscalar("r(meandegree)", `netobj'->get_arcs_count() / `netobj'->get_nodes())
	}
		
	if "`r(mode2)'" == "true" {
		mata: st_numscalar("r(nodes1)", `netobj'->get_nodes_mode1())
		mata: st_numscalar("r(nodes2)", `netobj'->get_nodes_mode2())
		mata: st_global("r(mode1_desc)", `netobj'->get_description_mode1())
		mata: st_global("r(mode2_desc)", `netobj'->get_description_mode2())
		// density of a two-mode network: ties over the pairs BETWEEN the two
		// modes (n1*n2). get_density() counts all n*(n-1) pairs when the network
		// is held as stored ties (large networks), which understates it.
		if r(nodes1) > 0 & r(nodes2) > 0 {
			mata: st_numscalar("r(density)", `netobj'->get_edges_count() / (`netobj'->get_nodes_mode1() * `netobj'->get_nodes_mode2()))
		}
	}
	mata: st_global("r(provenance)", `netobj'->get_provenance())
	mata: st_global("r(temporal)", `netobj'->is_temporal())
	if "`r(temporal)'" == "true" {
		mata: st_global("r(temporaltype)", `netobj'->get_temporal_type())
	}

	if "`matonly'" == "" & "`silent'" == "" {
		di "{hline 50}"
		di "{txt}   Network name: {res} `r(name)'"
		di "{txt}   Network id: {res} `r(id)'"
		di "{txt}   Directed: {res}`r(directed)'"
		di "{txt}   Valued: {res}`r(valued)'"
		di "{txt}   Two-mode: {res}`r(mode2)'"
		di "{txt}   Nodes: {res}`r(nodes)'"
		if "`r(mode2)'" == "true" {
			di "{txt}      Level 1: {res}`r(nodes1)' {txt}(`r(mode1_desc)')" 
			di "{txt}      Level 2: {res}`r(nodes2)' {txt}(`r(mode2_desc)')"
		}
		di "{txt}   Selfloop: {res}`r(selfloop)'"
		if ("`r(selfloop)'" == "true") {
			di "{txt}    Number of selfloops: {res}`r(selfloops)'"
		}
		if (r(directed) == "false"){
			di "{txt}   Edges: {res}`r(edges)'"
		}
		if (r(directed) == "true"){
			di "{txt}   Arcs: {res}`r(arcs)'"
		}
		di "{txt}   Minimum value: {res} `=strtrim(string(round((`r(minval)')*1000)/1000,"%9.0g"))'"
		di "{txt}   Maximum value: {res} `=strtrim(string(round((`r(maxval)')*1000)/1000,"%9.0g"))'"
		di "{txt}   Density: {res} `=strtrim(string(r(density),"%9.3g"))'"
		if r(meandegree) < . {
			if (r(directed) == "true") di "{txt}   Mean outdegree: {res} `=strtrim(string(r(meandegree),"%9.2f"))'"
			else di "{txt}   Mean degree: {res} `=strtrim(string(r(meandegree),"%9.2f"))'"
		}
		di "{txt}   Temporal: {res}`r(temporal)'"
		if "`r(temporal)'" == "true" {
			di "{txt}      Temporal type: {res}`r(temporaltype)'"
		}
		if `"`r(provenance)'"' != "" {
			di "{txt}   Provenance: {res} `r(provenance)'"
		}

		if "`detail'" != "" {
			if (r(directed) == "false"){
				di "{txt}   Reciprocity: {res} n/a (undirected network)"
			}
			else {
				di "{txt}   Reciprocity: {res} `=strtrim(string(round((`r(reciprocity)')*1000)/1000,"%9.0g"))'"
			}
			di "{txt}   Transitivity: {res} `=strtrim(string(round((`r(transitivity)')*1000)/1000,"%9.0g"))'"
			if (r(directed) == "false"){
				di "{txt}   Degree centralization: {res}`=strtrim(string(round((`r(dg_central)')*1000)/1000,"%9.0g"))'"
			}
			if (r(directed) == "true"){
				di "{txt}   Indegree centralization: {res}`=strtrim(string(round((`r(indg_central)')*1000)/1000,"%9.0g"))'"
				di "{txt}   Outdegree centralization: {res}`=strtrim(string(round((`r(outdg_central)')*1000)/1000,"%9.0g"))'"
			}
		}
		if "`krackhardt'" != "" {
			di "{txt}   Krackhardt connectedness: {res}`=strtrim(string(r(connectedness),"%9.4f"))'"
			di "{txt}   Krackhardt hierarchy (reachability): {res}`=strtrim(string(r(hierarchy),"%9.4f"))'"
			di "{txt}   Krackhardt hierarchy (1 - reciprocity): {res}`=strtrim(string(r(hierarchy_recip),"%9.4f"))'"
			di "{txt}   Krackhardt efficiency: {res}`=strtrim(string(r(efficiency),"%9.4f"))'"
			di "{txt}   Krackhardt LUBness: {res}`=strtrim(string(r(lubness),"%9.4f"))'"
			di "{txt}{p 3 3 2}(Krackhardt measures: ties are read as present or absent, missing ties as 0; a measure shown as . is not defined for this network){p_end}"
		}
		if "`efficiency'" != "" {
			di "{txt}   Global efficiency: {res}`=strtrim(string(r(global_efficiency),"%9.4f"))'"
			di "{txt}   Local efficiency: {res}`=strtrim(string(r(local_efficiency),"%9.4f"))'"
		}
		if "`smallworld'" != "" {
			di "{txt}   Small world (largest component, {res}`r(sw_nodes)'{txt} nodes; `reps' random graphs):"
			di "{txt}      Transitivity: {res}`=strtrim(string(r(sw_transitivity),"%9.4f"))'{txt} (random {res}`=strtrim(string(r(sw_transitivity_random),"%9.4f"))'{txt})"
			di "{txt}      Average path length: {res}`=strtrim(string(r(sw_pathlength),"%9.4f"))'{txt} (random {res}`=strtrim(string(r(sw_pathlength_random),"%9.4f"))'{txt})"
			di "{txt}      Average clustering: {res}`=strtrim(string(r(sw_clustering),"%9.4f"))'{txt} (lattice {res}`=strtrim(string(r(sw_clustering_lattice),"%9.4f"))'{txt})"
			di "{txt}      sigma: {res}`=strtrim(string(r(sigma),"%9.4f"))'{txt}   omega: {res}`=strtrim(string(r(omega),"%9.4f"))'"
			if "`r(directed)'" == "true" di "{txt}{p 3 3 2}(small world: the directed network is symmetrized){p_end}"
		}
		if "`efficiency'`smallworld'" != "" & "`r(valued)'" == "true" di "{txt}{p 3 3 2}(efficiency and small world do not use the tie values){p_end}"
		if "`r(valued)'" == "true" {
			di "{txt}{p 3 3 2}(valued network: edges and density count every tie with a non-zero value; minimum and maximum are tie values){p_end}"
		}
		if `__nmiss' > 0 {
			if "`detail'" != "" di "{txt}{p 3 3 2}(`__nmiss' missing ties are not counted as ties and not as pairs in the density; the measures of detail treat them as 0){p_end}"
			else di "{txt}{p 3 3 2}(`__nmiss' missing ties are not counted as ties and not as pairs in the density){p_end}"
		}
	}
	
	if "`mat'`matonly'" !=""{
		mata: *`netobj'->get_matrix()
	}
end

capture mata: mata drop nwx_krack()
mata:
// Krackhardt's measures (sna::connectedness, hierarchy, efficiency, lubness). Returns a 1 x 5 vector:
// connectedness, hierarchy (reachability), hierarchy (1 - dyadic reciprocity), efficiency, LUBness. Not defined: missing.
real rowvector nwx_krack(pointer(class nw_def scalar) scalar p)
{
	real matrix A, S, R, Rm
	real colvector memb, csz, u, cnt, cls, rep, csz2
	real scalar kc
	real rowvector res
	real scalar n, i, j, k, nc, q, ncomp, mut, asy, nul, con, reqedge, maxv, edgec, viol, maxviol, c, found
	real colvector queue, mem, rp, ci, ix, qa
	real scalar bh, bt, e, estsec, maxsec

	A = editmissing(*(p->get_matrix()), 0)
	n = rows(A)
	A = (A :!= 0)
	for (i = 1; i <= n; i++) A[i, i] = 0
	res = J(1, 5, .)
	estsec = 0
	maxsec = (st_local("force") == "" ? strtoreal(st_local("nw_max_seconds")) : 1e300)
	st_local("__nwk_toolong", "")
	// weak components
	S = (A :| A')
	memb = J(n, 1, 0)
	nc = 0
	for (i = 1; i <= n; i++) {
		if (memb[i] != 0) continue
		nc++
		memb[i] = nc
		queue = i
		while (rows(queue) > 0) {
			j = queue[1]
			queue = (rows(queue) > 1 ? queue[|2 \ .|] : J(0, 1, .))
			for (k = 1; k <= n; k++) if (S[j, k] & memb[k] == 0) {
				memb[k] = nc
				queue = queue \ k
			}
		}
	}
	csz = J(nc, 1, 0)
	for (i = 1; i <= n; i++) csz[memb[i]] = csz[memb[i]] + 1
	// connectedness
	if (n <= 1) res[1] = 1
	else {
		con = 0
		for (q = 1; q <= nc; q++) con = con + csz[q] * (csz[q] - 1) / 2
		res[1] = con / (n * (n - 1) / 2)
	}
	// hierarchy as 1 - reciprocity of the dyads (sna: measure "reciprocity", dyadic)
	mut = 0; asy = 0
	for (i = 1; i < n; i++) for (j = i + 1; j <= n; j++) {
		if (A[i, j] & A[j, i]) mut++
		else if (A[i, j] | A[j, i]) asy++
	}
	nul = n * (n - 1) / 2 - mut - asy
	if (n > 1) res[3] = 1 - (mut + nul) / (n * (n - 1) / 2)
	// reachability (Warshall), the diagonal is 1
	// by a breadth-first search from every node over the lists of the ties
	rp = J(n + 1, 1, 0)
	ci = J(max((sum(A), 1)), 1, 0)
	k = 0
	for (i = 1; i <= n; i++) {
		rp[i] = k
		ix = selectindex(A[i, .]')
		if (length(ix) > 0) {
			ci[|k + 1 \ k + length(ix)|] = vec(ix)
			k = k + length(ix)
		}
	}
	rp[n + 1] = k
	R = J(n, n, 0)
	qa = J(n, 1, 0)
	for (i = 1; i <= n; i++) {
		R[i, i] = 1
		qa[1] = i
		bh = 1; bt = 1
		while (bh <= bt) {
			j = qa[bh]; bh++
			for (e = rp[j] + 1; e <= rp[j + 1]; e++) {
				if (!R[i, ci[e]]) {
					R[i, ci[e]] = 1
					qa[++bt] = ci[e]
				}
			}
		}
	}
	// hierarchy of the reachability matrix, dyads with a reachability tie only (sna: measure "krackhardt")
	mut = 0; asy = 0
	for (i = 1; i < n; i++) for (j = i + 1; j <= n; j++) {
		if (R[i, j] & R[j, i]) mut++
		else if (R[i, j] | R[j, i]) asy++
	}
	if (mut + asy > 0) res[2] = 1 - mut / (mut + asy)
	// efficiency
	reqedge = 0; maxv = 0
	for (q = 1; q <= nc; q++) {
		reqedge = reqedge + csz[q] - 1
		maxv = maxv + (csz[q] - 1)^2
	}
	edgec = sum(A)
	if (maxv > 0) res[4] = 1 - (edgec - reqedge) / maxv
	// LUBness
	viol = 0; maxviol = 0
	R = (R :!= 0)
	for (q = 1; q <= nc; q++) {
		c = csz[q]
		if (c <= 2) continue
		mem = select((1::n), memb :== q)
		maxviol = maxviol + (c - 1) * (c - 2) / 2
		Rm = R[mem, mem]
		// nodes that reach each other have the same upper bounds: every pair of classes of such nodes is examined once and counted
		// with the number of node pairs it stands for
		cls = J(c, 1, 0); rep = J(c, 1, 0); csz2 = J(c, 1, 0)
		kc = 0
		for (i = 1; i <= c; i++) {
			if (cls[i] != 0) continue
			kc++
			rep[kc] = i
			for (j = i; j <= c; j++) if (Rm[i, j] & Rm[j, i]) {
				cls[j] = kc
				csz2[kc] = csz2[kc] + 1
			}
		}
		// the search below takes about kc^2 / 2 matrix-vector products of c x c (measured: 750 million multiplications per second)
		estsec = estsec + kc * (kc + 1) / 2 * c * c / 7.5e8
		if (estsec > maxsec) {
			st_local("__nwk_toolong", strofreal(estsec))
			return(res)
		}
		for (i = 1; i <= kc; i++) for (j = i; j <= kc; j++) {
			if (i == j & csz2[i] < 2) continue
			// upper bounds of the pair: the nodes that reach both; a least upper bound reaches every upper bound
			u = Rm[., rep[i]] :& Rm[., rep[j]]
			found = 0
			if (sum(u) > 0) {
				cnt = Rm * u
				found = any((cnt :== sum(u)) :& u)
			}
			if (!found) viol = viol + (i == j ? csz2[i] * (csz2[i] - 1) / 2 : csz2[i] * csz2[j])
		}
	}
	if (maxviol > 0) res[5] = 1 - viol / maxviol
	return(res)
}
end
