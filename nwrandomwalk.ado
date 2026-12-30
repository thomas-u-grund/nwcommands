
capture program drop nwrandomwalk
program nwrandomwalk, rclass
	version 12
	syntax [anything(name=netname)] [, TARGET(string) GENerate(string) replace silent BINary ONEmode SYMmetrize KEMeny force]
	if "`kemeny'" != "" {
		if "`target'`generate'`replace'" != "" {
			di "{err}{p 0 0 2}{bf:kemeny} is one number for the whole network; it cannot be combined with {bf:target()}, {bf:generate()} or {bf:replace}.{p_end}"
			exit 198
		}
	}
	else if `"`target'"' == "" {
		di "{err}option {bf:target()} required."
		exit 198
	}

	_nwsyntax `netname'
	_nwmissnote `netname'
	_nw2guard `netname', cmd(nwrandomwalk) allowone `onemode'
	local __nw1m = r(copied)
	local __origname "`netname'"
	local netname "`r(net)'"
	_nwsyntax `netname'
	// a valued network: the walk steps along a tie with probability proportional to its value; binary ignores the values
	local __wtd = ("`valued'" == "true" & "`binary'" == "")
	// a directed network is walked as it is (the walk follows the direction of the ties, as igraph::random_walk does);
	// sym walks on the symmetrized network (the larger of the two directions of a tie)
	local __symdo = ("`symmetrize'" != "" & "`directed'" == "true")
	local __dirdo = ("`directed'" == "true" & !`__symdo')

	if "`kemeny'" != "" {
		if `nodes' < 2 {
			di "{err}The Kemeny constant needs a network with at least two nodes."
			exit 198
		}
		_nwdenseguard, command(nwrandomwalk) nodes(`nodes') copies(5) `force' alternative(Use a part of the network (nwsubset).)
		_nwtimeguard, command(nwrandomwalk) nodes(`nodes') model(power) base(2500) exponent(3) `force' alternative(Use a part of the network (nwsubset).)
		tempname __K
		mata: st_numscalar("`__K'", nw_kemeny(`netobj', `__wtd', `__symdo'))
		if scalar(`__K') >= . {
			if `__dirdo' di "{err}{p 0 0 2}The Kemeny constant needs a network in which every node can reach every other node; this directed network does not (option {bf:symmetrize} ignores the direction).{p_end}"
			else di "{err}{p 0 0 2}The Kemeny constant needs a connected network.{p_end}"
			if `__nw1m' _nwdropexact __nw1m
			exit 498
		}
		return scalar kemeny = scalar(`__K')
		return local directed = cond(`__dirdo', "true", cond(`__symdo', "symmetrized", "false"))
		if `__nw1m' local netname "`__origname'"
		if "`silent'" == "" {
			di "{hline 40}"
			di "{txt}  Network: {res}`netname'"
			if `__wtd' di "{txt}{p 2 2 2}(valued network: steps in proportion to the tie values; {bf:binary} ignores the values){p_end}"
			if `__symdo' di "{txt}{p 2 2 2}(directed network symmetrized: the larger of the two directions of a tie){p_end}"
			di "{txt}  Kemeny constant: {res}" %10.0g scalar(`__K')
			di "{hline 40}"
		}
		if `__nw1m' _nwdropexact __nw1m
		exit
	}

	qui nwnode `netname', ego(`target')
	local tid `r(nodeid)'
	if `tid' == -1 {
		di "{err}Node {bf:`target'} does not exist in network {bf:`netname'}"
		exit 485
	}

	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	capture confirm variable `generate', exact
	if _rc == 0 & "`replace'" == "" {
		di "{err}Variable {bf:`generate'} already exists; specify {bf:replace}"
		exit 110
	}

	// BUGFIX: the active dataset was never synced to the target network
	// before st_store() below - see nwpagerank.ado's identical fix and
	// comment for the full account; confirmed to crash the same way
	// here via the same adversarial-input probe.
	_nwsetobs `netname'
	tempvar __nw_ht_included
	_nwdatasync `netname', generate(`__nw_ht_included')

	tempname __nw_ht
	if `__dirdo' {
		// up to 2,000 nodes the dense system is solved directly (as before); above that it is solved on the stored ties by an
		// iterative method, with no n x n matrix and so no memory limit
		if `nodes' <= 2000 {
			_nwdenseguard, command(nwrandomwalk) nodes(`nodes') copies(6) alternative(A random walk on a directed network needs the dense transition matrix. Use sym for the symmetrized network, which is solved on the stored ties, or look at a part of the network (nwsubset).)
			capture noisily mata: `__nw_ht' = nw_hitting_directed(`netobj', `tid', `__wtd')
		}
		else {
			capture noisily mata: `__nw_ht' = nw_hitting_directed_sparse(`netobj', `tid', `__wtd')
		}
	}
	else {
		capture noisily mata: `__nw_ht' = `netobj'->calculate_randomwalk_hitting(`tid', `__wtd')
	}
	if _rc != 0 {
		exit _rc
	}
	capture confirm new variable `generate'
	if _rc capture drop `generate'
	gen double `generate' = .
	mata: st_store((1::`nodes'), "`generate'", `__nw_ht')
	mata: mata drop `__nw_ht'

	return local target "`target'"
	return local directed = cond(`__dirdo', "true", cond(`__symdo', "symmetrized", "false"))
	return local generate "`generate'"

	if `__nw1m' local netname "`__origname'"
	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network: {res}`netname'"
		di "{txt}  Target: {res}`target'"
		if `__wtd' di "{txt}{p 2 2 2}(valued network: steps in proportion to the tie values; {bf:binary} ignores the values){p_end}"
		di "{hline 40}"
		if `__dirdo' {
			di "{txt}{p 2 2 2}(directed network: the walk follows the direction of the ties; the hitting time is missing for a node from which the target is not reached with certainty){p_end}"
		}
		else if `__symdo' {
			di "{txt}{p 2 2 2}(directed network symmetrized: the larger of the two directions of a tie){p_end}"
		}
		else {
			di "{txt}{p 2 2 2}(undirected network){p_end}"
		}
		summarize `generate'
	}
	if `__nw1m' _nwdropexact __nw1m
end

capture mata: mata drop nw_kemeny()
capture mata: mata drop nw_hitting_directed()
capture mata: mata drop nw_hitting_directed_sparse()
capture mata: mata drop nw_sparse_backreach()
capture mata: mata drop nw_sparse_matvec()
capture mata: mata drop nw_backreach()
mata:
// 1 for every node from which a node of the set S can be reached along the arcs of A, 0 otherwise
real colvector nw_backreach(real matrix A, real colvector S)
{
	real scalar n, head, tail, u
	real colvector seen, queue, pre

	n = rows(A)
	seen = J(n, 1, 0)
	queue = J(n, 1, 0)
	tail = 0
	for (head = 1; head <= rows(S); head++) {
		tail = tail + 1
		queue[tail] = S[head]
		seen[S[head]] = 1
	}
	head = 1
	while (head <= tail) {
		u = queue[head]
		head = head + 1
		pre = selectindex((A[., u] :> 0) :& (seen :== 0))
		if (rows(pre) > 0) {
			seen[pre] = J(rows(pre), 1, 1)
			queue[|tail + 1 \ tail + rows(pre)|] = pre
			tail = tail + rows(pre)
		}
	}
	return(seen)
}

// Kemeny constant: the expected number of steps to a target drawn from the stationary distribution, the sum of
// 1/(1 - lambda) over the eigenvalues lambda != 1 of the transition matrix; trace of the fundamental matrix minus 1.
// Missing if the network is not (strongly) connected.
real scalar nw_kemeny(pointer(class nw_def scalar) scalar p, real scalar wtd, real scalar symdo)
{
	real matrix A, P, M
	real colvector s, pi, b
	real scalar n

	n = p->get_nodes()
	A = *p->get_matrix()
	_editmissing(A, 0)
	_diag(A, 0)
	if (symdo) A = A + (A' :> A) :* (A' - A)
	if (wtd) A = A :* (A :> 0)
	else A = (A :!= 0)
	if (min(nw_backreach(A, 1)) == 0 | min(nw_backreach(A', 1)) == 0) return(.)
	s = rowsum(A)
	P = A :/ s
	// stationary distribution: pi' (I - P) = 0 with sum 1
	M = I(n) - P'
	M[n, .] = J(1, n, 1)
	b = J(n, 1, 0)
	b[n] = 1
	pi = lusolve(M, b)
	return(trace(luinv(I(n) - P + J(n, 1, 1) * pi')) - 1)
}
// mean hitting time to node t of a random walk that follows the direction of the ties (step probability w_ij / s_i,
// s_i the out-strength); missing for a node from which the target is not reached with certainty (a node that can
// reach a dead end or a part of the network without a way to the target)
real colvector nw_hitting_directed(pointer(class nw_def scalar) scalar p, real scalar t, real scalar wtd)
{
	real matrix A, P
	real scalar n
	real colvector deg, reach, bad, h, keep, ix
	real matrix M

	n = p->get_nodes()
	A = *p->get_matrix()
	_editmissing(A, 0)
	_diag(A, 0)
	if (wtd) A = A :* (A :> 0)
	else A = (A :!= 0)
	if (min(rowsum(A) :+ colsum(A)') == 0) {
		errprintf("{p 0 2 2}nwrandomwalk: every node must have at least one tie (an isolate has no well-defined hitting time) - remove isolates first.{p_end}\n")
		exit(error(6556))
	}
	A[t, .] = J(1, n, 0)
	// nodes that can reach the target (backward search), then the nodes from which a node that cannot reach the
	// target can be reached (backward search from those): they are bad
	reach = nw_backreach(A, t)
	bad = nw_backreach(A, selectindex(reach :== 0))
	h = J(n, 1, .)
	h[t] = 0
	keep = selectindex((bad :== 0) :& ((1::n) :!= t))
	if (rows(keep) == 0) return(h)
	deg = rowsum(A)
	P = A[keep, keep] :/ deg[keep]
	M = I(rows(keep)) - P
	ix = lusolve(M, J(rows(keep), 1, 1))
	h[keep] = ix
	return(h)
}
// the same on the stored ties, without an n x n matrix: backward searches on the arc list, then the system (I - P) h = 1
// on the nodes that reach the target with certainty, solved by BiCGStab (each step is one pass over the arcs)
real colvector nw_sparse_backreach(real colvector ai, real colvector aj, real scalar n, real colvector S)
{
	real colvector o, pre, ptr, seen, queue
	real scalar head, tail, u, k, m

	m = rows(ai)
	o = order(aj, 1)
	pre = ai[o]
	ptr = J(n + 1, 1, 0)
	for (k = 1; k <= m; k++) ptr[aj[k]] = ptr[aj[k]] + 1
	for (k = 2; k <= n; k++) ptr[k] = ptr[k] + ptr[k - 1]
	// the predecessors of u are pre[ptr[u-1]+1 .. ptr[u]] (ptr[0] = 0)
	seen = J(n, 1, 0)
	queue = J(n, 1, 0)
	tail = 0
	for (head = 1; head <= rows(S); head++) {
		tail = tail + 1
		queue[tail] = S[head]
		seen[S[head]] = 1
	}
	head = 1
	while (head <= tail) {
		u = queue[head]
		head = head + 1
		for (k = (u > 1 ? ptr[u - 1] : 0) + 1; k <= ptr[u]; k++) {
			if (seen[pre[k]] == 0) {
				seen[pre[k]] = 1
				tail = tail + 1
				queue[tail] = pre[k]
			}
		}
	}
	return(seen)
}

// y = x - P x for P given as arcs (bi, bj, bw) sorted by bi; rows lists the rows that have arcs, info their panels
real colvector nw_sparse_matvec(real colvector x, real colvector bj, real colvector bw, real matrix info, real colvector rows_)
{
	real colvector y

	y = x
	if (rows(rows_) > 0) y[rows_] = y[rows_] - panelsum(bw :* x[bj], info)
	return(y)
}

real colvector nw_hitting_directed_sparse(pointer(class nw_def scalar) scalar p, real scalar t, real scalar wtd)
{
	real matrix E, info
	real colvector ai, aj, aw, deg, hasin, reach, bad, h, ix, newid, sel, o, bi, bj, bw, rws
	real colvector x, b, r, rh, pv, v, s, tv
	real scalar n, nk, k, it, rho, rhonew, alpha, omega, beta, nb, tol, maxit, ok

	n = p->get_nodes()
	E = p->edgelist()
	E = select(E, (E[., 3] :> 0) :& (E[., 1] :!= E[., 2]))
	ai = E[., 1]
	aj = E[., 2]
	aw = wtd ? E[., 3] : J(rows(E), 1, 1)
	deg = J(n, 1, 0)
	hasin = J(n, 1, 0)
	for (k = 1; k <= rows(ai); k++) {
		deg[ai[k]] = deg[ai[k]] + aw[k]
		hasin[aj[k]] = 1
	}
	if (min(deg :+ hasin) == 0) {
		errprintf("{p 0 2 2}nwrandomwalk: every node must have at least one tie (an isolate has no well-defined hitting time) - remove isolates first.{p_end}\n")
		exit(error(6556))
	}
	// the arcs out of the target are removed (the walk stops there)
	sel = (ai :!= t)
	ai = select(ai, sel); aj = select(aj, sel); aw = select(aw, sel)
	reach = nw_sparse_backreach(ai, aj, n, t)
	bad = nw_sparse_backreach(ai, aj, n, selectindex(reach :== 0))
	h = J(n, 1, .)
	h[t] = 0
	ix = selectindex((bad :== 0) :& ((1::n) :!= t))
	nk = rows(ix)
	if (nk == 0) return(h)
	newid = J(n, 1, 0)
	newid[ix] = (1::nk)
	sel = (newid[ai] :> 0) :& (newid[aj] :> 0)
	bi = newid[select(ai, sel)]
	bj = newid[select(aj, sel)]
	bw = select(aw, sel) :/ deg[ix][bi]
	o = order(bi, 1)
	bi = bi[o]; bj = bj[o]; bw = bw[o]
	if (rows(bi) > 0) {
		info = panelsetup(bi, 1)
		rws = bi[info[., 1]]
	}
	else {
		info = J(0, 2, .)
		rws = J(0, 1, .)
	}
	// BiCGStab for (I - P) x = 1
	b = J(nk, 1, 1)
	x = b
	r = b - nw_sparse_matvec(x, bj, bw, info, rws)
	rh = r
	nb = sqrt(sum(b :^ 2))
	tol = 1e-12
	maxit = 20000
	rho = 1; alpha = 1; omega = 1
	v = J(nk, 1, 0); pv = J(nk, 1, 0)
	ok = (sqrt(sum(r :^ 2)) <= tol * nb)
	for (it = 1; it <= maxit & !ok; it++) {
		rhonew = quadcross(rh, r)
		if (rhonew == 0) break
		beta = (rhonew / rho) * (alpha / omega)
		pv = r + beta * (pv - omega * v)
		v = nw_sparse_matvec(pv, bj, bw, info, rws)
		alpha = rhonew / quadcross(rh, v)
		s = r - alpha * v
		if (sqrt(sum(s :^ 2)) <= tol * nb) {
			x = x + alpha * pv
			ok = 1
			break
		}
		tv = nw_sparse_matvec(s, bj, bw, info, rws)
		omega = quadcross(tv, s) / quadcross(tv, tv)
		x = x + alpha * pv + omega * s
		r = s - omega * tv
		rho = rhonew
		if (sqrt(sum(r :^ 2)) <= tol * nb) ok = 1
	}
	if (!ok) {
		errprintf("{p 0 2 2}nwrandomwalk: the iterative solution did not converge; use option symmetrize or look at a part of the network (nwsubset).{p_end}\n")
		exit(error(430))
	}
	h[ix] = x
	return(h)
}
end
