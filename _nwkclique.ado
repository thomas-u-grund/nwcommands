*! _nwkclique: k-clique communities (clique percolation), for nwcommunity, algorithm(kclique)
*! version 3.65.0  29dec2026
capture program drop _nwkclique
program _nwkclique, rclass
	version 12
	syntax anything(name=netname), generate(name) k(integer) [overlap replace force silent]
	unw_defs
	_nwsyntax `netname', max(1)
	local __n = `nodes'
	local __nobj "`netobj'"
	local cmd "nwcommunity, algorithm(kclique)"
	mata: st_local("__gen", strofreal(nwg_comb_version()))
	if `__gen' < 19 {
		di "{err}{p 0 0 2}{bf:`cmd'} needs the compiled plugin of this version of nwcommands for your platform. See {help nwinstall}.{p_end}"
		exit 601
	}

	// the number of communities is added to the name: it must stay a variable name
	capture confirm name `generate'_n
	if _rc {
		di "{err}{p 0 0 2}{bf:generate(`generate')}: the name is too long (the variable {it:name}{bf:_n} is made too; at most 30 characters).{p_end}"
		exit 198
	}
	foreach v in `generate' `generate'_n {
		capture confirm variable `v', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`v'} already exists; specify {bf:replace}"
			exit 110
		}
	}
	tempname E S
	mata: `E' = nwkq_ties(`__nobj')
	// at most 2 million maximal cliques without force
	local maxc = cond("`force'" == "", 2e6, 1e9)
	tempname R
	mata: `R' = nwkq_run(`E', `__n', `k', `maxc', "`S'")
	mata: mata drop `E'
	if `S'[1, 1] == -1 {
		di "{err}{p 0 0 2}{bf:`cmd'}: the network has more than 2 million maximal cliques. Option {bf:force} runs it anyway.{p_end}"
		mata: mata drop `R'
		exit 484
	}
	local C = `S'[1, 1]
	local ncl = `S'[1, 2]
	if "`overlap'" != "" {
		if `C' > 100 & "`force'" == "" {
			di "{err}{p 0 0 2}Option {bf:overlap} would add `C' variables. Option {bf:force} runs it anyway.{p_end}"
			mata: mata drop `R'
			exit 484
		}
		if `C' > 0 {
			capture confirm name `generate'_`C'
			if _rc {
				di "{err}{p 0 0 2}{bf:generate(`generate')}: the name is too long for the `C' variables of {bf:overlap}.{p_end}"
				mata: mata drop `R'
				exit 198
			}
		}
		forvalues c = 1/`C' {
			capture confirm variable `generate'_`c', exact
			if _rc == 0 & "`replace'" == "" {
				di "{err}Variable {bf:`generate'_`c'} already exists; specify {bf:replace}"
				mata: mata drop `R'
				exit 110
			}
		}
	}
	if _N < `__n' qui set obs `__n'
	_nwsyncrows `netname'
	foreach v in `generate' `generate'_n {
		capture drop `v'
		qui gen double `v' = .
	}
	mata: st_store((1::`__n'), ("`generate'", "`generate'_n"), nwkq_nodes(`R', `__n'))
	if "`overlap'" != "" {
		forvalues c = 1/`C' {
			capture drop `generate'_`c'
			qui gen byte `generate'_`c' = .
			mata: st_store((1::`__n'), "`generate'_`c'", nwkq_member(`R', `__n', `c'))
		}
	}
	tempname T
	if `C' > 0 {
		mata: nwkq_sizes(`R', `__n', `C', "`T'")
		matrix colnames `T' = size compid share
		return matrix comm_sizeid = `T', copy
	}
	qui count if `generate'_n > 1 & _n <= `__n'
	local nover = r(N)
	qui count if `generate'_n == 0 & _n <= `__n'
	local nnone = r(N)
	return scalar communities = `C'
	return scalar overlapping = `nover'
	return scalar unassigned = `nnone'
	return scalar cliques = `ncl'
	return scalar k = `k'
	mata: mata drop `R'
	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`netname'"
		di "{txt}  `k'-clique communities: {res}`C'"
		di "{txt}  Nodes in more than one community: {res}`nover'"
		di "{txt}  Nodes in none: {res}`nnone'"
		if `C' > 0 & `C' <= 30 tab `generate' if _n <= `__n'
		else if `C' > 30 di "{txt}{p 2 2 2}(the sizes of the `C' communities are in r(comm_sizeid)){p_end}"
		di
	}
end

capture mata: mata drop nwkq_ties()
capture mata: mata drop nwkq_run()
capture mata: mata drop nwkq_nodes()
capture mata: mata drop nwkq_member()
capture mata: mata drop nwkq_sizes()
mata:
// the ties of a network: one row (from, to) for every tie with a value that is not missing and not 0, without self-loops
real matrix nwkq_ties(pointer(class nw_def scalar) scalar p)
{
	real matrix el
	el = p->edgelist()
	if (rows(el) == 0) return(J(0, 2, .))
	el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :!= 0))
	if (rows(el) == 0) return(J(0, 2, .))
	return(el[., (1, 2)])
}

// rows (node, community) from kernel 71; stat = (communities, maximal cliques of at least k nodes), or -1 above the clique limit
real matrix nwkq_run(real matrix E, real scalar n, real scalar k, real scalar maxc, string scalar stat)
{
	real matrix r
	real rowvector aux
	real scalar st

	r = nwg_comb(71, n, E, J(0, 1, .), (k, maxc), aux, st)
	if (st == 1) {
		st_matrix(stat, (-1, 0))
		return(J(0, 2, .))
	}
	if (st != 0) nwg_fail(st, "nwcommunity")
	st_matrix(stat, (aux[1], aux[2]))
	if (rows(r) == 0) return(J(0, 2, .))
	return(r)
}

// per node: the first community (the largest) it belongs to, and the number of its communities
real matrix nwkq_nodes(real matrix r, real scalar n)
{
	real matrix out
	real scalar i
	out = J(n, 1, .), J(n, 1, 0)
	for (i = 1; i <= rows(r); i++) {
		if (out[r[i, 1], 1] >= .) out[r[i, 1], 1] = r[i, 2]
		out[r[i, 1], 2] = out[r[i, 1], 2] + 1
	}
	return(out)
}

real colvector nwkq_member(real matrix r, real scalar n, real scalar c)
{
	real colvector out
	real scalar i
	out = J(n, 1, 0)
	for (i = 1; i <= rows(r); i++) if (r[i, 2] == c) out[r[i, 1]] = 1
	return(out)
}

void nwkq_sizes(real matrix r, real scalar n, real scalar C, string scalar res)
{
	real matrix T
	real scalar i
	T = J(C, 1, 0), (1::C), J(C, 1, 0)
	for (i = 1; i <= rows(r); i++) T[r[i, 2], 1] = T[r[i, 2], 1] + 1
	T[., 3] = T[., 1] :/ n
	st_matrix(res, T)
	st_matrixrowstripe(res, (J(C, 1, ""), "comm" :+ strofreal((1::C))))
}
end
