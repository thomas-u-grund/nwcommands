capture program drop nwreach
program nwreach
	// r(varnames) and r(nodestats) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwreach_main `0'
	_nwnodestats `=_rc' "`__nwtop'"
end

capture program drop _nwreach_main
program _nwreach_main
	// `vars(string)' removed - it was accepted by syntax but never
	// referenced anywhere in this file's body (a fully dead, undocumented
	// no-op).
	syntax [anything(name=reachnet)], [ name(string) GENerate(name) xvars sym nwreplace REPlace force]
	// generate(stub): stub_ancestors and stub_descendants; checked before anything is made
	if "`generate'" != "" {
		foreach __v in `generate'_ancestors `generate'_descendants {
			capture confirm name `__v'
			if _rc | strlen("`__v'") > 32 {
				di "{err}{p 0 0 2}{bf:`__v'} is not a valid variable name; choose a shorter {bf:generate()}.{p_end}"
				exit 198
			}
			capture confirm variable `__v', exact
			if !_rc & "`replace'" == "" {
				di "{err}{p 0 0 2}Variable {bf:`__v'} already exists. Specify option {bf:replace} to overwrite it, or choose another name.{p_end}"
				exit 110
			}
		}
	}
	if "`replace'" != "" {
		local nwreplace nwreplace
	}
	_nwsyntax `reachnet', name(reachnet)
	_nwmissnote `reachnet'
	_nwvaluednote `reachnet'
	if r(shown) == 1 {
		noi di `"`r(msg)'"'
	}
	unw_defs
	_nwdenseguard, command(nwreach) nodes(`nodes') copies(2) alternative(Reachability between all pairs of nodes is an n x n matrix. Use nwcomponents for connectedness (undirected networks), nwpath for one pair, or a part of the network (nwsubset).) `force'

	if "`name'" == "" {
		local name "`nwgen_reach'"
		if "`nwreplace'" == "" {
			_nwdefaultname `name'
			local name "`__freename'"
		}
	}

	// BUGFIX: this used to unconditionally `capture nwdrop `name'' with
	// no existence check and no way to opt out at all - a real,
	// undocumented data-loss risk (any pre-existing network happening to
	// share this command's target name, default `_reach' or whatever
	// name() specifies, was silently destroyed with zero warning).
	// Unlike this, every sibling command in the group (nwgeodesic/
	// nwpath/nwbridges) requires `nwreplace' before overwriting an
	// existing target name - now matches that convention.
	_nwtargetcheck `name', source(`reachnet') given(0)
	_nwexists `name'
	if `__nwexists' & "`nwreplace'" == "" {
		di "{err}{p 0 0 2}Network {bf:`name'} already exists; specify option {bf:replace} or a different {bf:name()}.{p_end}"
		exit 483
	}
	if `__nwexists' {
		nwdrop `name'
	}
	qui nwgeodesic `reachnet', name(`name') binary `sym' unconnected(`missing2') nwreplace
	_nwsyntax `name'
	mata: nw_reach_inplace(`netobj', `missing2')
	mata: `netobj'->set_valued(0)
	
	if "`xvars'" != "" {
		nwload `name', keepuser
	}
	if "`generate'" != "" {
		_nwsyntax `name'
		_nwsyncrows `name'
		if _N < `nodes' qui set obs `nodes'
		foreach __v in ancestors descendants {
			capture drop `generate'_`__v'
			qui gen long `generate'_`__v' = .
		}
		tempname __R
		nwtomata `name', mat(`__R')
		mata: nw_reach_counts(`__R', ("`generate'_ancestors", "`generate'_descendants"))
		mata: mata drop `__R'
	}
	mata: st_rclear()
end

capture mata: mata drop nw_reach_counts()
mata:
// number of other nodes that reach a node (column of the reachability matrix) and that it reaches (row)
void nw_reach_counts(real matrix R, string rowvector vars)
{
	real matrix A

	A = (R :== 1)
	_diag(A, 0)
	st_store((1::rows(A)), vars, (colsum(A)', rowsum(A)))
}
end
