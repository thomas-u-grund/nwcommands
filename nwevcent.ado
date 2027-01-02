capture program drop nwevcent
program nwevcent
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwevcent_run `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwevcent_run
program _nwevcent_run
	_nwovernets nwevcent "" `0'
	if "`__nwov'" == "" _nwevcent_main `0'
end

capture program drop _nwevcent_main
program _nwevcent_main
	version 9
	syntax [anything(name=netname)] , [SYMmetrize nosym OUT weighted BINary GENerate(string) replace]
	_nwsyntax `netname'
	local __wasdir = ("`directed'" == "true")
	_nwmissnote `netname', quiet
	local __nmiss = r(nmissing)
	_nwdatasync `netname'

	// generate() is required (suite-wide generate()-required style
	// decision, 2026-09-05): nwevcent's whole purpose is producing this
	// variable, so - matching Stata's own egen/predict convention -
	// there is no default name to silently fall back to.
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	// `nosym' (accepted so that old scripts run; it is the default) stores "nosym" in the local `sym'; sym takes the
	// larger of the two directions of each tie of a directed network first. An undirected network needs no copy.
	if "`sym'" != "" & "`symmetrize'" != "" {
		di "{err}Options {bf:sym} and {bf:nosym} cannot be combined."
		exit 198
	}
	local __symdo = ("`symmetrize'" != "" & `__wasdir')
	local nosym = (1 - `__symdo')
	// a directed network without sym: the centrality of a node comes from the nodes that point to it (the in-ties,
	// as igraph::eigen_centrality(directed = TRUE)); option out turns this round (centrality from the nodes it points to)
	if "`out'" != "" & `__symdo' {
		di "{err}Options {bf:sym} and {bf:out} cannot be combined."
		exit 198
	}
	local __transp = (`__wasdir' & !`__symdo' & "`out'" == "")

	local getvalued = 0
	if "`binary'" != "" & "`weighted'" != "" {
		di "{err}Options {bf:binary} and {bf:weighted} cannot be combined."
		exit 198
	}
	// a valued network is analysed with its tie values (igraph::eigen_centrality); binary ignores them
	if "`binary'" == "" & "`valued'" == "true" {
		local getvalued = 1
	}

	capture confirm variable `generate', exact
	local __exists = (_rc == 0)
	if `__exists' & "`replace'" == "" {
		di "{err}Variable {it:`generate'} already exists. Use option {bf:replace}.{txt}"
		// BUGFIX: was a bare `exit' (no return code) - the message
		// printed but the command returned rc=0 to its caller, so any
		// script checking _rc after a failed nwevcent call incorrectly
		// believed it succeeded, with the target variable silently kept
		// at its stale old values. Error-code coherence: standardized
		// onto 110 (this package's own standard "Stata variable already
		// exists" code, nwerrorcodes.sthlp), matching nwdegree/
		// nwbetween/nw2degree's own convention for the identical
		// situation in this same group.
		exit 110
	}
	if `__exists' drop `generate'
	qui generate double `generate' = .

	mata: st_store((1::`nodes'),"`generate'", nw_evcentrality(`netobj',`nosym',`getvalued',`__transp'))

	di "{hline 40}"
	di "{txt}  Network name: {res}`netname'"
	di "{hline 40}"
	di "{txt}    Eigenvector centrality"
	if `__symdo' {
		di "{txt}{p 3 3 2}(directed network symmetrized: the larger of the two directions of a tie){p_end}"
	}
	else if `__wasdir' {
		if `__transp' {
			di "{txt}{p 3 3 2}(directed network: the centrality of a node comes from the nodes that send ties to it){p_end}"
		}
		else {
			di "{txt}{p 3 3 2}(directed network: the centrality of a node comes from the nodes it sends ties to){p_end}"
		}
	}
	else {
		di "{txt}{p 3 3 2}(undirected network){p_end}"
	}
	if `__nmiss' > 0 {
		di "{txt}{p 3 3 2}(`__nmiss' missing ties treated as 0){p_end}"
	}
	if `getvalued' == 1 {
		di "{txt}   (calculated on tie values, not dichotomized)"
	}
	qui nwcurrent `netname'
	mata: st_rclear()
	sum `generate'
	// Freeman's eigenvector centralization (igraph centr_eigen): the scores scaled to a maximum of 1, the sum of the differences to the
	// largest, divided by its largest possible value, n - 2 for an undirected network and n - 1 for a directed one
	if `nodes' > 2 {
		mata: __nwev_x = st_data((1::`nodes'), "`generate'")
		mata: st_numscalar("r(ev_central)", (min(__nwev_x) < . & max(__nwev_x) > 0) ? sum(1 :- __nwev_x :/ max(__nwev_x)) / (`nodes' - (`__wasdir' & `__symdo' == 0 ? 1 : 2)) : .)
		mata: mata drop __nwev_x
	}

end

