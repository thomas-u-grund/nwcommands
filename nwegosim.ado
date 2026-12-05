*! nwegosim: similarity of ego and alters on a node attribute (homophily of each ego), categorical or continuous
capture program drop nwegosim
program nwegosim, rclass
	version 14
	syntax [anything(name=netname)] , ATTribute(varname) GENerate(string) [TYPE(string) TIes(string) CORRection(real 0) Method(string) NORMalize(string) replace]

	_nwsyntax `netname', max(1)
	_nw2guard `netname', cmd(nwegosim)
	_nwdenseguard, command(nwegosim) nodes(`nodes') copies(3) alternative(Compute it for a part of the network (nwsubset, nwkeepnodes).)
	_nwmissnote `netname', pairs
	local __nmiss = r(nmissing)

	capture confirm names `generate'
	if _rc {
		di "{err}{bf:generate()} must be a valid variable name (it is used as the start of the names of the new variables)."
		exit 198
	}
	if "`ties'" == "" local ties "out"
	if !inlist("`ties'", "any", "out", "in", "reciprocated") {
		di "{err}{bf:ties()} must be any, out, in or reciprocated."
		exit 198
	}
	capture confirm string variable `attribute'
	local isstr = (_rc == 0)
	if "`type'" == "" local type = cond(`isstr', "categorical", "continuous")
	else if substr("categorical", 1, max(3, length("`type'"))) == "`type'" local type "categorical"
	else if substr("continuous", 1, max(3, length("`type'"))) == "`type'" local type "continuous"
	else {
		di "{err}{bf:type()} must be categorical or continuous."
		exit 198
	}
	if "`type'" == "continuous" & `isstr' {
		di "{err}A string variable is a categorical attribute; {bf:type(continuous)} needs a numeric variable."
		exit 198
	}
	if `correction' < 0 {
		di "{err}{bf:correction()} must be 0 or larger."
		exit 198
	}
	if "`type'" == "continuous" & `correction' != 0 {
		di "{err}{bf:correction()} is an option of a categorical attribute."
		exit 198
	}
	if "`type'" == "categorical" & ("`method'" != "" | "`normalize'" != "") {
		di "{err}{bf:method()} and {bf:normalize()} are options of a continuous attribute."
		exit 198
	}
	if "`normalize'" == "" local normalize "none"
	if !inlist("`normalize'", "none", "additive", "ratio", "interval") {
		di "{err}{bf:normalize()} must be none, additive, ratio or interval."
		exit 198
	}
	local allmeth zegers minovermax absdiff sqdiff product negabsdiff
	if "`method'" == "" local method "negabsdiff"
	if "`method'" == "all" local method "`allmeth'"
	foreach m of local method {
		if !`: list m in allmeth' {
			di "{err}{bf:method()} takes any of zegers, minovermax, absdiff, sqdiff, product, negabsdiff, or all."
			exit 198
		}
	}
	if _N < `nodes' {
		di "{err}{p 0 0 2}The data set has fewer observations (`=_N') than the network has nodes (`nodes').{p_end}"
		exit 2001
	}
	_nwsyncrows `netname'

	local note ""
	if "`type'" == "continuous" {
		qui count if `attribute' < . & `attribute' != round(`attribute') in 1/`nodes'
		if r(N) == 0 {
			tempname __nk
			mata: st_numscalar("`__nk'", rows(uniqrows(select(st_data(1::`nodes', "`attribute'"), st_data(1::`nodes', "`attribute'") :< .))))
			if scalar(`__nk') <= 5 local note "(`attribute' has `=scalar(`__nk')' whole-number values and is treated as continuous; use type(categorical) if they are category codes)"
		}
	}

	tempname G V
	if "`type'" == "categorical" {
		local labname : value label `attribute'
		mata: `G' = nwegos_codes("`attribute'", `nodes', `isstr')
		if `__nwegos_K' == 0 {
			di "{err}{it:`attribute'} has no non-missing value among the nodes of the network."
			exit 198
		}
		local sfx h hstar coleman ei jaccard yuleq kappa phi bona odds logodds fin fout
		local labs `""H: share of the alters of ego in ego's category among ego's ties" "H*: H minus the share of the other nodes in ego's category" "Coleman's homophily index" "E-I index of ego" "Jaccard coefficient of tie and same category" "Yule's Q of tie and same category" "Kappa of tie and same category" "Phi of tie and same category" "Bona's measure of tie and same category" "odds ratio of tie and same category" "log odds ratio of tie and same category" "number of alters in ego's category" "number of alters outside ego's category""'
	}
	else {
		local sfx `method'
		local labs ""
		foreach m of local method {
			local labs `"`labs' "`m' similarity of ego and alters on `attribute' (correlation with ego's ties)""'
		}
	}
	local vars ""
	foreach s of local sfx {
		local vars `vars' `generate'_`s'
	}
	foreach v of local vars {
		capture confirm new variable `v'
		if _rc {
			if "`replace'" == "" {
				di "{err}Variable {it:`v'} already exists. Use option {bf:replace}.{txt}"
				exit 110
			}
			drop `v'
		}
	}

	if "`type'" == "categorical" {
		mata: nwegos_cat(*`netobj'->get_matrix(), `G', "`ties'", `correction', tokens(`"`vars'"'))
	}
	else {
		mata: `V' = st_data(1::`nodes', "`attribute'")
		mata: nwegos_con(*`netobj'->get_matrix(), `V', "`ties'", "`normalize'", "`method'", tokens(`"`vars'"'))
		mata: mata drop `V'
	}
	local i = 0
	foreach v of local vars {
		local ++i
		local l : word `i' of `labs'
		label variable `v' `"`l'"'
	}
	capture mata: mata drop `G'

	di "{hline 40}"
	di "{txt}  Network name: {res}`netname'"
	di "{hline 40}"
	di "{txt}    Similarity of ego and alters on {res}`attribute'{txt} (`type')"
	local tlabel = cond("`ties'" == "any", "the nodes it has a tie with in either direction", cond("`ties'" == "out", "the nodes it sends ties to", cond("`ties'" == "in", "the nodes it receives ties from", "the nodes it has a reciprocated tie with")))
	if "`type'" == "categorical" {
		di "{txt}{p 3 3 2}(the alters of a node are `tlabel'; the network is dichotomized, a value above 0 is a tie; every other node with a known category is a case){p_end}"
	}
	else {
		di "{txt}{p 3 3 2}(the alters of a node are `tlabel', with the tie values; each measure is the correlation, over all other nodes, of ego's tie to a node and the similarity of the two nodes on `attribute'; normalization: `normalize'){p_end}"
		local dissim 0
		foreach m of local method {
			if inlist("`m'", "absdiff", "sqdiff") local dissim 1
		}
		if `dissim' {
			di "{txt}{p 3 3 2}(absdiff and sqdiff measure dissimilarity: a positive value means ego's ties go to dissimilar nodes){p_end}"
		}
	}
	if "`directed'" == "false" {
		di "{txt}{p 3 3 2}(undirected network){p_end}"
	}
	if `__nmiss' > 0 {
		di "{txt}{p 3 3 2}(a pair with a missing tie value is left out for ego){p_end}"
	}
	if `correction' > 0 {
		di "{txt}{p 3 3 2}(`correction' added to each cell of the 2 x 2 table before Yule's Q, the odds ratio and the log odds){p_end}"
	}
	if "`note'" != "" di "{txt}{p 3 3 2}`note'{p_end}"
	summarize `vars'
	return scalar nodes = `nodes'
	return local type "`type'"
	return local ties "`ties'"
	return local attribute "`attribute'"
	return local vars "`vars'"
	if "`type'" == "continuous" {
		return local method "`method'"
		return local normalize "`normalize'"
	}
	else return scalar correction = `correction'
	capture confirm variable `generate'_`: word 1 of `sfx'', exact
end

capture mata: mata drop nwegos_row()
capture mata: mata drop nwegos_codes()
capture mata: mata drop nwegos_h()
capture mata: mata drop nwegos_cat()
capture mata: mata drop nwegos_pearson()
capture mata: mata drop nwegos_con()
mata:
// the ties of ego i to every node, as a row vector: out = the ties ego sends, in = the ties ego receives,
// any = the larger of the two values, reciprocated = the smaller of the two; a missing value in either cell of the pair
// makes the pair missing (any, reciprocated)
real rowvector nwegos_row(real matrix M, real scalar i, string scalar ties)
{
	real rowvector a, b, v, ok
	a = M[i, .]
	b = M[., i]'
	if (ties == "out") return(a)
	if (ties == "in") return(b)
	if (ties == "any") v = colmax(editmissing(a, 0) \ editmissing(b, 0))
	else v = colmin(editmissing(a, 0) \ editmissing(b, 0))
	ok = !((a :>= .) :| (b :>= .))
	// division by 0 gives missing: the pair is missing where a cell of it is missing
	return(v :/ ok)
}

// codes of the categories of the attribute (0 = missing), sorted by value; sets the local __nwegos_K
real colvector nwegos_codes(string scalar var, real scalar n, real scalar isstr)
{
	real colvector g, rv, rkeys
	real scalar K, k
	string colvector sv, keys

	g = J(n, 1, 0)
	if (isstr) {
		sv = st_sdata(1::n, var)
		K = rows(select(sv, sv :!= ""))
		if (K > 0) {
			keys = uniqrows(select(sv, sv :!= ""))
			K = rows(keys)
		}
		for (k = 1; k <= K; k++) g = g + k :* (sv :== keys[k])
	}
	else {
		rv = st_data(1::n, var)
		K = sum(rv :< .)
		if (K > 0) {
			rkeys = uniqrows(select(rv, rv :< .))
			K = rows(rkeys)
		}
		for (k = 1; k <= K; k++) g = g + k :* (rv :== rkeys[k])
	}
	st_local("__nwegos_K", strofreal(K))
	return(g)
}

// the 13 measures of the 2 x 2 table of ego's ties (a: tie, same category; b: tie, other category; c: no tie, same; d: no tie, other)
real rowvector nwegos_h(real scalar a, real scalar b, real scalar c, real scalar d, real scalar k)
{
	real rowvector out
	real scalar n, ad, bc, h, hstar, coleman, ei, jac, adk, bck, odds, logodds, yules, bona
	real scalar g1, g2, f1, f2, kappa, den, phi, num
	out = J(1, 13, .)
	n = a + b + c + d
	if (a + b == 0) return(out)
	ad = a * d
	bc = b * c
	// H*, Coleman's index and kappa are ratios of differences that are exactly 0 for some tables; they are written with the
	// integer counts (the numerator num = a n - g1 f1 is exact), so that 0 / 0 is missing and not a rounding error
	g1 = a + b
	g2 = c + d
	f1 = a + c
	f2 = b + d
	num = a * n - g1 * f1
	h = a / g1
	hstar = num / (g1 * n)
	coleman = (num >= 0 ? num / (g1 * f2) : num / (g1 * f1))
	ei = (b - a) / (a + b)
	jac = (a + b + c > 0 ? a / (a + b + c) : .)
	adk = (a + k) * (d + k)
	bck = (b + k) * (c + k)
	odds = .
	logodds = .
	if (bck > 0 & adk > 0) {
		odds = adk / bck
		logodds = ln(odds)
	}
	yules = (adk + bck > 0 ? (adk - bck) / (adk + bck) : .)
	bona = (abs(ad - bc) > 1e-12 ? (ad - sqrt(a * b * c * d)) / (ad - bc) : .)
	kappa = (g1 * f1 < n * n ? num / (min((g1, f1)) * n - g1 * f1) : .)
	den = f1 * f2 * g1 * g2
	phi = (den > 0 ? (ad - bc) / sqrt(den) : .)
	out = (h, hstar, coleman, ei, jac, yules, kappa, phi, bona, odds, logodds, a, b)
	return(out)
}

void nwegos_cat(real matrix M, real colvector g, string scalar ties, real scalar corr, string rowvector vnames)
{
	real scalar n, i
	real matrix R
	real rowvector x, use, tie, same
	n = rows(M)
	R = J(n, 13, .)
	for (i = 1; i <= n; i++) {
		if (g[i] == 0) continue
		x = nwegos_row(M, i, ties)
		use = (x :< .) :& (g' :> 0)
		use[i] = 0
		tie = (x :> 0) :& use
		same = (g' :== g[i]) :& use
		R[i, .] = nwegos_h(sum(tie :& same), sum(tie :& !same), sum(!tie :& same :& use), sum(!tie :& !same :& use), corr)
	}
	(void) st_addvar("double", vnames)
	st_store((1::n), vnames, R)
}

// Pearson correlation with the population moments; missing when there is no case or either variance is (nearly) 0
real scalar nwegos_pearson(real colvector x, real colvector y)
{
	real scalar k, mx, my, vx, vy
	k = rows(x)
	if (k == 0) return(.)
	mx = sum(x) / k
	my = sum(y) / k
	vx = sum((x :- mx) :^ 2) / k
	vy = sum((y :- my) :^ 2) / k
	if (vx < 1e-15 | vy < 1e-15) return(.)
	return(sum((x :- mx) :* (y :- my)) / k / sqrt(vx * vy))
}

void nwegos_con(real matrix M, real colvector val, string scalar ties, string scalar normalize, string scalar methods, string rowvector vnames)
{
	real scalar n, i, mth, nm, mu, mcssq, sdv, ysd
	real matrix R
	real colvector an, sim, yy, xx, tie, ok, y, idx
	real rowvector x
	string rowvector ms
	real scalar ai
	n = rows(M)
	ms = tokens(methods)
	nm = cols(ms)
	R = J(n, nm, .)
	an = val
	ok = select(val, val :< .)
	if (rows(ok) > 0) {
		mu = sum(ok) / rows(ok)
		mcssq = sum((ok :- mu) :^ 2)
		if (normalize == "additive") an = val :- mu
		else if (normalize == "ratio") {
			if (sqrt(mcssq) > 1e-12) an = val :/ sqrt(mcssq)
		}
		else if (normalize == "interval") {
			sdv = sqrt(mcssq / rows(ok))
			if (sdv > 1e-12) an = (val :- mu) :/ sdv
		}
	}
	for (i = 1; i <= n; i++) {
		x = nwegos_row(M, i, ties)
		idx = vec(selectindex((1..n) :!= i))
		tie = (x')[idx]
		y = an[idx]
		ai = an[i]
		for (mth = 1; mth <= nm; mth++) {
			if (ai >= .) sim = J(n - 1, 1, .)
			else if (ms[mth] == "zegers") sim = (2 * ai :* y) :/ ((ai ^ 2 :+ y :^ 2) :/ (abs(ai ^ 2 :+ y :^ 2) :> 1e-12))
			else if (ms[mth] == "minovermax") {
				xx = J(n - 1, 1, ai)
				if (abs(ai) < 1e-12) xx = J(n - 1, 1, .01)
				yy = y
				if (rows(selectindex(abs(y) :< 1e-12)) > 0) yy[selectindex(abs(y) :< 1e-12)] = J(rows(selectindex(abs(y) :< 1e-12)), 1, .01)
				sim = ((xx :< yy) :* xx) :+ ((xx :>= yy) :* yy)
				sim = sim :/ (((xx :< yy) :* yy) :+ ((xx :>= yy) :* xx))
				if (rows(selectindex(abs(ai :- y) :< 1e-12)) > 0) sim[selectindex(abs(ai :- y) :< 1e-12)] = J(rows(selectindex(abs(ai :- y) :< 1e-12)), 1, 1)
				if (rows(selectindex(y :>= .)) > 0) sim[selectindex(y :>= .)] = J(rows(selectindex(y :>= .)), 1, .)
			}
			else if (ms[mth] == "absdiff") sim = abs(ai :- y)
			else if (ms[mth] == "sqdiff") sim = (ai :- y) :^ 2
			else if (ms[mth] == "product") sim = ai :* y
			else sim = -abs(ai :- y)
			ok = (sim :< .) :& (tie :< .)
			R[i, mth] = nwegos_pearson(select(tie, ok), select(sim, ok))
		}
	}
	(void) st_addvar("double", vnames)
	st_store((1::n), vnames, R)
}
end
