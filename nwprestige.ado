capture program drop nwprestige
program nwprestige
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwprestige_run `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwprestige_run
program _nwprestige_run
	_nwovernets nwprestige "" `0'
	if "`__nwov'" == "" _nwprestige_main `0'
end

capture program drop _nwprestige_main
program _nwprestige_main, rclass
	version 12
	syntax [anything(name=netname)] , GENerate(string) [Type(string) RESCale replace silent force]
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
	if "`type'" == "" local type "proximity"
	local type = lower("`type'")
	local __code = 0
	if "`type'" == "domain" local __code = 1
	if "`type'" == "proximity" local __code = 2
	if "`type'" == "lin" local __code = 3
	if "`type'" == "indrow" local __code = 4
	if "`type'" == "eigrow" local __code = 5
	if `__code' == 0 {
		di "{err}type() must be {bf:domain}, {bf:proximity}, {bf:lin}, {bf:indrow} or {bf:eigrow}."
		exit 198
	}

	_nwsyntax `netname', max(1)
	_nw2guard `netname', cmd(nwprestige)
	_nwsyntax `netname', max(1)
	local __net "`netname'"
	local __isdir = ("`directed'" == "true")
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	// the dense matrix, the reachability or distance matrix and working copies: about five matrices
	// (types domain, proximity and lin run on the stored ties in the native plugin when the platform has it)
	mata: st_local("__nat", strofreal(nwb1_ok()))
	if !(`__nat' & `__code' <= 3) _nwdenseguard, command(nwprestige) nodes(`nodes') copies(5)
	// type(eigrow) solves a dense eigenproblem (cubic in the number of nodes; measured seconds at 20,000 nodes)
	if `__code' == 5 _nwtimeguard, command(nwprestige) nodes(`nodes') model(power) base(25000) exponent(3) `force' alternative(Use {bf:nwpagerank} (damped random walk) or {bf:nwevcent} for a large network.)

	capture confirm variable `generate', exact
	if _rc == 0 & "`replace'" == "" {
		di "{err}Variable {bf:`generate'} already exists; specify {bf:replace}"
		exit 110
	}

	_nwsetobs `__net'
	_nwsyncrows `__net'
	_nwsyntax `__net', max(1)

	tempname __nw_pr
	local __resc = ("`rescale'" != "")
	mata: `__nw_pr' = nwx_prestige(`netobj', `__code', `__resc')
	// the eigenvector of a row-normalised matrix is defined when the eigenvalue 1 is the only one of largest modulus
	if "`__nwx_pr_undef'" == "1" {
		mata: mata drop `__nw_pr'
		di "{err}type(eigrow) is not defined for this network: the leading eigenvalue of the row-normalised matrix is not 1 or is not unique (sinks, several components or periodic structure)."
		exit 459
	}
	capture drop `generate'
	qui gen double `generate' = .
	mata: st_store((1::`nodes'), "`generate'", `__nw_pr')
	mata: mata drop `__nw_pr'
	local __lab "`type'"
	if `__code' == 1 local __lab "influence domain"
	if `__code' == 2 local __lab "proximity prestige (sna)"
	if `__code' == 3 local __lab "proximity prestige (Lin)"
	if `__code' == 4 local __lab "in-degree of the row-normalised matrix"
	if `__code' == 5 local __lab "eigenvector of the row-normalised matrix"
	label variable `generate' "Prestige, `__lab' (`__net')"

	return scalar N = `nodes'
	return local network "`__net'"
	return local type "`type'"
	return local generate "`generate'"

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__net'"
		di "{hline 40}"
		di "{txt}    Prestige: `__lab'"
		if !`__isdir' {
			di "{txt}{p 3 3 2}(undirected network: every tie counts in both directions){p_end}"
		}
		if `__nmiss' > 0 {
			di "{txt}{p 3 3 2}(`__nmiss' missing ties treated as 0){p_end}"
		}
		if `__code' == 2 {
			di "{txt}{p 3 3 2}(as in sna, a node that some other node cannot reach has the score 0; {bf:type(lin)} counts only the nodes that reach it){p_end}"
		}
		if "`rescale'" != "" {
			di "{txt}{p 3 3 2}(scores rescaled to sum to 1){p_end}"
		}
		summarize `generate'
	}
end

capture mata: mata drop nwx_prestige()
capture mata: mata drop nwb1_ok()
capture mata: mata drop nwb1_prestige()
mata:
// true when the plugin of this platform has kernel 64 (generation 17 or later) and the fast kernels are not switched off
real scalar nwb1_ok()
{
	if (st_global("NW_NOFASTKERNELS") != "") return(0)
	return(nwg_comb_version() >= 17)
}

// types domain (1), proximity (2) and lin (3) of nwx_prestige() from kernel 64; a 0 x 1 vector when the kernel fails
real colvector nwb1_prestige(pointer(class nw_def scalar) scalar p, real scalar code)
{
	real matrix el, r
	real rowvector aux
	real colvector res, nr, sd
	real scalar n, st

	n = p->get_nodes()
	res = J(n, 1, 0)
	el = p->edgelist()
	if (rows(el) == 0) return(res)
	el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :!= 0))
	if (rows(el) == 0) return(res)
	r = nwg_comb(64, n, uniqrows(el[., (1, 2)]), J(0, 1, .), (1, 0, 0.5), aux, st)
	if (st != 0 | rows(r) != n | cols(r) != 4) return(J(0, 1, .))
	sd = r[., 1]
	nr = r[., 2]
	if (code == 1) return(nr)
	if (code == 2) {
		// sna: 0 * Inf is NaN, set to 0, for every node that some other node cannot reach
		res = (nr :== n - 1) :* (sd :> 0) :* (nr:^2 :/ (sd :* (n - 1) :+ (sd :== 0)))
		return(res)
	}
	return((nr :> 0) :* (nr:^2 :/ (sd :* (n - 1) :+ (sd :== 0))))
}

// Prestige scores (sna::prestige). code 1 domain, 2 proximity (sna), 3 proximity (Lin), 4 indegree.rownorm,
// 5 eigenvector.rownorm. Returns an n x 1 vector. The local __nwx_pr_undef is set to 1 when code 5 is not defined.
real colvector nwx_prestige(pointer(class nw_def scalar) scalar p, real scalar code, real scalar rescale)
{
	real matrix A, B, D, P, X, R
	real colvector s, res, v, rp, ci, qu, ix
	real rowvector L
	real scalar n, i, j, k, d, nr, sd, mx, m2, nu, h, tl, u, e
	complex rowvector LC
	complex matrix XC

	st_local("__nwx_pr_undef", "0")
	if (code <= 3 & nwb1_ok()) {
		// native breadth-first search from every node along the in-ties (kernel 64): the number of nodes that reach the node and
		// the sum of their distances to it; no distance matrix
		res = nwb1_prestige(p, code)
		if (rows(res) > 0) {
			if (rescale) res = res / sum(res)
			return(res)
		}
	}
	A = editmissing(*(p->get_matrix()), 0)
	n = rows(A)
	for (i = 1; i <= n; i++) A[i, i] = 0
	res = J(n, 1, 0)
	if (code <= 3) {
		B = (A :!= 0)
		// geodesic distances by breadth-first search from every node over the lists of the ties (missing = unreachable)
		D = J(n, n, .)
		rp = J(n + 1, 1, 0)
		ci = J(max((sum(B), 1)), 1, 0)
		k = 0
		for (i = 1; i <= n; i++) {
			rp[i] = k
			ix = selectindex(B[i, .]')
			if (length(ix) > 0) {
				ci[|k + 1 \ k + length(ix)|] = vec(ix)
				k = k + length(ix)
			}
		}
		rp[n + 1] = k
		qu = J(n, 1, 0)
		for (i = 1; i <= n; i++) {
			D[i, i] = 0
			qu[1] = i
			h = 1; tl = 1
			while (h <= tl) {
				u = qu[h]; h++
				for (e = rp[u] + 1; e <= rp[u + 1]; e++) {
					j = ci[e]
					if (missing(D[i, j])) {
						D[i, j] = D[i, u] + 1
						qu[++tl] = j
					}
				}
			}
		}
		for (j = 1; j <= n; j++) {
			nr = 0; sd = 0
			for (i = 1; i <= n; i++) if (i != j & !missing(D[i, j])) {
				nr++
				sd = sd + D[i, j]
			}
			if (code == 1) res[j] = nr
			else if (code == 2) {
				// sna: 0 * Inf is NaN, set to 0, for every node that some other node cannot reach
				if (nr == n - 1 & sd > 0) res[j] = nr^2 / (sd * (n - 1))
			}
			else {
				if (nr > 0) res[j] = nr^2 / (sd * (n - 1))
			}
		}
	}
	else {
		s = rowsum(A)
		P = A
		for (i = 1; i <= n; i++) if (s[i] != 0) P[i, .] = A[i, .] / s[i]
		for (i = 1; i <= n; i++) if (s[i] == 0) P[i, .] = J(1, n, 0)
		if (code == 4) res = colsum(P)'
		else {
			eigensystem(P', XC, LC)
			// the eigenvalue of the largest modulus, which must be 1 and the only one of modulus 1
			mx = 0; k = 1
			for (i = 1; i <= cols(LC); i++) if (abs(LC[i]) > mx) {
				mx = abs(LC[i])
				k = i
			}
			nu = 0
			for (i = 1; i <= cols(LC); i++) if (abs(LC[i]) > mx - 1e-9) nu++
			if (abs(mx - 1) > 1e-9 | nu != 1) {
				st_local("__nwx_pr_undef", "1")
				return(J(n, 1, .))
			}
			v = Re(XC[., k])
			if (sum(v) < 0) v = -v
			v = v :* (abs(v) :>= 1e-14)
			res = v / sqrt(sum(v:^2))
		}
	}
	if (rescale) res = res / sum(res)
	return(res)
}
end
