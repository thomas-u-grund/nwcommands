// Range subscripts in the tie accessors (and the two errors found on the way): results against dense brute force,
// empty ranges (a node without ties, a network without ties, one tie, one node).
capture program drop nwinstall
clear all
set more off
do unw_core.do

set seed 4711
mata:
void chk_accessors(string scalar name, real matrix A)
{
	pointer(class nw_def scalar) scalar p
	real matrix E
	real scalar i, j, n

	p = _nwapi_net(name)
	n = rows(A)
	E = p->edgelist()
	assert(rows(E) == sum(A :!= 0))
	for (i = 1; i <= rows(E); i++) assert(E[i, 3] == A[E[i, 1], E[i, 2]])
	for (i = 1; i <= n; i++) {
		assert(p->neighbors(i) == (any(A[i, .]) ? selectindex(A[i, .]') : J(0, 1, 0)))
		assert(p->neighbors_in(i) == (any(A[., i]) ? selectindex(A[., i]) : J(0, 1, 0)))
		for (j = 1; j <= n; j++) {
			if (i == j) continue
			assert(p->has_edge(i, j) == (A[i, j] != 0))
			assert(p->edge_weight(i, j) == A[i, j])
		}
	}
}
end

mata:
real matrix chk_brok(real matrix A, real colvector g)
{
	real matrix R
	real scalar n, a, b, c

	n = rows(A)
	R = J(n, 5, 0)
	for (b = 1; b <= n; b++) for (a = 1; a <= n; a++) for (c = 1; c <= n; c++) {
		if (a == b | c == b | a == c) continue
		if (!A[a, b] | !A[b, c] | A[a, c]) continue
		if (g[a] == g[b] & g[b] == g[c]) R[b, 1] = R[b, 1] + 1
		else if (g[a] != g[b] & g[b] == g[c]) R[b, 2] = R[b, 2] + 1
		else if (g[a] == g[b]) R[b, 3] = R[b, 3] + 1
		else if (g[a] == g[c]) R[b, 4] = R[b, 4] + 1
		else R[b, 5] = R[b, 5] + 1
	}
	return(R)
}
real matrix chk_ego(real matrix A, real scalar directed)
{
	real matrix R
	real colvector nb
	real scalar n, i, k

	n = rows(A)
	R = J(n, 2, .)
	for (i = 1; i <= n; i++) {
		nb = selectindex((A[i, .]' :!= 0) :| (A[., i] :!= 0))
		k = (any((A[i, .]' :!= 0) :| (A[., i] :!= 0)) ? rows(nb) : 0)
		R[i, 1] = k
		if (k > 1) R[i, 2] = sum(A[nb, nb] :!= 0) / (k * (k - 1))
	}
	return(R)
}
real colvector chk_core(real matrix A)
{
	real matrix S
	real colvector core, in, deg
	real scalar k

	S = (A :!= 0) :| (A' :!= 0)
	core = J(rows(A), 1, 0)
	in = J(rows(A), 1, 1)
	for (k = 1; k < rows(A); k++) {
		do {
			deg = S * in
			if (!any(in :& (deg :< k))) break
			in = in :& (deg :>= k)
		} while (1)
		core = core + in
	}
	return(core)
}
end

foreach dir in directed undirected {
	foreach p in .05 .15 .4 {
		nwclear
		clear
		mata: A = floor(runiform(25, 25) :* 4 :+ 1) :* (runiform(25, 25) :< `p')
		mata: _diag(A, 0)
		if "`dir'" == "undirected" mata: _makesymmetric(A)
		* one node without a tie
		mata: A[7, .] = J(1, 25, 0); A[., 7] = J(25, 1, 0)
		nwset, mat(A) name(net) `dir'
		mata: chk_accessors("net", A)
		nwload net, labelonly
		gen g = 1 + mod(_n * 7, 3)
		mata: G = st_data(., "g")
		nwbrokerage net, group(g) generate(br) silent
		mata: assert(st_data(., "br_coordinator br_gatekeeper br_representative br_consultant br_liaison") == chk_brok(A :!= 0, G))
		nwego net, sizevar(sz) densvar(dn) silent
		mata: E = chk_ego(A, "`dir'" == "directed")
		mata: assert(st_data(., "sz") == E[., 1])
		mata: assert(mreldif(editmissing(st_data(., "dn"), -1), editmissing(E[., 2], -1)) < 1e-6)
		qui nwkcore net, generate(kc)
		mata: assert(st_data(., "kc") == chk_core(A))
		* weighted mean over the alters
		gen x = mod(_n * 13, 11)
		nwaltergen wm=wmean(alter.x), net(net)
		mata: X = st_data(., "x")
		mata: W = rowsum(A) :+ 0
		mata: assert(mreldif(editmissing(st_data(., "wm"), -1), editmissing((A * X) :/ W, -1)) < 1e-6)
		* the Mata routes of cohesion measures equal the plugin routes
		global NW_NOFASTKERNELS ""
		qui nwkcomponents net, generate(kk_fast) symmetrize
		qui nwlambda net, symmetrize name(la_fast)
		mata: P = _nwapi_net("la_fast")
		mata: L_fast = P->edgelist()
		global NW_NOFASTKERNELS "1"
		qui nwkcomponents net, generate(kk_mata) symmetrize
		qui nwlambda net, symmetrize name(la_mata)
		mata: P = _nwapi_net("la_mata")
		mata: L_mata = P->edgelist()
		global NW_NOFASTKERNELS ""
		qui ds kk_fast*
		foreach v in `r(varlist)' {
			local w = subinstr("`v'", "kk_fast", "kk_mata", 1)
			assert `v' == `w'
		}
		mata: assert(L_fast == L_mata)
	}
}

// no tie at all, one node
nwclear
clear
nwrandom 6, prob(0) name(net)
mata: chk_accessors("net", J(6, 6, 0))
qui nwego net, sizevar(sz) densvar(dn)
assert sz == 0
nwclear
clear
mata: A = J(1, 1, 0)
nwset, mat(A) name(net)
nwload net, labelonly
gen x = 1
nwaltergen p=proportion(alter.x==1), net(net)
assert missing(p[1])

// one tie only: community detection with tie values of a single pair
nwclear
clear
mata: A = J(5, 5, 0); A[2, 4] = 1
nwset, mat(A) name(net) directed
mata: chk_accessors("net", A)
nwcommunity net, generate(c) symmetrize seed(1)
assert c[2] == c[4]
assert r(communities) == 4

di "PASS test_opt_slice"
