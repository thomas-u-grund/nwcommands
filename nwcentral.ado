capture program drop nwcentral
program nwcentral, rclass
	version 12
	syntax [anything(name=netname)] , MEAsure(string) GENerate(string) [replace BINary force silent]
	_nwreservedvar `generate'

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
		di "{err}measure() must be {bf:information} or {bf:subgraph}."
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
