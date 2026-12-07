capture program drop nwca
program nwca, rclass
	version 12
	// correspondence analysis of the matrix of a network: the rows against the columns of a two-mode network, or the
	// senders against the receivers of a one-mode network; principal coordinates on both margins
	syntax [anything(name=netname)] , GENerate(string) [DIMensions(integer 2) replace silent]
	set more off

	_nwsyntax `netname', max(1)

	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	if `dimensions' < 1 {
		di "{err}option {bf:dimensions()} must be 1 or larger."
		exit 198
	}
	local __two = ("`is2mode'" == "true")
	forvalues j = 1/`dimensions' {
		capture confirm variable `generate'`j', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`generate'`j'} already exists; specify {bf:replace}"
			exit 110
		}
		if !`__two' {
			capture confirm variable `generate'c`j', exact
			if _rc == 0 & "`replace'" == "" {
				di "{err}Variable {bf:`generate'c`j'} already exists; specify {bf:replace}"
				exit 110
			}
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

	capture scalar drop __nw_ca_err
	if `__two' {
		mata: nw_ca_run(*`netobj'->get_matrix(), `netobj'->get_modes(), 1, `dimensions')
	}
	else {
		mata: nw_ca_run(*`netobj'->get_matrix(), J(1, 0, ""), 0, `dimensions')
	}
	local __err = scalar(__nw_ca_err)
	if `__err' == 1 {
		di "{err}{p 0 0 2}nwca needs a table of non-negative values (counts, frequencies or ties); network {bf:`netname'} has negative tie values.{p_end}"
		scalar drop __nw_ca_err
		exit 411
	}
	if `__err' == 2 {
		di "{err}{p 0 0 2}nwca needs at least two rows and two columns with ties; network {bf:`netname'} has fewer after leaving out rows and columns without any tie.{p_end}"
		scalar drop __nw_ca_err
		exit 198
	}
	local __d = scalar(__nw_ca_dim)
	local __dreq = `dimensions'

	foreach pre in `generate' {
		forvalues j = 1/`__d' {
			capture confirm new variable `pre'`j'
			if _rc capture drop `pre'`j'
			qui gen double `pre'`j' = .
			label variable `pre'`j' "nwca dimension `j'"
		}
	}
	if !`__two' {
		forvalues j = 1/`__d' {
			capture confirm new variable `generate'c`j'
			if _rc capture drop `generate'c`j'
			qui gen double `generate'c`j' = .
			label variable `generate'c`j' "nwca dimension `j', columns"
		}
	}
	mata: nw_ca_store(`nodes', "`generate'", `__two')

	return scalar inertia = scalar(__nw_ca_inertia)
	return scalar chi2 = scalar(__nw_ca_chi2)
	return scalar df = scalar(__nw_ca_df)
	return scalar p = scalar(__nw_ca_p)
	return scalar N = scalar(__nw_ca_N)
	return scalar rank = scalar(__nw_ca_rank)
	return scalar dimensions = `__d'
	return scalar nmissing = scalar(__nw_ca_nmiss)
	return scalar fill = scalar(__nw_ca_fill)
	tempname __sv
	matrix `__sv' = __nw_ca_singular
	matrix colnames `__sv' = Singular Inertia Percent Cumulative
	foreach m in singular rowcoord colcoord rowcontrib colcontrib rowkept colkept {
		tempname __m_`m'
		matrix `__m_`m'' = __nw_ca_`m'
		return matrix `m' = `__m_`m''
	}
	local __in = scalar(__nw_ca_inertia)
	local __c2 = scalar(__nw_ca_chi2)
	local __df = scalar(__nw_ca_df)
	local __pv = scalar(__nw_ca_p)
	local __nm = scalar(__nw_ca_nmiss)
	local __fl = scalar(__nw_ca_fill)
	local __nr = scalar(__nw_ca_nr)
	local __nc = scalar(__nw_ca_nc)
	local __zr = scalar(__nw_ca_zr)
	local __zc = scalar(__nw_ca_zc)
	capture scalar drop __nw_ca_err __nw_ca_dim __nw_ca_inertia __nw_ca_chi2 __nw_ca_df __nw_ca_p __nw_ca_N __nw_ca_rank ///
		__nw_ca_nmiss __nw_ca_fill __nw_ca_nr __nw_ca_nc __nw_ca_zr __nw_ca_zc
	foreach m in singular rowcoord colcoord rowcontrib colcontrib rowkept colkept {
		capture matrix drop __nw_ca_`m'
	}

	if "`silent'" == "" {
		noi di "{hline 40}"
		noi di "{txt}  Network name: {res}`netname'"
		if `__two' {
			noi di "{txt}  Correspondence analysis of the table of the two modes: {res}`__nr'{txt} rows x {res}`__nc'{txt} columns"
		}
		else {
			noi di "{txt}  Correspondence analysis of the matrix of the network: {res}`__nr'{txt} rows (senders) x {res}`__nc'{txt} columns (receivers)"
		}
		if `__zr' + `__zc' > 0 {
			noi di "{txt}{p 4 4 2}(`__zr' rows and `__zc' columns without any tie left out; their variables are missing){p_end}"
		}
		if `__nm' > 0 {
			noi di "{txt}{p 4 4 2}(`__nm' missing cells replaced by the mean of all cells, `=strtrim(string(`__fl', "%9.4f"))'){p_end}"
		}
		if `__d' < `__dreq' {
			noi di "{txt}{p 4 4 2}(dimensions() reduced from `__dreq' to `__d', the rank of the table){p_end}"
		}
		noi di "{txt}  Total inertia: {res}`=strtrim(string(`__in', "%9.5f"))'{txt}   Chi-square: {res}`=strtrim(string(`__c2', "%9.3f"))'{txt}   df: {res}`__df'{txt}   p-value: {res}`=strtrim(string(`__pv', "%9.4f"))'"
		if rowsof(`__sv') > 10 {
			matrix `__sv' = `__sv'[1..10, 1...]
			noi di "{txt}  (the first 10 dimensions; all of them are in r(singular))"
		}
		matrix list `__sv', noheader format(%9.4f)
		qui nwcurrent `netname'
		noi di " "
	}
