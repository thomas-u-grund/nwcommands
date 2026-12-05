capture program drop nwhits
program nwhits, rclass
	version 12
	syntax [anything(name=netname)] , GENerate(string) [replace BINary MAXone silent]

	// generate() is required (suite-wide style: a command whose whole purpose is producing variables has no default name)
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	capture confirm name `generate'
	if _rc {
		di "{err}generate() must be a valid variable-name stub."
		exit 198
	}
	local __vhub "`generate'_hub"
	local __vaut "`generate'_aut"
	foreach v in `__vhub' `__vaut' {
		if length("`v'") > 32 {
			di "{err}The variable name {bf:`v'} is longer than 32 characters; use a shorter {bf:generate()} stub."
			exit 198
		}
	}

	_nwsyntax `netname', max(1)
	local __net "`netname'"
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	// a dense n x n matrix, its product with its transpose and the eigenvectors: about four matrices at the peak
	_nwdenseguard, command(nwhits) nodes(`nodes') copies(4) alternative(Use {bf:nwevcent} for the leading eigenvector of a large network.)

	foreach v in `__vhub' `__vaut' {
		capture confirm variable `v', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`v'} already exists; specify {bf:replace}"
			exit 110
		}
	}

	_nwsetobs `__net'
	_nwsyncrows `__net'
	_nwsyntax `__net', max(1)
	local __isdir = ("`directed'" == "true")
	local __isval = ("`valued'" == "true" & "`binary'" == "")

	tempname __nw_hits
	local __max = ("`maxone'" != "")
	local __bin = ("`binary'" != "")
	mata: `__nw_hits' = nwx_hits(`netobj', `__bin', `__max')
	// no ties at all: the scores are not defined
	if "`__nwx_noties'" == "1" {
		mata: mata drop `__nw_hits'
		di "{err}The network has no ties; hubs and authorities are not defined."
		exit 459
	}
	foreach v in `__vhub' `__vaut' {
		capture drop `v'
	}
	qui gen double `__vhub' = .
	qui gen double `__vaut' = .
	mata: st_store((1::`nodes'), ("`__vhub'", "`__vaut'"), `__nw_hits')
	mata: mata drop `__nw_hits'
	label variable `__vhub' "Hub score (`__net')"
	label variable `__vaut' "Authority score (`__net')"

	return scalar lambda = `__nwx_lambda'
	return scalar degenerate = `__nwx_degen'
	return scalar N = `nodes'
	return local network "`__net'"
	return local hub "`__vhub'"
	return local authority "`__vaut'"

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__net'"
		di "{hline 40}"
		di "{txt}    Hubs and authorities (Kleinberg)"
		if `__isdir' {
			di "{txt}{p 3 3 2}(directed network: hub scores from the leading eigenvector of A A', authority scores from A' A){p_end}"
		}
		else {
			di "{txt}{p 3 3 2}(undirected network: hub and authority scores are equal, and equal to the eigenvector centrality){p_end}"
		}
		if `__isval' {
			di "{txt}{p 3 3 2}(calculated on tie values; {bf:binary} ignores them){p_end}"
		}
		if `__nmiss' > 0 {
			di "{txt}{p 3 3 2}(`__nmiss' missing ties treated as 0){p_end}"
		}
		if `__max' {
			di "{txt}{p 3 3 2}(scores scaled so that the largest is 1){p_end}"
		}
		else {
			di "{txt}{p 3 3 2}(scores scaled to unit length: the squares sum to 1){p_end}"
		}
		if `__nwx_degen' {
			di "{txt}{p 3 3 2}(the leading eigenvalue is not unique: the scores are not determined by the network, for example because it falls apart into parts of equal strength){p_end}"
		}
		summarize `__vhub' `__vaut'
	}
end

capture mata: mata drop nwx_hits()
mata:
// Hub and authority scores. Returns an n x 2 matrix (hub, authority). The leading eigenvalue of A A' goes to
// the local __nwx_lambda, a flag for a leading eigenvalue that is not unique to __nwx_degen, and __nwx_noties is
// set to 1 when the network has no ties (the returned matrix is then n x 2 of missing values).
real matrix nwx_hits(pointer(class nw_def scalar) scalar p, real scalar binary, real scalar maxone)
{
	real matrix A, X, res
	real rowvector L
	real colvector v
	real scalar n, k, j, s, mx, degen
	pointer(real matrix) scalar pm

	pm = p->get_matrix()
	n = rows(*pm)
	A = *pm
	// missing ties (and the diagonal of a network without self-loops, which is stored as missing) count as 0
	A = editmissing(A, 0)
	if (binary) A = (A :!= 0)
	if (all(A :== 0)) {
		st_local("__nwx_noties", "1")
		st_local("__nwx_lambda", "."); st_local("__nwx_degen", "0")
		return(J(n, 2, .))
	}
	st_local("__nwx_noties", "0")
	res = J(n, 2, .)
	for (j = 1; j <= 2; j++) {
		if (j == 1) symeigensystem(A * A', X, L)
		else symeigensystem(A' * A, X, L)
		k = 1
		for (s = 2; s <= cols(L); s++) if (L[s] > L[k]) k = s
		v = X[., k]
		if (sum(v) < 0) v = -v
		// components that are zero in exact arithmetic come out as rounding noise of either sign
		v = v :* (abs(v) :>= 1e-12)
		if (maxone) {
			mx = max(v)
			if (mx > 0) v = v / mx
		}
		res[., j] = v
		if (j == 1) {
			st_local("__nwx_lambda", strofreal(L[k], "%20.15g"))
			// a second eigenvalue equal to the first (up to rounding) leaves the eigenvector undetermined
			degen = 0
			for (s = 1; s <= cols(L); s++) if (s != k & abs(L[s] - L[k]) <= 1e-9 * L[k]) degen = 1
			st_local("__nwx_degen", strofreal(degen))
		}
	}
	return(res)
}
end
