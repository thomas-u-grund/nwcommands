capture program drop nwhits
program nwhits
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwhits_run `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwhits_run
program _nwhits_run
	_nwovernets nwhits "hub aut" `0'
	if "`__nwov'" == "" _nwhits_main `0'
end

capture program drop _nwhits_main
program _nwhits_main, rclass
	version 12
	syntax [anything(name=netname)] , GENerate(string) [replace BINary MAXone silent]

	// generate() is required (suite-wide style: a command whose whole purpose is producing variables has no default name)
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	capture confirm name `generate'
	if _rc {
		di "{err}generate() must be a valid variable-name stub."
		exit 198
	}
	local __vhub "`generate'_hub"
	local __vaut "`generate'_aut"
	foreach v in `__vhub' `__vaut' {
		if length("`v'") > 32 {
			di "{err}The variable name {bf:`v'} is longer than 32 characters; use a shorter {bf:generate()} stub."
			exit 198
		}
	}

	_nwsyntax `netname', max(1)
	local __net "`netname'"
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	// the scores come from the stored ties by power iteration; the dense eigendecomposition (global NW_HITSDENSE, for tests) holds about four n x n matrices
	if "$NW_HITSDENSE" != "" {
		_nwdenseguard, command(nwhits) nodes(`nodes') copies(4) alternative(Use {bf:nwevcent} for the leading eigenvector of a large network.)
	}

	foreach v in `__vhub' `__vaut' {
		capture confirm variable `v', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`v'} already exists; specify {bf:replace}"
			exit 110
		}
	}

	_nwsetobs `__net'
	_nwsyncrows `__net'
	_nwsyntax `__net', max(1)
	local __isdir = ("`directed'" == "true")
	local __isval = ("`valued'" == "true" & "`binary'" == "")

	tempname __nw_hits
	local __max = ("`maxone'" != "")
	local __bin = ("`binary'" != "")
	mata: `__nw_hits' = nwx_hits(`netobj', `__bin', `__max', !`__isdir')
	// no ties at all: the scores are not defined
	if "`__nwx_noties'" == "1" {
		mata: mata drop `__nw_hits'
		di "{err}The network has no ties; hubs and authorities are not defined."
		exit 459
	}
	// a variable that only starts with the name must survive (drop accepts abbreviations)
	foreach v in `__vhub' `__vaut' {
		capture confirm new variable `v'
		if _rc capture drop `v'
	}
	qui gen double `__vhub' = .
	qui gen double `__vaut' = .
	mata: st_store((1::`nodes'), ("`__vhub'", "`__vaut'"), `__nw_hits')
	mata: mata drop `__nw_hits'
	label variable `__vhub' "Hub score (`__net')"
	label variable `__vaut' "Authority score (`__net')"

	return scalar lambda = `__nwx_lambda'
	return scalar degenerate = `__nwx_degen'
	return scalar N = `nodes'
	return local network "`__net'"
	return local hub "`__vhub'"
	return local authority "`__vaut'"

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__net'"
		di "{hline 40}"
		di "{txt}    Hubs and authorities (Kleinberg)"
		if `__isdir' {
			di "{txt}{p 3 3 2}(directed network: hub scores from the leading eigenvector of A A', authority scores from A' A){p_end}"
		}
		else {
			di "{txt}{p 3 3 2}(undirected network: hub and authority scores are equal, and equal to the eigenvector centrality){p_end}"
		}
		if `__isval' {
			di "{txt}{p 3 3 2}(calculated on tie values; {bf:binary} ignores them){p_end}"
		}
		if `__nmiss' > 0 {
			di "{txt}{p 3 3 2}(`__nmiss' missing ties treated as 0){p_end}"
		}
		if `__max' {
			di "{txt}{p 3 3 2}(scores scaled so that the largest is 1){p_end}"
		}
		else {
			di "{txt}{p 3 3 2}(scores scaled to unit length: the squares sum to 1){p_end}"
		}
		if `__nwx_degen' {
			di "{txt}{p 3 3 2}(the leading eigenvalue is not unique: the scores are not determined by the network, for example because it falls apart into parts of equal strength){p_end}"
		}
		summarize `__vhub' `__vaut'
	}
