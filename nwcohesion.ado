
capture program drop nwcohesion
program nwcohesion
	// r(varnames) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwcohesion_main `0'
	_nwnodestats `=_rc' "`__nwtop'" nostats
end

capture program drop _nwcohesion_main
program _nwcohesion_main, rclass
	version 12
	syntax [anything(name=netname)][, SYMmetrize GENerate(string) replace silent force]
	set more off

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
		_nwsymguard `netname_temp', cmd(nwcohesion) `symmetrize' `__vnquiet'
		if `"`r(msg)'"' != "" {
			noi di `"`r(msg)'"'
		}
		_nwtimeguard, command(nwcohesion) nodes(`nodes') model(power) base(27) exponent(2.1) alternative(The cohesion hierarchy needs a vertex-connectivity search at every level. Use nwcomponents or nwkcore for a network of this size, or look at a part of the network (nwsubset).) `force'

		if "`generate'" == "" {
			noi di "{err}option {bf:generate()} required."
			exit 198
		}
		local netgenerate "`generate'"

		capture confirm variable `netgenerate'`i', exact
		if _rc == 0 & "`replace'" == "" {
			noi di "{err}Variable {bf:`netgenerate'`i'} already exists; specify {bf:replace}"
			exit 110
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

		tempname __nw_hier __nw_cohnum
		mata: `__nw_hier' = `netobj'->calculate_cohesion_hierarchy()
		mata: st_numscalar("nw_nblocks", rows(`__nw_hier'))
		mata: st_matrix("nw_cohesionmatrix", `__nw_hier'[.,2..cols(`__nw_hier')])
		mata: st_matrix("nw_cohesionlevels", `__nw_hier'[.,1])
		mata: `__nw_cohnum' = colmax(`__nw_hier'[.,2..cols(`__nw_hier')] :* `__nw_hier'[.,1])'

		capture confirm new variable `netgenerate'`i'
		if _rc capture drop `netgenerate'`i'
		gen `netgenerate'`i' = .
		mata: st_store((1::`nodes'), "`netgenerate'`i'", `__nw_cohnum')
		mata: mata drop `__nw_hier' `__nw_cohnum'

		return scalar blocks = nw_nblocks
		return matrix cohesion_matrix = nw_cohesionmatrix
		return matrix cohesion_levels = nw_cohesionlevels
		local lblocks = nw_nblocks

		// see nwbrokerage.ado's own header comment: the "already exists"
		// probe above leaves _rc stale even after a fully successful
		// run - reset explicitly and silently.
		capture confirm variable `netgenerate'`i', exact

		if "`silent'" == "" {
			noi di "{hline 40}"
			noi di "{txt}  Network name: {res}`netname_temp'"
			noi di "{txt}  Cohesive blocks found: {res}`lblocks'"
			noi sum `netgenerate'`i'
			noi di " "
		}
		local i = `=`i' + 1'
	}
end