end

capture mata: mata drop nw_ca_run()
capture mata: mata drop nw_ca_store()
mata:
/*
	Correspondence analysis of the table X. Two-mode network: rows = the nodes of mode 1, columns = the nodes of mode 2.
	One-mode network: all nodes as rows (senders) and as columns (receivers); the diagonal, stored as missing in a network
	without self-loops, is 0. The computation is that of xucinet's xcorrespondence() (UCINET's principal coordinates on
	both margins): missing cells are replaced by the mean of all non-missing cells; rows and columns with a sum of 0 are
	dropped; S = D_r^(-1/2) (P - r c') D_c^(-1/2) is decomposed by its singular values; the total inertia is the sum of the
	squared singular values of the full spectrum (rank = min(rows, columns) - 1); the coordinates are
	D_r^(-1/2) U d and D_c^(-1/2) V d. The sign of a dimension is arbitrary and is chosen here so that the row coordinate
	of largest absolute value is positive (the sign of the columns follows it).
*/
void nw_ca_run(real matrix X, string rowvector modes, real scalar two, real scalar dim)
{
	external real matrix __nw_ca_rc, __nw_ca_cc
	external real colvector __nw_ca_ri, __nw_ca_ci
	real scalar n, nr, nc, rk, N, tot, nmiss, fill, i, j, zr, zc, d
	real matrix Y, P, S, U, Vt, rc, cc, rcon, ccon
	real colvector rs, cs, r, c, i1, i2, keepr, keepc, sv, ine, o
	real rowvector sg

	n = rows(X)
	st_numscalar("__nw_ca_err", 0)
	if (two) {
		i1 = selectindex(modes' :== "1")
		i2 = selectindex(modes' :== "2")
		Y = J(rows(i1), rows(i2), 0) :+ X[i1, i2]
	}
	else {
		Y = J(n, n, 0) :+ X
		// the diagonal of a network without self-loops is stored as missing: that is 0; a self-loop is a cell of the table
		for (i = 1; i <= n; i++) if (Y[i, i] >= .) Y[i, i] = 0
		i1 = (1::n)
		i2 = (1::n)
	}
	if (any(Y :< 0)) {
		st_numscalar("__nw_ca_err", 1)
		return
	}
	nmiss = sum(Y :>= .)
	fill = 0
	if (nmiss > 0) {
		fill = sum(editmissing(Y, 0)) / sum(Y :< .)
		Y = editmissing(Y, fill)
	}
	rs = rowsum(Y)
	cs = colsum(Y)'
	keepr = selectindex(rs :> 0)
	keepc = selectindex(cs :> 0)
	zr = rows(Y) - rows(keepr)
	zc = cols(Y) - rows(keepc)
	if (rows(keepr) < 2 | rows(keepc) < 2) {
		st_numscalar("__nw_ca_err", 2)
		return
	}
	Y = Y[keepr, keepc]
	nr = rows(Y)
	nc = cols(Y)
	rk = min((nr, nc)) - 1
	d = min((dim, rk))
	N = sum(Y)
	P = Y / N
	r = rowsum(P)
	c = colsum(P)'
	S = (P - r * c') :/ sqrt(r) :/ sqrt(c')
	if (nr >= nc) {
		svd(S, U, sv, Vt)
		Vt = Vt'
	}
	else {
		svd(S', Vt, sv, U)
		U = U'
	}
	// U: nr x k, Vt (now V): nc x k
	sv = vec(sv)
	sv = sv[1::rk]
	ine = sv :^ 2
	tot = sum(ine)
	rc = (U[., 1..d] :* sv[1::d]') :/ sqrt(r)
	cc = (Vt[., 1..d] :* sv[1::d]') :/ sqrt(c)
	for (j = 1; j <= d; j++) {
		o = order(-abs(rc[., j]), 1)
		if (rc[o[1], j] < 0) {
			rc[., j] = -rc[., j]
			cc[., j] = -cc[., j]
		}
	}
	rcon = 100 * (r :* rc :^ 2) :/ ine[1::d]'
	ccon = 100 * (c :* cc :^ 2) :/ ine[1::d]'
	st_numscalar("__nw_ca_dim", d)
	st_numscalar("__nw_ca_inertia", tot)
	st_numscalar("__nw_ca_chi2", N * tot)
	st_numscalar("__nw_ca_df", (nr - 1) * (nc - 1))
	st_numscalar("__nw_ca_p", chi2tail((nr - 1) * (nc - 1), N * tot))
	st_numscalar("__nw_ca_N", N)
	st_numscalar("__nw_ca_rank", rk)
	st_numscalar("__nw_ca_nmiss", nmiss)
	st_numscalar("__nw_ca_fill", fill)
	st_numscalar("__nw_ca_nr", nr)
	st_numscalar("__nw_ca_nc", nc)
	st_numscalar("__nw_ca_zr", zr)
	st_numscalar("__nw_ca_zc", zc)
	st_matrix("__nw_ca_singular", (sv, ine, 100 * ine / tot, 100 * runningsum(ine) / tot))
	st_matrix("__nw_ca_rowcoord", rc)
	st_matrix("__nw_ca_colcoord", cc)
	st_matrix("__nw_ca_rowcontrib", rcon)
	st_matrix("__nw_ca_colcontrib", ccon)
	__nw_ca_ri = i1[keepr]
	__nw_ca_ci = i2[keepc]
	st_matrix("__nw_ca_rowkept", __nw_ca_ri)
	st_matrix("__nw_ca_colkept", __nw_ca_ci)
	__nw_ca_rc = rc
	__nw_ca_cc = cc
}

void nw_ca_store(real scalar nodes, string scalar gen, real scalar two)
{
	external real matrix __nw_ca_rc, __nw_ca_cc
	external real colvector __nw_ca_ri, __nw_ca_ci
	real scalar j
	for (j = 1; j <= cols(__nw_ca_rc); j++) {
		st_store(__nw_ca_ri, gen + strofreal(j), __nw_ca_rc[., j])
		if (two) st_store(__nw_ca_ci, gen + strofreal(j), __nw_ca_cc[., j])
		else st_store(__nw_ca_ci, gen + "c" + strofreal(j), __nw_ca_cc[., j])
	}
	__nw_ca_rc = J(0, 0, .)
	__nw_ca_cc = J(0, 0, .)
}
end
