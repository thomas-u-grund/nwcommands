
capture program drop nwlambda
program nwlambda, rclass
	version 12
	syntax [anything(name=netname)] [, SYMmetrize name(string) xvars replace force]

	_nwsyntax `netname'
	_nwmissnote `netname'
	_nwsymguard `netname', cmd(nwlambda) `symmetrize'
	if `"`r(msg)'"' != "" {
		di `"`r(msg)'"'
	}
	_nwvaluednote `netname'
	if r(shown) == 1 di `"`r(msg)'"'
	_nwdenseguard, command(nwlambda) nodes(`nodes') copies(2) alternative(Lambda (the number of edge-disjoint paths) is computed for every pair of nodes and stored as an n x n network. Use nwbridges for the weakest ties or a part of the network (nwsubset).) `force'

	// a name the user gives is never changed; the default name gives way to a free one
	local __given = ("`name'" != "")
	if "`name'" == "" {
		local name "lambda"
	}
	// replace, when given, reuses the exact requested name (drop then
	// recreate) rather than silently auto-incrementing to a different one
	// - matches nwsimindex.ado's own identical convention exactly (this
	// command is the same shape: compute an n x n matrix, save it as a
	// new valued network).
	// the input cannot receive the result: it would be dropped before or while the result is formed
	_nwtargetcheck `name', source(`netname') given(0)
	local __replacing 0
	nwvalidate `name'
	if "`r(exists)'" == "true" {
		local __replacing = ("`replace'" != "")
		if "`replace'" == "" & `__given' {
			di "{err}{p 0 0 2}Network {bf:`name'} already exists. Specify option {bf:replace} to overwrite it, or choose another name.{p_end}"
			exit 483
		}
		if "`replace'" == "" {
			di "{txt}{p 0 0 2}Warning! Switched to netname {res}`r(validname)'{txt} because {res}`name'{txt} already in use.{p_end}"
			local name = r(validname)
		}
	}

	tempname __nw_lam
	mata: `__nw_lam' = `netobj'->calculate_lambda()

	// node names go to nwset in a Mata variable (a long Stata option string gets blanks inserted, see GOTCHA.md)
	tempname __nw_names
	mata: `__nw_names' = `netobj'->get_nodenames()
	// The old network under replace is dropped only here, after everything has been read from the source: a drop moves
	// the stored networks, so that netobj would point to another network (and a failed computation keeps the old one).
	if `__replacing' capture nwdrop `name'
	nwset, mat(`__nw_lam') name(`name') undirected nodenames(`__nw_names')
	mata: mata drop `__nw_lam' `__nw_names'

	_nwsyntax `name'
	mata: `netobj'->set_valued(1)

	return scalar nodes = `nodes'
	return local netname "`name'"

	di "{hline 40}"
	di "{txt}  Edge (line) connectivity network: {res}`name'"
	di "{txt}  Nodes: {res}`nodes'"
	di "{hline 40}"

	if "`xvars'" != "" {
		nwload `name', keepuser
	}
end
