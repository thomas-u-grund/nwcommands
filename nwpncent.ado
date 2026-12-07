capture program drop nwpncent
program nwpncent, rclass
	version 12
	syntax [anything(name=netname)] , GENerate(string) [replace silent]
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

	_nwsyntax `netname', max(1)
	local __net "`netname'"
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	if `nodes' < 2 {
		di "{err}PN centrality needs a network with at least two nodes."
		exit 198
	}
	// one dense n x n matrix, its LU decomposition and a copy: about three matrices at the peak
	_nwdenseguard, command(nwpncent) nodes(`nodes') copies(3)

	capture confirm variable `generate', exact
	if _rc == 0 & "`replace'" == "" {
		di "{err}Variable {bf:`generate'} already exists; specify {bf:replace}"
		exit 110
	}

	_nwsetobs `__net'
	_nwsyncrows `__net'
	_nwsyntax `__net', max(1)
	local __isdir = ("`directed'" == "true")

	tempname __nw_pn
	mata: `__nw_pn' = nwx_pncent(`netobj')
	if "`__nwx_singular'" == "1" {
		mata: mata drop `__nw_pn'
		di "{err}The matrix I + beta*A of the symmetrized network is singular; PN centrality is not defined for this network."
		exit 498
	}
	capture drop `generate'
	qui gen double `generate' = .
	mata: st_store((1::`nodes'), "`generate'", `__nw_pn')
	mata: mata drop `__nw_pn'
	label variable `generate' "PN centrality (`__net')"

	return scalar N = `nodes'
	local __beta = -1 / (2 * (`nodes' - 1))
	return scalar beta = `__beta'
	return scalar negweight = 2
	return scalar npos = `__nwx_npos'
	return scalar nneg = `__nwx_nneg'
	return local network "`__net'"
	return local generate "`generate'"

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__net'"
		di "{hline 40}"
		di "{txt}    PN centrality (Everett and Borgatti)"
		di "{txt}{p 3 3 2}(beta = {res}" %9.6f `__beta' "{txt}, negative ties weighted {res}2{txt}; `__nwx_nneg' negative and `__nwx_npos' positive tie pairs after symmetrization){p_end}"
		if `__isdir' {
			di "{txt}{p 3 3 2}(directed network symmetrized: a pair takes the larger of its two values, so a negative tie counts only when the reverse direction is negative too, and a tie in one direction only is positive or absent){p_end}"
		}
		if `__nwx_noneg' {
			di "{txt}{p 3 3 2}(note: the network has no negative ties. PN centrality is defined for signed networks; the scores are well defined but do not measure what PN was built for){p_end}"
		}
		if `__nmiss' > 0 {
			di "{txt}{p 3 3 2}(`__nmiss' missing ties treated as 0){p_end}"
		}
		summarize `generate'
	}
end

capture mata: mata drop nwx_pncent()
mata:
// PN centrality (Everett and Borgatti 2014; UCINET Network|Centrality|PN): with A the symmetrized (larger value of the
// two directions) tie matrix, negative ties multiplied by 2, and beta = -1 / (2 (n - 1)), the score vector is the
// row sums of the inverse of (I + beta A), that is the solution c of (I + beta A) c = 1. Missing ties count as 0.
// Locals set in the calling ado: __nwx_singular (1 when I + beta A cannot be inverted), __nwx_npos and __nwx_nneg
// (the number of positive and negative tie pairs), __nwx_noneg (1 when there is no negative tie).
real colvector nwx_pncent(pointer(class nw_def scalar) scalar p)
{
	real matrix A, M
	real colvector c
	real scalar n, beta

	A = *(p->get_matrix())
	n = rows(A)
	A = editmissing(A, 0)
	A = (A + A' + abs(A - A')) / 2
	_diag(A, 0)
	st_local("__nwx_npos", strofreal(sum(A :> 0) / 2))
	st_local("__nwx_nneg", strofreal(sum(A :< 0) / 2))
	st_local("__nwx_noneg", strofreal(!any(A :< 0)))
	A = A :* (1 :+ (A :< 0))
	beta = -1 / (2 * (n - 1))
	M = I(n) + beta * A
	c = lusolve(M, J(n, 1, 1))
	st_local("__nwx_singular", strofreal(hasmissing(c)))
	return(c)
}
end
