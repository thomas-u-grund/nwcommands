
capture program drop nwassortativity
program nwassortativity, rclass
	syntax [anything(name=netname)] [, attribute(varname) weighted silent BINary SYMmetrize RICHclub NORMalized reps(integer 10) niter(integer 10) seed(integer -1) force]
	if "`richclub'" != "" {
		if "`attribute'`weighted'`binary'" != "" {
			di "{err}{p 0 0 2}Option {bf:richclub} cannot be combined with {bf:attribute()}, {bf:weighted} or {bf:binary}.{p_end}"
			exit 198
		}
		if "`normalized'" == "" & (`reps' != 10 | `niter' != 10 | `seed' != -1) {
			di "{err}Options {bf:reps()}, {bf:niter()} and {bf:seed()} need {bf:normalized}."
			exit 198
		}
		_nwrichclub `netname', `normalized' reps(`reps') niter(`niter') seed(`seed') `symmetrize' `force' `silent'
		return add
		exit
	}
	if "`normalized'`force'" != "" | `reps' != 10 | `niter' != 10 | `seed' != -1 {
		di "{err}Options {bf:normalized}, {bf:reps()}, {bf:niter()}, {bf:seed()} and {bf:force} need {bf:richclub}."
		exit 198
	}
	_nwsyntax `netname'
	// a directed network is analysed as it is (one pair per tie: sender against receiver); sym asks for the symmetrized network
	local __symdo = ("`symmetrize'" != "" & "`directed'" == "true")
	local __dirdo = ("`directed'" == "true" & !`__symdo')

	tempname attr pairs corrmat attr2
	if `__dirdo' & "`attribute'" == "" {
		// directed degree assortativity (Newman 2003; igraph::assortativity_degree(directed = TRUE)): out-degree of
		// the sender against in-degree of the receiver; a valued network uses out- and in-strength
		if "`valued'" == "true" & "`binary'" == "" {
			mata: `attr' = nw_assort_dstrength(`netobj', 1)
			mata: `attr2' = nw_assort_dstrength(`netobj', 0)
			local attrname "strength"
		}
		else {
			mata: `attr' = nw_assort_dstrength(`netobj', 1, 1)
			mata: `attr2' = nw_assort_dstrength(`netobj', 0, 1)
			local attrname "degree"
		}
	}
	else if "`attribute'" == "" {
		mata: `attr' = J(`nodes',1,0)
		if "`valued'" == "true" & "`binary'" == "" {
			// valued network: the node attribute is the strength (sum of the tie values; the larger direction of a
			// directed pair), not the number of ties; binary uses the degree
			mata: `attr' = nw_assort_strength(`netobj')
			local attrname "strength"
		}
		else {
			mata: for (__i=1; __i<=`nodes'; __i++) `attr'[__i] = rows(`netobj'->connected_neighbors(__i))
			local attrname "degree"
		}
	}
	else {
		confirm variable `attribute'
		_nwrowalign `netname'
		// a text attribute names categories: it is coded internally (no variable is added) and gets the coefficient
		// for categories, which does not depend on how they are numbered
		capture confirm string variable `attribute'
		if _rc == 0 {
			local __nominal 1
			mata: `attr' = nw_assort_codes(st_sdata((1::`nodes'), "`attribute'"))
		}
		else mata: `attr' = st_data((1::`nodes'), "`attribute'")
		local attrname "`attribute'"
	}

	if `__dirdo' {
		if "`attribute'" != "" mata: `attr2' = `attr'
		mata: `pairs' = nw_assort_dpairs(`netobj', `attr', `attr2')
		mata: st_numscalar("r(ties)", rows(`pairs'))
	}
	else {
		mata: `pairs' = `netobj'->calculate_assortativity_pairs(`attr')
		mata: st_numscalar("r(ties)", rows(`pairs')/2)
	}

	// ties with a node whose attribute is missing are taken out before anything is computed (the weighted correlation
	// used to count their tie values in its total weight)
	local __nomitted 0
	if "`attribute'" != "" {
		mata: st_local("__nomitted", strofreal(nw_assort_omitted(`pairs') / (`__dirdo' ? 1 : 2), "%18.0g"))
		if `__nomitted' > 0 mata: `pairs' = nw_assort_complete(`pairs')
	}
	mata: st_local("__npairs", strofreal(rows(`pairs'), "%18.0g"))
	if "`__nominal'" != "" {
		mata: st_numscalar("r(assortativity)", nw_assort_nominal(`pairs', "`weighted'" != ""))
	}
	else if `__npairs' == 0 {
		mata: st_numscalar("r(assortativity)", .)
	}
	else if "`weighted'" == "" {
		mata: `corrmat' = correlation(`pairs'[.,(1,2)])
		mata: st_numscalar("r(assortativity)", `corrmat'[2,1])
		mata: mata drop `corrmat'
	}
	else {
		// Leung & Chau (2007): weighted assortativity is the weighted
		// Pearson correlation of the same (attr_i,attr_j) pairs, using
		// each pair's own tie weight - not a different pair
		// construction, only a different (weighted) correlation of the
		// identical pair list the unweighted case already builds.
		mata: st_numscalar("r(assortativity)", WeightedPearsonCorr(`pairs'))
	}
	capture mata: mata drop `attr2'
	mata: mata drop `attr' `pairs'
	capture mata: mata drop __i

	local __r = r(assortativity)
	local __t = r(ties)
	return scalar assortativity = `__r'
	return scalar ties = `__t'
	return scalar ties_omitted = `__nomitted'
	return local attribute "`attrname'"
	return local measure = cond("`__nominal'" != "", "categorical", "numeric")
	return local name "`netname'"
	return local directed = cond(`__dirdo', "true", cond(`__symdo', "symmetrized", "false"))
	local weightedflag = cond("`weighted'" != "", "true", "false")
	return local weighted "`weightedflag'"
	_nwmissnote `netname', quiet
	local __nmiss = r(nmissing)

	if "`silent'" == "" {
		di
		di "{txt}  Network name: {res}`netname'"
		di "{txt}  Attribute: {res}`attrname'"
		di "{hline 40}"
		if `__dirdo' & "`attribute'" == "" di "{txt}{p 4 4 2}(directed network: out-degree of the sender against in-degree of the receiver, one pair per tie){p_end}"
		else if `__dirdo' di "{txt}{p 4 4 2}(directed network: the attribute of the sender against that of the receiver, one pair per tie){p_end}"
		else _nwdirnote, directed(`directed') symdo(`__symdo') text(x)
		di "{txt}    Ties: {res}`__t'"
		if "`weighted'" != "" {
			di "{txt}    Weighted assortativity coefficient (Leung & Chau 2007): {res}`=strtrim(string(round((`__r')*1000)/1000,"%9.0g"))'"
		}
		else {
			di "{txt}    Assortativity coefficient: {res}`=strtrim(string(round((`__r')*1000)/1000,"%9.0g"))'"
		}
		if "`__nominal'" != "" di "{txt}{p 4 4 2}(`attribute' is text: the coefficient for categories){p_end}"
		if `__nomitted' > 0 di "{txt}{p 4 4 2}(left out of the coefficient: `__nomitted' " cond(`__nomitted' == 1, "tie", "ties") " with a node whose `attribute' is missing){p_end}"
		if `__nmiss' > 0 di "{txt}{p 4 4 2}(`__nmiss' missing ties treated as 0){p_end}"
	}
end

capture mata: mata drop nw_assort_codes()
capture mata: mata drop nw_assort_omitted()
capture mata: mata drop nw_assort_nominal()
capture mata: mata drop nw_assort_complete()
capture mata: mata drop nw_assort_dstrength()
capture mata: mata drop nw_assort_dpairs()
capture mata: mata drop nw_assort_strength()
mata:
// the categories of a text variable as 1, 2, ...; an empty string is missing
real colvector nw_assort_codes(string colvector s)
{
	string colvector lev
	real colvector code
	real scalar k

	code = J(rows(s), 1, .)
	lev = uniqrows(select(s, s :!= ""))
	for (k = 1; k <= rows(lev); k++) code[selectindex(s :== lev[k])] = J(sum(s :== lev[k]), 1, k)
	return(code)
}

// the number of rows of pairs with a missing category at either end
real scalar nw_assort_omitted(real matrix pairs)
{
	if (rows(pairs) == 0) return(0)
	return(sum(rowmissing(pairs[., (1, 2)]) :> 0))
}

// the rows of pairs with both values observed (a 0 x 3 matrix when there are none)
real matrix nw_assort_complete(real matrix pairs)
{
	real colvector sel

	sel = selectindex(rowmissing(pairs[., (1, 2)]) :== 0)
	if (length(sel) == 0) return(J(0, cols(pairs), .))
	return(pairs[sel, .])
}

// Newman's (2003) assortativity coefficient for categories: (sum_i e_ii - sum_i a_i b_i) / (1 - sum_i a_i b_i),
// e_ij the share of the ties from category i to category j (weighted: of their tie values), a and b its row and
// column sums
real scalar nw_assort_nominal(real matrix pairs, real scalar weighted)
{
	real matrix use, e
	real colvector w
	real scalar r, K, ab

	if (rows(pairs) == 0) return(.)
	use = select(pairs, rowmissing(pairs[., (1, 2)]) :== 0)
	if (rows(use) == 0) return(.)
	w = weighted ? use[., 3] : J(rows(use), 1, 1)
	K = max(use[., (1, 2)])
	e = J(K, K, 0)
	for (r = 1; r <= rows(use); r++) e[use[r, 1], use[r, 2]] = e[use[r, 1], use[r, 2]] + w[r]
	e = e / sum(e)
	ab = rowsum(e)' * colsum(e)'
	if (1 - ab < 1e-12) return(.)
	return((trace(e) - ab) / (1 - ab))
}

// out (out = 1) or in (out = 0) strength of every node of a directed network; bin = 1 counts ties
real colvector nw_assort_dstrength(pointer(class nw_def scalar) scalar p, real scalar out, | real scalar bin)
{
	real scalar i, k, n
	real colvector s
	real matrix nb

	if (args() < 3) bin = 0
	n = p->get_nodes()
	s = J(n, 1, 0)
	for (i = 1; i <= n; i++) {
		nb = (out ? p->neighbors(i) : p->neighbors_in(i))
		if (bin) s[i] = rows(nb)
		else for (k = 1; k <= rows(nb); k++) s[i] = s[i] + (out ? p->edge_weight(i, nb[k]) : p->edge_weight(nb[k], i))
	}
	return(s)
}

// one row per tie i -> j: value of the sender, value of the receiver, tie value
real matrix nw_assort_dpairs(pointer(class nw_def scalar) scalar p, real colvector xs, real colvector yt)
{
	real scalar i, k, n, cnt, m
	real matrix nb, pairs

	n = p->get_nodes()
	m = 0
	for (i = 1; i <= n; i++) m = m + rows(p->neighbors(i))
	pairs = J(m, 3, .)
	cnt = 0
	for (i = 1; i <= n; i++) {
		nb = p->neighbors(i)
		for (k = 1; k <= rows(nb); k++) {
			cnt++
			pairs[cnt, 1] = xs[i]
			pairs[cnt, 2] = yt[nb[k]]
			pairs[cnt, 3] = p->edge_weight(i, nb[k])
		}
	}
	return(pairs)
}

// strength of every node: the tie values to its neighbours (the larger direction of a directed pair)
real colvector nw_assort_strength(pointer(class nw_def scalar) scalar p)
{
	real scalar i, k, n
	real colvector s
	real matrix nb

	n = p->get_nodes()
	s = J(n, 1, 0)
	for (i = 1; i <= n; i++) {
		nb = p->connected_neighbors(i)
		for (k = 1; k <= rows(nb); k++) s[i] = s[i] + max((p->edge_weight(i, nb[k]), p->edge_weight(nb[k], i)))
	}
	return(s)
}
end
