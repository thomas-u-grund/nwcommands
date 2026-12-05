capture program drop nwegorecip
program nwegorecip, rclass
	version 12
	syntax [anything(name=netname)] , GENerate(string) [replace silent]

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
	local __sfx sym asym outasym inasym symout symin
	local __vars ""
	foreach s in `__sfx' {
		local __vars "`__vars' `generate'_`s'"
		if length("`generate'_`s'") > 32 {
			di "{err}The variable name {bf:`generate'_`s'} is longer than 32 characters; use a shorter {bf:generate()} stub."
			exit 198
		}
	}

	local __vars : list retokenize __vars
	_nwsyntax `netname', max(1)
	local __net "`netname'"
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	_nwdenseguard, command(nwegorecip) nodes(`nodes') copies(3)

	foreach v in `__vars' {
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
	local __isval = ("`valued'" == "true")

	tempname __nw_rc
	mata: `__nw_rc' = nwx_egorecip(`netobj')
	foreach v in `__vars' {
		capture drop `v'
		qui gen double `v' = .
	}
	mata: st_store((1::`nodes'), tokens("`__vars'"), `__nw_rc')
	mata: mata drop `__nw_rc'
	label variable `generate'_sym "Proportion of ego's contacts with a symmetric tie (`__net')"
	label variable `generate'_asym "Proportion of ego's contacts with a non-symmetric tie"
	label variable `generate'_outasym "Share of the non-symmetric ties that ego sends (ego's value is on the out-tie)"
	label variable `generate'_inasym "Share of the non-symmetric ties that ego receives"
	label variable `generate'_symout "Share of ego's out-ties that are symmetric"
	label variable `generate'_symin "Share of ego's in-ties that are symmetric"

	return scalar N = `nodes'
	return local network "`__net'"
	return local generate "`generate'"
	return local variables "`__vars'"

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__net'"
		di "{hline 40}"
		di "{txt}    Node-level reciprocity (proportions)"
		if !`__isdir' {
			di "{txt}{p 3 3 2}(undirected network: every tie is symmetric){p_end}"
		}
		if `__isval' {
			di "{txt}{p 3 3 2}(valued network: a pair is symmetric only when its two values are equal, so a tie of 3 and a tie of 2 in the other direction are not){p_end}"
		}
		if `__nmiss' > 0 {
			di "{txt}{p 3 3 2}(`__nmiss' missing ties treated as 0){p_end}"
		}
		summarize `__vars'
	}
end

capture mata: mata drop nwx_egorecip()
mata:
// Six proportions per node, over the nodes ego has a tie with in either direction (a positive value; a negative value
// is not a tie, as in xucinet::xegoreciprocity). A pair is non-symmetric when its two values differ (a missing value
// counts as 0). Columns: Symmetric, Non-Symmetric, Out/NonSym, In/NonSym, Sym/Out, Sym/In (missing when the
// denominator is 0).
real matrix nwx_egorecip(pointer(class nw_def scalar) scalar p)
{
	real matrix X, res
	real rowvector contact, outtie, intie, uneven
	real scalar n, i, deg, asym, nout, nin

	X = *(p->get_matrix())
	n = rows(X)
	X = editmissing(X, 0)
	_diag(X, 0)
	res = J(n, 6, .)
	for (i = 1; i <= n; i++) {
		contact = (X[i, .] :> 0) :| (X[., i]' :> 0)
		contact[i] = 0
		deg = sum(contact)
		if (deg == 0) continue
		outtie = (X[i, .] :> 0) :& contact
		intie = (X[., i]' :> 0) :& contact
		uneven = (X[i, .] :!= X[., i]') :& contact
		asym = sum(uneven)
		res[i, 2] = asym / deg
		res[i, 1] = 1 - res[i, 2]
		if (asym > 0) {
			res[i, 3] = sum(uneven :& outtie) / asym
			res[i, 4] = sum(uneven :& intie) / asym
		}
		nout = sum(outtie)
		nin = sum(intie)
		if (nout > 0) res[i, 5] = 1 - sum(uneven :& outtie) / nout
		if (nin > 0) res[i, 6] = 1 - sum(uneven :& intie) / nin
	}
	return(res)
}
end
