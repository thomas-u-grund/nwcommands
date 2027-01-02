capture program drop nwpncent
program nwpncent
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwpncent_run `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwpncent_run
program _nwpncent_run
	_nwovernets nwpncent "" `0'
	if "`__nwov'" == "" _nwpncent_main `0'
end

capture program drop _nwpncent_main
program _nwpncent_main, rclass
	version 12
	syntax [anything(name=netname)] , GENerate(string) [replace silent]
	_nwreservedvar `generate'

	// generate() is required (suite-wide style: a command whose whole purpose is producing a variable has no default name)
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	capture confirm name `generate'
	if _rc {
		di "{err}generate() must be a valid variable name."
		exit 198
	}

	_nwsyntax `netname', max(1)
	local __net "`netname'"
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	if `nodes' < 2 {
		di "{err}PN centrality needs a network with at least two nodes."
		exit 198
	}
	// the system is solved on the stored ties; only a network whose ties are so strong that the iteration cannot converge is solved
	// with the dense matrix (one n x n matrix, its LU decomposition and a copy), and is then checked against the memory limit

	capture confirm variable `generate', exact
	if _rc == 0 & "`replace'" == "" {
		di "{err}Variable {bf:`generate'} already exists; specify {bf:replace}"
		exit 110
	}

	_nwsetobs `__net'
	_nwsyncrows `__net'
	_nwsyntax `__net', max(1)
	local __isdir = ("`directed'" == "true")

	tempname __nw_pn
	mata: `__nw_pn' = nwx_pncent(`netobj')
	if "`__nwx_dense'" == "1" {
		capture _nwdenseguard, command(nwpncent) nodes(`nodes') copies(3)
		if _rc {
			mata: mata drop `__nw_pn'
			exit _rc
		}
		mata: mata drop `__nw_pn'
		mata: `__nw_pn' = nwx_pncent_dense(`netobj')
	}
	if "`__nwx_singular'" == "1" {
		mata: mata drop `__nw_pn'
		di "{err}The matrix I + beta*A of the symmetrized network is singular; PN centrality is not defined for this network."
		exit 498
	}
	capture drop `generate'
	qui gen double `generate' = .
	mata: st_store((1::`nodes'), "`generate'", `__nw_pn')
	mata: mata drop `__nw_pn'
	label variable `generate' "PN centrality (`__net')"

	return scalar N = `nodes'
	local __beta = -1 / (2 * (`nodes' - 1))
	return scalar beta = `__beta'
	return scalar negweight = 2
	return scalar npos = `__nwx_npos'
	return scalar nneg = `__nwx_nneg'
	return local network "`__net'"
	return local generate "`generate'"

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__net'"
		di "{hline 40}"
		di "{txt}    PN centrality (Everett and Borgatti)"
		di "{txt}{p 3 3 2}(beta = {res}" %9.6f `__beta' "{txt}, negative ties weighted {res}2{txt}; `__nwx_nneg' negative and `__nwx_npos' positive tie pairs after symmetrization){p_end}"
		if `__isdir' {
			di "{txt}{p 3 3 2}(directed network symmetrized: a pair takes the larger of its two values, so a negative tie counts only when the reverse direction is negative too, and a tie in one direction only is positive or absent){p_end}"
		}
		if `__nwx_noneg' {
			di "{txt}{p 3 3 2}(note: the network has no negative ties. PN centrality is defined for signed networks; the scores are well defined but do not measure what PN was built for){p_end}"
		}
		if `__nmiss' > 0 {
			di "{txt}{p 3 3 2}(`__nmiss' missing ties treated as 0){p_end}"
		}
		summarize `generate'
	}
end

capture mata: mata drop nwx_pncent()
capture mata: mata drop nwx_pncent_dense()
mata:
// PN centrality (Everett and Borgatti 2014; UCINET Network|Centrality|PN): with A the symmetrized (larger value of the
// two directions) tie matrix, negative ties multiplied by 2, and beta = -1 / (2 (n - 1)), the score vector is the
// row sums of the inverse of (I + beta A), that is the solution c of (I + beta A) c = 1. Missing ties count as 0.
// Locals set in the calling ado: __nwx_singular (1 when I + beta A cannot be inverted), __nwx_npos and __nwx_nneg
// (the number of positive and negative tie pairs), __nwx_noneg (1 when there is no negative tie).
real colvector nwx_pncent(pointer(class nw_def scalar) scalar p)
{
	real matrix el, both, E, info
	real colvector key, o, grp, w, c, c1, rs, wn, first
	real scalar n, beta, m, it, bound, npos, nneg

	st_local("__nwx_dense", "0")
	if (st_global("NW_PNDENSE") != "") return(nwx_pncent_dense(p))
	n = p->get_nodes()
	beta = -1 / (2 * (n - 1))
	// the symmetrized network (the larger value of the two directions, an absent direction counts as 0): one row per direction of every pair
	el = p->edgelist()
	if (rows(el) > 0) el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .))
	E = J(0, 3, 0)
	npos = 0; nneg = 0
	if (rows(el) > 0) {
		both = el \ (el[., 2], el[., 1], el[., 3])
		key = both[., 1] :* (n + 1) :+ both[., 2]
		o = order(key, 1)
		both = both[o, .]
		key = key[o]
		m = rows(both)
		// a key that occurs twice has both directions stored (their maximum); a key that occurs once has one direction (maximum with 0)
		first = J(m, 1, 1)
		if (m > 1) first[|2 \ m|] = key[|2 \ m|] :!= key[|1 \ m - 1|]
		grp = runningsum(first)
		w = both[., 3]
		wn = w
		if (m > 1) {
			// the second row of a pair of rows with the same key holds the other direction
			wn[|1 \ m - 1|] = w[|2 \ m|]
		}
		// single rows: maximum with 0; double rows: maximum of the two values
		o = J(m, 1, 0)
		o[selectindex(first)] = panelsum(J(m, 1, 1), panelsetup(grp, 1))
		w = (o[selectindex(first)] :== 2) :* rowmax((w[selectindex(first)], wn[selectindex(first)])) :+ (o[selectindex(first)] :== 1) :* rowmax((w[selectindex(first)], J(sum(first), 1, 0)))
		E = (both[selectindex(first), 1], both[selectindex(first), 2], w)
		E = select(E, E[., 3] :!= 0)
		npos = sum(E[., 3] :> 0) / 2
		nneg = sum(E[., 3] :< 0) / 2
		E[., 3] = E[., 3] :* (1 :+ (E[., 3] :< 0))
	}
	st_local("__nwx_npos", strofreal(npos))
	st_local("__nwx_nneg", strofreal(nneg))
	st_local("__nwx_noneg", strofreal(nneg == 0))
	// c = 1 - beta A c (the series of (I + beta A)^-1 1) converges when |beta| times the largest absolute row sum is below 1
	if (rows(E) == 0) {
		st_local("__nwx_singular", "0")
		return(J(n, 1, 1))
	}
	info = panelsetup(E[., 1], 1)
	rs = J(n, 1, 0)
	rs[E[info[., 1], 1]] = panelsum(abs(E[., 3]), info)
	bound = abs(beta) * max(rs)
	if (bound >= 0.95) {
		st_local("__nwx_dense", "1")
		return(J(n, 1, .))
	}
	c = J(n, 1, 1)
	for (it = 1; it <= 100000; it++) {
		c1 = J(n, 1, 1)
		c1[E[info[., 1], 1]] = c1[E[info[., 1], 1]] :- beta :* panelsum(E[., 3] :* c[E[., 2]], info)
		if (max(abs(c1 - c)) <= 1e-15) {
			c = c1
			break
		}
		c = c1
	}
	st_local("__nwx_singular", "0")
	return(c)
}

// the dense solution (the reference implementation; used with the global NW_PNDENSE and when the iteration cannot converge)
real colvector nwx_pncent_dense(pointer(class nw_def scalar) scalar p)
{
	real matrix A, M
	real colvector c
	real scalar n, beta

	A = *(p->get_matrix())
	n = rows(A)
	A = editmissing(A, 0)
	A = (A + A' + abs(A - A')) / 2
	_diag(A, 0)
	st_local("__nwx_npos", strofreal(sum(A :> 0) / 2))
	st_local("__nwx_nneg", strofreal(sum(A :< 0) / 2))
	st_local("__nwx_noneg", strofreal(!any(A :< 0)))
	A = A :* (1 :+ (A :< 0))
	beta = -1 / (2 * (n - 1))
	M = I(n) + beta * A
	c = lusolve(M, J(n, 1, 1))
	st_local("__nwx_singular", strofreal(hasmissing(c)))
	return(c)
}
end
