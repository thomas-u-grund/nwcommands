*! nwbackbone: backbone extraction for valued networks and bipartite projections: global, disparity, lans, mlf, sdsm, fdsm, fixedrow, fixedcol, fixedfill; noisecorrected, mst, strongest, metric, ultrametric, salience, doublystochastic, polya, gloss, ecm, hbackbone
capture program drop nwbackbone
program nwbackbone, rclass
	version 15
	syntax [anything(name=netname)] , Method(string) [ALpha(real 0.05) THReshold(numlist min=1 max=2) MTC(string) ///
		SIGned KEEPvalues MISSingaszero Project(integer 1) TRIals(integer 0) seed(integer -1) GENerate(string) name(string) replace silent ///
		TOP(numlist max=1 integer) SCores A(numlist max=1 >=0)]
	if "`name'" != "" {
		if "`generate'" != "" & "`generate'" != "`name'" {
			di "{err}{p 0 0 2}Specify {bf:name()} or {bf:generate()}, not both ({bf:generate()} is the older spelling of {bf:name()}).{p_end}"
			exit 198
		}
		local generate "`name'"
	}

	local method = lower("`method'")
	_opts_oneof "global disparity lans mlf noisecorrected polya gloss ecm mst strongest metric ultrametric salience doublystochastic hbackbone sdsm fdsm fixedrow fixedcol fixedfill" "method" "`method'"
	// structural methods keep ties by a rule, without a test
	local structural = inlist("`method'", "mst", "strongest", "metric", "ultrametric", "salience", "doublystochastic", "hbackbone")
	local weighted = `structural' | inlist("`method'", "global", "disparity", "lans", "mlf", "noisecorrected", "polya", "gloss", "ecm")
	if "`a'" != "" & "`method'" != "polya" {
		di "{err}{bf:a()} is only for {bf:method(polya)}."
		exit 198
	}
	if "`method'" == "polya" & "`a'" == "" local a 1
	if inlist("`method'", "polya", "gloss") & "`signed'" != "" {
		di "{err}{bf:signed} is not available with {bf:method(`method')}."
		exit 198
	}
	if `structural' {
		if "`signed'" != "" | "`mtc'" != "" | "`missingaszero'" != "" {
			di "{err}{p 0 0 2}{bf:signed}, {bf:mtc()} and {bf:missingaszero} belong to the methods that test ties; {bf:method(`method')} tests nothing.{p_end}"
			exit 198
		}
	}
	if "`method'" == "strongest" {
		if "`top'" == "" local top = 1
		if `top' < 1 {
			di "{err}top() must be a positive integer."
			exit 198
		}
	}
	else if "`top'" != "" {
		di "{err}{bf:top()} is only for {bf:method(strongest)}."
		exit 198
	}
	if "`top'" == "" local top 0
	if "`scores'" != "" {
		if !inlist("`method'", "salience", "doublystochastic") {
			di "{err}{bf:scores} is only for {bf:method(salience)} and {bf:method(doublystochastic)}."
			exit 198
		}
		if "`keepvalues'" != "" {
			di "{err}Specify {bf:scores} or {bf:keepvalues}, not both."
			exit 198
		}
	}
	if "`mtc'" == "" local mtc "none"
	if !inlist("`mtc'", "none", "holm", "hochberg", "hommel", "bonferroni", "BH", "BY", "fdr") {
		di "{err}mtc() must be one of {bf:none holm hochberg hommel bonferroni BH BY fdr}."
		exit 198
	}
	if `alpha' < 0 | `alpha' > 1 {
		di "{err}alpha() must be a number between 0 and 1."
		exit 198
	}
	if "`method'" == "global" {
		if "`threshold'" == "" {
			di "{err}{bf:method(global)} needs the option {bf:threshold()}: ties with a value above it are kept (two numbers keep the ties above the larger one as +1 and the ties below the smaller one as -1)."
			exit 198
		}
		if "`signed'" != "" {
			di "{err}{bf:signed} is not available with {bf:method(global)}; give two numbers in {bf:threshold()} for a signed backbone."
			exit 198
		}
		if "`mtc'" != "none" {
			di "{err}{bf:mtc()} is not available with {bf:method(global)}, which tests nothing."
			exit 198
		}
	}
	else if "`threshold'" != "" {
		if !inlist("`method'", "salience", "doublystochastic") {
			di "{err}{bf:threshold()} is only for {bf:method(global)}, {bf:salience} and {bf:doublystochastic}."
			exit 198
		}
		if `: word count `threshold'' != 1 {
			di "{err}{bf:method(`method')} takes one number in {bf:threshold()}."
			exit 198
		}
	}
	if "`method'" != "fdsm" & `trials' != 0 {
		di "{err}{bf:trials()} is only for {bf:method(fdsm)}."
		exit 198
	}
	if `trials' < 0 {
		di "{err}trials() must be a positive integer."
		exit 198
	}
	if `project' != 1 & `project' != 2 {
		di "{err}project() must be 1 or 2."
		exit 198
	}

	_nwsyntax `netname', max(1)
	_nwmissnote `netname'
	if `nodes' < 3 {
		di "{err}The network needs at least 3 nodes."
		exit 198
	}
	if `weighted' {
		if "`is2mode'" == "true" {
			di "{err}{p 0 0 2}{bf:method(`method')} extracts the backbone of a one-mode valued network; {bf:`netname'} is two-mode. Use {bf:sdsm}, {bf:fdsm}, {bf:fixedrow}, {bf:fixedcol} or {bf:fixedfill} for its projection, or make a weighted projection first ({help nwproject}).{p_end}"
			exit 198
		}
		if `project' != 1 {
			di "{err}{bf:project()} is only for a two-mode network."
			exit 198
		}
		if inlist("`method'", "mst", "gloss", "ecm") & "`directed'" == "true" {
			di "{err}{p 0 0 2}{bf:method(`method')} is defined for undirected networks; {bf:`netname'} is directed (see {help nwsym}).{p_end}"
			exit 198
		}
	}
	else {
		if "`is2mode'" != "true" {
			di "{err}{p 0 0 2}{bf:method(`method')} extracts the backbone of the projection of a two-mode network; {bf:`netname'} is one-mode. Use {bf:global}, {bf:disparity}, {bf:lans} or {bf:mlf} for a valued one-mode network.{p_end}"
			exit 198
		}
	}
	local name "`generate'"
	if "`name'" == "" {
		local name "backbone"
		if "`replace'" == "" {
			_nwdefaultname `name'
			local name "`__freename'"
		}
	}
	if `seed' != -1 set seed `seed'

	// the data
	nwtomatafast `netname'
	local srcmata "`r(mata)'"
	local trh = 0
	local tr1 = 0
	local tr2 = 0
	if "`threshold'" != "" {
		local tr1 : word 1 of `threshold'
		local tr2 : word 2 of `threshold'
		if "`tr2'" == "" local tr2 = `tr1'
		else if `tr2' > `tr1' {
			local tmp = `tr1'
			local tr1 = `tr2'
			local tr2 = `tmp'
		}
		local trh : word count `threshold'
	}
	tempname M tri nm
	mata: `M' = editmissing(`srcmata', 0)
	if `weighted' {
		// self-loops are not ties of the backbone and do not enter the node totals
		mata: _diag(`M', 0)
		mata: st_local("isbin", strofreal(all((`M' :== 0) :| (`M' :== 1))))
		mata: st_local("hasneg", strofreal(min(`M') < 0))
		mata: st_local("nonint", strofreal(any(`M' :!= floor(`M'))))
		if `isbin' {
			mata: mata drop `M'
			di "{err}{p 0 0 2}The network {bf:`netname'} holds only the tie values 0 and 1; a backbone of a valued network needs tie values (for a binary network from a two-mode network see {bf:sdsm} and the other projection methods).{p_end}"
			exit 198
		}
		if `hasneg' & "`method'" != "global" {
			mata: mata drop `M'
			di "{err}{bf:method(`method')} needs non-negative tie values."
			exit 198
		}
		if `nonint' & inlist("`method'", "mlf", "noisecorrected", "polya", "gloss", "ecm") {
			mata: mata drop `M'
			di "{err}{bf:method(`method')} models tie values as counts and needs integer tie values."
			exit 198
		}
		mata: st_local("toobig", strofreal(sum(`M') > 1e15))
		if `toobig' & inlist("`method'", "mlf", "noisecorrected") {
			mata: mata drop `M'
			di "{err}{p 0 0 2}{bf:method(`method')} is limited to networks with a total tie value of at most 1e15; divide the tie values by a common factor first.{p_end}"
			exit 198
		}
		mata: `nm' = `netobj'->get_nodenames()
		local nn = `nodes'
		local dirflag = ("`directed'" == "true")
	}
	else {
		mata: st_local("isbin", strofreal(all((`M' :== 0) :| (`M' :== 1))))
		if !`isbin' {
			mata: mata drop `M'
			di "{err}{p 0 0 2}{bf:method(`method')} needs a binary two-mode network (affiliation matrix); the network {bf:`netname'} has tie values other than 0 and 1.{p_end}"
			exit 198
		}
		mata: `nm' = `netobj'->get_nodenames()
		mata: nw_bb_selmodes(`netobj'->get_modes(), `project', `M', `nm')
		mata: st_local("nn", strofreal(rows(`M')))
		if `nn' < 3 {
			mata: mata drop `M' `nm'
			di "{err}Mode `project' of the network has fewer than 3 nodes."
			exit 198
		}
		local dirflag = 0
	}

	// the backbone
	local mz = ("`missingaszero'" != "")
	local sg = ("`signed'" != "")
	local trg = `trials'
	mata: `tri' = nw_backbone(`M', "`method'", `alpha', "`mtc'", `sg', `mz', `trg', `tr1', `tr2', `trh', `dirflag', "`keepvalues'" != "", `top', "`scores'" != "")
	mata: st_local("nstat", strofreal(rows(`tri')))
	if "`method'" == "noisecorrected" {
		// ties without a p-value: the prior variance of their expected value is zero
		mata: st_local("nnop", strofreal(nw_bb_ncundefined(`M', `dirflag')))
		if `nnop' > 0 & "`silent'" == "" di "{txt}{p 0 0 2}Note: `nnop' tie(s) have no score, because the sender holds all the tie value of the network or the receiver gets all of it; they are not in the backbone.{p_end}"
	}
	mata: mata drop `M'
	if `nzero' > 0 & "`silent'" == "" di "{txt}{p 0 0 2}Note: `nzero' kept tie(s) have the value 0; a network cannot hold such a tie, so they are not in the backbone.{p_end}"

	// the new network
	nwvalidate `name'
	if "`r(exists)'" == "true" {
		if "`replace'" == "" {
			mata: mata drop `tri' `nm'
			di "{err}{p 0 0 2}Network `name' already exists. Specify option {bf:replace} to overwrite it.{p_end}"
			exit 483
		}
		nwdrop `name'
	}
	local und = cond(`dirflag', "", "undirected")
	_nwsetsparse, triplets(`tri') nodes(`nn') name(`name') nodenames(`nm') `und'
	// _nwsyntax of the new network overwrites netname
	local innet "`netname'"
	_nwsyntax `name'
	local prov "backbone (`method') of network `innet'"
	if `weighted' == 0 local prov "`prov', mode `project'"
	if "`method'" == "global" local prov "`prov', threshold `threshold'"
	else if `structural' {
		if "`method'" == "strongest" local prov "`prov', top `top'"
		if "`threshold'" != "" local prov "`prov', threshold `threshold'"
	}
	else local prov "`prov', alpha `alpha', mtc `mtc'"
	if "`method'" == "polya" local prov "`prov', a `a'"
	mata: `netobj'->set_provenance(`"`prov'"')
	capture mata: mata drop `tri' `nm'

	local pct = .
	if `nin' > 0 local pct = 100 * (`nin' - `nout') / `nin'
	return local network "`innet'"
	return local backbone "`name'"
	return local method "`method'"
	return local mtc "`mtc'"
	return scalar alpha = `alpha'
	return scalar nodes = `nn'
	return scalar ties_in = `nin'
	return scalar ties = `nout'
	return scalar removed = `pct'
	return scalar weight_kept = `shweight'
	return scalar nodes_kept = `shnodes'
	if "`method'" == "fdsm" return scalar trials = `ntrials'
	if "`method'" == "polya" return scalar a = `a'
	if "`method'" == "hbackbone" {
		return scalar h_strength = `hstrength'
		return scalar h_bridge = `hbridge'
	}
	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`innet'"
		di "{txt}  Backbone network: {res}`name'{txt} (`nn' nodes)"
		if `weighted' == 0 di "{txt}  Projection of mode: {res}`project'"
		di "{txt}  Method: {res}`method'" _c
		if "`method'" == "global" di "{txt}, threshold {res}`threshold'"
		else if `structural' {
			if "`method'" == "strongest" di "{txt}, top {res}`top'"
			else if "`threshold'" != "" di "{txt}, threshold {res}`threshold'"
			else if "`method'" == "salience" di "{txt}, threshold {res}.5"
			else di ""
		}
		else if "`method'" == "fdsm" di "{txt}, alpha {res}`alpha'{txt}, multiple-testing correction {res}`mtc'{txt}, Monte Carlo draws {res}`ntrials'"
		else di "{txt}, alpha {res}`alpha'{txt}, multiple-testing correction {res}`mtc'"
		if "`method'" == "polya" di "{txt}  a: {res}`a'"
		if "`method'" == "hbackbone" di "{txt}  h-strength: {res}`hstrength'{txt}, h-bridge: {res}`hbridge'"
		di "{txt}  Ties tested: {res}`nin'{txt}; kept: {res}`nout'{txt} (" %4.1f `pct' "{txt}% removed)"
		if `shweight' < . di "{txt}  Kept: {res}" %4.1f `shweight' "{txt}% of the tie weight, {res}" %4.1f `shnodes' "{txt}% of the nodes with a tie"
		else if `shnodes' < . di "{txt}  Kept: {res}" %4.1f `shnodes' "{txt}% of the nodes with a tie"
	}
end

capture mata: mata drop nw_bb_nc()
capture mata: mata drop nw_bb_bbtail()
capture mata: mata drop nw_bb_polya()
capture mata: mata drop nw_bb_gcd()
capture mata: mata drop nw_bb_gloss()
capture mata: mata drop nw_bb_ecmparts()
capture mata: mata drop nw_bb_ecmfit()
capture mata: mata drop nw_bb_ecm()
capture mata: mata drop nw_bb_hindex()
capture mata: mata drop nw_bb_hbackbone()
capture mata: mata drop nw_bb_find()
capture mata: mata drop nw_bb_ncundefined()
capture mata: mata drop nw_bb_ties()
capture mata: mata drop nw_bb_mst()
capture mata: mata drop nw_bb_strongest()
capture mata: mata drop nw_bb_paths()
capture mata: mata drop nw_bb_ds()
capture mata: mata drop nw_bb_selmodes()
capture mata: mata drop nw_backbone()
capture mata: mata drop nw_bb_pvals()
capture mata: mata drop nw_bb_retain()
capture mata: mata drop nw_bb_adjustmat()
capture mata: mata drop nw_bb_padjust()
capture mata: mata drop nw_bb_pmin()
capture mata: mata drop nw_bb_setmiss()
capture mata: mata drop nw_bb_which()
capture mata: mata drop nw_bb_bicm()
capture mata: mata drop nw_bb_bicm_core()
capture mata: mata drop nw_bb_rna()
capture mata: mata drop nw_bb_fdsm()
capture mata: mata drop nw_bb_ntrials()
capture mata: mata drop nw_bb_fixedfill()
capture mata: mata drop nw_bb_lans()
capture mata: mata drop nw_bb_cummax()
capture mata: mata drop nw_bb_ord()
capture mata: mata drop nw_bb_hypcdf()
capture mata: mata drop nw_bb_hyptail()
mata:
// Replaces the n x n matrix M by the incidence block of the chosen mode (rows: the nodes of mode `mode', columns:
// the nodes of the other mode) and nm by the names of the chosen mode.
void nw_bb_selmodes(string rowvector modes, real scalar mode, real matrix M, string rowvector nm)
{
	real colvector s1, s2
	s1 = selectindex(modes :== strofreal(mode))'
	s2 = selectindex(modes :!= strofreal(mode))'
	M = M[s1, s2]
	nm = nm[1, s1']
}

// noise-corrected filter (Coscia and Neffke 2017): the transformed lift of a tie divided by its posterior standard
// deviation is compared with a standard normal distribution; prior and variance as in the authors' code
void nw_bb_nc(real matrix A, real matrix upper, real matrix lower)
{
	real scalar n
	real colvector ni, nj
	real matrix NN, mu, va, al, be, ep, vn, kap, lift, sc, der, z
	n = sum(A)
	ni = rowsum(A)
	nj = colsum(A)'
	NN = ni * nj'
	mu = NN :/ n^2
	va = NN :* ((n :- ni) * (n :- nj)') :/ (n^4 * (n - 1))
	al = (mu :^ 2 :/ va) :* (1 :- mu) - mu
	be = (mu :/ va) :* (1 :- mu :^ 2) - (1 :- mu)
	ep = (al + A) :/ (al + A + (n :- A) + be)
	vn = ep :* (1 :- ep) :* n
	kap = n :/ NN
	lift = kap :* A
	sc = (lift :- 1) :/ (lift :+ 1)
	der = 2 :* (kap + A :* (1 :/ NN - n :* ((J(1, rows(A), 1) # ni) + (J(rows(A), 1, 1) # nj')) :/ NN :^ 2)) :/ (lift :+ 1) :^ 2
	z = sc :/ sqrt(vn :* der :^ 2)
	upper = normal(-z)
	lower = normal(z)
	if (all(A :== A')) {
		upper = nw_bb_pmin(upper, upper')
		lower = nw_bb_pmin(lower, lower')
	}
}

// (row, column, value) of the positive cells off the diagonal; undirected: the upper triangle only
real matrix nw_bb_ties(real matrix A, real scalar directed)
{
	real colvector k, i, j, keep
	real scalar n
	n = rows(A)
	k = selectindex(vec(A :> 0))
	if (rows(k) == 0) return(J(0, 3, .))
	i = mod(k :- 1, n) :+ 1
	j = floor((k :- 1) :/ n) :+ 1
	keep = selectindex(directed ? (i :!= j) : (i :< j))
	if (rows(keep) == 0) return(J(0, 3, .))
	return((i[keep], j[keep], vec(A)[k[keep]]))
}

// number of ties whose noise-corrected variance is zero (the sender or the receiver holds the whole total)
real scalar nw_bb_ncundefined(real matrix A, real scalar directed)
{
	real scalar n, m
	real matrix U
	n = sum(A)
	U = (A :> 0) :& ((rowsum(A) :== n) * J(1, cols(A), 1) :| J(rows(A), 1, 1) * (colsum(A) :== n))
	_diag(U, 0)
	m = sum(U)
	if (!directed) m = m / 2
	return(m)
}

real scalar nw_bb_find(real colvector par, real scalar node)
{
	real scalar i
	i = node	// Mata passes arguments by reference: do not change the caller's variable
	while (par[i] != i) {
		par[i] = par[par[i]]
		i = par[i]
	}
	return(i)
}

// upper tail P(X >= w) of the beta-binomial distribution with n = s trials, alpha = 1/a, beta = (k-1)/a (Polya urn
// filter, Marcaccioli and Livan 2019); a = 0 is the binomial with probability 1/k. A node with one tie gives 1.
real scalar nw_bb_bbtail(real scalar w, real scalar s, real scalar k, real scalar a)
{
	real scalar al, be, c, r
	real colvector x
	if (k <= 1 | w <= 0) return(1)
	if (a < 1e-8) return(binomialtail(s, w, 1 / k))
	al = 1 / a
	be = (k - 1) / a
	c = lngamma(s + 1) - lngamma(s + al + be) + lngamma(al + be) - lngamma(al) - lngamma(be)
	// the shorter side first: 1 minus the sum below w is precise enough unless the tail is small
	if (w <= s - w) {
		x = (0::(w - 1))
		r = 1 - sum(exp(c :- lngamma(x :+ 1) :- lngamma((s + 1) :- x) :+ lngamma(x :+ al) :+ lngamma((s :- x) :+ be)))
		if (r > 0.01) return(min((1, r)))
	}
	x = (w::s)
	r = sum(exp(c :- lngamma(x :+ 1) :- lngamma((s + 1) :- x) :+ lngamma(x :+ al) :+ lngamma((s :- x) :+ be)))
	return(min((1, r)))
}

// p-values of the Polya urn filter: the smaller of the test at the sender (its ties) and at the receiver (ties to it)
real matrix nw_bb_polya(real matrix A0, real scalar a)
{
	real matrix A, E, P
	real colvector kout, sout, kin, sin
	real scalar n, t, i, j
	A = A0
	_diag(A, 0)
	n = rows(A)
	kout = rowsum(A :!= 0)
	sout = rowsum(A)
	kin = colsum(A :!= 0)'
	sin = colsum(A)'
	if (max(sout) > 1e7 | max(sin) > 1e7) {
		errprintf("{p 0 0 2}nwbackbone: method(polya) is limited to nodes with a total tie value of at most 10,000,000.{p_end}\n")
		exit(198)
	}
	P = J(n, n, 1)
	E = nw_bb_ties(A, 1)
	for (t = 1; t <= rows(E); t++) {
		i = E[t, 1]
		j = E[t, 2]
		P[i, j] = min((nw_bb_bbtail(E[t, 3], sout[i], kout[i], a), nw_bb_bbtail(E[t, 3], sin[j], kin[j], a)))
	}
	return(P)
}

real scalar nw_bb_gcd(real colvector v)
{
	real scalar g, i, a, b, r
	g = v[1]
	for (i = 2; i <= rows(v) & g > 1; i++) {
		a = g
		b = v[i]
		while (b > 0) {
			r = mod(a, b)
			a = b
			b = r
		}
		g = a
	}
	return(g)
}

// GloSS filter (Radicchi, Ramasco and Fortunato 2011), undirected, integer values: null values are drawn from the
// distribution of all tie values, conditional on the strengths and degrees of the two nodes of the tie
real matrix nw_bb_gloss(real matrix A0)
{
	real matrix A, E, F, P
	real colvector w, u, pu, k, s, need, idx, cur, nxt, term, ok, uu
	real scalar n, g, t, i, j, d, D, L, v, pos, den
	A = A0
	_diag(A, 0)
	n = rows(A)
	P = J(n, n, 1)
	E = nw_bb_ties(A, 0)
	if (rows(E) == 0) return(P)
	g = nw_bb_gcd(E[., 3])
	A = A :/ g
	E[., 3] = E[., 3] :/ g
	w = sort(E[., 3], 1)
	u = uniqrows(w)
	pu = J(rows(u), 1, 0)
	for (t = 1; t <= rows(u); t++) pu[t] = sum(w :== u[t]) / rows(w)
	k = rowsum(A :!= 0)
	s = rowsum(A)
	if (max(k) < 2) return(P)
	need = uniqrows(select(k, k :> 1) :- 1)
	D = max(need)
	L = max(s) + 1
	if (D * L * rows(u) > 2e9 | rows(need) * L > 5e7) {
		errprintf("{p 0 0 2}nwbackbone: method(gloss) would need too large convolutions for this network (the largest degree times the largest strength times the number of different tie values is too big). Recode the tie values into fewer or smaller integers, or use another method.{p_end}\n")
		exit(198)
	}
	// F[., h]: distribution (up to a constant factor) of the sum of need[h] null values, on 0, ..., max strength
	F = J(L, rows(need), 0)
	cur = J(L, 1, 0)
	cur[1] = 1
	pos = 1
	for (d = 1; d <= D; d++) {
		nxt = J(L, 1, 0)
		for (t = 1; t <= rows(u); t++) {
			v = u[t]
			nxt[|v + 1 \ L|] = nxt[|v + 1 \ L|] + pu[t] :* cur[|1 \ L - v|]
		}
		cur = nxt :/ max(nxt)
		if (d == need[pos]) {
			F[., pos] = cur
			pos++
		}
	}
	idx = J(n, 1, 0)
	for (i = 1; i <= n; i++) if (k[i] > 1) idx[i] = selectindex(need :== k[i] - 1)
	for (t = 1; t <= rows(E); t++) {
		i = E[t, 1]
		j = E[t, 2]
		if (k[i] < 2 | k[j] < 2) continue
		ok = selectindex((u :<= s[i]) :& (u :<= s[j]))
		uu = u[ok]
		term = pu[ok] :* F[(s[i] + 1) :- uu, idx[i]] :* F[(s[j] + 1) :- uu, idx[j]]
		den = sum(term)
		if (den <= 0) {
			errprintf("{p 0 0 2}nwbackbone: method(gloss): the null probabilities of a tie are too small to be computed (tie values that differ very much).{p_end}\n")
			exit(430)
		}
		P[i, j] = P[j, i] = min((1, sum(term :* (uu :>= E[t, 3])) / den))
	}
	return(P)
}

// enhanced configuration model: p = probability of a tie, q = y_i y_j; returns the log likelihood
real scalar nw_bb_ecmparts(real colvector a, real colvector b, real colvector k, real colvector s, real matrix p, real matrix q)
{
	real matrix bb, rq, d, lz
	real colvector one
	one = J(rows(b), 1, 1)
	bb = b * one' + one * b'
	_diag(bb, -1)
	q = exp(bb)
	d = 1 :- q
	rq = exp(a * one' + one * a' + bb)
	p = rq :/ (d + rq)
	lz = ln(d + rq) - ln(d)
	_diag(p, 0)
	_diag(q, 0)
	_diag(lz, 0)
	// outside the parameter space (y_i y_j >= 1), or overflow: sum() would skip the missing terms
	if (max(q) >= 1 | hasmissing(lz) | hasmissing(p)) return(.)
	return(sum(k :* a) + sum(s :* b) - sum(lz) / 2)
}

// maximum likelihood by damped Newton steps (the likelihood is concave in a = ln x and b = ln y), so that expected
// degrees and strengths equal the observed ones. k, s: degrees and strengths, all positive. Returns the largest
// relative difference that remains.
real scalar nw_bb_ecmfit(real colvector k, real colvector s, real matrix p, real matrix q)
{
	real colvector a, b, gk, gs, g, dg, step, na, nb, sb
	real matrix Va, C, Vw, H, d, p1, q1
	real scalar m, it, err, lam, ll, ll1, t, tries, E, done
	m = rows(k)
	E = sum(k) / 2
	b = J(m, 1, ln(max((0.1, sqrt(max((0, 1 - E / (sum(s) / 2))))))))
	a = ln(k :/ sqrt(2 * E)) :+ ln(1 - exp(2 * b[1])) / 2
	lam = 1e-8
	ll = nw_bb_ecmparts(a, b, k, s, p = ., q = .)
	for (it = 1; it <= 1000; it++) {
		d = 1 :- q
		gk = k - rowsum(p)
		gs = s - rowsum(p :/ d)
		err = max((max(abs(gk) :/ k), max(abs(gs) :/ s)))
		if (err < 1e-9) break
		Va = p :* (1 :- p)
		C = Va :/ d
		Vw = p :* (1 :+ q :- p) :/ (d :^ 2)
		_diag(Va, 0)
		_diag(C, 0)
		_diag(Vw, 0)
		H = (Va + diag(rowsum(Va)), C + diag(rowsum(C))) \ (C + diag(rowsum(C)), Vw + diag(rowsum(Vw)))
		g = gk \ gs
		dg = sqrt(diagonal(H))
		dg = editvalue(dg, 0, 1)
		H = H :/ (dg * dg')
		done = 0
		for (tries = 1; tries <= 30 & !done; tries++) {
			step = cholsolve(H + lam * I(2 * m), g :/ dg) :/ dg
			if (!hasmissing(step)) {
				t = min((1, 4 / max(abs(step))))
				while (t > 1e-6) {
					na = a + t * step[|1 \ m|]
					nb = b + t * step[|m + 1 \ 2 * m|]
					sb = sort(nb, -1)
					if (sb[1] + sb[2] < 0) {
						ll1 = nw_bb_ecmparts(na, nb, k, s, p1 = ., q1 = .)
						if (ll1 < . & ll1 >= ll - 1e-12 * (1 + abs(ll))) {
							done = 1
							break
						}
					}
					t = t / 2
				}
			}
			if (!done) lam = max((lam, 1e-8)) * 100
		}
		if (!done) break
		a = na
		b = nb
		p = p1
		q = q1
		ll = ll1
		lam = max((lam / 10, 1e-12))
	}
	d = 1 :- q
	return(max((max(abs(k - rowsum(p)) :/ k), max(abs(s - rowsum(p :/ d)) :/ s))))
}

// enhanced configuration model (Gemmetto, Cardillo and Garlaschelli 2017), undirected, integer values:
// upper = P(W >= w), lower = P(W <= w)
void nw_bb_ecm(real matrix A0, real matrix upper, real matrix lower)
{
	real matrix A, P, Q, p, q
	real colvector k, s, ix
	real scalar n, err
	A = A0
	_diag(A, 0)
	n = rows(A)
	k = rowsum(A :!= 0)
	s = rowsum(A)
	P = Q = J(n, n, 0)
	ix = selectindex(k :> 0)
	if (rows(ix) > 5000) {
		errprintf("{p 0 0 2}nwbackbone: method(ecm) is limited to 5,000 nodes with a tie.{p_end}\n")
		exit(198)
	}
	if (rows(ix) > 1) {
		p = q = .
		err = nw_bb_ecmfit(k[ix], s[ix], p, q)
		if (!(err <= 1e-6)) {
			errprintf("{p 0 0 2}nwbackbone: method(ecm): the model fit did not converge (largest relative difference between expected and observed degree or strength: %g). Use another method.{p_end}\n", err)
			exit(430)
		}
		P[ix, ix] = p
		Q[ix, ix] = q
	}
	upper = (A :== 0) :+ ((A :> 0) :* P :* (Q :^ ((A :- 1) :* (A :> 0))))
	lower = 1 :- P :* Q :^ A
}

// h index: the largest h such that at least h of the values are h or larger
real scalar nw_bb_hindex(real colvector v)
{
	real colvector x
	if (rows(v) == 0) return(0)
	x = sort(v, -1)
	return(sum((x :+ 1e-9) :>= (1::rows(x))))
}

// h-backbone (Zhang, Stanley and Ye 2018): ties whose value reaches the h-strength, together with the ties whose edge
// betweenness over all ordered pairs, divided by the number of nodes (compiled kernel), reaches the h-bridge
real matrix nw_bb_hbackbone(real matrix A, real scalar directed)
{
	real matrix E, T, BT, res
	real rowvector aux
	real scalar n, st, t, hs, hb
	real colvector br
	n = rows(A)
	st_local("hstrength", "0")
	st_local("hbridge", "0")
	E = nw_bb_ties(A, 1)
	if (rows(E) == 0) return(J(n, n, 0))
	if (nwg_comb_version() < 17) {
		errprintf("{p 0 0 2}nwbackbone: method(hbackbone) needs the current compiled plugin of nwcommands; reinstall nwcommands.{p_end}\n")
		exit(601)
	}
	res = nwg_comb(65, n, E[., (1, 2)], J(0, 1, .), (0, directed, 0, 1), aux = ., st = .)
	if (st != 0) nwg_fail(st, "nwbackbone")
	BT = J(n, n, 0)
	for (t = 1; t <= rows(E); t++) BT[E[t, 1], E[t, 2]] = res[t, 1]
	if (!directed) BT = BT + BT'
	BT = BT :/ n
	T = nw_bb_ties(A, directed)
	br = J(rows(T), 1, 0)
	for (t = 1; t <= rows(T); t++) br[t] = BT[T[t, 1], T[t, 2]]
	hs = nw_bb_hindex(T[., 3])
	hb = nw_bb_hindex(br)
	st_local("hstrength", strofreal(hs))
	st_local("hbridge", strofreal(hb))
	// an h index of 0 selects nothing
	return((A :> 0) :& (((A :>= hs) :& (hs > 0)) :| ((BT :>= hb - 1e-9) :& (hb > 0))))
}

// maximum spanning forest of an undirected network (Kruskal; equal values are taken in node order)
real matrix nw_bb_mst(real matrix A)
{
	real matrix E, B
	real colvector par
	real scalar n, i, k, a, b
	n = rows(A)
	E = nw_bb_ties(A, 0)
	B = J(n, n, 0)
	if (rows(E) == 0) return(B)
	E = E[order((-E[., 3], E[., 1], E[., 2]), (1, 2, 3)), .]
	par = (1::n)
	for (i = 1; i <= rows(E); i++) {
		a = nw_bb_find(par, E[i, 1])
		b = nw_bb_find(par, E[i, 2])
		if (a == b) continue
		par[a] = b
		B[E[i, 1], E[i, 2]] = B[E[i, 2], E[i, 1]] = 1
	}
	return(B)
}

// the top strongest ties of every node (all ties equal to the last one are kept); undirected: kept by either end
real matrix nw_bb_strongest(real matrix A, real scalar top, real scalar directed)
{
	real matrix B
	real colvector v
	real scalar i, n
	n = rows(A)
	B = J(n, n, 0)
	for (i = 1; i <= n; i++) {
		v = select(A[i, .]', A[i, .]' :> 0)
		if (rows(v) == 0) continue
		v = sort(v, -1)
		B[i, .] = (A[i, .] :>= v[min((top, rows(v)))])
	}
	if (!directed) B = (B :| B')
	return(B)
}

// shortest paths with tie length 1/value (compiled kernel): S = salience of every arc, K = 1 if no path is shorter
void nw_bb_paths(real matrix A, real scalar minimax, real matrix S, real matrix K)
{
	real scalar n, m, st, i
	real rowvector aux
	real colvector ix, ei, ej
	real matrix res
	n = rows(A)
	S = K = J(n, n, 0)
	ix = selectindex(vec(A :> 0))
	m = rows(ix)
	if (m == 0) return
	if (nwg_comb_version() < 18) {
		errprintf("{p 0 0 2}nwbackbone: this method needs the current compiled plugin of nwcommands; reinstall nwcommands.{p_end}\n")
		exit(601)
	}
	ei = mod(ix :- 1, n) :+ 1
	ej = floor((ix :- 1) :/ n) :+ 1
	res = nwg_comb(67, n, (ei, ej, 1 :/ vec(A)[ix]), J(0, 1, .), (minimax), aux = ., st = .)
	if (st != 0) nwg_fail(st, "nwbackbone")
	for (i = 1; i <= m; i++) {
		S[ei[i], ej[i]] = res[i, 1] / n
		K[ei[i], ej[i]] = res[i, 2]
	}
}

// doubly stochastic filter (Slater 2009): Sinkhorn-Knopp scaling, then either a threshold on the scaled values or the
// largest values until every connected component is connected again
real matrix nw_bb_ds(real matrix A, real scalar thr, real scalar directed, real matrix S)
{
	real matrix D, B, E
	real colvector r, c, par, comp, ix, sub
	real scalar n, it, i, k, a, b, size, joined, h, floorv, conv
	n = rows(A)
	D = A
	conv = 0
	for (it = 1; it <= 1000; it++) {
		r = rowsum(D)
		D = editmissing(D :/ r, 0)
		c = colsum(D)'
		D = editmissing(D :/ c', 0)
		r = rowsum(D)
		c = colsum(D)'
		if (max(abs(select(r, r :> 0) :- 1)) < 1e-8 & max(abs(select(c, c :> 0) :- 1)) < 1e-8) {
			conv = 1
			break
		}
	}
	if (!conv) {
		errprintf("{p 0 0 2}nwbackbone: method(doublystochastic): the rows and columns of this network could not be scaled to sums of 1 in 1,000 steps; the pattern of its ties may allow no solution (a star, for example). Use another method.{p_end}\n")
		exit(430)
	}
	S = directed ? D : sqrt(D :* D')
	B = J(n, n, 0)
	if (thr < .) return((S :> thr) :& (A :> 0))
	// the links, strongest first (undirected: each pair once)
	E = nw_bb_ties(S, directed)
	if (rows(E) == 0) return(B)
	E = E[order((-E[., 3], E[., 1], E[., 2]), (1, 2, 3)), .]
	par = (1::n)
	for (i = 1; i <= rows(E); i++) {
		a = nw_bb_find(par, E[i, 1])
		b = nw_bb_find(par, E[i, 2])
		if (a != b) par[a] = b
	}
	comp = J(n, 1, 0)
	for (i = 1; i <= n; i++) comp[i] = nw_bb_find(par, i)
	par = (1::n)
	ix = uniqrows(comp[E[., 1]])
	for (h = 1; h <= rows(ix); h++) {
		sub = selectindex(comp[E[., 1]] :== ix[h])
		size = sum(comp :== ix[h])
		joined = 1
		i = 1
		while (i <= rows(sub) & joined < size) {
			floorv = E[sub[i], 3] * (1 - 1e-8)
			while (i <= rows(sub)) {
				k = sub[i]
				if (E[k, 3] < floorv) break
				a = nw_bb_find(par, E[k, 1])
				b = nw_bb_find(par, E[k, 2])
				if (a != b) {
					par[a] = b
					joined++
				}
				B[E[k, 1], E[k, 2]] = 1
				if (!directed) B[E[k, 2], E[k, 1]] = 1
				i++
			}
		}
	}
	return(B)
}

// stable ascending order of p (ties by position)
real colvector nw_bb_ord(real colvector p, real scalar desc)
{
	real scalar n
	n = rows(p)
	if (desc) return(order((-p, (1::n)), (1, 2)))
	return(order((p, (1::n)), (1, 2)))
}

real colvector nw_bb_cummax(real colvector x)
{
	real colvector y
	real scalar i
	y = x
	for (i = 2; i <= rows(y); i++) if (y[i] < y[i-1]) y[i] = y[i-1]
	return(y)
}

// elementwise minimum, missing if either is missing
real matrix nw_bb_pmin(real matrix X, real matrix Y)
{
	real matrix Z
	Z = (X :< Y) :* X + (X :>= Y) :* Y
	return(Z)
}

void nw_bb_setmiss(real matrix X, real matrix mask)
{
	real scalar j
	real colvector i
	for (j = 1; j <= cols(X); j++) {
		i = selectindex(mask[., j])
		if (rows(i) > 0) X[i, j] = J(rows(i), 1, .)
	}
}

// R's p.adjust for a vector without missing values (n = its length)
real colvector nw_bb_padjust(real colvector p, string scalar method)
{
	real scalar n, m, q1, qq
	real colvector o, ro, ix, v, pp, q, pa, v1
	real rowvector i1, i2
	n = rows(p)
	if (n <= 1) return(p)
	if (method == "fdr") method = "BH"
	if (n == 2 & method == "hommel") method = "hochberg"
	ix = (1::n)
	if (method == "bonferroni") {
		v = p :* n
		return(v :* (v :<= 1) :+ (v :> 1))
	}
	if (method == "holm") {
		o = nw_bb_ord(p, 0)
		ro = order(o, 1)
		v = nw_bb_cummax((n :+ 1 :- ix) :* p[o])
		v = v :* (v :<= 1) :+ (v :> 1)
		return(v[ro])
	}
	if (method == "hochberg" | method == "BH" | method == "BY") {
		o = nw_bb_ord(p, 1)
		ro = order(o, 1)
		// i = n, n-1, ..., 1 along the descending order
		if (method == "hochberg") v = (1::n) :* p[o]
		else {
			qq = 1
			if (method == "BY") qq = sum(1 :/ (1::n))
			v = (n :/ (n :+ 1 :- ix)) :* qq :* p[o]
		}
		// cumulative minimum
		for (m = 2; m <= n; m++) if (v[m] > v[m-1]) v[m] = v[m-1]
		v = v :* (v :<= 1) :+ (v :> 1)
		return(v[ro])
	}
	// hommel
	o = nw_bb_ord(p, 0)
	ro = order(o, 1)
	pp = p[o]
	q = pa = J(n, 1, min(n :* pp :/ ix))
	for (m = n - 1; m >= 2; m--) {
		i1 = 1..(n - m + 1)
		i2 = (n - m + 2)..n
		q1 = min(m :* pp[i2'] :/ (2::m))
		q[i1'] = nw_bb_pmin(m :* pp[i1'], J(rows(i1'), 1, q1))
		q[i2'] = J(rows(i2'), 1, q[n - m + 1])
		pa = (pa :>= q) :* pa + (pa :< q) :* q
	}
	v = (pa :>= pp) :* pa + (pa :< pp) :* pp
	return(v[ro])
}

// p.adjust over the non-missing cells of a matrix (column-major order as in R)
real matrix nw_bb_adjustmat(real matrix U, string scalar mtc)
{
	real colvector v, idx, a
	real matrix R
	real scalar j, m
	m = rows(U)
	v = vec(U)
	idx = selectindex(v :< .)
	if (rows(idx) == 0) return(U)
	a = nw_bb_padjust(v[idx], mtc)
	v[idx] = a
	R = U
	for (j = 1; j <= cols(U); j++) R[., j] = v[((j - 1) * m + 1)::(j * m)]
	return(R)
}

// the retained ties (1; with sgn: 1 upper tail, -1 lower tail) from the upper (and lower) p-values
real matrix nw_bb_retain(real matrix upper, real matrix lower, real scalar sgn, real scalar alpha, string scalar mtc)
{
	real matrix U, B, ut, neg
	real scalar i, j, n, sym
	n = rows(upper)
	if (!sgn) {
		U = upper
		for (i = 1; i <= n; i++) U[i, i] = .
		if (mtc != "none") {
			sym = all(U :== U')
			if (sym) for (j = 2; j <= n; j++) for (i = 1; i < j; i++) U[i, j] = .
			U = nw_bb_adjustmat(U, mtc)
			if (sym) for (j = 2; j <= n; j++) for (i = 1; i < j; i++) U[i, j] = U[j, i]
		}
		return(U :< alpha)
	}
	alpha = alpha / 2
	U = nw_bb_pmin(upper, lower)
	for (i = 1; i <= n; i++) U[i, i] = .
	neg = (upper :>= lower) :& (upper :< .) :& (lower :< .)
	for (i = 1; i <= n; i++) neg[i, i] = 0
	if (mtc != "none") {
		sym = all(U :== U')
		if (sym) for (j = 2; j <= n; j++) for (i = 1; i < j; i++) U[i, j] = .
		U = nw_bb_adjustmat(U, mtc)
		if (sym) for (j = 2; j <= n; j++) for (i = 1; i < j; i++) U[i, j] = U[j, i]
	}
	B = (U :< alpha)
	return(B :* (1 :- 2 :* neg))
}

// Poisson-binomial tail by the refined normal approximation of the R package backbone (.pb), all pairs at once.
// P = observed counts, probs = row x column probabilities; lower = 1 asks also for the lower tail
void nw_bb_rna(real matrix P, real matrix probs, real scalar sgn, real matrix upper, real matrix lower)
{
	real matrix p2, p3, mu, s2, gm, sg, x
	p2 = probs :^ 2
	p3 = probs :^ 3
	mu = probs * probs'
	s2 = mu - p2 * p2'
	gm = mu - 3 :* (p2 * p2') + 2 :* (p3 * p3')
	sg = sqrt(s2)
	x = (P :- 1 :+ 0.5 :- mu) :/ sg
	upper = normal(-x) - gm :/ (6 :* sg :^ 3) :* (1 :- x :^ 2) :* normalden(x)
	upper = upper :* (upper :>= 0) :* (upper :<= 1) :+ (upper :> 1)
	if (sgn) {
		x = (P :+ 0.5 :- mu) :/ sg
		lower = normal(x) + gm :/ (6 :* sg :^ 3) :* (1 :- x :^ 2) :* normalden(x)
		lower = lower :* (lower :>= 0) :* (lower :<= 1) :+ (lower :> 1)
	}
}

// maximum likelihood of the bipartite configuration model with the degrees of the rows and columns of the incidence
// matrix M (no zero or full degrees); fixed point iteration over the classes of equal degree. Returns the tie
// probabilities.
real matrix nw_bb_bicm_core(real matrix M)
{
	real colvector dr, dc, ur, uc, mr, mc, x, y, gx, gy, ir, ic, sr, sc
	real scalar nr, nc, it, E, err
	real matrix W
	dr = rowsum(M)
	dc = colsum(M)'
	E = sum(dr)
	ur = uniqrows(dr)
	uc = uniqrows(dc)
	nr = rows(ur)
	nc = rows(uc)
	mr = J(nr, 1, 0)
	mc = J(nc, 1, 0)
	ir = J(rows(dr), 1, 0)
	ic = J(rows(dc), 1, 0)
	for (it = 1; it <= nr; it++) {
		ir = ir + (dr :== ur[it]) :* it
		mr[it] = sum(dr :== ur[it])
	}
	for (it = 1; it <= nc; it++) {
		ic = ic + (dc :== uc[it]) :* it
		mc[it] = sum(dc :== uc[it])
	}
	x = ur :/ (sqrt(E) + 1)
	y = uc :/ (sqrt(E) + 1)
	for (it = 1; it <= 100000; it++) {
		// Gauss-Seidel: rows then columns
		W = 1 :/ (1 :+ x * y')
		x = ur :/ (W * (mc :* y))
		W = 1 :/ (1 :+ x * y')
		y = uc :/ (W' * (mr :* x))
		if (mod(it, 5) == 0 | it < 5) {
			W = (x * y') :/ (1 :+ x * y')
			gx = ur - W * mc
			gy = uc - W' * mr
			err = max((max(abs(gx)), max(abs(gy))))
			if (err < 1e-12) break
		}
	}
	x = x[ir, 1]
	y = y[ic, 1]
	W = x * y'
	return(W :/ (1 :+ W))
}

// the positions of the true elements as a column vector (also of none or one)
real colvector nw_bb_which(real colvector v)
{
	if (!any(v)) return(J(0, 1, .))
	return(select((1::rows(v)), v))
}

// BICM probabilities with the structural zeros and ones removed first (as backbone::bicm)
real matrix nw_bb_bicm(real matrix M)
{
	real matrix probs, rb
	real colvector gr, gc, fr, fc, keepr, keepc
	real scalar nr, nc, removed
	nr = rows(M)
	nc = cols(M)
	probs = J(nr, nc, 0)
	gr = (1::nr)
	gc = (1::nc)
	rb = M
	while (rows(rb) > 0 & cols(rb) > 0) {
		removed = 0
		keepr = nw_bb_which(rowsum(rb) :> 0)
		keepc = nw_bb_which(colsum(rb)' :> 0)
		if (rows(keepr) < rows(rb) | rows(keepc) < cols(rb)) {
			removed = 1
			rb = rb[keepr, keepc]
			gr = gr[keepr, 1]
			gc = gc[keepc, 1]
			if (rows(rb) == 0 | cols(rb) == 0) break
		}
		fr = nw_bb_which(rowsum(rb) :== cols(rb))
		fc = nw_bb_which(colsum(rb)' :== rows(rb))
		if (rows(fr) > 0) probs[gr[fr, 1], gc] = J(rows(fr), rows(gc), 1)
		if (rows(fc) > 0) probs[gr, gc[fc, 1]] = J(rows(gr), rows(fc), 1)
		if (rows(fr) + rows(fc) > 0) {
			removed = 1
			keepr = nw_bb_which(rowsum(rb) :< cols(rb))
			keepc = nw_bb_which(colsum(rb)' :< rows(rb))
			rb = rb[keepr, keepc]
			gr = gr[keepr, 1]
			gc = gc[keepc, 1]
		}
		if (!removed) break
	}
	if (rows(rb) > 0 & cols(rb) > 0) probs[gr, gc] = nw_bb_bicm_core(rb)
	return(probs)
}

// FDSM: Monte Carlo p-values of the projection counts under uniformly random binary matrices with the observed
// margins (curveball trades, 5 per row of the shorter dimension between draws)
void nw_bb_fdsm(real matrix I, real matrix P, real scalar trials, real scalar sgn, real matrix upper, real matrix lower)
{
	real matrix X, Pst
	real scalar rot, t, k, a, b, na, nb, nr
	real rowvector ra, rb, ia, ib
	real colvector u, pu
	rot = (rows(I) > cols(I))
	X = rot ? I' : I
	nr = rows(X)
	upper = J(rows(P), cols(P), 0)
	lower = J(rows(P), cols(P), 0)
	for (t = 1; t <= trials; t++) {
		for (k = 1; k <= 5 * nr; k++) {
			a = ceil(uniform(1, 1) * nr)
			b = ceil(uniform(1, 1) * (nr - 1))
			if (b >= a) b++
			ra = X[a, .]
			rb = X[b, .]
			ia = selectindex(ra :& !rb)
			ib = selectindex(rb :& !ra)
			na = cols(ia)
			nb = cols(ib)
			if (na == 0 | nb == 0) continue
			u = jumble((ia, ib)')
			X[a, .] = (ra :& rb)
			X[b, .] = (ra :& rb)
			X[a, u[1::na]'] = J(1, na, 1)
			X[b, u[(na + 1)::(na + nb)]'] = J(1, nb, 1)
		}
		Pst = rot ? cross(X, X) : X * X'
		upper = upper + (Pst :>= P)
		if (sgn) lower = lower + (Pst :<= P)
	}
	upper = upper :/ trials
	lower = lower :/ trials
}

// default number of FDSM draws (backbone:::.fdsm)
real scalar nw_bb_ntrials(real matrix P, real scalar alpha, string scalar mtc, real scalar sgn, real scalar mz)
{
	real scalar ta, tests, p1, p2, d, qu, pbar, v1, v2, nn
	ta = sgn ? alpha / 2 : alpha
	if (mtc != "none") {
		tests = mz ? rows(P) * (rows(P) - 1) / 2 : (sum(P :!= 0) - sum(diagonal(P) :!= 0)) / 2
		ta = ta / tests
	}
	p1 = ta * (1 - alpha)
	p2 = ta
	d = abs(p1 - p2)
	qu = invnormal(1 - alpha)
	pbar = (p1 + p2) / 2
	v1 = p1 * (1 - p1)
	v2 = p2 * (1 - p2)
	nn = ((qu * sqrt(2 * pbar * (1 - pbar)) + invnormal(1 - alpha) * sqrt(v1 + v2)) / d) :^ 2
	return(ceil(nn / 2))
}

// fixed fill model (Neal, Domagalski and Sagan 2021): exact distribution of the common neighbours of two rows
void nw_bb_fixedfill(real matrix I, real matrix P, real scalar sgn, real matrix upper, real matrix lower)
{
	real scalar m, n, f, maxw, k, lb, ub, r, s, k2
	real colvector probs, cu, cl
	m = rows(I)
	n = cols(I)
	f = sum(I)
	maxw = max(P)
	probs = J(maxw + 2, 1, 0)
	for (k = 0; k <= maxw; k++) {
		lb = max((0, n + k - f))
		ub = min((n - k, (m - 1) * n + k - f))
		s = 0
		for (r = lb; r <= ub; r++) {
			s = s + exp(ln(2) * (n - k - r) + lnfactorial(n) - lnfactorial(k) - lnfactorial(r) - lnfactorial(n - k - r) ///
				+ lnfactorial((m - 2) * n) - lnfactorial(f - n - k + r) - lnfactorial((m - 2) * n - (f - n - k + r)) ///
				- (lnfactorial(m * n) - lnfactorial(f) - lnfactorial(m * n - f)))
		}
		probs[k + 1] = s
	}
	probs[maxw + 2] = 1 - sum(probs[1::(maxw + 1)])
	// upper[k] = sum(probs[(k+1):(maxw+2)]), lower[k] = sum(probs[1:(k+1)])
	cu = J(maxw + 2, 1, 0)
	cl = J(maxw + 2, 1, 0)
	cu[maxw + 2] = probs[maxw + 2]
	for (k2 = maxw + 1; k2 >= 1; k2--) cu[k2] = cu[k2 + 1] + probs[k2]
	cl[1] = probs[1]
	for (k2 = 2; k2 <= maxw + 2; k2++) cl[k2] = cl[k2 - 1] + probs[k2]
	upper = J(rows(P), cols(P), .)
	lower = J(rows(P), cols(P), .)
	for (k2 = 1; k2 <= rows(P); k2++) {
		upper[k2, .] = cu[P[k2, .] :+ 1]'
		if (sgn) lower[k2, .] = cl[P[k2, .] :+ 1]'
	}
}

// LANS p-values (Foti, Hughes and Rockmore 2011)
void nw_bb_lans(real matrix A, real scalar sgn, real matrix upper, real matrix lower)
{
	real scalar n, i, k, t
	real colvector v, o, cle, cge, nzi
	real rowvector pr
	n = rows(A)
	upper = J(n, n, .)
	lower = J(n, n, .)
	for (i = 1; i <= n; i++) {
		if (sum(A[i, .]) == 0) continue
		pr = A[i, .] :/ sum(A[i, .])
		nzi = selectindex(pr :!= 0)'
		k = rows(nzi)
		v = pr[nzi']'
		o = order((v, (1::k)), (1, 2))
		// cle = number of nonzero values <= each value, cge = number >= each value
		cle = J(k, 1, 0)
		cge = J(k, 1, 0)
		cle[k] = k
		for (t = k - 1; t >= 1; t--) cle[t] = (v[o[t]] == v[o[t + 1]]) ? cle[t + 1] : t
		cge[1] = k
		for (t = 2; t <= k; t++) cge[t] = (v[o[t]] == v[o[t - 1]]) ? cge[t - 1] : k - t + 1
		upper[i, .] = J(1, n, 1)
		upper[i, nzi'] = (1 :- cle[order(o, 1)] :/ k)'
		if (sgn) {
			lower[i, .] = J(1, n, 1)
			lower[i, nzi'] = (1 :- cge[order(o, 1)] :/ k)'
		}
	}
	if (all(A :== A')) {
		upper = nw_bb_pmin(upper, upper')
		if (sgn) lower = nw_bb_pmin(lower, lower')
	}
}

// p-values (upper tail; with sgn also lower tail) of the ties of a weighted matrix or of the projection of an
// incidence matrix
void nw_bb_pvals(string scalar method, real matrix A, real scalar sgn, real scalar mz, real scalar trials, real scalar alpha, string scalar mtc, ///
	real matrix upper, real matrix lower, real scalar ntrials)
{
	real matrix P, probs, pv, outv, inv, Pr, x
	real colvector s, bin, rs, cc, p
	real rowvector cs, cb
	real scalar n, T, i, j, sigma, m, mu, gamma
	ntrials = .
	lower = J(0, 0, .)
	if (method == "disparity") {
		n = rows(A)
		s = rowsum(A)
		bin = rowsum(A :!= 0)
		if (all(A :== A')) {
			pv = (1 :- A :/ s) :^ (bin :- 1)
			upper = nw_bb_pmin(pv, pv')
			if (sgn) lower = 1 :- upper
		}
		else {
			outv = (1 :- A :/ s) :^ (bin :- 1)
			cs = colsum(A)
			cb = colsum(A :!= 0)
			inv = (1 :- A :/ cs) :^ (cb :- 1)
			upper = nw_bb_pmin(inv, outv)
			if (sgn) lower = 1 :- upper
		}
		if (!mz) {
			nw_bb_setmiss(upper, A :== 0)
			if (sgn) nw_bb_setmiss(lower, A :== 0)
		}
		return
	}
	if (method == "lans") {
		nw_bb_lans(A, sgn, upper, lower)
		if (!mz) {
			nw_bb_setmiss(upper, A :== 0)
			if (sgn) nw_bb_setmiss(lower, A :== 0)
		}
		return
	}
	if (method == "mlf") {
		n = rows(A)
		if (all(A :== A')) {
			T = sum(A) / 2
			s = rowsum(A)
			Pr = (s * s') :/ (2 * T^2)
		}
		else {
			T = sum(A)
			Pr = (rowsum(A) * colsum(A)) :/ (T^2)
		}
		upper = binomialtail(T, A, Pr)
		if (sgn) lower = binomial(T, A, Pr)
		if (!mz) {
			nw_bb_setmiss(upper, A :== 0)
			if (sgn) nw_bb_setmiss(lower, A :== 0)
		}
		return
	}
	if (method == "noisecorrected") {
		nw_bb_nc(A, upper, lower)
		if (!sgn) lower = J(0, 0, .)
		if (!mz) {
			nw_bb_setmiss(upper, A :== 0)
			if (sgn) nw_bb_setmiss(lower, A :== 0)
		}
		return
	}
	if (method == "polya" | method == "gloss") {
		// a() of polya is the local of the calling program
		upper = method == "polya" ? nw_bb_polya(A, strtoreal(st_local("a"))) : nw_bb_gloss(A)
		if (!mz) nw_bb_setmiss(upper, A :== 0)
		return
	}
	if (method == "ecm") {
		nw_bb_ecm(A, upper, lower)
		if (!sgn) lower = J(0, 0, .)
		if (!mz) {
			nw_bb_setmiss(upper, A :== 0)
			if (sgn) nw_bb_setmiss(lower, A :== 0)
		}
		return
	}
	// projection methods: A is the incidence matrix
	P = A * A'
	if (method == "sdsm") {
		probs = nw_bb_bicm(A)
		nw_bb_rna(P, probs, sgn, upper, lower)
	}
	else if (method == "fixedrow") {
		rs = rowsum(A)
		n = rows(A)
		upper = J(n, n, .)
		if (sgn) lower = J(n, n, .)
		for (i = 1; i < n; i++) for (j = i + 1; j <= n; j++) {
			upper[i, j] = P[i, j] <= 0 ? 1 : nw_bb_hyptail(cols(A), rs[i], rs[j], P[i, j])
			upper[j, i] = upper[i, j]
			if (sgn) {
				lower[i, j] = nw_bb_hypcdf(cols(A), rs[i], rs[j], P[i, j])
				lower[j, i] = lower[i, j]
			}
		}
	}
	else if (method == "fixedcol") {
		cc = colsum(A)'
		m = rows(A)
		p = (cc :* (cc :- 1)) :/ (m * (m - 1))
		mu = sum(p)
		sigma = sqrt(sum(p :* (1 :- p)))
		gamma = sum(p :* (1 :- p) :* (1 :- 2 :* p))
		x = (P :- 1 :+ 0.5 :- mu) :/ sigma
		upper = 1 :- (normal(x) + gamma / (6 * sigma^3) :* (1 :- x :^ 2) :* normalden(x))
		if (sgn) {
			x = (P :+ 0.5 :- mu) :/ sigma
			lower = normal(x) + gamma / (6 * sigma^3) :* (1 :- x :^ 2) :* normalden(x)
		}
	}
	else if (method == "fixedfill") {
		nw_bb_fixedfill(A, P, sgn, upper, lower)
	}
	else if (method == "fdsm") {
		if (trials <= 0) {
			trials = nw_bb_ntrials(P, alpha, mtc, sgn, mz)
			if (trials > 1000000) printf("{txt}note: the default number of Monte Carlo draws is {res}%s{txt}; this can take a long time. Set {bf:trials()} to a smaller number to stop earlier.\n", strofreal(trials, "%15.0gc"))
		}
		ntrials = trials
		nw_bb_fdsm(A, P, trials, sgn, upper, lower)
	}
	for (i = 1; i <= rows(P); i++) {
		upper[i, i] = .
		if (sgn) lower[i, i] = .
	}
	if (!mz) {
		nw_bb_setmiss(upper, P :== 0)
		if (sgn) nw_bb_setmiss(lower, P :== 0)
	}
}

// cumulative probability P(X <= x) of the hypergeometric distribution; Stata's hypergeometric() returns missing for x below
// the support (x < max(0, K+n-N)), where the probability is 0
real scalar nw_bb_hypcdf(real scalar N, real scalar K, real scalar n, real scalar x)
{
	if (x < max((0, K + n - N))) return(0)
	if (x >= min((K, n))) return(1)
	return(hypergeometric(N, K, n, x))
}

// upper tail P(X >= w) of the hypergeometric distribution (N items, K marked, n drawn); a sum of the probabilities
// when the tail is small, to keep precision
real scalar nw_bb_hyptail(real scalar N, real scalar K, real scalar n, real scalar w)
{
	real scalar r, x, s
	r = 1 - nw_bb_hypcdf(N, K, n, w - 1)
	if (r > 1e-6) return(r)
	s = 0
	for (x = max((w, K + n - N, 0)); x <= min((K, n)); x++) s = s + hypergeometricp(N, K, n, x)
	return(s)
}

// the backbone as a list of ties (row, column, value) in node numbers of the (chosen mode of the) network;
// undirected: each tie in both directions. Sets the locals nin (ties tested), nout (ties kept) and ntrials (draws) of the caller.
real matrix nw_backbone(real matrix A, string scalar method, real scalar alpha, string scalar mtc, real scalar sgn, real scalar mz, ///
	real scalar trials, real scalar thr1, real scalar thr2, real scalar nthr, real scalar directed, real scalar keepvalues,
	real scalar top, real scalar scores)
{
	real matrix upper, lower, B, V, S, Z, Bk
	real colvector k, vv
	real scalar n, ntr, i, onemode, nzero
	real rowvector info
	n = rows(A)
	if (method == "global") {
		V = A
		B = mz ? (A :> thr1) : ((A :> thr1) :& (A :!= 0))
		if (nthr == 2) B = B - (mz ? (A :< thr2) : ((A :< thr2) :& (A :!= 0)))
		info = (sum(A :!= 0) - sum(diagonal(A) :!= 0), 0, .)
	}
	else if (method == "mst" | method == "strongest" | method == "metric" | method == "ultrametric" | method == "salience" | method == "doublystochastic" | method == "hbackbone") {
		V = A
		_diag(V, 0)
		S = J(0, 0, .)
		if (method == "mst") B = nw_bb_mst(V)
		else if (method == "strongest") B = nw_bb_strongest(V, top, directed)
		else if (method == "hbackbone") B = nw_bb_hbackbone(V, directed)
		else if (method == "doublystochastic") {
			B = nw_bb_ds(V, nthr ? thr1 : ., directed, S)
		}
		else {
			Z = J(0, 0, .)
			nw_bb_paths(V, method == "ultrametric", S, Z)
			if (method == "salience") {
				if (!directed) S = S + S'
				B = (S :> (nthr ? thr1 : 0.5)) :& (V :> 0)
			}
			else B = Z
		}
		info = (sum(V :!= 0), 0, .)
	}
	else {
		onemode = (method == "disparity" | method == "lans" | method == "mlf" | method == "noisecorrected" | method == "polya" | method == "gloss" | method == "ecm")
		if (onemode) V = A
		else V = A * A'
		nw_bb_pvals(method, A, sgn, mz, trials, alpha, mtc, upper, lower, ntr)
		B = nw_bb_retain(upper, lower, sgn, alpha, mtc)
		info = (sum(V :!= 0) - sum(diagonal(V) :!= 0), 0, ntr)
	}
	_diag(B, 0)
	// a kept tie whose value or score is 0 cannot be stored as a tie
	nzero = 0
	if (scores | keepvalues) {
		Bk = (B :!= 0) :& ((scores ? S : V) :== 0)
		nzero = sum(Bk)
		if (!directed) nzero = nzero / 2
		B = B :* (!Bk)
	}
	st_local("nzero", strofreal(nzero))
	// with missingaszero every pair of nodes is tested
	if (mz) info[1] = n * (n - 1)
	if (!directed) info[1] = info[1] / 2
	info[2] = sum(B :!= 0)
	if (!directed) info[2] = info[2] / 2
	// the counts go to the calling ado program
	st_local("nin", strofreal(info[1]))
	st_local("nout", strofreal(info[2]))
	st_local("ntrials", strofreal(info[3]))
	// shares kept: of the tie weight and of the nodes that have a tie
	Z = V
	_diag(Z, 0)
	// no share of the weight when there are negative values; nodes are counted by their nonzero ties
	Bk = (B :!= 0) :& (Z :!= 0)
	st_local("shweight", min(Z) < 0 ? "." : strofreal(100 * sum(Z :* Bk) / sum(Z), "%21.0g"))
	st_local("shnodes", strofreal(100 * sum((rowsum(Bk) :+ colsum(Bk)') :> 0) / sum((rowsum(Z :!= 0) :+ colsum(Z :!= 0)') :> 0), "%21.0g"))
	k = selectindex(vec(B :!= 0))
	if (rows(k) == 0) return(J(0, 3, .))
	if (scores) vv = vec(S)[k]
	else if (keepvalues) vv = vec(V)[k]
	else vv = vec(B)[k]
	return((mod(k :- 1, n) :+ 1, floor((k :- 1) :/ n) :+ 1, vv))
}
end
