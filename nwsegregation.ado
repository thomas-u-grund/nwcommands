capture program drop nwsegregation
program nwsegregation, rclass
	version 12
	syntax [anything(name=netname)] , ATTRibute(varname) [INDex(string) GENerate(string) replace silent]

	// the indices to report
	local __all "freeman gamix orwg smi coleman"
	local __want ""
	foreach i of local index {
		local i = lower("`i'")
		if !`:list i in __all' {
			di "{err}index() takes {bf:freeman}, {bf:gamix}, {bf:orwg}, {bf:smi} and {bf:coleman}; {bf:`i'} is not one of them."
			exit 198
		}
		local __want "`__want' `i'"
	}
	if "`generate'" != "" {
		capture confirm name `generate'
		if _rc {
			di "{err}generate() must be a valid variable name."
			exit 198
		}
	}

	_nwsyntax `netname', max(1)
	_nw2guard `netname', cmd(nwsegregation)
	_nwsyntax `netname', max(1)
	local __net "`netname'"
	local __isdir = ("`directed'" == "true")
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	// the dense matrix, a copy and the group indicator matrix
	_nwdenseguard, command(nwsegregation) nodes(`nodes') copies(4)

	if "`generate'" != "" {
		if `__isdir' {
			di "{err}generate() holds the spectral segregation index of each node, which is defined for an undirected network."
			exit 198
		}
		capture confirm variable `generate', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`generate'} already exists; specify {bf:replace}"
			exit 110
		}
	}

	_nwsetobs `__net'
	_nwsyncrows `__net'
	_nwsyntax `__net', max(1)

	// the groups: the sorted values of the attribute (numbers by size, text alphabetically); missing values are left out
	tempvar __g
	qui egen long `__g' = group(`attribute') in 1/`nodes'
	qui levelsof `attribute' in 1/`nodes', local(__lev)
	qui count if `__g' < . in 1/`nodes'
	local __nvalid = r(N)
	local __ng : word count `__lev'
	local __nna = `nodes' - `__nvalid'
	if `__ng' < 2 {
		di "{err}The attribute {bf:`attribute'} has `__ng' group(s) among the nodes; at least two groups are needed."
		exit 198
	}

	// what applies
	if "`__want'" == "" {
		local __want "gamix orwg"
		if `__isdir' local __want "`__want' coleman"
		else local __want "freeman `__want'"
		if `__isdir' & `__ng' == 2 local __want "`__want' smi"
	}
	else {
		foreach i of local __want {
			if "`i'" == "freeman" & `__isdir' {
				di "{err}index(freeman) is defined for an undirected network."
				exit 198
			}
			if "`i'" == "coleman" & !`__isdir' {
				di "{err}index(coleman) is defined for a directed network."
				exit 198
			}
			if "`i'" == "smi" & (!`__isdir' | `__ng' != 2) {
				di "{err}index(smi) is defined for a directed network and two groups."
				exit 198
			}
		}
	}

	tempname __m_sc __m_smi __m_col __m_gs __m_ssi
	mata: nwx_seg(`netobj', st_data((1::`nodes'), "`__g'"), `__ng', "`__m_sc'", "`__m_smi'", "`__m_col'", "`__m_gs'", "`__m_ssi'")

	if "`generate'" != "" {
		capture drop `generate'
		qui gen double `generate' = .
		mata: st_store((1::`nodes'), "`generate'", st_matrix("`__m_ssi'"))
		label variable `generate' "Spectral segregation index (`attribute', `__net')"
	}

	local __lv ""
	forvalues j = 1/`__ng' {
		local __lv "`__lv' g`j'"
	}
	matrix colnames `__m_gs' = `__lv'
	matrix colnames `__m_col' = `__lv'
	matrix rownames `__m_gs' = size
	matrix rownames `__m_col' = coleman
	tempname __v_free __v_gam __v_orw
	scalar `__v_free' = `__m_sc'[1, 1]
	scalar `__v_gam' = `__m_sc'[1, 2]
	scalar `__v_orw' = `__m_sc'[1, 3]
	tempname __cp_col __smiN
	matrix `__cp_col' = `__m_col'
	if `__ng' == 2 {
		matrix colnames `__m_smi' = `__lv'
		matrix rownames `__m_smi' = smi_ratio
		// the normalised index (r - 1) / (r + 1) of the ratio r of the density within a group to that from group 1 to group 2
		matrix `__smiN' = `__m_smi'
		forvalues j = 1/2 {
			matrix `__smiN'[1, `j'] = cond(missing(`__m_smi'[1, `j']), ., (`__m_smi'[1, `j'] - 1) / (`__m_smi'[1, `j'] + 1))
		}
		matrix rownames `__smiN' = smi
	}
	tempname __cp_smiN
	if `__ng' == 2 matrix `__cp_smiN' = `__smiN'

	return scalar N = `__nvalid'
	return scalar groups = `__ng'
	return local network "`__net'"
	return local attribute "`attribute'"
	return local levels `"`__lev'"'
	foreach i of local __want {
		if "`i'" == "freeman" return scalar freeman = `__v_free'
		if "`i'" == "gamix" return scalar gamix = `__v_gam'
		if "`i'" == "orwg" return scalar orwg = `__v_orw'
	}
	return matrix size = `__m_gs'
	if `:list posof "coleman" in __want' return matrix coleman = `__m_col'
	if `:list posof "smi" in __want' {
		return matrix smi_ratio = `__m_smi'
		return matrix smi = `__smiN'
	}
	if "`generate'" != "" return local generate "`generate'"

	if "`silent'" == "" {
		di "{hline 52}"
		di "{txt}  Network name: {res}`__net'{txt}     Attribute: {res}`attribute'"
		di "{hline 52}"
		di "{txt}{p 3 3 2}`__ng' groups; `__nvalid' nodes" cond(`__isdir', "; directed network", "; undirected network") "{p_end}"
		if `__nna' > 0 {
			di "{txt}{p 3 3 2}(`__nna' nodes with a missing `attribute' left out of the groups; their ties count for no index except the degrees of the spectral segregation index){p_end}"
		}
		if `__nmiss' > 0 {
			di "{txt}{p 3 3 2}(`__nmiss' missing ties treated as 0; tie values are ignored){p_end}"
		}
		foreach i of local __want {
			if "`i'" == "freeman" di "{txt}    Freeman's segregation index {col 40}{res}" %10.6f `__v_free'
			if "`i'" == "gamix" di "{txt}    Gupta-Ash mixing index {col 40}{res}" %10.6f `__v_gam'
			if "`i'" == "orwg" di "{txt}    Odds ratio of within-group ties {col 40}{res}" %10.6f `__v_orw'
			if "`i'" == "smi" {
				di "{txt}    Segregation matrix index, group 1 {col 40}{res}" %10.6f el(`__cp_smiN', 1, 1)
				di "{txt}    Segregation matrix index, group 2 {col 40}{res}" %10.6f el(`__cp_smiN', 1, 2)
			}
			if "`i'" == "coleman" {
				forvalues j = 1/`__ng' {
					di "{txt}    Coleman's homophily index, group `j' {col 40}{res}" %10.6f `__cp_col'[1, `j']
				}
			}
		}
		if "`generate'" != "" {
			di "{txt}    Spectral segregation index of each node in {bf:`generate'}"
		}
		di "{txt}{p 3 3 2}(a value shown as . is not defined for this network){p_end}"
	}
end

capture mata: mata drop nwx_seg()
mata:
// Segregation indices of netseg (freeman, gamix, orwg, smi, coleman, ssi). g holds the group code 1..G of each node
// (missing: left out). Writes Stata matrices: sc = (freeman, gamix, orwg), smi = the two ratios (G = 2 and a directed
// network), col = Coleman's index by group, gs = group sizes, ssi = the node column (undirected network).
// A value that is not defined (0/0, x/0) is missing.
void nwx_seg(pointer(class nw_def scalar) scalar p, real colvector g, real scalar G, string scalar nsc, string scalar nsmi,
	string scalar ncol, string scalar ngs, string scalar nssi)
{
	real matrix B, Z, C, E, M, S, X, Tab, sub
	real colvector gs, rs, ssi, deg, idx, comp, memb, queue, d, v
	real rowvector L
	real scalar n, i, j, h, k, nv, undir, Wi, Bt, PW, PB, T, mm, ecct, freeman, gamix, orwg, den, d12, r, c, nc, q, lam, kk, cnt
	real rowvector sc, smi, col, dd

	B = editmissing(*(p->get_matrix()), 0)
	n = rows(B)
	B = (B :!= 0)
	for (i = 1; i <= n; i++) B[i, i] = 0
	undir = (st_local("directed") == "false")
	if (undir) B = (B :| B')
	Z = J(n, G, 0)
	for (i = 1; i <= n; i++) if (!missing(g[i])) Z[i, g[i]] = 1
	gs = colsum(Z)'
	nv = sum(gs)
	C = Z' * B * Z
	freeman = .; gamix = .; orwg = .
	if (undir) {
		E = C
		for (h = 1; h <= G; h++) E[h, h] = C[h, h] / 2
		Wi = trace(E)
		Bt = 0
		for (h = 1; h < G; h++) for (k = h + 1; k <= G; k++) Bt = Bt + E[h, k]
		PW = sum(gs :* (gs :- 1)) / 2
		PB = nv * (nv - 1) / 2 - PW
		Tab = E
	}
	else {
		Wi = trace(C)
		Bt = sum(C) - Wi
		PW = sum(gs :* (gs :- 1))
		PB = nv * (nv - 1) - PW
		Tab = C
	}
	T = Wi + Bt
	// odds ratio of ties within groups, between groups
	den = Bt * (PW - Wi)
	if (den != 0) orwg = (Wi * (PB - Bt)) / den
	// Freeman (undirected)
	if (undir) {
		mm = nv
		if (mm > 1) {
			ecct = (T * (nv^2 - sum(gs:^2))) / (mm * (mm - 1))
			if (ecct != 0) freeman = (ecct - Bt) / ecct
		}
	}
	// Gupta-Ash mixing index: the upper triangle of the mixing table mirrored
	M = Tab
	for (h = 1; h <= G; h++) for (k = 1; k < h; k++) M[h, k] = Tab[k, h]
	rs = rowsum(M)
	if (G > 1 & min(rs) > 0) {
		gamix = 0
		for (h = 1; h <= G; h++) gamix = gamix + M[h, h] / rs[h]
		gamix = (gamix - 1) / (G - 1)
	}
	sc = (freeman, gamix, orwg)
	st_matrix(nsc, sc)
	st_matrix(ngs, gs')
	// Segregation matrix index (directed, two groups): density within a group over the density from group 1 to group 2
	smi = (., .)
	if (!undir & G == 2) {
		d12 = (gs[1] * gs[2] > 0 ? C[1, 2] / (gs[1] * gs[2]) : .)
		for (h = 1; h <= 2; h++) {
			if (gs[h] * (gs[h] - 1) > 0 & !missing(d12)) if (d12 != 0) smi[h] = (C[h, h] / (gs[h] * (gs[h] - 1))) / d12
		}
	}
	st_matrix(nsmi, smi)
	// Coleman's homophily index (directed)
	col = J(1, G, .)
	if (!undir & nv > 1) {
		for (h = 1; h <= G; h++) {
			d = rowsum(C)
			r = (d[h] * (gs[h] - 1)) / (nv - 1)
			if (C[h, h] <= r) {
				if (r != 0) col[h] = (C[h, h] - r) / r
			}
			else if (d[h] - r != 0) col[h] = (C[h, h] - r) / (d[h] - r)
		}
	}
	st_matrix(ncol, col)
	// spectral segregation index (undirected): by group, by component of the group's subgraph
	ssi = J(n, 1, .)
	if (undir) {
		deg = rowsum(B)
		for (h = 1; h <= G; h++) {
			idx = select((1::n), Z[., h] :== 1)
			k = rows(idx)
			if (k == 0) continue
			sub = B[idx, idx]
			memb = J(k, 1, 0)
			nc = 0
			for (i = 1; i <= k; i++) {
				if (memb[i] != 0) continue
				nc++
				memb[i] = nc
				queue = i
				while (rows(queue) > 0) {
					j = queue[1]
					queue = (rows(queue) > 1 ? queue[|2 \ .|] : J(0, 1, .))
					for (q = 1; q <= k; q++) if (sub[j, q] & memb[q] == 0) {
						memb[q] = nc
						queue = queue \ q
					}
				}
			}
			for (c = 1; c <= nc; c++) {
				comp = select((1::k), memb :== c)
				if (rows(comp) == 1) {
					ssi[idx[comp]] = 0
					continue
				}
				d = deg[idx[comp]]
				S = sub[comp, comp] :/ sqrt(d * d')
				symeigensystem(S, X, L)
				kk = 1
				for (q = 2; q <= cols(L); q++) if (L[q] > L[kk]) kk = q
				lam = L[kk]
				v = X[., kk] :/ sqrt(d)
				ssi[idx[comp]] = lam * v / (sum(v) / rows(v))
			}
		}
	}
	st_matrix(nssi, ssi)
}
end
