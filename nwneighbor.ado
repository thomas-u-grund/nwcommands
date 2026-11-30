
capture program drop nwneighbor
program nwneighbor
	syntax [anything(name=netname)], ego(string) [ mode(string) generate(string) replace SUBnet(string) subreplace name(string)]
	if `"`name'"' != "" {
		if `"`subnet'"' != "" & `"`subnet'"' != `"`name'"' {
			di "{err}{p 0 0 2}Specify {bf:name()} or {bf:subnet()}, not both ({bf:subnet()} is the older spelling of {bf:name()}).{p_end}"
			exit 198
		}
		local subnet `"`name'"'
	}
	if "`replace'" != "" local subreplace "subreplace"
	_nwsyntax `netname', max(1)
	_nwmissnote `netname'
	_nwvaluednote `netname'
	if r(shown) == 1 {
		noi di `"`r(msg)'"'
	}
	_nwdatasync `netname'
	nwname `netname'

	capture confirm variable `generate', exact
	if _rc == 0 & "`replace'" == "" & "`generate'" != "" {
		di "{err}Variable {bf:`generate'} already exists; use {bf:replace}"
		exit 110
	}
	qui nwnode `netname', ego(`ego')
	local egoid `r(nodeid)'
	local ego `r(nodename)'
	if `egoid' == -1 {
		di "{err}Node {bf:`ego'} does not exist in network {bf:`netname'}"
		exit 485
	}

	if "`mode'" == "" {
		local mode = "outgoing"
	}

	_opts_oneof "incoming outgoing either" "mode" "`mode'" 6556
	
	// Sparse-accessor rewrite: the prior dense-matrix "incoming" line had a
	// stray unbalanced paren (a genuine, latent syntax-error bug - that
	// mode could never have actually run). neighbors()/neighbors_in() are
	// the same sparse CSR/CSC accessors already used by calculate_kcore()
	// etc.; nzmask's own !=0 & !=. edge convention (build_sparse_index())
	// matches the dense comparison this replaces exactly, so results are
	// identical, not just equivalent.
	if "`mode'" == "outgoing" {
		mata: __nwneighbor_nb = `netobj'->neighbors(`egoid')
	}
	if "`mode'" == "incoming" {
		mata: __nwneighbor_nb = `netobj'->neighbors_in(`egoid')
	}
	if "`mode'" == "either"{
		mata: __nwneighbor_nb = uniqrows(`netobj'->neighbors(`egoid') \ `netobj'->neighbors_in(`egoid'))
	}
	mata: __nwneighbor_select = J(1, `nodes', 0)
	mata: __nwneighbor_select[__nwneighbor_nb'] = J(1, rows(__nwneighbor_nb), 1)
	mata: __nwneighbor_neighbors = select((`netobj'->get_nodenames() \ strofreal(1::`netobj'->get_nodes())'), __nwneighbor_select)
	mata: mata drop __nwneighbor_nb

	// subnet(): induced ego-network extraction (ego + its own neighbors,
	// and the ties among them) as a genuine new named network - built on
	// NWdef::copy_subgraph_into() (unw_core.do), the same
	// extract_subgraph() construction nwcohesion's own Moody-White
	// hierarchy already uses internally, here made user-visible for the
	// first time (that pointer was previously only ever used for a
	// throwaway, never-registered internal recursion step). Deliberately
	// placed HERE, before the r()-posting section below - `nwvalidate'/
	// `nwdrop'/`_nwsyntax' each set their OWN r() results as an
	// unavoidable side effect of running, which would otherwise silently
	// clobber nwneighbor's own r(egoid)/r(num_neighbors)/r(neighbors)/
	// r(oneneighbor) before the caller ever sees them (confirmed
	// directly: an earlier version of this block ran AFTER that section
	// and a caller's own `r(num_neighbors)' read back whatever `_nwsyntax'
	// itself had most recently set instead). `keep_nodes()' (called
	// inside `copy_subgraph_into()') takes a 0/1 INDICATOR vector aligned
	// to every node, not a list of node indices - confirmed directly from
	// its own real source (`if (cols(k) == cols(nodes))', silently a
	// no-op otherwise - an earlier version passed a short index list here
	// and the subnet silently came back as a full, unpruned copy of the
	// original network instead of erroring). `_select' (already built
	// above, marking neighbors) already has exactly this shape - COPIED
	// (not mutated in place: `_select' is also read later for
	// `generate()''s own neighbor-only variable, and must not silently
	// gain ego's own position too) with ego's own position added in.
	if "`subnet'" != "" {
		_nwtargetcheck `subnet', source(`netname') given(0)
		local __nwneighbor_origname `netname'
		mata: __nwneighbor_sel = __nwneighbor_select
		mata: __nwneighbor_sel[`egoid'] = 1
		nwvalidate `subnet'
		if "`r(exists)'" == "true" {
			if "`subreplace'" == "" {
				di "{err}{p 0 0 2}Network {bf:`subnet'} already exists. Specify option {bf:replace} to overwrite it, or choose another name.{p_end}"
				capture mata: mata drop __nwneighbor_neighbors
				exit 483
			}
			_nwdropexact `subnet'
			// the drop moves the stored networks: netobj has to be looked up again
			_nwsyntax `__nwneighbor_origname', max(1)
		}
		// `_nwsyntax' sets `netname' itself too, via its own `c_local
		// netname' (_nwsyntax.ado) - a real, easy-to-miss side effect
		// (confirmed directly: an earlier version restored via `_nwsyntax
		// `netname'' AFTER calling `_nwsyntax `subnet'', but by then
		// `netname' had ALREADY been silently overwritten to `subnet''s
		// own value by that same call, so the "restore" call actually
		// re-ran `_nwsyntax `subnet'' a second time instead of restoring
		// anything - every remaining line in this program, including the
		// display header, silently kept operating on the new subnet
		// network). Fixed by saving the original name into its own local
		// FIRST, never relying on `netname' surviving the subnet call.
		tempname __nwneighbor_src
		mata: `__nwneighbor_src' = `netobj'
		mata: __nw.nws.add("`subnet'")
		_nwsyntax `subnet'
		mata: `__nwneighbor_src'->copy_subgraph_into(`netobj', __nwneighbor_sel)
		mata: `netobj'->set_name("`subnet'")
		mata: mata drop `__nwneighbor_src' __nwneighbor_sel
		local __nwneighbor_subnetmsg "Induced subgraph saved as network `subnet'"
		_nwsyntax `__nwneighbor_origname', max(1)
	}

	capture confirm variable `generate', exact
	if (_rc != 0 | "`replace'" != "") & "`generate'" != "" {
		capture confirm new variable `generate'
		if _rc capture drop `generate'
		qui gen `generate' =.
		mata: st_store((1::`nodes'), "`generate'", __nwneighbor_select')
	}
	mata: st_rclear()
	capture mata: st_global("r(ego)", "`ego'")
	capture mata: st_numscalar("r(egoid)", `egoid')
	// BUGFIX: was `jumble(neighbors)[1]' - `neighbors' is a 2-row
	// (name-row, id-row) x N-col matrix; `jumble()' shuffles MATRIX
	// ROWS, not columns, so on a matrix with more than one neighbor this
	// only ever randomized whether the name-row or the id-row came
	// first, then linear-indexed (column-major) to whatever landed in
	// position (1,1) - i.e., always "the first neighbor", and a coin
	// flip on whether that returned its name or its numeric id. It
	// happened to look like it worked for exactly one neighbor (name and
	// id both describe "the only neighbor"), but never actually selected
	// AMONG multiple neighbors at all. Fixed to genuinely pick a random
	// COLUMN (one whole neighbor, name+id together), then take that
	// neighbor's own name (row 1).
	mata: st_numscalar("__nwneighbor_n", cols(__nwneighbor_neighbors))
	if `=__nwneighbor_n' > 0 {
		// the draw leaves the random-number stream of the session where it was
		local __rngstate = c(rngstate)
		capture mata: st_global("r(oneneighbor)", __nwneighbor_neighbors[1, runiformint(1,1,1,`=__nwneighbor_n')])
		set rngstate `__rngstate'
	}
	else {
		mata: st_global("r(oneneighbor)", "")
	}
	mata: st_numscalar("r(num_neighbors)", cols(__nwneighbor_neighbors))
	scalar drop __nwneighbor_n

	di ""
	di "{hline 40}"
	di "{txt}  Network: {res}`netname'"
	di "{hline 40}"
	di "{txt}    Ego        :   {res}`ego' (`r(egoid)')"
	di "{txt}    Neighbors  : {res}" _continue
	di ""
	mata: __nwneighbor_neighbors'
	mata: st_matrix("r(neighbors)", strtoreal(__nwneighbor_neighbors'[.,2]))
	di ""
	di "{hline 40}"
	if `"`__nwneighbor_subnetmsg'"' != "" {
		di "{txt}    `__nwneighbor_subnetmsg'"
		di "{hline 40}"
	}

	capture mata: mata drop __nwneighbor_neighbors
	capture mata: mata drop __nwneighbor_*
	capture confirm number 0
end

