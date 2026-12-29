
capture program drop nwsimindex
program nwsimindex, rclass
	version 12
	syntax [anything(name=netname)][, measure(string) name(string) xvars replace force TEST(string) HOLDout(string) ATK(numlist integer >0)]

	local measure = lower("`measure'")
	if "`measure'" == "" {
		local measure "jaccard"
	}
	_opts_oneof "common jaccard dice cosine adamicadar resourcealloc prefattach" "measure" "`measure'" 6556

	// evaluation of the scores as link predictions: test(netname) or holdout(share of the ties)
	if "`test'" != "" & "`holdout'" != "" {
		di "{err}{p 0 0 2}Options {bf:test()} and {bf:holdout()} cannot be combined.{p_end}"
		exit 198
	}
	if "`holdout'" != "" {
		capture confirm number `holdout'
		if _rc | !(real("`holdout'") > 0 & real("`holdout'") < 1) {
			di "{err}{p 0 0 2}{bf:holdout()} takes the share of the ties to set aside, above 0 and below 1.{p_end}"
			exit 198
		}
	}
	if "`atk'" != "" & "`test'`holdout'" == "" {
		di "{err}{p 0 0 2}{bf:atk()} needs {bf:test()} or {bf:holdout()}.{p_end}"
		exit 198
	}
	local __eval = ("`test'`holdout'" != "")
	if `__eval' {
		tempname __nw_test
		if "`test'" != "" {
			// the name of the network to predict is kept apart from the one of the training network
			local __train "`netname'"
			_nwsyntax `test', max(1)
			local test "`netname'"
			_nw2guard `test', cmd(nwsimindex with test())
			_nwsyntax `test', max(1)
			mata: `__nw_test' = nwsi_named(`netobj')
			local netname "`__train'"
		}
	}

	_nwsyntax `netname'
	if `__eval' {
		_nw2guard `netname', cmd(nwsimindex with test() or holdout())
		_nwsyntax `netname'
	}
	local __wasdir = ("`directed'" == "true")
	_nwmissnote `netname', quiet
	local __nmiss = r(nmissing)
	_nwvaluednote `netname'
	if r(shown) == 1 {
		noi di `"`r(msg)'"'
	}
	_nwdenseguard, command(nwsimindex) nodes(`nodes') copies(5) alternative(The result is a network with a tie for every pair of nodes. Compute it for a part of the network (nwsubset, nwego, nwkeepnodes) or take the ties with nwtoedge, compress into other software.) `force'

	// a name the user gives is never changed; the default name gives way to a free one
	local __given = ("`name'" != "")
	if "`name'" == "" {
		local name "simindex"
	}
	// replace, when given, reuses the exact requested name (drop then
	// recreate) rather than silently auto-incrementing to a different one
	// - the ordinary, non-surprising meaning of "replace" elsewhere in this
	// package (e.g. nwkcore's generate()/replace). nwvalidate's own
	// r(validname) auto-increments unconditionally on a name collision,
	// which is only applied here when replace was NOT given.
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

	tempname __nw_sim
	if !`__eval' & inlist("`measure'", "common", "jaccard", "dice", "cosine", "adamicadar") {
		mata: `__nw_sim' = `netobj'->calculate_similarity_index("`measure'")
	}
	else {
		// resource allocation and preferential attachment, and every measure on the training ties of holdout()
		tempname __nw_nb __nw_pos __nw_res
		mata: `__nw_nb' = nwsi_neighbours(`netobj')
		mata: `__nw_pos' = J(rows(`__nw_nb'), rows(`__nw_nb'), 0)
		if "`holdout'" != "" {
			mata: st_local("__nheld", strofreal(nwsi_holdout(`__nw_nb', `__nw_pos', `holdout'), "%18.0g"))
		}
		if "`test'" != "" {
			mata: st_local("__nout", strofreal(nwsi_positives(`__nw_pos', `__nw_nb', (`netobj'->get_nodenames()), `__nw_test'), "%18.0g"))
			mata: mata drop `__nw_test'
		}
		mata: `__nw_sim' = nwsi_sim(`__nw_nb', "`measure'")
		if `__eval' {
			local __atk : subinstr local atk " " ",", all
			mata: `__nw_res' = nwsi_eval(`__nw_sim', `__nw_nb', `__nw_pos', (`=cond("`atk'" == "", ".", "`__atk'")'))
			mata: st_local("__auc", strofreal(`__nw_res'[1, 1], "%21.17g"))
			mata: st_local("__npos", strofreal(`__nw_res'[1, 2], "%18.0g"))
			mata: st_local("__ncand", strofreal(`__nw_res'[1, 3], "%18.0g"))
			tempname __M
			mata: st_matrix("`__M'", `__nw_res'[|2, 1 \ ., 3|])
			matrix colnames `__M' = k precision recall
			mata: mata drop `__nw_res'
		}
		mata: mata drop `__nw_nb' `__nw_pos'
	}

	// node names go to nwset in a Mata variable (a long Stata option string gets blanks inserted, see GOTCHA.md)
	tempname __nw_names
	mata: `__nw_names' = `netobj'->get_nodenames()
	// The old network under replace is dropped only here, after everything has been read from the source: a drop moves
	// the stored networks, so that netobj would point to another network (and a failed computation keeps the old one).
	if `__replacing' _nwdropexact `name'
	nwset, mat(`__nw_sim') name(`name') undirected nodenames(`__nw_names')
	mata: mata drop `__nw_sim' `__nw_names'

	_nwsyntax `name'
	mata: `netobj'->set_valued(1)

	return scalar nodes = `nodes'
	return local measure "`measure'"
	return local netname "`name'"

	di "{hline 40}"
	di "{txt}  Similarity network: {res}`name'"
	di "{txt}  Measure: {res}`measure'"
	di "{txt}  Nodes: {res}`nodes'"
	di "{hline 40}"
	if `__wasdir' {
		di "{txt}{p 4 4 2}(directed network: the neighbours of a node are the nodes it sends ties to and the nodes it receives ties from){p_end}"
	}
	else {
		di "{txt}{p 4 4 2}(undirected network){p_end}"
	}
	if `__nmiss' > 0 {
		di "{txt}{p 4 4 2}(`__nmiss' missing ties treated as 0){p_end}"
	}

	if `__eval' {
		return scalar auc = `__auc'
		return scalar positives = `__npos'
		return scalar candidates = `__ncand'
		return scalar precision = `__M'[1, 2]
		return scalar recall = `__M'[1, 3]
		local __nk = rowsof(`__M')
		di "{txt}  Link prediction on the node pairs without a tie in the " cond("`holdout'" != "", "training network", "network")
		if "`holdout'" != "" di "{txt}{p 4 4 2}(`__nheld' tied pairs set aside at random; the similarity network is computed without them){p_end}"
		else di "{txt}{p 4 4 2}(to be predicted: the ties of {res}`test'{txt} between nodes that are not tied in the network){p_end}"
		if "`test'" != "" {
			if `__nout' > 0 di "{txt}{p 4 4 2}(`__nout' tied pairs of {res}`test'{txt} have a node that is not in the network and are not counted){p_end}"
		}
		di "{txt}    Candidate pairs: {res}`__ncand'{txt}   of which tied later: {res}`__npos'"
		if `__npos' == 0 | `__npos' == `__ncand' {
			di "{txt}{p 4 4 2}(AUC needs candidate pairs with and without a later tie; it is missing){p_end}"
		}
		di "{txt}    AUC: {res}" %6.4f `__auc'
		forvalues __i = 1/`__nk' {
			di "{txt}    Precision at " `__M'[`__i', 1] ": {res}" %6.4f `__M'[`__i', 2] "{txt}   recall: {res}" %6.4f `__M'[`__i', 3]
		}
		di "{hline 40}"
		return matrix atk = `__M'
	}
	if "`xvars'" != "" {
		nwload `name', keepuser
	}
end

capture mata: mata drop nwsi_neighbours()
capture mata: mata drop nwsi_named()
capture mata: mata drop nwsi_sim()
capture mata: mata drop nwsi_holdout()
capture mata: mata drop nwsi_positives()
capture mata: mata drop nwsi_eval()
mata:
// 0/1 matrix of the neighbours (out- and in-neighbours together, no self-loops), as calculate_similarity_index()
real matrix nwsi_neighbours(pointer(class nw_def scalar) scalar p)
{
	real matrix NB
	real colvector nb
	real scalar n, i

	n = p->get_nodes()
	NB = J(n, n, 0)
	for (i = 1; i <= n; i++) {
		if (p->isdirect) nb = uniqrows(p->neighbors(i) \ p->neighbors_in(i))
		else nb = p->neighbors(i)
		if (rows(nb) > 0) NB[i, nb'] = J(1, rows(nb), 1)
	}
	_diag(NB, J(n, 1, 0))
	return(NB)
}

// the tied pairs of a network as two columns of node names
string matrix nwsi_named(pointer(class nw_def scalar) scalar p)
{
	real matrix E
	string colvector names

	names = vec(p->get_nodenames())
	E = p->edgelist()
	if (rows(E) > 0) E = select(E, (E[., 1] :!= E[., 2]) :& (E[., 3] :< .) :& (E[., 3] :!= 0))
	if (rows(E) == 0) return(J(0, 2, ""))
	E = uniqrows((rowmin(E[., (1, 2)]), rowmax(E[., (1, 2)])))
	return((names[E[., 1]], names[E[., 2]]))
}

// sets aside round(share * ties) tied pairs: removed from NB, marked in pos (upper triangle); returns their number
real scalar nwsi_holdout(real matrix NB, real matrix pos, real scalar share)
{
	real matrix pairs
	real colvector o
	real scalar i, k, m, n

	n = rows(NB)
	pairs = J(sum(NB) / 2, 2, 0)
	m = 0
	for (i = 1; i < n; i++) {
		for (k = i + 1; k <= n; k++) {
			if (NB[i, k]) pairs[++m, .] = (i, k)
		}
	}
	if (m == 0) return(0)
	o = order(runiform(m, 1), 1)
	k = round(share * m)
	for (i = 1; i <= k; i++) {
		NB[pairs[o[i], 1], pairs[o[i], 2]] = 0
		NB[pairs[o[i], 2], pairs[o[i], 1]] = 0
		pos[pairs[o[i], 1], pairs[o[i], 2]] = 1
	}
	return(k)
}

// marks in pos the pairs of the test network that are not tied in NB; returns the number with a node unknown to NB
real scalar nwsi_positives(real matrix pos, real matrix NB, string matrix names, string matrix pairs)
{
	real colvector i, j
	real scalar k, out

	if (rows(pairs) == 0) return(0)
	i = vec(nw_label_positions(names, pairs[., 1]))
	j = vec(nw_label_positions(names, pairs[., 2]))
	out = 0
	for (k = 1; k <= rows(pairs); k++) {
		if (i[k] == 0 | j[k] == 0) out++
		else if (i[k] != j[k] & !NB[i[k], j[k]]) pos[min((i[k], j[k])), max((i[k], j[k]))] = 1
	}
	return(out)
}

real matrix nwsi_sim(real matrix NB, string scalar measure)
{
	real matrix CN, S, ds
	real colvector deg, w
	real scalar n, k

	n = rows(NB)
	deg = rowsum(NB)
	if (measure == "prefattach") {
		S = deg * deg'
		_diag(S, J(n, 1, .))
		return(S)
	}
	if (measure == "adamicadar" | measure == "resourcealloc") {
		w = J(n, 1, 0)
		for (k = 1; k <= n; k++) {
			if (deg[k] >= 2) w[k] = (measure == "adamicadar" ? 1 / log(deg[k]) : 1 / deg[k])
		}
		S = cross(NB, w, NB)
		_diag(S, J(n, 1, .))
		return(S)
	}
	CN = NB * NB'
	ds = (deg * J(1, n, 1)) :+ (J(n, 1, 1) * deg')
	if (measure == "common") S = CN
	else if (measure == "jaccard") S = CN :/ (ds - CN)
	else if (measure == "dice") S = (2 :* CN) :/ ds
	else S = CN :/ sqrt(deg * deg')
	_diag(S, J(n, 1, .))
	return(S)
}

// first row: (AUC, positives, candidates); then one row (k, precision, recall) per k. Candidates are the pairs i < j
// without a tie in NB; pairs with equal scores count one half in the AUC and are taken in random-order expectation
// in the precision at k; a score that is not defined (cosine, jaccard of two isolates) counts as 0
real matrix nwsi_eval(real matrix S, real matrix NB, real matrix pos, real rowvector atk)
{
	real matrix out, info
	real colvector s, y, o, cnt, hit
	real scalar n, i, j, m, c, P, N, g, k, above, hits, rank, auc, sumr
	real rowvector ks

	n = rows(NB)
	c = n * (n - 1) / 2 - sum(NB) / 2
	s = J(c, 1, 0)
	y = J(c, 1, 0)
	m = 0
	for (i = 1; i < n; i++) {
		for (j = i + 1; j <= n; j++) {
			if (NB[i, j]) continue
			m++
			s[m] = (S[i, j] < . ? S[i, j] : 0)
			y[m] = pos[i, j]
		}
	}
	P = sum(y)
	N = c - P
	ks = atk
	if (ks[1] >= .) ks = (P > 0 ? P : min((10, c)))
	out = J(1 + cols(ks), 3, .)
	if (c == 0) {
		out[1, .] = (., 0, 0)
		out[|2, 1 \ ., 1|] = ks'
		return(out)
	}
	// descending scores, grouped by equal value
	o = order(-s, 1)
	s = s[o]; y = y[o]
	// equal scores: sums such as resource allocation that are equal in exact arithmetic may differ in the last digits
	k = 1
	for (i = 2; i <= c; i++) {
		if (abs(s[k] - s[i]) <= 1e-12 * max((1, abs(s[k])))) s[i] = s[k]
		else k = i
	}
	info = panelsetup(s, 1)
	cnt = info[., 2] - info[., 1] :+ 1
	hit = panelsum(y, info)
	g = rows(info)
	sumr = 0
	above = 0
	hits = 0
	for (i = 1; i <= g; i++) {
		// positives of this group beat the negatives below and half of those in the group
		sumr = sumr + hit[i] * ((N - (above - hits) - (cnt[i] - hit[i])) + 0.5 * (cnt[i] - hit[i]))
		above = above + cnt[i]
		hits = hits + hit[i]
	}
	auc = (P > 0 & N > 0 ? sumr / (P * N) : .)
	out[1, .] = (auc, P, c)
	for (k = 1; k <= cols(ks); k++) {
		rank = min((ks[k], c))
		above = 0
		hits = 0
		for (i = 1; i <= g; i++) {
			if (above + cnt[i] >= rank) {
				hits = hits + (rank - above) * hit[i] / cnt[i]
				break
			}
			above = above + cnt[i]
			hits = hits + hit[i]
		}
		out[1 + k, .] = (rank, hits / rank, (P > 0 ? hits / P : .))
	}
	return(out)
}
end
