capture program drop nwmds
program nwmds, rclass
	version 12
	// classical (Torgerson) multidimensional scaling of the matrix of a one-mode network, read as similarities or dissimilarities
	syntax [anything(name=netname)] , GENerate(string) TYPE(string) [DIMensions(integer 2) replace silent]
	set more off

	_nwsyntax `netname', max(1)
	_nw2guard `netname', cmd(nwmds)
	_nwsyntax `netname', max(1)

	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	local __tp = lower("`type'")
	if inlist("`__tp'", "s", "sim", "similarity", "similarities") local __tp "s"
	else if inlist("`__tp'", "d", "dis", "dissimilarity", "dissimilarities", "distance", "distances") local __tp "d"
	else {
		di "{err}{p 0 0 2}option {bf:type()} must be {bf:similarities} (larger values mean closer: ties, correlations, co-membership counts) or {bf:dissimilarities} (larger values mean further apart: distances, geodesics).{p_end}"
		exit 198
	}
	if `dimensions' < 1 {
		di "{err}option {bf:dimensions()} must be 1 or larger."
		exit 198
	}
	if `dimensions' >= `nodes' {
		di "{err}{p 0 0 2}option {bf:dimensions()} must be smaller than the number of nodes; network {bf:`netname'} has `nodes' nodes, so at most `=`nodes'-1' dimensions.{p_end}"
		exit 198
	}
	forvalues j = 1/`dimensions' {
		capture confirm variable `generate'`j', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`generate'`j'} already exists; specify {bf:replace}"
			exit 110
		}
	}

	mata: st_rclear()
	qui if _N < `nodes' {
		set obs `nodes'
	}
	// align row i of the data set with node i of the network before the positional write below
	_nwsyncrows `netname'
	mata: st_rclear()
	_nwsyntax `netname', max(1)

	capture scalar drop __nw_mds_err
	mata: nw_mds_run(*`netobj'->get_matrix(), "`__tp'", `dimensions')
	if scalar(__nw_mds_err) == 1 {
		scalar drop __nw_mds_err
		di "{err}{p 0 0 2}nwmds cannot scale a matrix with missing ties; network {bf:`netname'} has missing ties. Replace them first (for example with {help nwreplace}). For geodesic distances of a disconnected network replace the unreachable pairs by a finite value first.{p_end}"
		exit 416
	}
	local __k = scalar(__nw_mds_k)
	if `__k' < `dimensions' {
		di "{txt}{p 0 0 2}(warning: only `__k' of the `dimensions' dimensions have a positive eigenvalue; the others are not computed){p_end}"
	}
	forvalues j = 1/`dimensions' {
		capture confirm new variable `generate'`j'
		if _rc capture drop `generate'`j'
		qui gen double `generate'`j' = .
		label variable `generate'`j' "nwmds dimension `j'"
	}
	mata: nw_mds_store(`nodes', "`generate'")
	capture confirm variable `generate'1, exact

	return scalar dimensions = `__k'
	return scalar gof1 = scalar(__nw_mds_gof1)
	return scalar gof2 = scalar(__nw_mds_gof2)
	return scalar stress = scalar(__nw_mds_stress)
	return scalar max = scalar(__nw_mds_max)
	return scalar symmetrized = scalar(__nw_mds_sym)
	tempname __ev __co
	matrix `__ev' = __nw_mds_eig
	matrix `__co' = __nw_mds_ev
	tempname __sc
	matrix `__sc' = `__co'
	matrix colnames `__sc' = Eigenvalue Proportion
	return matrix eigenvalues = `__ev'
	return matrix scree = `__co'
	local __sym = scalar(__nw_mds_sym)
	local __mx = scalar(__nw_mds_max)
	local __g1 = scalar(__nw_mds_gof1)
	local __g2 = scalar(__nw_mds_gof2)
	local __st = scalar(__nw_mds_stress)
	local __neg = scalar(__nw_mds_neg)
	capture scalar drop __nw_mds_err __nw_mds_k __nw_mds_gof1 __nw_mds_gof2 __nw_mds_stress __nw_mds_max __nw_mds_sym __nw_mds_neg
	capture matrix drop __nw_mds_eig
	capture matrix drop __nw_mds_ev

	if "`silent'" == "" {
		noi di "{hline 40}"
		noi di "{txt}  Network name: {res}`netname'"
		noi di "{txt}  Classical (Torgerson) multidimensional scaling, `=cond("`__tp'"=="s","similarities","dissimilarities")'"
		if `__sym' {
			noi di "{txt}{p 4 4 2}(the matrix is not symmetric: symmetrized by averaging x(i,j) and x(j,i)){p_end}"
		}
		if "`__tp'" == "s" {
			noi di "{txt}{p 4 4 2}(similarities converted to dissimilarities as `=strtrim(string(`__mx', "%18.0g"))' - x, the largest off-diagonal value minus x){p_end}"
		}
		if `__neg' {
			noi di "{txt}{p 4 4 2}(negative dissimilarities set to 0){p_end}"
		}
		noi di "{txt}  Dimensions: {res}`__k'{txt}   Stress: {res}`=strtrim(string(`__st', "%9.4f"))'{txt}   GOF1: {res}`=strtrim(string(`__g1', "%9.4f"))'{txt}   GOF2: {res}`=strtrim(string(`__g2', "%9.4f"))'"
		if rowsof(`__sc') > 10 {
			matrix `__sc' = `__sc'[1..10, 1...]
			noi di "{txt}  (the first 10 positive eigenvalues; all of them are in r(scree))"
		}
		matrix list `__sc', noheader format(%9.4f)
		qui nwcurrent `netname'
		if `__k' >= 1 noi sum `generate'1-`generate'`__k'
		noi di " "
	}
end

capture mata: mata drop nw_mds_run()
capture mata: mata drop nw_mds_store()
mata:
/*
	Classical (Torgerson) scaling of a square proximity matrix X, the computation of R's cmdscale(d, k, eig = TRUE):
	an asymmetric matrix is averaged with its transpose; similarities become dissimilarities as m - x with m the largest
	off-diagonal value; the diagonal of the dissimilarities is 0; negative dissimilarities are set to 0. The squared
	dissimilarities are double-centred, the eigenvectors of the largest k eigenvalues scaled by the square roots of the
	eigenvalues are the coordinates. The sign of each dimension is arbitrary and is chosen here so that the coordinate of
	largest absolute value is positive. Results are left in Stata scalars and matrices (__nw_mds_*) and in the Mata
	globals __nw_mds_pts; nw_mds_store() writes the coordinates into the variables.
*/
void nw_mds_run(real matrix Xin, string scalar type, real scalar dim)
{
	external real matrix __nw_mds_pts
	real scalar n, i, mx, k1, gof1, gof2, stress, sym, neg
	real matrix X, D, D2, B, V, P, Dh
	real colvector L, ord, pos, s
	real matrix off
	real rowvector cm

	n = rows(Xin)
	st_numscalar("__nw_mds_err", 0)
	// the diagonal (stored as missing in a network without self-loops) plays no part: it is 0 in the dissimilarities
	// Mata passes the argument by reference: work on a copy, the matrix of the network must not change
	X = J(n, n, 0) :+ Xin
	_diag(X, 0)
	if (any(X :>= .)) {
		st_numscalar("__nw_mds_err", 1)
		return
	}
	sym = 0
	if (max(abs(X - X')) > 1.5e-8 * max((1, max(abs(X))))) {
		X = (X + X') / 2
		sym = 1
	}
	mx = .
	D = X
	if (type == "s") {
		off = X
		_diag(off, .)
		mx = max(off)
		D = mx :- D
	}
	for (i = 1; i <= n; i++) D[i, i] = 0
	neg = 0
	if (any(D :< 0)) {
		D = D :* (D :>= 0)
		neg = 1
	}
	D2 = D :^ 2
	cm = colsum(D2) / n
	B = -0.5 * (D2 :- cm :- cm' :+ sum(D2) / n^2)
	symeigensystem(B, V, L)
	L = L'
	ord = order((-L, (1::rows(L))), (1, 2))
	L = L[ord]
	V = V[., ord]
	k1 = sum(L[1::dim] :> 0)
	if (k1 > 0) {
		P = V[., 1..k1] :* sqrt(L[1::k1])'
		for (i = 1; i <= k1; i++) {
			s = P[., i]
			if (P[order(-abs(s), 1)[1], i] < 0) P[., i] = -P[., i]
		}
	}
	else P = J(n, 0, .)
	pos = select(L, L :> 0)
	gof1 = sum(abs(L[1::dim])) / sum(abs(L))
	gof2 = .
	if (rows(pos) >= dim) gof2 = sum(pos[1::dim] :^ 2) / sum(pos :^ 2)
	Dh = J(n, n, 0)
	for (i = 1; i <= n; i++) {
		if (k1 > 0) Dh[., i] = sqrt(rowsum((P :- P[i, .]) :^ 2))
	}
	stress = sqrt(sum((D - Dh) :^ 2) / sum(D :^ 2))
	st_numscalar("__nw_mds_k", k1)
	st_numscalar("__nw_mds_gof1", gof1)
	st_numscalar("__nw_mds_gof2", gof2)
	st_numscalar("__nw_mds_stress", stress)
	st_numscalar("__nw_mds_max", mx)
	st_numscalar("__nw_mds_sym", sym)
	st_numscalar("__nw_mds_neg", neg)
	st_matrix("__nw_mds_eig", L')
	// no positive eigenvalue (all dissimilarities equal to 0): one row of missing values, a matrix cannot have no rows
	if (rows(pos) == 0) st_matrix("__nw_mds_ev", (., .))
	else st_matrix("__nw_mds_ev", (pos, pos :/ sum(pos)))
	__nw_mds_pts = P
}

void nw_mds_store(real scalar nodes, string scalar gen)
{
	external real matrix __nw_mds_pts
	real scalar j
	for (j = 1; j <= cols(__nw_mds_pts); j++) {
		st_store((1::nodes), gen + strofreal(j), __nw_mds_pts[., j])
	}
	__nw_mds_pts = J(0, 0, .)
}
end
