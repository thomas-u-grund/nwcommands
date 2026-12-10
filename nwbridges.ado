
capture program drop nwbridges
program nwbridges
	// A bare `distance' flag was declared here alongside `type(string)',
	// but never referenced anywhere in this file's body (confirmed via
	// grep) - `type(distance)' (one of the three real `type()' values,
	// see `_opts_oneof' below) already covers this, making the bare flag
	// a confusing, fully dead duplicate. Removed.
	syntax [anything(name=netname)] [, nwreplace REPlace name(string) type(string)]
	if "`replace'" != "" {
		local nwreplace nwreplace
	}
	_nwsyntax `netname'
	_nwmissnote `netname'
	_nwvaluednote `netname'
	if r(shown) == 1 {
		noi di `"`r(msg)'"'
	}
	local oldname `netname'
	local olddirected `directed'
	local generate "`name'"
	if "`type'" == "" {
		local type "global"
	}
	_opts_oneof "local global distance" "type" "`type'" 6556
	
	if "`generate'" == "" {
		local generate "_bridges"
		if "`nwreplace'" == "" {
			_nwdefaultname `generate'
			local generate "`__freename'"
		}
	}

	// the input cannot receive the result: it would be dropped before or while the result is formed
	_nwtargetcheck `generate', source(`netname') given(0)
	_nwexists `generate'
	if `__nwexists' & "`nwreplace'" == "" {
		di "{err}Network {bf:`generate'} already exists; specify option {bf:replace} or a different {bf:name()}"
		exit 483
	}
	_nwdropexact `generate'
	nwduplicate `netname', name(`generate')

	_nwsyntax `generate'
	// PERFORMANCE FIX: type(global) only needs to know which ties are
	// bridges (does removing this one tie disconnect its endpoints?),
	// not the actual alternate-path distance calculate_distances_
	// without() computes for every single tie via its own dedicated
	// BFS - O(m*(V+E)) total, confirmed too slow to complete within
	// several minutes at n=10,000/50k edges during a benchmark run.
	// calculate_bridges_global() answers exactly the type(global)
	// question via a single O(V+E) DFS (Tarjan 1974) instead - but
	// only for UNDIRECTED networks; a directed graph's own analogous
	// question is a different, harder problem this fix does not
	// attempt (see that method's own header comment), so directed
	// input keeps using the original, unchanged computation. type(
	// local)/type(distance) both need real distance values (not just
	// a bridge/not-bridge boolean) and also keep the original path
	// unconditionally.
	local __brsparse 0
	if "`type'" == "global" & "`directed'" == "false" {
		// the bridge indicator (1 on a bridge, 0 elsewhere) of a network held as stored ties is written as ties:
		// the n x n matrix and the dense nwreplace below are not needed
		mata: st_local("__brsparse", strofreal(nw_ties_only(`netobj')))
		if `__brsparse' {
			mata: nw_set_ties(`netobj', `netobj'->bridges_global_triplets(1))
		}
		else {
			mata: `netobj'->set_edge(`netobj'->calculate_bridges_global())
		}
	}
	else {
		// the alternative path of every tie (native kernel 66, plugin generation 17 or later) for a network held as stored ties;
		// an older plugin keeps the Mata code (one search per tie, with the n x n matrix)
		mata: st_local("__brnat", strofreal(nwb1_ok()))
		mata: st_local("__brsparse", strofreal(`__brnat' & nw_ties_only(`netobj')))
		if `__brnat' {
			// a network held as stored ties gets the final result as ties; a network held as a matrix gets the matrix that
			// calculate_distances_without() makes (0 where there is no tie, -1 without alternative path, else the length)
			mata: nwb1_altties(`netobj', "`type'", `__brsparse')
		}
		else {
			mata: `netobj'->set_edge(`netobj'->calculate_distances_without())
		}
	}
	if "`type'" == "global" {
		if !`__brsparse' {
			nwreplace `generate' = (`generate' == -1)
		}
		local type "global"
	}
	if "`type'" == "local"{
		if !`__brsparse' nwreplace `generate' = (`generate' == -1 | `generate' > 2)
		local type "local"
	}
	if "`type'" == "distance" {
		local type "distance"
	}
	
	if "`olddirected'" == "false" {
		nwsym `generate', mode(min)
	}
	qui nwsummarize `generate'
	if "`directed'" == "true" {
		local bridges = `r(arcs)'
	}
	else {
		local bridges = `r(edges)'
	}
	mata: st_rclear()
	
	_nwsyntax `oldname'
	mata: st_global("r(name)", "`netname'")
	mata: st_global("r(directed)", "`directed'")
	mata: st_global("r(bridges)", "`bridges'")
	mata: st_global("r(bridges_type)", "`type'")
	di ""
	di "{hline 30}"
	di "{txt}    Network      : {res}`netname'"
	di "{txt}    Directed     : {res}`directed'"
	di "{txt}    Bridges      : {res}`r(bridges)'"
	di "{txt}    Type         : {res}`r(bridges_type)'"
	di "{hline 30}"
	
end

capture mata: mata drop nwb1_ok()
capture mata: mata drop nwb1_altties()
mata:
// true when the plugin of this platform has kernel 66 (generation 17 or later) and the fast kernels are not switched off
real scalar nwb1_ok()
{
	if (st_global("NW_NOFASTKERNELS") != "") return(0)
	return(nwg_comb_version() >= 17)
}

// The result network of nwbridges as ties, from kernel 66: for every tie (i, j) the length of the shortest path from i to j without
// this tie (-1: none). global: value 1 on the ties without such a path; local: value 1 where there is none of two steps (no common
// neighbour) or none at all; distance: the length itself.
void nwb1_altties(pointer(class nw_def scalar) scalar p, string scalar type, real scalar final)
{
	real matrix el, r, M
	real rowvector aux
	real colvector v
	real scalar st, n

	n = p->get_nodes()
	el = p->edgelist()
	if (rows(el) == 0) {
		if (final) nw_set_ties(p, J(0, 3, 0))
		else p->set_edge(J(n, n, 0))
		return
	}
	r = nwg_comb(66, p->get_nodes(), el[., (1, 2)], J(0, 1, .), (type == "local" ? 2 : 0), aux, st)
	if (st != 0 | rows(r) != rows(el) | cols(r) != 1) nwg_fail(st, "nwbridges")
	v = r[., 1]
	if (!final) {
		M = J(n, n, 0)
		for (st = 1; st <= rows(el); st++) M[el[st, 1], el[st, 2]] = v[st]
		p->set_edge(M)
		return
	}
	if (type == "global") v = (v :== -1)
	else if (type == "local") v = (v :!= 2)
	el = select((el[., 1], el[., 2], v), v :!= 0)
	nw_set_ties(p, el)
}
end