capture mata: mata drop nw_evcentrality()
capture mata: mata drop nw_evcentrality_matvec()
capture mata: mata drop nw_evcentrality_edges()
mata:
/*
	Eigenvector centrality via sparse-native power iteration - the
	dominant (largest-magnitude) eigenvalue/eigenvector of the network's
	own (optionally max-symmetrized, optionally dichotomized) adjacency
	matrix, computed via repeated sparse matrix-vector products
	(x <- A*x, normalized) rather than a full dense eigendecomposition.
	Previously built the ENTIRE dense N x N matrix via get_matrix_mod()
	purely to hand it to Mata's own symeigensystem() (an O(N^3) full
	eigendecomposition, needing O(N^2) memory) just to extract the
	single dominant eigenpair - gated by nw_max_dense_nodes (20,000
	nodes) and slow well before that. Power iteration needs only O(nnz)
	work per iteration and no dense matrix at all, scaling with the rest
	of this project's own sparse-migrated commands
	(docs/SPARSE_BACKEND.md) rather than being a deliberate, permanent
	dense holdout the way it used to be documented as (see that file's
	own "Status" section, now updated).

	Symmetrization (nosym==0, the default) uses the SAME "max" rule
	get_matrix_mod() itself documents: dyad (i,j)'s effective weight is
	max(edge_weight(i,j), edge_weight(j,i)), each treated as 0 if that
	direction has no tie at all - computed here via the union of node
	i's own out- and in-neighbors rather than by materializing a
	symmetrized copy of the network. For an already-undirected network
	this union is trivially just neighbors(i) (out- and in-neighbors are
	identical by construction, per neighbors_in()'s own fallback), so no
	extra cost is paid there.

	Convergence: plain power iteration (x <- A*x, normalized, repeat)
	does NOT converge for every graph - any graph whose adjacency matrix
	has its second-largest eigenvalue EQUAL IN MAGNITUDE to the dominant
	one but opposite in sign (the "spectral bipartite symmetry" that any
	tree or bipartite graph has - confirmed directly: a plain 3-node
	path graph A-B-C, adjacency eigenvalues +sqrt(2)/0/-sqrt(2), makes
	plain power iteration oscillate FOREVER between two different
	vectors rather than settle on one) never settles into a single fixed
	vector at all, only an oscillation between two states neither of
	which is a simple sign-flip of the other - caught directly via this
	exact test case before shipping, not merely a theoretical concern.

	Squaring the matrix (y <- A*(A*x), the fix igraph/NetworkX use for
	plain oscillation) was tried FIRST here and rejected: A^2's own
	eigenvalues are the SQUARES of A's, so +lambda and -lambda - exactly
	the pair causing the oscillation above - land on the SAME squared
	eigenvalue and become a single DEGENERATE 2-dimensional eigenspace of
	A^2, not two distinct ones. Power iteration on A^2 then converges to
	WHATEVER mixture of the original +lambda/-lambda eigenvectors the
	starting vector happens to project onto - for the symmetric all-ones
	starting vector this exact path graph uses, that mixture came out
	uniform (.577,.577,.577), not the true +sqrt(2) eigenvector
	(.5,.707,.5) - confirmed by hand: (1,1,1) is itself an exact
	eigenvector of A^2 here (A^2*(1,1,1) = (2,2,2)), so squaring doesn't
	merely slow convergence toward the right answer, it converges
	EXACTLY to a wrong one, stably. Caught by hand-deriving the expected
	answer for this test case rather than trusting a plausible-looking
	converged number.

	The fix used instead is a spectral shift: iterate on B = A + cI
	rather than on A or A^2. B shares A's exact eigenVECTORS (only
	eigenVALUES shift, by +c each), so recovering B's dominant
	eigenvector is exactly recovering A's. Choosing c >= the largest
	possible |eigenvalue| of A (a standard Gershgorin bound: no
	eigenvalue of a nonnegative-weight adjacency matrix can exceed its
	largest row sum) makes every shifted eigenvalue strictly positive,
	so the ORIGINAL dominant eigenvalue - whatever its own sign - is now
	unambiguously the single largest value (not just largest magnitude),
	breaking the +lambda/-lambda tie without merging their eigenspaces
	the way squaring does. Computed here as one extra matvec call on the
	all-ones vector (the row-sum bound, reused directly - the weighted
	generalization of "largest degree", correct for both the
	dichotomized and {opt weighted} cases) plus a +1 safety margin, so
	the shift itself is still just O(nnz), not a separate O(n) degree
	pass. y <- A*x + c*x is one matrix-vector product per iteration,
	same cost as the naive (broken) approach, with none of A^2's
	eigenspace-merging failure mode.

	A fixed iteration cap (1,000) and a tight absolute tolerance (1e-10)
	on the largest per-node change is checked against BOTH y and -y (an
	overall sign is still arbitrary, depending on the starting vector and
	rounding - the same ambiguity the prior dense implementation's own
	final "EC[1,index] < 0 ? flip" step already had to handle, resolved
	the identical way below). An all-isolates (or entirely empty)
	network makes every iteration's own matrix-vector product exactly
	zero - detected directly (norm==0) and reported as missing for every
	node, matching the prior dense implementation's own "maxEV==0"
	contract exactly.
*/
/*
	The effective weighted neighbour list of the matvec, built ONCE: rows (i, j, w) sorted by i, then j,
	holding every term i contributes to out[i] (j != i, effective weight w > 0). The same terms, in the
	same order, as the per-node neighbour loops this replaced; the products are then summed per node by
	one panelsum() call per iteration instead of an interpreted loop over all nodes and neighbours.
*/
real matrix nw_evcentrality_edges(real matrix el, real scalar n, real scalar nosym, real scalar getvalued)
{
	real matrix both
	real colvector key, p, w, wn, dup
	real scalar m

	if (rows(el) == 0) return(J(0, 3, 0))
	el = select(el, el[.,1] :!= el[.,2])
	if (rows(el) == 0) return(J(0, 3, 0))
	if (nosym) {
		w = (getvalued ? el[.,3] : J(rows(el), 1, 1))
		return(select((el[.,1], el[.,2], w), w :> 0))
	}
	both = el \ (el[.,2], el[.,1], el[.,3])
	key = both[.,1] :* (n + 1) :+ both[.,2]
	p = order(key, 1)
	both = both[p, .]
	key = key[p]
	m = rows(both)
	w = both[.,3]
	if (m > 1) {
		dup = (key[|1 \ m-1|] :== key[|2 \ m|]) \ 0
		wn = w[|2 \ m|] \ 0
		w = (dup :* rowmax((w, wn))) :+ ((1 :- dup) :* w)
		// a row whose key repeats the PREVIOUS row is the second copy: dropped
		dup = 0 \ dup[|1 \ m-1|]
		both = select((both[.,1], both[.,2], w), dup :== 0)
	}
	else both = (both[.,1], both[.,2], w)
	w = (getvalued ? both[.,3] : J(rows(both), 1, 1))
	return(select((both[.,1], both[.,2], w), both[.,3] :> 0))
}