end

capture mata: mata drop nwx_hits()
capture mata: mata drop nwx_hits_mv()
capture mata: mata drop nwx_hits_dense()
mata:
// Hub and authority scores. Returns an n x 2 matrix (hub, authority). The leading eigenvalue of A A' goes to
// the local __nwx_lambda, a flag for a leading eigenvalue that is not unique to __nwx_degen, and __nwx_noties is
// set to 1 when the network has no ties (the returned matrix is then n x 2 of missing values).
real matrix nwx_hits(pointer(class nw_def scalar) scalar p, real scalar binary, real scalar maxone, real scalar undirected)
{
	real scalar und, s, target, maxit
	real matrix el, E, Et, res
	real colvector h, a, g, x, y, w
	real scalar n, it, lam, lam2, nrm, d, mx, degen, prev
	real matrix info, infot

	if (st_global("NW_HITSDENSE") != "") return(nwx_hits_dense(p, binary, maxone, undirected))
	n = p->get_nodes()
	el = p->edgelist()
	if (rows(el) > 0) {
		el = select(el, (el[., 3] :< .) :& (el[., 3] :!= 0))
		if (binary) el[., 3] = J(rows(el), 1, 1)
	}
	if (rows(el) == 0) {
		st_local("__nwx_noties", "1")
		st_local("__nwx_lambda", "."); st_local("__nwx_degen", "0")
		return(J(n, 2, .))
	}
	st_local("__nwx_noties", "0")
	// E: ties sorted by sender (rows i, columns j), Et: the same ties sorted by receiver
	E = el[order(el[., (1, 2)], (1, 2)), .]
	Et = (E[., 2], E[., 1], E[., 3])
	Et = Et[order(Et[., (1, 2)], (1, 2)), .]
	info = panelsetup(E[., 1], 1)
	infot = panelsetup(Et[., 1], 1)

	// hub scores: leading eigenvector of A A' by power iteration on A A' (positive semidefinite: no oscillation); the start vector is positive, so the iteration finds the nonnegative eigenvector
	x = J(n, 1, 1) :/ sqrt(n)
	lam = 0
	for (it = 1; it <= 100000; it++) {
		y = nwx_hits_mv(E, info, nwx_hits_mv(Et, infot, x, n), n)
		nrm = sqrt(sum(y:^2))
		if (nrm == 0) break
		lam = nrm
		y = y :/ nrm
		d = max(abs(y - x))
		x = y
		if (d < 1e-14) break
	}
	// An undirected network without negative values: the hub and authority scores are the eigenvector of the largest eigenvalue r
	// of A. On a bipartite network -r is an eigenvalue too, A A' = A^2 has r^2 twice and the iteration stops at a mixture of the
	// two eigenvectors; x + A x / r is the part that belongs to +r.
	und = undirected & min(el[., 3]) > 0
	s = 0
	if (und) {
		g = nwx_hits_mv(E, info, x, n)
		s = sqrt(sum(g:^2))
		if (s > 0) {
			x = x + g :/ s
			x = x :/ sqrt(sum(x:^2))
		}
	}

	// Rayleigh quotient of the converged vector
	h = x
	g = nwx_hits_mv(Et, infot, h, n)
	lam = sum(g:^2)
	a = g
	if (lam > 0) a = a :/ sqrt(lam)

	// a second eigenvalue equal to the first (relative 1e-9) leaves the eigenvector undetermined: deflated power iteration
	// from a start vector that is not symmetric, with the Rayleigh quotient of its last iterate as the second eigenvalue
	degen = 0
	if (n >= 2) {
		x = (1::n) :/ n :- 0.5
		x = x - h :* sum(x :* h)
		nrm = sqrt(sum(x:^2))
		if (nrm > 0) {
			x = x :/ nrm
			lam2 = 0
			prev = -1
			// undirected: the operator A + r I, where only +r itself reaches 2 r (-r of a bipartite network becomes 0)
			target = und ? 2 * s : lam
			maxit = und ? 1600 : 400
			for (it = 1; it <= maxit; it++) {
				if (und) y = nwx_hits_mv(E, info, x, n) + s :* x
				else y = nwx_hits_mv(E, info, nwx_hits_mv(Et, infot, x, n), n)
				y = y - h :* sum(y :* h)
				lam2 = sum(x :* y)
				nrm = sqrt(sum(y:^2))
				if (nrm == 0) {
					lam2 = 0
					break
				}
				x = y :/ nrm
				// the Rayleigh quotient never exceeds the second eigenvalue: reaching the first one settles it
				if (abs(lam2 - target) <= 1e-9 * target) break
				if (it > 10 & abs(lam2 - prev) <= 1e-11 * target) break
				prev = lam2
			}
			if (abs(lam2 - target) <= 1e-9 * target) degen = 1
		}
	}

	res = J(n, 2, .)
	res[., 1] = h
	res[., 2] = a
	for (it = 1; it <= 2; it++) {
		w = res[., it]
		if (sum(w) < 0) w = -w
		// components that are zero in exact arithmetic come out as rounding noise
		w = w :* (abs(w) :>= 1e-12)
		if (maxone) {
			mx = max(w)
			if (mx > 0) w = w / mx
		}
		res[., it] = w
	}
	st_local("__nwx_lambda", strofreal(lam, "%20.15g"))
	st_local("__nwx_degen", strofreal(degen))
	return(res)
}

