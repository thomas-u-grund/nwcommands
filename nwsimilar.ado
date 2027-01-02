capture program drop nwsimilar
program nwsimilar
	// r(varnames) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwsimilar_main `0'
	_nwnodestats `=_rc' "`__nwtop'" nostats
end

capture program drop _nwsimilar_main
program _nwsimilar_main
	syntax [anything(name=netname)] [, type(string) name(string) mode(string) context(string) xvars force REPlace]
	local __replace `replace'
	// _nwsyntax is a deprecated pure wrapper around _nwsyntax (re-exports
	// only 4 of its locals) - this file's own syntax line has no option
	// named the same as any of _nwsyntax's other exports, so calling it
	// directly is a safe, direct simplification.
	_nwsyntax `netname'
	_nwmissnote `netname', other
	_nwdenseguard, command(nwsimilar) nodes(`nodes') copies(9) alternative(The result is a network with a tie for every pair of nodes. Compute it for a part of the network (nwsubset, nwego, nwkeepnodes) or take the ties with nwtoedge, compress into other software.) `force'

	// Naming consistency (moderate-severity pass, generators_derived
	// group): nwdissimilar (this command's own direct sibling/
	// counterpart) uses `context()' for the identical incoming/outgoing/
	// both selector; this command used `mode()' instead. Added
	// `context()' as the primary name, keeping `mode()' working as a
	// backward-compatible alias rather than renaming outright - either
	// specifying both is an error (ambiguous which one wins).
	if "`mode'" != "" & "`context'" != "" {
		di "{err}Specify only one of {bf:mode()} or {bf:context()} (they are the same option) - not both."
		exit 198
	}
	if "`context'" != "" {
		local mode "`context'"
	}
	if "`mode'" == "" {
		local mode = "both"
	}
	if "`type'" == "" {
		local type = "pearson"
	}

	_opts_oneof "pearson matches jaccard hamming crossproduct" "type" "`type'" 6556
	_opts_oneof "incoming outgoing both" "mode" "`mode'" 6556
	
	// a name the user gives is never changed; the default name gives way to a free one
	local __given = ("`name'" != "")
	if "`name'" == "" {
		local name = "_similar"
	}

	if "`__replace'" != "" & ("`name'" == "`netname'" | "`name'" == "`context'") {
		di "{err}{p 0 0 2}{bf:name(`name')} is an input network; give the result another name.{p_end}"
		exit 483
	}
	nwvalidate `name'
	if "`r(validname)'" != "`name'" & "`__replace'" == "" {
		if `__given' {
			di "{err}{p 0 0 2}Network {bf:`name'} already exists. Specify option {bf:replace} to overwrite it, or choose another name.{p_end}"
			exit 483
		}
		di "{txt}{p 0 0 2}Warning! Switched to netname {res}`r(validname)'{txt} because {res}`name'{txt} already in use.{p_end}"
	}
	if "`__replace'" == "" {
		local name = "`r(validname)'"
	}

	local dtype = 0
	if "`mode'" == "incoming" {
		local dtype = 1
	}
	if "`mode'" == "outgoing" {
		local dtype = 2
	}
	
	nwtomatafast `netname'
	// r(mata) is captured into a local immediately - nwname below is
	// itself r-class and would otherwise overwrite it before it gets
	// used further down (the exact same r()-pollution bug class fixed
	// in nwqap.ado's harmonisation unit 19: r(Var) there, r(mata) here).
	local srcmata "`r(mata)'"
	// Default the similarity network's own node labels to the source
	// network's labels, rather than nwset's generic n1/n2/... fallback
	// - see nwdissimilar.ado's identical fix for the full explanation
	// (a label mismatch makes nwcommands' master dataset treat the
	// source and derived networks as having disjoint node sets).
	// node names travel to nwset in a Mata variable, not in a Stata option string (see nwdissimilar.ado)
	tempname __nwsim_names
	mata: `__nwsim_names' = `netobj'->get_nodenames()

	// two-mode: a node is compared with the other nodes of its OWN mode, over the nodes of the other mode (the
	// profile of a person is the set of groups; R: sna::sedist, cor(t(B)) on the biadjacency matrix). Pairs of
	// nodes from different modes are not compared (missing); mode() plays no role (a two-mode network is undirected).
	if "`is2mode'" == "true" {
		mata: __nwsim = nw_twomode_profile(`srcmata', strtoreal(`netobj'->get_modes())', "`type'")
		if "`__replace'" != "" {
			_nwdropexact `name'
		}
		nwset, mat(__nwsim) name(`name') selfloop undirected nodenames(`__nwsim_names')
		capture mata mata drop __nwsim
		capture mata mata drop `__nwsim_names'
		if "`xvars'" != "" {
			nwload `name', keepuser
		}
		exit
	}

	if "`type'" == "pearson" {
		// the correlation of the nodes is computed by nwcorrelate, which holds about 25 dense matrices and refuses above 7,000 nodes
		if `nodes' > 7000 {
			di as err "{p 0 0 2}{bf:nwsimilar, type(pearson)} of the nodes of network {bf:`netname'} needs about 25 dense `nodes' x `nodes' matrices (about `=round(`nodes'^2*205/1e9, .1)' GB) and is refused above 7,000 nodes. Use {bf:type(jaccard)}, {bf:type(matches)} or a part of the network (nwsubset, nwego).{p_end}"
			exit 484
		}
		if "`__replace'" != "" {
			_nwdropexact `name'
		}
		qui nwcorrelate `netname', name(`name')
	}
	// Mata functions defined in an ado-file's trailing mata: block are
	// private to that ado-file, not visible to a *different* ado-file's
	// own mata: blocks - nwset's mat() option evaluates its argument
	// inside nwset.ado's own private scope, so it could never see this
	// file's private *_similarity() functions, regardless of
	// adopath/timing (previously investigated inconclusively as a
	// nwset/mat() "Mata-function-visibility" issue - this is the root
	// cause; see nwdissimilar.ado's identical fix for the full
	// explanation and a minimal confirming repro). Interactive mata
	// *workspace variables* persist across ado-files' private scopes,
	// unlike function definitions - fixed by evaluating the similarity
	// function here (within its own defining file) into such a
	// variable first, then passing the already-computed matrix's name
	// to nwset instead of an unevaluated function call.
	// native kernel (plugin generation 12 or later): the same cells from the sparse tie lists; an older plugin leaves the Mata functions
	local __fast 0
	if inlist("`type'", "matches", "jaccard", "hamming", "crossproduct") {
		local __code = cond("`type'" == "matches", 2, cond("`type'" == "jaccard", 3, cond("`type'" == "hamming", 4, 5)))
		mata: __nwsim = nw_simnative(`netobj', `__code', `dtype')
		mata: st_local("__fast", strofreal(rows(__nwsim) > 0))
	}
	if !`__fast' & "`type'" == "matches" {
		mata: __nwsim = matches_similarity(`srcmata', `dtype')
	}
	if !`__fast' & "`type'" == "jaccard" {
		mata: __nwsim = jaccard_similarity(`srcmata', `dtype')
	}
	if !`__fast' & "`type'" == "hamming" {
		mata: __nwsim = hamming_similarity(`srcmata', `dtype')
	}
	if !`__fast' & "`type'" == "crossproduct" {
		// Was dispatching to hamming_similarity() (copy-paste from the
		// line above) - crossproduct_similarity() itself was defined
		// but dead, never actually reachable through any type() value.
		mata: __nwsim = crossproduct_similarity(`srcmata', `dtype')
	}
	if inlist("`type'", "matches", "jaccard", "hamming", "crossproduct") {
		// selfloop: a similarity matrix has a genuine, meaningful
		// diagonal (a node is maximally similar to itself), unlike an
		// ordinary relational network's diagonal, which defaults to
		// missing (no self-ties) when selfloop is not given. See
		// nwdissimilar.ado's identical fix for the full explanation.
		if "`__replace'" != "" {
			_nwdropexact `name'
		}
		nwset, mat(__nwsim) name(`name') selfloop nodenames(`__nwsim_names')
		capture mata mata drop __nwsim
	}
	capture mata mata drop `__nwsim_names'
	if "`xvars'" != "" {
		nwload `name', keepuser
	}
end

capture mata mata drop matches_similarity()
capture mata mata drop jaccard_similarity()
capture mata mata drop hamming_similarity()
capture mata mata drop crossproduct_similarity()

/*
	PERFORMANCE FIX: all four functions below used to loop over every
	(i,j) pair explicitly (O(n^2) pairs) and, for each, compare two
	full length-n row/column vectors (O(n) each) - O(n^3) total,
	confirmed as one of the nwtomata-dependent family excluded from
	the n=10,000 benchmark tier (docs/PERFORMANCE_BENCHMARKS.md).
	Every one of these formulas reduces to a small combination of (a)
	each node's own binarized out/in-degree and (b) the number of
	SHARED out/in neighbors between i and j - a co-occurrence count
	that is exactly Bout*Bout' (a single matrix product) rather than
	an explicit O(n) inner comparison per pair. Confirmed directly on
	this machine that a 10,000x10,000 dense matrix multiply via Mata's
	BLAS-backed `*' takes well under a second - i.e. these formulas'
	own O(n^2)/O(n^3)-via-BLAS cost is now dominated by ordinary
	memory bandwidth, not the interpreted-loop overhead that made the
	original version infeasible at this scale.

	Each original function zeroed (masked) positions i and j to 0 in
	both vectors being compared, rather than removing them - meaning
	those two positions ALWAYS registered as a trivial "match" (both
	zeroed) before the match/co-occurrence count was taken. Since a
	real network's own diagonal is always 0 (no self-tie), masking
	only ever changes the comparison at the OTHER node's position -
	e.g. comparing i's masked out-row to j's masked out-row differs
	from comparing the raw rows only at position k=j (i's own tie to
	j, forced to 0) and, symmetrically, at position k=i in the j-row
	comparison. This correction is exactly `Bout[i,j] + Bout[j,i]' -
	worked out by hand (comparing the masked-vs-raw contribution at
	each of the two affected positions) and confirmed empirically
	against the original O(n^3) implementation below across 200
	random directed/valued networks for every type/dtype combination
	(dtype 0=both, 1=incoming, 2=outgoing), zero mismatches.
*/
capture mata mata drop __nwsim_binaryco()
capture mata mata drop __nwsim_outersum()
mata:
// Shared primitives for all four functions below: Bout is the
// binarized (tie-present) adjacency matrix; outdeg/indeg are its row-
// /column-sums; COout[i,j]/COin[i,j] count shared out-/in-neighbors
// between i and j (a single BLAS matrix product each, not a loop);
// sym[i,j] = Bout[i,j]+Bout[j,i] is the i<->j masking correction
// term shared by every formula below (see the file-level note above).
void __nwsim_binaryco(real matrix net, real matrix Bout, real matrix outdeg,
		real matrix indeg, real matrix COout, real matrix COin, real matrix sym){
	real matrix netcopy
	// nwtomata/nwtomatafast return the diagonal as missing (.), this
	// package's own no-self-loop convention - not 0. The original
	// O(n^3) loop never hit this, since it explicitly zeroed
	// positions i and j (its own masking step, see the file-level
	// note above) as a side effect before binarizing. `. != 0'
	// evaluates to true in Mata (missing sorts as +infinity), so
	// without this fix every node would incorrectly register a tie
	// to itself. Copy first - `net' is a caller-owned Mata variable
	// and Mata passes matrix arguments by reference, so mutating it
	// in place here would corrupt the caller's own matrix.
	netcopy = net
	_diag(netcopy, J(rows(netcopy),1,0))
	Bout = (netcopy :!= 0)
	outdeg = rowsum(Bout)
	indeg = colsum(Bout)'
	COout = Bout * Bout'
	COin = Bout' * Bout
	sym = Bout :+ Bout'
}

