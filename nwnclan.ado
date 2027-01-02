
capture program drop nwnclan
program nwnclan
	// r(varnames) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwnclan_main `0'
	_nwnodestats `=_rc' "`__nwtop'" nostats
end

capture program drop _nwnclan_main
program _nwnclan_main, rclass
	// temporary names: no scalar or matrix is left behind
	tempname __nw_maxnwnclan __nw_nclanmatrix __nw_nnclan __nw_nnwnclan __nw_tabnwnclan
	version 12
	syntax [anything(name=netname)][, SYMmetrize n(int 2) GENerate(string) replace minsize(int 3) MAXcliques(real 1000000) COUNTonly NOMatrix MAXTime(real 60) silent]
	set more off

	if `n' < 2 {
		di "{err}n() must be at least 2; n(1) is exactly a clique - use {help nwclique} for that case."
		exit 198
	}

	if `minsize' < 1 {
		di "{err}minsize() must be a positive integer."
		exit 198
	}
	if `maxcliques' < 1 {
		di "{err}maxcliques() must be a positive number."
		exit 198
	}
	if `maxtime' <= 0 {
		di "{err}maxtime() must be a positive number."
		exit 198
	}

	_nwsyntax `netname', max(9999)

	if `networks' > 1 {
		local i = 1
	}

	local __vnquiet = cond(c(noisily) == 0 | "`silent'" != "", "quiet", "")
	local __vndone 0
	local __mnq = cond(c(noisily) == 0 | "`silent'" != "", "quiet", "")
	qui foreach netname_temp in `netname' {
		_nwsyntax `netname_temp'
		noisily _nwmissnote `netname_temp', `__mnq'
		if `__vndone' == 0 {
			_nwvaluednote `netname_temp', `__vnquiet'
			if r(shown) == 1 {
				noi di `"`r(msg)'"'
				local __vndone 1
			}
		}
		_nwsymguard `netname_temp', cmd(nwnclan) `symmetrize' `__vnquiet'
		if `"`r(msg)'"' != "" {
			noi di `"`r(msg)'"'
		}

		if "`generate'" == "" & "`countonly'" == "" {
			noi di "{err}option {bf:generate()} required (or {bf:countonly})."
			exit 198
		}
		local netgenerate "`generate'"

		if "`netgenerate'" != "" {
			capture confirm variable `netgenerate'`i', exact
			if _rc == 0 & "`replace'" == "" {
				noi di "{err}Variable {bf:`netgenerate'`i'} already exists; specify {bf:replace}"
				exit 110
			}
		}

		mata: st_rclear()
		qui if _N < `nodes' {
			set obs `nodes'
		}
		// align row i of the data set with node i of this network before the
		// positional st_store() below (a data set that was sorted or reordered, or
		// synced to another network such as a two-mode projection, would otherwise
		// receive the values on the wrong rows)
		_nwsyncrows `netname_temp'
		mata: st_rclear()
		_nwsyntax `netname_temp'

		tempname __nw_nclan __nw_sizes __nw_nclannum
		mata: nwg_enum_reset(`maxcliques', `=("`countonly'" != "")', `maxtime', `=("`nomatrix'" != "")')
		mata: `__nw_nclan' = `netobj'->calculate_nclan_filtered(`n', `minsize')
		mata: nwg_enum_summary(`__nw_nclan')
		if "`countonly'" != "" {
			mata: st_numscalar("`__nw_nnwnclan'", nwg_enum_count)
			mata: st_numscalar("`__nw_maxnwnclan'", nwg_enum_max)
			mata: st_matrix("`__nw_tabnwnclan'", nwg_enum_hist)
			mata: mata drop `__nw_nclan'
			mata: nwg_enum_reset(., .)
			return scalar nclans = `__nw_nnwnclan'
			return scalar maxsize = `__nw_maxnwnclan'
			matrix colnames `__nw_tabnwnclan' = size count
			return matrix size_table = `__nw_tabnwnclan'
			local lcount = `__nw_nnwnclan'
			if "`silent'" == "" {
				noi di "{hline 40}"
				noi di "{txt}  Network name: {res}`netname_temp'"
				noi di "{txt}  Maximal `n'-clans (size >= `minsize'): {res}`lcount'"
				noi di " "
			}
			local i = `=`i' + 1'
			continue
		}
		if "`nomatrix'" != "" {
			// no sets-by-nodes matrix (it needs memory for sets x nodes numbers): the per-node
			// variable and the counts only
			mata: st_numscalar("`__nw_nnwnclan'", nwg_enum_count)
			mata: st_numscalar("`__nw_maxnwnclan'", nwg_enum_max)
			mata: st_matrix("`__nw_tabnwnclan'", nwg_enum_hist)
			capture confirm new variable `netgenerate'`i'
			if _rc capture drop `netgenerate'`i'
			gen `netgenerate'`i' = .
			mata: st_store((1::`nodes'), "`netgenerate'`i'", nwg_enum_nodevar)
			mata: mata drop `__nw_nclan'
			mata: nwg_enum_reset(., .)
			return scalar nclans = `__nw_nnwnclan'
			return scalar maxsize = `__nw_maxnwnclan'
			matrix colnames `__nw_tabnwnclan' = size count
			return matrix size_table = `__nw_tabnwnclan'
			local lcount = `__nw_nnwnclan'
			capture confirm variable `netgenerate'`i', exact
			if "`silent'" == "" {
				noi di "{hline 40}"
				noi di "{txt}  Network name: {res}`netname_temp'"
				noi di "{txt}  Maximal sets (size >= `minsize'): {res}`lcount'"
				noi sum `netgenerate'`i'
				noi di " "
			}
			local i = `=`i' + 1'
			continue
		}
		mata: nwg_enum_reset(., .)
		mata: `__nw_sizes' = rowsum(`__nw_nclan')
		mata: st_numscalar("`__nw_nnclan'", rows(`__nw_nclan'))
		mata: st_matrix("`__nw_nclanmatrix'", (rows(`__nw_nclan') > 0 ? `__nw_nclan' : J(1, `nodes', 0)))
		mata: `__nw_nclannum' = (rows(`__nw_nclan') > 0 ? editvalue(colmax(`__nw_nclan' :* `__nw_sizes')', 0, .) : J(`nodes', 1, .))

		capture confirm new variable `netgenerate'`i'
		if _rc capture drop `netgenerate'`i'
		gen `netgenerate'`i' = .
		mata: st_store((1::`nodes'), "`netgenerate'`i'", `__nw_nclannum')
		mata: mata drop `__nw_nclan' `__nw_sizes' `__nw_nclannum'

		return scalar nclans = `__nw_nnclan'
		return matrix nclan_matrix = `__nw_nclanmatrix'
		local lnclan = `__nw_nnclan'

		// see nwbrokerage.ado's own header comment: the "already
		// exists" probe above leaves _rc stale even after a fully
		// successful run - reset explicitly and silently.
		capture confirm variable `netgenerate'`i', exact

		if "`silent'" == "" {
			noi di "{hline 40}"
			noi di "{txt}  Network name: {res}`netname_temp'"
			noi di "{txt}  Maximal `n'-clans (size >= `minsize'): {res}`lnclan'"
			noi sum `netgenerate'`i'
			noi di " "
		}
		local i = `=`i' + 1'
	}
end
