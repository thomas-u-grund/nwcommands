*! _nwnetstats: efficiency and small-world coefficients, for the options efficiency and smallworld of nwsummarize
*! version 3.65.0  29dec2026
capture program drop _nwnetstats
program _nwnetstats
	version 12
	// _nwnetstats netname, result(matname) [efficiency smallworld reps(#) niter(#) seed(#) force]
	// result: 1 x 10: global, local efficiency, transitivity, average clustering, path length, transitivity and path length of the
	// random graphs, clustering of the lattice reference, sigma, omega; then nodes of the largest component
	syntax anything(name=netname), result(string) [efficiency smallworld reps(integer 10) niter(integer 10) seed(integer -1) force]
	unw_defs
	_nwsyntax `netname', max(1)
	if "`is2mode'" == "true" {
		di "{err}{p 0 0 2}{bf:nwsummarize}: the options {bf:efficiency} and {bf:smallworld} need a one-mode network; project the two-mode network first (nw2project).{p_end}"
		exit 6088
	}
	if `reps' < 1 | `niter' < 1 {
		di "{err}Options {bf:reps()} and {bf:niter()} must be at least 1."
		exit 198
	}
	local __dir = ("`directed'" == "true")
	local __n = `nodes'
	local __nobj "`netobj'"
	local cmd nwsummarize
	mata: st_local("__gen", strofreal(nwg_comb_version()))
	if `__gen' < 19 {
		di "{err}{p 0 0 2}{bf:`cmd'} needs the compiled plugin of this version of nwcommands for your platform. See {help nwinstall}.{p_end}"
		exit 601
	}

	tempname E R
	mata: st_matrix("`R'", J(1, 11, .))
	mata: `E' = nwns_ties(`__nobj')
	mata: st_local("__m", strofreal(rows(`E'), "%18.0g"))
	if "`efficiency'" != "" {
		if "`force'" == "" {
			mata: st_local("__ops", strofreal(nwns_effops(`E', `__n'), "%18.0g"))
			if `__ops' / 3e8 > `nw_max_seconds' {
				di "{err}{p 0 0 2}{bf:nwsummarize, efficiency} on this network would take more than `=round(`nw_max_seconds'/60, .1)' minutes. Option {bf:force} runs it anyway.{p_end}"
				mata: mata drop `E'
				exit 484
			}
		}
		mata: nwns_eff(`E', `__n', `__dir', "`R'")
	}
	if "`smallworld'" != "" {
		if "`force'" == "" & (`reps' + 1) * `__n' * (`__n' + 2 * `__m') / 3e8 > `nw_max_seconds' {
			di "{err}{p 0 0 2}{bf:nwsummarize, smallworld} on this network would take more than `=round(`nw_max_seconds'/60, .1)' minutes (`reps' random graphs). Lower {bf:reps()} or use option {bf:force}.{p_end}"
			mata: mata drop `E'
			exit 484
		}
		if `seed' != -1 set seed `seed'
		mata: nwns_sw(`E', `__n', `niter', `reps', floor(runiform(1, 1) * 2147483647), "`R'")
	}
	mata: mata drop `E'
	matrix `result' = `R'
end

capture mata: mata drop nwns_ties()
capture mata: mata drop nwns_effops()
capture mata: mata drop nwns_eff()
capture mata: mata drop nwns_sw()
mata:
// the ties of a network: one row (from, to) for every tie with a value that is not missing and not 0, without self-loops
real matrix nwns_ties(pointer(class nw_def scalar) scalar p)
{
	real matrix el
	el = p->edgelist()
	if (rows(el) == 0) return(J(0, 2, .))
	el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :!= 0))
	if (rows(el) == 0) return(J(0, 2, .))
	return(el[., (1, 2)])
}

// rough number of operations of the local efficiency: for every node, its degree times the degrees of its neighbours
real scalar nwns_effops(real matrix E, real scalar n)
{
	real colvector d, s
	real scalar k
	d = J(n, 1, 0)
	s = J(n, 1, 0)
	for (k = 1; k <= rows(E); k++) d[E[k, 1]] = d[E[k, 1]] + 1
	for (k = 1; k <= rows(E); k++) s[E[k, 1]] = s[E[k, 1]] + d[E[k, 2]]
	return(n * (n + rows(E)) + sum(d :* s))
}

void nwns_eff(real matrix E, real scalar n, real scalar dir, string scalar res)
{
	real matrix r, R
	real rowvector aux
	real scalar st

	r = nwg_comb(69, n, E, J(0, 1, .), (0, dir), aux, st)
	if (st != 0 | cols(r) != 2) nwg_fail(st, "nwsummarize")
	R = st_matrix(res)
	R[1, 1] = r[1, 1]
	R[1, 2] = r[1, 2]
	st_matrix(res, R)
}

// sigma = (C / Crandom) / (L / Lrandom) with C the transitivity; omega = Lrandom / L - C / Clattice with C the average clustering
void nwns_sw(real matrix E, real scalar n, real scalar niter, real scalar reps, real scalar seed, string scalar res)
{
	real matrix r, R
	real rowvector aux
	real scalar st

	r = nwg_comb(69, n, E, J(0, 1, .), (1, niter, reps, seed), aux, st)
	if (st != 0 | cols(r) != 8) nwg_fail(st, "nwsummarize")
	R = st_matrix(res)
	R[1, (3..8)] = r[1, (1..6)]
	R[1, 11] = r[1, 7]
	if (r[1, 7] >= 4) {
		if (r[1, 4] > 0 & r[1, 3] > 0 & r[1, 5] > 0) R[1, 9] = (r[1, 1] / r[1, 4]) / (r[1, 3] / r[1, 5])
		if (r[1, 6] > 0 & r[1, 3] > 0) R[1, 10] = r[1, 5] / r[1, 3] - r[1, 2] / r[1, 6]
	}
	st_matrix(res, R)
}
end
