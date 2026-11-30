capture program drop nwpermute	
program nwpermute
	version 9.0
	syntax [anything(name=netname)], [ xvars replace nwreplace generate(string) SWAP SWAPS(integer -1) name(string)]
	_nwnameopt, name(`name') generate(`generate') replace(`replace'`nwreplace')
	if "`replace'" == "" & "`generate'" == "" {
		// Error-code coherence pass: was `999' (this package's own
		// convention for "loading would discard unsaved data" - an
		// unrelated situation this option-requirement check had
		// nothing to do with, reused here only by coincidence).
		// A missing required option is exactly what Stata's own 198
		// already means package-wide.
		di "{err}One of the options {bf:name()} and {bf:replace} is required."
		exit 198
	}
	_nwsyntax `netname', max(1)
	// a two-mode network is permuted within its modes (the labels of the mode-1 nodes among themselves, the mode-2
	// labels among themselves); swap instead exchanges the partners of two ties at random (Maslov-Sneppen) and keeps
	// both degree sequences (R: bipartite::swap.web, tnet::rg_reshuffling_tm)
	if "`swaps'" != "-1" & "`swap'" == "" local swap swap
	// one-mode: swap exchanges the partners of two ties (a-b, c-d -> a-d, c-b) and keeps every node's degree (directed:
	// out- and in-degree), without loops or a pair tied twice (R: igraph::rewire(g, keeping_degseq())); native kernel 55
	if "`swap'" != "" & "`is2mode'" != "true" {
		mata: st_local("__ok", strofreal(nwg_comb_version() >= 13))
		if "`__ok'" != "1" {
			di "{err}{p 0 0 2}Option {bf:swap} on a one-mode network needs the native plugin of nwcommands 3.17.0 or later; the plugin found for this platform is older or missing.{p_end}"
			di "{err}Update it: {stata nwinstall, all}"
			exit 198
		}
	}
	if "`swap'" != "" {
		if `swaps' == -1 {
			if "`is2mode'" == "true" | "`directed'" != "true" {
				mata: st_local("swaps", strofreal(10 * sum(`netobj'->edgelist()[., 3] :!= 0) / 2))
			}
			else {
				mata: st_local("swaps", strofreal(10 * sum(`netobj'->edgelist()[., 3] :!= 0)))
			}
		}
		if `swaps' < 1 {
			di "{err}Option {bf:swaps()} must be at least 1."
			exit 198
		}
	}
	if "`generate'" == "" & "`replace'" != "" {
		if "`swap'" != "" {
			// native tie swapping (plugin generation 10 or later) on the stored ties; an older plugin or a failure leaves the Mata routine
			if "`is2mode'" == "true" {
				mata: st_local("__done", strofreal(nw2_swap(`netobj', `swaps')))
				if "`__done'" != "1" mata: `netobj'->permute_swap(`swaps')
			}
			else {
				mata: st_local("__done", strofreal(nw1_swap(`netobj', `swaps')))
				if "`__done'" != "1" {
					di "{err}The native tie swapping failed (out of memory?)."
					exit 198
				}
			}
		}
		else {
			mata: `netobj'->permute()
		}
		_nwdetemporal `netname'
	}
	if "`generate'" != "" {
		_nwreservedname `"`generate'"'
		mata: nw_assert_netname(st_local("generate"))
		capture _nwsyntax `generate', other(_chk)
		local __pm_exists = (_rc == 0)
		if `__pm_exists' & "`nwreplace'" == "" & "`replace'" == "" {
			di "{err}{p 0 0 2}Network {bf:`generate'} already exists; specify option {bf:replace} or another {bf:name()}{p_end}"
			exit 483
		}
		// permute a temporary copy; the network replaced by generate() is
		// dropped only afterwards (it may be the source itself)
		tempname __pmnet
		nwduplicate `netname', name(`__pmnet')
		_nwsyntax `__pmnet'
		if "`swap'" != "" {
			// native tie swapping (plugin generation 10 or later) on the stored ties; an older plugin or a failure leaves the Mata routine
			if "`is2mode'" == "true" {
				mata: st_local("__done", strofreal(nw2_swap(`netobj', `swaps')))
				if "`__done'" != "1" mata: `netobj'->permute_swap(`swaps')
			}
			else {
				mata: st_local("__done", strofreal(nw1_swap(`netobj', `swaps')))
				if "`__done'" != "1" {
					di "{err}The native tie swapping failed (out of memory?)."
					exit 198
				}
			}
		}
		else {
			mata: `netobj'->permute()
		}
		if `__pm_exists' nwdrop `generate'
		unw_defs
		mata: `nws'.rename("`__pmnet'", "`generate'")
		_nwdetemporal `generate'
	}
	if "`xvars'" != "" {
		nwload `netname', keepuser
	}
end

capture mata: mata drop nw2_swap()
capture mata: mata drop nw1_swap()
mata:
// Native tie swapping (kernel 46 of the nwgraph plugin): the cross-mode ties are swapped on the list of ties, no
// n x n matrix is built.  Returns 1 when the network has been changed (or has nothing to swap), 0 when the kernel is
// not available.  The generator is seeded from uniform(), so set seed makes the result reproducible.
real scalar nw2_swap(pointer(class nw_def scalar) scalar p, real scalar nswap)
{
	real matrix el, T, R, keep
	real colvector md, cross
	real rowvector aux
	real scalar st, n, wasvalued

	if (st_global("NW_NOFASTKERNELS") != "") return(0)
	if (nwg_comb_version() < 10) return(0)
	n = p->get_nodes()
	md = strtoreal(p->get_modes())'
	el = p->edgelist()
	if (rows(el) == 0) return(1)
	cross = ((md[el[., 1]] :== 1) :& (md[el[., 2]] :== 2)) :| ((md[el[., 1]] :== 2) :& (md[el[., 2]] :== 1))
	cross = cross :& (el[., 3] :< .) :& (el[., 3] :!= 0)
	T = select(el, cross :& (md[el[., 1]] :== 1))
	if (rows(T) < 2) return(1)
	R = nwg_comb(46, n, T, J(0, 1, .), (nswap, floor(uniform(1, 1) * 2147483646) + 1), aux, st)
	if (st != 0 | rows(R) != rows(T) | cols(R) != 3) return(0)
	keep = select(el, !cross)
	el = keep \ R \ (R[., 2], R[., 1], R[., 3])
	wasvalued = p->isvalued
	p->set_edge_from_triplets(el[., 1], el[., 2], el[., 3], p->isdirect)
	p->isvalued = wasvalued
	return(1)
}
// Native degree-preserving tie swapping of a one-mode network (kernel 55 of the nwgraph plugin, generation 13): every
// node keeps its degree (directed: out- and in-degree), no loop and no pair twice arise; the values move with the ties.
// Loops and ties with a missing value stay where they are.  Returns 1 when the network has been changed (or has nothing
// to swap), 0 when the kernel failed.  The generator is seeded from uniform(), so set seed makes the result reproducible.
real scalar nw1_swap(pointer(class nw_def scalar) scalar p, real scalar nswap)
{
	real matrix el, T, R, keep
	real colvector ok
	real rowvector aux
	real scalar st, n, wasvalued, directed

	n = p->get_nodes()
	directed = p->isdirect
	el = p->edgelist()
	if (rows(el) == 0) return(1)
	ok = (el[., 3] :< .) :& (el[., 3] :!= 0) :& (el[., 1] :!= el[., 2])
	T = select(el, ok :& (directed :| (el[., 1] :< el[., 2])))
	keep = select(el, !ok)
	if (rows(T) < 2) return(1)
	R = nwg_comb(55, n, T, J(0, 1, .), (directed, floor(uniform(1, 1) * 2147483646) + 1, nswap, 0, n), aux, st)
	if (st != 0 | rows(R) != rows(T) | cols(R) != 3) return(0)
	if (directed) el = keep \ R
	else el = keep \ R \ (R[., 2], R[., 1], R[., 3])
	wasvalued = p->isvalued
	p->set_edge_from_triplets(el[., 1], el[., 2], el[., 3], p->isdirect)
	p->isvalued = wasvalued
	return(1)
}
end
