*! _nwrichclub: rich-club coefficient, for the richclub option of nwassortativity
*! version 3.65.0  29dec2026
capture program drop _nwrichclub
program _nwrichclub, rclass
	version 12
	syntax anything(name=netname) [, NORMalized reps(integer 10) niter(integer 10) seed(integer -1) SYMmetrize force silent]
	unw_defs
	_nwsyntax `netname', max(1)
	if "`is2mode'" == "true" {
		di "{err}{p 0 0 2}{bf:nwassortativity, richclub} needs a one-mode network; project the two-mode network first (nw2project).{p_end}"
		exit 6088
	}
	if "`directed'" == "true" & "`symmetrize'" == "" {
		di "{err}{p 0 0 2}The rich-club coefficient is defined for undirected networks and {bf:`netname'} is directed. Add option {bf:symmetrize}.{p_end}"
		exit 198
	}
	if `reps' < 1 | `niter' < 1 {
		di "{err}Options {bf:reps()} and {bf:niter()} must be at least 1."
		exit 198
	}
	local __symd = ("`directed'" == "true")
	local __val = ("`valued'" == "true")
	local __n = `nodes'
	local __nobj "`netobj'"
	local norm = ("`normalized'" != "")
	local cmd "nwassortativity, richclub"
	_nwmissnote `netname'
	mata: st_local("__gen", strofreal(nwg_comb_version()))
	if `__gen' < 19 {
		di "{err}{p 0 0 2}{bf:`cmd'} needs the compiled plugin of this version of nwcommands for your platform. See {help nwinstall}.{p_end}"
		exit 601
	}

	tempname E T
	mata: `E' = nwrc_ties(`__nobj')
	mata: st_local("__m", strofreal(rows(`E'), "%18.0g"))
	// the random networks: reps x niter x ties attempted swaps
	if `norm' & "`force'" == "" & `reps' * `niter' * `__m' / 1e7 > `nw_max_seconds' {
		di "{err}{p 0 0 2}{bf:`cmd'}: `reps' random networks of this size would take more than `=round(`nw_max_seconds'/60, .1)' minutes. Lower {bf:reps()} or {bf:niter()}, or use option {bf:force}.{p_end}"
		mata: mata drop `E'
		exit 484
	}
	if `seed' != -1 set seed `seed'
	mata: st_local("__rows", strofreal(nwrc_run(`E', `__n', `norm', `reps', `niter', floor(runiform(1, 1) * 2147483647), "`T'"), "%18.0g"))
	mata: mata drop `E'
	if `__rows' == 0 {
		di "{txt}{p 2 2 2}(the network has no two nodes with a tie: there is no rich club to compute){p_end}"
		return scalar levels = 0
		exit
	}
	if `norm' matrix colnames `T' = k nodes ties phi phi_random phi_norm
	else matrix colnames `T' = k nodes ties phi
	return scalar levels = `__rows'
	if `norm' {
		return scalar reps = `reps'
	}
	return local name "`netname'"
	return local directed = cond(`__symd', "symmetrized", "false")
	return matrix table = `T', copy
	if "`silent'" == "" {
		di
		di "{txt}  Network name: {res}`netname'"
		di "{txt}  Rich-club coefficient: share of the possible ties among the nodes of degree greater than k"
		if `__rows' <= 100 matlist `T', names(columns) format(%9.4g) border(top bottom) left(2)
		else di "{txt}{p 2 2 2}(`__rows' values of k: the table is in r(table)){p_end}"
		if `norm' di "{txt}{p 2 2 2}(phi_random: mean of `reps' random networks with the same degrees; phi_norm = phi / phi_random){p_end}"
		if `__symd' di "{txt}{p 2 2 2}(directed network symmetrized){p_end}"
		if `__val' di "{txt}{p 2 2 2}(valued network: the tie values are not used){p_end}"
	}
end

capture mata: mata drop nwrc_ties()
capture mata: mata drop nwrc_run()
mata:
// the ties of a network: one row (from, to) for every tie with a value that is not missing and not 0, without self-loops
real matrix nwrc_ties(pointer(class nw_def scalar) scalar p)
{
	real matrix el
	el = p->edgelist()
	if (rows(el) == 0) return(J(0, 2, .))
	el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :!= 0))
	if (rows(el) == 0) return(J(0, 2, .))
	return(el[., (1, 2)])
}

// stores the table in the Stata matrix res and returns its number of rows
real scalar nwrc_run(real matrix E, real scalar n, real scalar norm, real scalar reps, real scalar niter, real scalar seed, string scalar res)
{
	real matrix r, T
	real rowvector aux
	real scalar st, i

	r = nwg_comb(69, n, E, J(0, 1, .), (2, norm, reps, niter, seed), aux, st)
	if (st != 0) nwg_fail(st, "nwassortativity")
	if (rows(r) == 0) return(0)
	T = r[., (1..4)]
	if (norm) {
		T = T, r[., 5], J(rows(r), 1, .)
		for (i = 1; i <= rows(r); i++) if (r[i, 5] > 0) T[i, 6] = r[i, 4] / r[i, 5]
	}
	st_matrix(res, T)
	return(rows(T))
}
end