real colvector nw_evcentrality_matvec(real matrix E, real colvector v, real scalar n)
{
	real colvector out
	real matrix info

	out = J(n, 1, 0)
	if (rows(E) == 0) return(out)
	info = panelsetup(E[.,1], 1)
	out[E[info[.,1], 1]] = panelsum(E[.,3] :* v[E[.,2]], info)
	return(out)
}

real matrix function nw_evcentrality(pointer (class nw_def scalar) scalar thisnw, real scalar nosym, real scalar getvalued, | real scalar transp)
{
	real matrix el0
	real scalar n, iter, maxiter, tol, norm, shift, st
	real colvector x, y
	real matrix E, r
	real rowvector aux

	n = thisnw->get_nodes()
	el0 = thisnw->edgelist()
	if (args() >= 4) {
		if (transp & rows(el0) > 0) {
			el0 = (el0[., 2], el0[., 1], el0[., 3])
			el0 = el0[order(el0[., (1, 2)], (1, 2)), .]
		}
	}
	// native kernel 28 (plugin generation 6 or later): the same iteration on the same effective tie list, in C.
	// Set the global NW_NOFASTKERNELS to force the Mata path.
	if (st_global("NW_NOFASTKERNELS") == "") {
		if (nwg_comb_version() >= 6) {
			r = nwg_comb(28, n, el0, J(0, 1, .), (nosym, getvalued), aux, st)
			if (st == 0 & rows(r) == n & cols(r) == 1) return(r)
		}
	}
	E = nw_evcentrality_edges(el0, n, nosym, getvalued)
	x = J(n, 1, 1) :/ sqrt(n)

	// An all-isolates (or entirely empty, or all-non-positive-weight)
	// network makes this matvec exactly 0 for ANY input, not just this
	// starting vector - no amount of iteration can recover a meaningful
	// direction from that, so report missing immediately, matching the
	// prior dense implementation's own exact "maxEV==0 -> missing"
	// contract for this case. (A directed-acyclic "as-is" network under
	// nosym is a different, genuinely-nilpotent-but-not-all-zero case -
	// not specially detected here, same as this command's own
	// documented "only defined for connected networks" caveat already
	// covers any other not-strongly-connected input.)
	if (max(abs(nw_evcentrality_matvec(E, x, n))) == 0) {
		return(J(n, 1, .))
	}

	// Gershgorin-style shift: no eigenvalue of a nonnegative-weight
	// adjacency matrix can exceed its largest row sum in magnitude, so
	// this (plus a +1 margin) is always large enough to make every
	// shifted eigenvalue strictly positive - see the header comment
	// above for why that's needed instead of squaring.
	shift = max(nw_evcentrality_matvec(E, J(n, 1, 1), n)) + 1

	maxiter = 1000
	tol = 1e-10

	for (iter = 1; iter <= maxiter; iter++) {
		y = nw_evcentrality_matvec(E, x, n) :+ shift :* x
		norm = sqrt(sum(y:^2))
		y = y :/ norm
		if (max(abs(y - x)) < tol | max(abs(y + x)) < tol) {
			x = y
			break
		}
		x = y
	}

	if (x[1] < 0) x = x :* -1
	return(x)
}
end