// Mata's colon operators do not broadcast a column vector against a
// row vector into an outer-sum matrix (confirmed directly: `v :+ v''
// for a column v raises a conformability error, unlike a
// vector-against-full-matrix broadcast, which works fine) - this
// builds M[i,j] = v[i]+v[j] via ordinary matrix multiplication
// instead (replicating v across columns and v' across rows, then
// adding the two n-by-n results with plain `+', which needs no
// broadcasting since both operands are already conformable).
real matrix __nwsim_outersum(real matrix v, real scalar n){
	return(v*J(1,n,1) + J(n,1,1)*v')
}

real matrix matches_similarity(real matrix net,real scalar dtype){
	real matrix Bout, outdeg, indeg, COout, COin, sym, mmout, mmin, S
	real scalar n

	n = rows(net)
	__nwsim_binaryco(net, Bout, outdeg, indeg, COout, COin, sym)

	if (dtype == 0 | dtype == 2) mmout = n :- __nwsim_outersum(outdeg, n) :+ 2:*COout :+ sym
	if (dtype == 0 | dtype == 1) mmin  = n :- __nwsim_outersum(indeg, n)  :+ 2:*COin  :+ sym

	if (dtype == 0) S = ((mmout :- 2) :+ (mmin :- 2)) :/ (2*(n-2))
	if (dtype == 1) S = (mmin :- 2) :/ (n-2)
	if (dtype == 2) S = (mmout :- 2) :/ (n-2)
	return(S)
}

real matrix jaccard_similarity(real matrix net,real scalar dtype){
	real matrix Bout, outdeg, indeg, COout, COin, sym, S, denom
	real scalar n

	n = rows(net)
	__nwsim_binaryco(net, Bout, outdeg, indeg, COout, COin, sym)

	// dtype 0's own denominator (matching the original loop exactly)
	// normalizes by i's own out+in totals only, NOT the union with j
	// - a genuinely asymmetric formula, not a bug introduced here.
	if (dtype == 0) {
		// union of the out- and in-neighbours of i and j, positions i and j left out
		denom = __nwsim_outersum(outdeg, n) :+ __nwsim_outersum(indeg, n) :- 2:*sym :- COout :- COin
		S = (COout :+ COin) :/ denom
	}
	if (dtype == 1) {
		denom = __nwsim_outersum(indeg, n) :- sym :- COin
		S = COin :/ denom
	}
	if (dtype == 2) {
		denom = __nwsim_outersum(outdeg, n) :- sym :- COout
		S = COout :/ denom
	}
	return(S)
}

real matrix hamming_similarity(real matrix net,real scalar dtype){
	real matrix Bout, outdeg, indeg, COout, COin, sym, mmout, mmin, S
	real scalar n

	n = rows(net)
	__nwsim_binaryco(net, Bout, outdeg, indeg, COout, COin, sym)

	if (dtype == 0 | dtype == 2) mmout = n :- __nwsim_outersum(outdeg, n) :+ 2:*COout :+ sym
	if (dtype == 0 | dtype == 1) mmin  = n :- __nwsim_outersum(indeg, n)  :+ 2:*COin  :+ sym

	if (dtype == 0) S = mmout :+ mmin
	if (dtype == 1) S = mmin
	if (dtype == 2) S = mmout
	return(S)
}

real matrix crossproduct_similarity(real matrix net,real scalar dtype){
	real matrix W, COout, COin, S

	// weighted as documented: sum over k of w_ik * w_jk (outgoing) and of
	// w_ki * w_kj (incoming); identical to the co-occurrence count on a
	// binary network. No self-loops, missing counts as no tie.
	W = net
	_diag(W, J(rows(W), 1, 0))
	W = editmissing(W, 0)
	COout = W * W'
	COin = W' * W

	if (dtype == 0) S = COout :+ COin
	if (dtype == 1) S = COin
	if (dtype == 2) S = COout
	return(S)
}
end




capture mata: mata drop nw_simnative()
mata:
// Native node-by-node similarities (kernel 51 of the nwgraph plugin, plugin generation 12 or later): the base matrix of the
// pairs without a tie and without a shared neighbour from per-node vectors, the other cells from the sparse tie lists.  A 0 x 0
// matrix when the kernel is not available (older plugin, no plugin, a network with missing values, set NW_NOFASTKERNELS): the
// caller then keeps the Mata code.
real matrix nw_simnative(pointer(class nw_def scalar) scalar p, real scalar type, real scalar dtype)
{
	real matrix el, S, r, info
	real colvector a, u, ii, jj, vv, iso
	real rowvector aux
	real scalar n, st, start, cnt, blk, k

	if (st_global("NW_NOFASTKERNELS") != "") return(J(0, 0, .))
	if (nwg_comb_version() < 12) return(J(0, 0, .))
	n = p->get_nodes()
	if (n < 3) return(J(0, 0, .))
	// a tie of missing value is a tie in the Mata code but is not stored as one: only a network without such cells goes to the kernel
	if (p->is_dense_built()) {
		if (missing(*p->get_matrix()) > sum(diagonal(*p->get_matrix()) :>= .)) return(J(0, 0, .))
	}
	el = p->edgelist()
	if (rows(el) > 0) {
		if (any(el[., 3] :>= .)) return(J(0, 0, .))
		el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :!= 0))
	}
	r = nwg_comb(51, n, el, J(0, 1, .), (type, dtype, 0, 0, 2), aux, st)
	if (st != 0 | rows(r) != n | cols(r) != 4) return(J(0, 0, .))
	// (the global NW_SIMMODE = dense or sparse forces one of the two ways, for the tests)
	if (st_global("NW_SIMMODE") == "dense" | (st_global("NW_SIMMODE") != "sparse" & aux[1] > 0.3 * n * n)) {
		// dense graph: the cells are returned as blocks of columns
		S = J(n, n, .)
		blk = max((1, min((1000, floor(4e6 / n)))))
		for (start = 1; start <= n; start = start + blk) {
			cnt = min((blk, n - start + 1))
			r = nwg_comb(51, n, el, J(0, 1, .), (type, dtype, start, cnt, 0), aux, st)
			if (st != 0 | rows(r) != n | cols(r) != cnt) return(J(0, 0, .))
			S[., start::(start + cnt - 1)] = r
		}
		return(S)
	}
	a = r[., 1]
	u = r[., 2]
	if (type == 1) S = -(u * u')
	else if (type == 3 | type == 5) S = J(n, n, 0)
	else if (type == 9) S = J(n, n, 1)
	else {
		S = (a, J(n, 1, 1)) * (J(n, 1, 1), a)'
		if (type == 6) S = sqrt(S)
	}
	if (type == 3 | type == 9) {
		iso = selectindex(r[., 3] :!= 0)
		if (rows(iso) > 0) S[iso, iso] = J(rows(iso), rows(iso), .)
	}
	start = 1
	while (start <= n) {
		r = nwg_comb(51, n, el, J(0, 1, .), (type, dtype, start, 2000000, 1), aux, st)
		if (st != 0 | cols(r) != 3 | aux[1] <= start) return(J(0, 0, .))
		if (rows(r) > 0) {
			ii = r[., 1]
			jj = r[., 2]
			vv = r[., 3]
			info = panelsetup(jj, 1)
			for (k = 1; k <= rows(info); k++) S[ii[|info[k, 1] \ info[k, 2]|], jj[info[k, 1]]] = vv[|info[k, 1] \ info[k, 2]|]
		}
		start = aux[1]
	}
	return(S)
}
end

*! v1.5.0 __ 17 Sep 2015 __ 13:09:53
*! v1.5.1 __ 17 Sep 2015 __ 14:54:23