// sparse matrix-vector product: rows of E are (i, j, w) sorted by i, info = panelsetup(E[.,1], 1)
real colvector nwx_hits_mv(real matrix E, real matrix info, real colvector v, real scalar n)
{
	real colvector out
	out = J(n, 1, 0)
	out[E[info[., 1], 1]] = panelsum(E[., 3] :* v[E[., 2]], info)
	return(out)
}

// the dense eigendecomposition (the reference implementation; used with the global NW_HITSDENSE)
real matrix nwx_hits_dense(pointer(class nw_def scalar) scalar p, real scalar binary, real scalar maxone, real scalar undirected)
{
	real scalar und
	real matrix A, X, res
	real rowvector L
	real colvector v
	real scalar n, k, j, s, mx, degen
	pointer(real matrix) scalar pm

	pm = p->get_matrix()
	n = rows(*pm)
	A = *pm
	// missing ties (and the diagonal of a network without self-loops, which is stored as missing) count as 0
	A = editmissing(A, 0)
	if (binary) A = (A :!= 0)
	if (all(A :== 0)) {
		st_local("__nwx_noties", "1")
		st_local("__nwx_lambda", "."); st_local("__nwx_degen", "0")
		return(J(n, 2, .))
	}
	st_local("__nwx_noties", "0")
	res = J(n, 2, .)
	// undirected without negative values: the eigenvector of the largest eigenvalue of A (see the sparse routine)
	und = undirected & all(A :>= 0)
	for (j = 1; j <= 2; j++) {
		if (und) symeigensystem(makesymmetric(A), X, L)
		else if (j == 1) symeigensystem(A * A', X, L)
		else symeigensystem(A' * A, X, L)
		k = 1
		for (s = 2; s <= cols(L); s++) if (L[s] > L[k]) k = s
		v = X[., k]
		if (sum(v) < 0) v = -v
		// components that are zero in exact arithmetic come out as rounding noise of either sign
		v = v :* (abs(v) :>= 1e-12)
		if (maxone) {
			mx = max(v)
			if (mx > 0) v = v / mx
		}
		res[., j] = v
		if (j == 1) {
			st_local("__nwx_lambda", strofreal(und ? L[k]^2 : L[k], "%20.15g"))
			// a second eigenvalue equal to the first (up to rounding) leaves the eigenvector undetermined
			degen = 0
			for (s = 1; s <= cols(L); s++) if (s != k & abs(L[s] - L[k]) <= 1e-9 * L[k]) degen = 1
			st_local("__nwx_degen", strofreal(degen))
		}
	}
	return(res)
}
end
