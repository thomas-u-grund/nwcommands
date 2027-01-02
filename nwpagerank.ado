
capture program drop nwpagerank
program nwpagerank
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwpagerank_run `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwpagerank_run
program _nwpagerank_run
	_nwovernets nwpagerank "" `0'
	if "`__nwov'" == "" _nwpagerank_main `0'
end

capture program drop _nwpagerank_main
program _nwpagerank_main, rclass
	version 12
	syntax [anything(name=netname)][, GENerate(string) replace DAMPing(real 0.85) maxiter(int 1000) tol(real 1e-10) silent BINary PERSonalized(varname numeric)]

	if `damping' <= 0 | `damping' >= 1 {
		di "{err}damping() must be strictly between 0 and 1."
		exit 198
	}
	if `maxiter' < 1 {
		di "{err}maxiter() must be a positive integer."
		exit 198
	}

	_nwsyntax `netname'
	_nwmissnote `netname', quiet
	local __nmiss = r(nmissing)

	// generate() is required (suite-wide generate()-required style
	// decision, 2026-09-05): nwpagerank's whole purpose is producing
	// this variable, so - matching Stata's own egen/predict convention -
	// there is no default name to silently fall back to.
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
	// before st_store() below - a fresh or differently-sized dataset
	// (e.g. right after `clear', or after working with a different
	// network) crashed with a raw "argument out of range" (r3300) the
	// instant st_store() tried to write into row `nodes' of a dataset
	// with fewer rows than that. Confirmed directly via an adversarial-
	// input probe (a bare `clear' immediately before this command).
	_nwsetobs `netname'
	tempvar __nw_pr_included
	_nwdatasync `netname', generate(`__nw_pr_included')

	tempname __nw_pr
	// native kernel 34 (plugin generation 8 or later) runs the same iteration on the stored ties; a result of the
	// wrong shape (older plugin, no plugin, a kernel failure) leaves the Mata path. The global NW_NOFASTKERNELS
	// forces the Mata path.
	// a valued network: the surfer follows a tie with probability proportional to its value (igraph::page_rank);
	// binary ignores the values.  The native kernel is the binary walk.
	local __wtd = ("`valued'" == "true" & "`binary'" == "")
	local __fast 0
	if "`personalized'" != "" {
		// personalised PageRank (igraph page_rank(personalized = )): the surfer restarts, and leaves a node without ties, at the nodes in
		// proportion to the variable; computed on the stored ties
		capture assert `personalized' >= 0 & `personalized' < . in 1/`nodes'
		if _rc {
			di "{err}{bf:personalized()}: the variable {bf:`personalized'} must be nonnegative and without missing values in the rows of the nodes."
			exit 198
		}
		qui count if `personalized' > 0 in 1/`nodes'
		if r(N) == 0 {
			di "{err}{bf:personalized()}: the variable {bf:`personalized'} is zero for every node."
			exit 198
		}
		mata: `__nw_pr' = nwpr_personal(`netobj'->edgelist(), `nodes', `damping', `maxiter', `tol', `__wtd', st_data((1::`nodes'), "`personalized'"))
		local __fast 1
	}
	else if !`__wtd' {
	mata: `__nw_pr' = nw2_fastpr(`netobj'->edgelist(), `nodes', `damping', `maxiter', `tol')
	mata: st_local("__fast", strofreal(rows(`__nw_pr') == `nodes'))
	}
	else {
	// the weighted walk has its own native kernel (plugin generation 10 or later)
	mata: `__nw_pr' = nw2_fastprw(`netobj'->edgelist(), `nodes', `damping', `maxiter', `tol')
	mata: st_local("__fast", strofreal(rows(`__nw_pr') == `nodes'))
	}
	if !`__fast' {
		mata: `__nw_pr' = `netobj'->calculate_pagerank(`damping', `maxiter', `tol', `__wtd')
	}
	capture confirm new variable `generate'
	if _rc capture drop `generate'
	qui gen double `generate' = .
	mata: st_store((1::`nodes'), "`generate'", `__nw_pr')
	mata: mata drop `__nw_pr'

	return local generate "`generate'"

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network: {res}`netname'"
		di "{txt}  Damping: {res}`damping'"
		if `__nmiss' > 0 di "{txt}{p 2 2 2}(`__nmiss' missing ties treated as 0){p_end}"
		if "`personalized'" != "" di "{txt}{p 2 2 2}(personalised: restart in proportion to {bf:`personalized'}){p_end}"
		if `__wtd' di "{txt}{p 2 2 2}(valued network: ties followed in proportion to their values; {bf:binary} ignores the values){p_end}"
		di "{hline 40}"
		summarize `generate'
	}
end

capture mata: mata drop nw2_fastprw()
capture mata: mata drop nw2_fastpr()
capture mata: mata drop nwpr_personal()
capture mata: mata drop _nwpr_sum()
mata:
// PageRank with a restart distribution v (igraph page_rank(personalized = v)): x = d (P'x + (mass of the nodes without ties) v) + (1 - d) v,
// power iteration on the stored ties el (rows i, j, w; weighted: the surfer follows a tie in proportion to w, else every tie of a node equally).
// Stops when the sum of the changes is below tol or after maxiter steps.
real colvector nwpr_personal(real matrix el, real scalar n, real scalar d, real scalar mi, real scalar tol, real scalar wtd, real colvector v)
{
	real matrix info
	real colvector x, y, s, dang, w
	real scalar it

	v = v :/ sum(v)
	if (rows(el) > 0) el = select(el, (el[., 3] :< .) :& (el[., 3] :> 0))
	if (rows(el) > 0) el = el[order(el[., (1, 2)], (1, 2)), .]
	s = J(n, 1, 0)
	if (rows(el) > 0) {
		w = (wtd ? el[., 3] : J(rows(el), 1, 1))
		info = panelsetup(el[., 1], 1)
		s[el[info[., 1], 1]] = panelsum(w, info)
	}
	dang = (s :== 0)
	x = v
	for (it = 1; it <= mi; it++) {
		y = J(n, 1, 0)
		if (rows(el) > 0) {
			// the share of every tie: the sender's score times w / strength, added up by receiver
			w = (wtd ? el[., 3] : J(rows(el), 1, 1)) :/ s[el[., 1]] :* x[el[., 1]]
			y = _nwpr_sum(el[., 2], w, n)
		}
		y = d :* (y :+ sum(x :* dang) :* v) :+ (1 - d) :* v
		y = y :/ sum(y)
		if (sum(abs(y - x)) < tol) {
			x = y
			break
		}
		x = y
	}
	return(x)
}

// the sum of the values w by the node numbers k (1..n)
real colvector _nwpr_sum(real colvector k, real colvector w, real scalar n)
{
	real colvector o, out
	real matrix info

	out = J(n, 1, 0)
	o = order(k, 1)
	info = panelsetup(k[o], 1)
	out[k[o][info[., 1]]] = panelsum(w[o], info)
	return(out)
}

// Native PageRank (kernel 34 of the nwgraph plugin): the iteration of calculate_pagerank() on the stored ties
// el = edgelist(). Returns the n x 1 scores, or a 0 x 1 vector when the kernel is not available.
real colvector nw2_fastpr(real matrix el, real scalar n, real scalar d, real scalar mi, real scalar tol)
{
	real rowvector aux
	real scalar st
	real matrix r

	if (st_global("NW_NOFASTKERNELS") != "") return(J(0, 1, .))
	if (n < 1) return(J(0, 1, .))
	if (nwg_comb_version() < 8) return(J(0, 1, .))
	r = nwg_comb(34, n, el, J(0, 1, .), (d, mi, tol), aux, st)
	if (st != 0 | rows(r) != n | cols(r) != 1) return(J(0, 1, .))
	return(r)
}

// Native weighted PageRank (kernel 44, plugin generation 10): the surfer follows a tie with probability w / strength.
real colvector nw2_fastprw(real matrix el, real scalar n, real scalar d, real scalar mi, real scalar tol)
{
	real rowvector aux
	real scalar st
	real matrix r

	if (st_global("NW_NOFASTKERNELS") != "") return(J(0, 1, .))
	if (n < 1) return(J(0, 1, .))
	if (nwg_comb_version() < 10) return(J(0, 1, .))
	r = nwg_comb(44, n, el, J(0, 1, .), (d, mi, tol), aux, st)
	if (st != 0 | rows(r) != n | cols(r) != 1) return(J(0, 1, .))
	return(r)
}
end
