capture program drop nwcentral
program nwcentral
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwcentral_main `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwcentral_main
program _nwcentral_main, rclass
	version 12
	syntax [anything(name=netname)] , MEAsure(string) GENerate(string) [replace BINary force silent TOP(integer -1)]
	_nwreservedvar `generate'
	local __m2 = lower("`measure'")
	if inlist("`__m2'", "currentflow", "voterank", "trophic") {
		capture confirm name `generate'
		if _rc {
			di "{err}generate() must be a valid variable name."
			exit 198
		}
		_nwcentral_flow `netname', measure(`__m2') generate(`generate') top(`top') `replace' `binary' `force' `silent'
		return add
		exit
	}
	if `top' != -1 {
		di "{err}option {bf:top()} belongs to {bf:measure(voterank)}."
		exit 198
	}

	// generate() is required (suite-wide style: a command whose whole purpose is producing a variable has no default name)
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	capture confirm name `generate'
	if _rc {
		di "{err}generate() must be a valid variable name."
		exit 198
	}
	local __m = lower("`measure'")
	local __k = 0
	if "`__m'" == "information" local __k = 4
	if "`__m'" == "subgraph"    local __k = 5
	if `__k' == 0 {
		di "{err}measure() must be {bf:information}, {bf:subgraph}, {bf:currentflow}, {bf:voterank} or {bf:trophic}."
		exit 198
	}

	_nwsyntax `netname', max(1)
	_nw2guard `netname', cmd(nwcentral)
	local netname "`r(net)'"
	_nwsyntax `netname', max(1)
	local __net "`netname'"
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	if `nodes' < 2 {
		di "{err}Centralities need a network with at least two nodes."
		exit 198
	}
	local __isdir0 = ("`directed'" == "true")
	local __isval = ("`valued'" == "true" & "`binary'" == "")

	// both measures work on dense n x n matrices
	local __cp = 4
	if `__k' == 5 local __cp = 6
	_nwdenseguard, command(nwcentral) nodes(`nodes') copies(`__cp') `force' alternative(Use {bf:nwevcent}, {bf:nwpagerank} or {bf:nwdegree} for a large network.)
	// measured seconds at 20,000 nodes (cubic in the number of nodes)
	local __base = 3200
	if `__k' == 5 local __base = 18000
	_nwtimeguard, command(nwcentral) nodes(`nodes') model(power) base(`__base') exponent(3) `force' alternative(Use {bf:nwevcent}, {bf:nwpagerank} or {bf:nwdegree} for a large network.)

	capture confirm variable `generate', exact
	if _rc == 0 & "`replace'" == "" {
		di "{err}Variable {bf:`generate'} already exists; specify {bf:replace}"
		exit 110
	}

	_nwsetobs `__net'
	_nwsyncrows `__net'
	_nwsyntax `__net', max(1)
	local __isdir = ("`directed'" == "true")

	tempname __nw_c
	mata: `__nw_c' = nwx_central(`netobj', `__k', `__isdir', `__isval')
	if "`__nwx_singular'" == "1" {
		mata: mata drop `__nw_c'
		di "{err}The information matrix of this network is singular; information centrality is not defined."
		exit 498
	}
	capture drop `generate'
	qui gen double `generate' = .
	mata: st_store((1::`nodes'), "`generate'", `__nw_c')
	mata: mata drop `__nw_c'
	local __nm = proper("`__m'")
	label variable `generate' "`__nm' centrality (`__net')"

	return scalar N = `nodes'
	return local network "`__net'"
	return local measure "`__m'"
	return local generate "`generate'"

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__net'"
		di "{hline 40}"
		di "{txt}    `__nm' centrality"
		if `__isdir' di "{txt}{p 4 4 2}(directed network symmetrized: a tie in either direction, the larger of the two values){p_end}"
		if `__isval' di "{txt}{p 4 4 2}(valued network: tie values used as weights){p_end}"
		if `__nmiss' > 0 di "{txt}{p 4 4 2}(`__nmiss' missing ties treated as 0){p_end}"
		summarize `generate'
	}
	capture nwdrop __nw1m
end

// current-flow betweenness, VoteRank and trophic levels (compiled plugin)
capture program drop _nwcentral_flow
program _nwcentral_flow, rclass
	version 12
	syntax [anything(name=netname)] , MEAsure(string) GENerate(string) TOP(integer) [replace BINary force silent]
	if `top' != -1 & "`measure'" != "voterank" {
		di "{err}option {bf:top()} belongs to {bf:measure(voterank)}."
		exit 198
	}
	if `top' != -1 & `top' < 1 {
		di "{err}option {bf:top()} must be 1 or more."
		exit 198
	}
	unw_defs
	_nwsyntax `netname', max(1)
	_nw2guard `netname', cmd(nwcentral)
	local netname "`r(net)'"
	_nwsyntax `netname', max(1)
	local __net "`netname'"
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	if `nodes' < 2 {
		di "{err}Centralities need a network with at least two nodes."
		exit 198
	}
	local __isdir = ("`directed'" == "true")
	local __isval = ("`valued'" == "true" & "`binary'" == "")
	if "`measure'" == "trophic" & !`__isdir' {
		di "{err}{p 0 0 2}Trophic levels are defined for a directed network; {bf:`__net'} is undirected.{p_end}"
		exit 198
	}
	mata: st_local("__ver", strofreal(nwg_comb_version()))
	if `__ver' < 20 {
		di "{err}{p 0 0 2}{bf:nwcentral, measure(`measure')} needs the compiled plugin of this version of nwcommands; the plugin found for this platform is older or missing. Update it with {bf:nwinstall, all}.{p_end}"
		exit 198
	}
	if "`measure'" == "currentflow" {
		_nwdenseguard, command(nwcentral) nodes(`nodes') copies(3) `force' alternative(Use {bf:nwbetween} for shortest-path betweenness of a large network.)
		_nwtimeguard, command(nwcentral) nodes(`nodes') model(power) base(1700) exponent(3) `force' alternative(Use {bf:nwbetween} for shortest-path betweenness of a large network.)
	}

	capture confirm variable `generate', exact
	if _rc == 0 & "`replace'" == "" {
		di "{err}Variable {bf:`generate'} already exists; specify {bf:replace}"
		exit 110
	}

	_nwsetobs `__net'
	_nwsyncrows `__net'
	_nwsyntax `__net', max(1)

	tempname __nw_c __nw_a
	mata: `__nw_a' = J(1, 4, .)
	mata: `__nw_c' = nwx_flow(`netobj', "`measure'", `__isdir', `__isval', `top', `__nw_a')
	if "`__nwx_status'" != "0" {
		if "`__nwx_status'" == "4" {
			di "{err}{p 0 0 2}Network {bf:`__net'} has negative tie values; {bf:measure(`measure')} needs values above 0 (or use {bf:binary}).{p_end}"
		}
		else if "`__nwx_status'" == "1" & "`measure'" == "currentflow" {
			di "{err}{p 0 0 2}Current-flow betweenness is defined for a connected network only; {bf:`__net'} is not connected. Use the largest component ({help nwcomponents}, {help nwkeepnodes}).{p_end}"
		}
		else if "`__nwx_status'" == "1" {
			mata: st_local("__nun", strofreal(`__nw_a'[1]))
			di "{err}{p 0 0 2}Trophic levels need every node to be reached from a basal node (a node without incoming ties) along the direction of the ties; `__nun' nodes of {bf:`__net'} are not.{p_end}"
		}
		else if "`__nwx_status'" == "3" {
			di "{err}{p 0 0 2}The trophic levels did not converge.{p_end}"
		}
		else di "{err}The calculation failed (out of memory?)."
		mata: mata drop `__nw_c' `__nw_a'
		exit 498
	}
	capture drop `generate'
	qui gen double `generate' = .
	mata: st_store((1::`nodes'), "`generate'", `__nw_c')
	if "`measure'" == "currentflow" label variable `generate' "Current-flow betweenness (`__net')"
	if "`measure'" == "voterank" {
		label variable `generate' "VoteRank election order (`__net')"
		mata: st_local("__ne", strofreal(sum(`__nw_c' :< .)))
		return scalar elected = `__ne'
	}
	if "`measure'" == "trophic" {
		label variable `generate' "Trophic level (`__net')"
		mata: st_numscalar("r(incoherence)", `__nw_a'[2])
		return scalar incoherence = r(incoherence)
		local __inc = r(incoherence)
	}
	mata: mata drop `__nw_c' `__nw_a'

	return scalar N = `nodes'
	return local network "`__net'"
	return local measure "`measure'"
	return local generate "`generate'"

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__net'"
		di "{hline 40}"
		if "`measure'" == "currentflow" {
			di "{txt}    Current-flow betweenness centrality"
			if `__isdir' di "{txt}{p 4 4 2}(directed network symmetrized: a tie in either direction, the larger of the two values){p_end}"
		}
		else if "`measure'" == "voterank" {
			di "{txt}    VoteRank: order of election (1 = first; missing = not elected)"
			di "{txt}    Nodes elected: {res}`__ne'"
			if `__isdir' di "{txt}{p 4 4 2}(directed network: a node is elected by the votes of the nodes it sends ties to){p_end}"
			if "`valued'" == "true" di "{txt}{p 4 4 2}(valued network: tie values ignored){p_end}"
		}
		else {
			di "{txt}    Trophic level (basal nodes have level 1)"
			di "{txt}    Trophic incoherence: {res}" %9.0g `__inc'
		}
		if `__isval' & "`measure'" != "voterank" di "{txt}{p 4 4 2}(valued network: tie values used as weights){p_end}"
		if `__nmiss' > 0 di "{txt}{p 4 4 2}(`__nmiss' missing ties treated as 0){p_end}"
		summarize `generate'
	}
end

capture mata: mata drop nwx_flow()
mata:
// Sets the local __nwx_status: 0 ok, 1 not connected / not reachable, 2 failed, 3 no convergence, 4 negative values.
real colvector nwx_flow(pointer(class nw_def scalar) scalar p, string scalar measure, real scalar directed,
	real scalar valued, real scalar top, real rowvector aux)
{
	real matrix E, res
	real scalar n, status, avg, want
	real colvector c

	n = p->get_nodes()
	st_local("__nwx_status", "0")
	E = p->edgelist()
	if (rows(E) > 0) E = select(E, (E[., 1] :!= E[., 2]) :& (E[., 3] :< .) :& (E[., 3] :!= 0))
	if (rows(E) > 0 & measure != "voterank") {
		if (!valued) E[., 3] = J(rows(E), 1, 1)
		else if (min(E[., 3]) < 0) {
			st_local("__nwx_status", "4")
			return(J(n, 1, .))
		}
	}
	if (rows(E) == 0) E = J(0, 3, .)
	if (measure == "currentflow") {
		// each pair once, with the larger value of the two directions
		if (rows(E) > 0) {
			E = (rowmin(E[., (1, 2)]), rowmax(E[., (1, 2)]), E[., 3])
			E = sort(E, (1, 2, 3))
			E = select(E, (rows(E) > 1 ? ((E[|1, 1 \ rows(E) - 1, 1|] :!= E[|2, 1 \ ., 1|]) :| (E[|1, 2 \ rows(E) - 1, 2|] :!= E[|2, 2 \ ., 2|])) \ 1 : 1))
		}
		res = nwg_comb(73, n, E, J(0, 1, .), J(1, 0, .), aux = ., status = .)
	}
	else if (measure == "voterank") {
		// score(v) sums the ability of the heads of the arcs out of v; an undirected tie is stored both ways, so that
		// the average degree (average out-degree of a directed network) is rows(E) / n in both cases
		avg = rows(E) / n
		want = (top < 0 ? n : top)
		res = nwg_comb(74, n, E, J(0, 1, .), (want, avg), aux = ., status = .)
	}
	else {
		res = nwg_comb(75, n, E, J(0, 1, .), J(1, 0, .), aux = ., status = .)
		if (rows(E) == 0 & status == 0) aux[2] = .
	}
	if (status != 0) {
		st_local("__nwx_status", strofreal(status))
		return(J(n, 1, .))
	}
	c = res[., 1]
	if (measure == "voterank") {
		c = editvalue(c, 0, .)
	}
	return(c)
}
end

capture mata: mata drop nwx_central()
mata:
// Information (kind 4) and subgraph (kind 5) centrality. The local __nwx_singular is set in the calling ado.
real colvector nwx_central(pointer(class nw_def scalar) scalar p, real scalar kind, real scalar directed, real scalar valued)
{
	real matrix A, M, V
	real colvector x, c, d, s, ix
	real rowvector L
	real scalar n

	n = p->get_nodes()
	st_local("__nwx_singular", "0")
	A = *(p->get_matrix())
	A = editmissing(A, 0)
	if (!valued) A = (A :!= 0)
	_diag(A, 0)
	if (directed) A = A + (A' :> A) :* (A' - A)
	if (kind == 4) {
		// Stephenson and Zelen (1989) as sna::infocent: the larger of the two directions of a tie, isolates scored 0,
		// n counts every node; matrix with 1 - a_ij off the diagonal (1 where there is no tie) and 1 + degree on it
		d = rowsum(A)
		s = (rowsum(A :!= 0) :== 0) :& (colsum(A :!= 0)' :== 0)
		M = 1 :- A
		M = M :* (A :!= 0) + (A :== 0)
		_diag(M, 1 :+ d)
		ix = selectindex(!s)
		c = J(n, 1, 0)
		if (rows(ix) > 0) {
			M = M[ix, ix]
			V = luinv(M)
			if (hasmissing(V)) {
				st_local("__nwx_singular", "1")
				return(c)
			}
			x = 1 :/ (diagonal(V) :+ (sum(diagonal(V)) :- 2 :* rowsum(V)) :/ n)
			c[ix] = x
		}
		return(c)
	}
	// diagonal of the matrix exponential of the symmetrized adjacency matrix (Estrada and Rodriguez-Velazquez 2005)
	symeigensystem(A, V, L)
	return(rowsum((V :* V) :* exp(L)))
}
end
