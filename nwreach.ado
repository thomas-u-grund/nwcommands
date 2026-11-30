capture program drop nwreach
program nwreach
	// `vars(string)' removed - it was accepted by syntax but never
	// referenced anywhere in this file's body (a fully dead, undocumented
	// no-op).
	syntax [anything(name=reachnet)], [ name(string) xvars sym nwreplace REPlace force]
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
	mata: st_rclear()
end
