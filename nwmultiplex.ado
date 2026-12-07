*! Date        : 7dec2026
*! Version     : 1.0
*! Author      : Thomas Grund, RWTH Aachen University
*! Email       : thomas.u.grund@gmail.com

capture program drop nwmultiplex
program nwmultiplex, rclass
	version 17
	_nwlibcheck
	syntax anything(name=args) [, Name(string) GENerate(string) MODE(string) RULE(string) ATleast(string) BINary REPlace force]

	gettoken sub netlist : args
	local sub = lower("`sub'")
	_opts_oneof "overlap correlate degree neighbors flatten" "subcommand" "`sub'" 198
	local netlist = strtrim("`netlist'")
	if "`netlist'" == "" {
		di as err "{p 0 0 2}nwmultiplex `sub' needs a list of at least two networks (the layers).{p_end}"
		exit 198
	}

	// atleast(): an integer of at least 1 (the upper bound, the number of layers, is checked once the layers are known)
	if "`atleast'" == "" local atleast 0
	else {
		capture confirm integer number `atleast'
		if _rc | real("`atleast'") < 1 {
			di as err "{p 0 0 2}{bf:atleast()} must be an integer between 1 and the number of layers.{p_end}"
			exit 198
		}
		local atleast = real("`atleast'")
	}

	// options that belong to one subcommand only
	if "`name'`rule'" != "" | `atleast' != 0 {
		if "`sub'" != "flatten" {
			di as err "{p 0 0 2}options {bf:name()}, {bf:rule()} and {bf:atleast()} belong to {bf:nwmultiplex flatten}.{p_end}"
			exit 198
		}
	}
	if "`generate'`mode'" != "" & !inlist("`sub'", "degree", "neighbors") {
		di as err "{p 0 0 2}options {bf:generate()} and {bf:mode()} belong to {bf:nwmultiplex degree} and {bf:nwmultiplex neighbors}.{p_end}"
		exit 198
	}
	if "`binary'" != "" & !inlist("`sub'", "overlap", "correlate", "flatten") {
		di as err "{p 0 0 2}option {bf:binary} has no meaning for {bf:nwmultiplex `sub'}: this measure is binary.{p_end}"
		exit 198
	}
	if "`replace'" != "" & !inlist("`sub'", "degree", "neighbors", "flatten") {
		di as err "{p 0 0 2}option {bf:replace} has no meaning for {bf:nwmultiplex `sub'}.{p_end}"
		exit 198
	}
	if "`mode'" == "" local mode "all"
	local mode = lower("`mode'")
	_opts_oneof "all out in" "mode" "`mode'" 6556
	if "`sub'" == "flatten" {
		if "`rule'" == "" local rule "union"
		local rule = lower("`rule'")
		_opts_oneof "union intersection count sum" "rule" "`rule'" 6556
		if `atleast' != 0 & "`rule'" != "union" {
			di as err "{p 0 0 2}{bf:atleast()} replaces the rule: do not combine it with {bf:rule()} (other than the default).{p_end}"
			exit 198
		}
		if "`name'" == "" {
			di as err "{p 0 0 2}{bf:nwmultiplex flatten} needs {bf:name()}.{p_end}"
			exit 198
		}
	}
	if inlist("`sub'", "degree", "neighbors") & "`generate'" == "" {
		di as err "{p 0 0 2}{bf:nwmultiplex `sub'} needs {bf:generate()} (the stem of the new variables).{p_end}"
		exit 198
	}

	// ---- the layer set
	nwunab netlist : `netlist', min(2)
	local K : word count `netlist'
	capture mata: mata drop __nwmx_*
	local first : word 1 of `netlist'
	_nwsyntax `first', max(1)
	_nwdenseguard, command(nwmultiplex) nodes(`nodes') copies(`=4 * `K' + 8') alternative(Work with a part of the layers or nodes (nwkeepnodes, nwsubset).) `force'
	local anyvalued 0
	local d0 ""
	local t0 ""
	forvalues i = 1/`K' {
		local net : word `i' of `netlist'
		_nwsyntax `net', max(1)
		if `i' == 1 {
			local d0 "`directed'"
			local t0 "`is2mode'"
		}
		else {
			if "`directed'" != "`d0'" {
				di as err "{p 0 0 2}{bf:`net'} and {bf:`first'} differ in direction; the layers must be all directed or all undirected.{p_end}"
				exit 198
			}
			if "`is2mode'" != "`t0'" {
				di as err "{p 0 0 2}{bf:`net'} and {bf:`first'} differ in kind; the layers must be all one-mode or all two-mode.{p_end}"
				exit 198
			}
		}
		if "`valued'" == "true" local anyvalued 1
		if inlist("`sub'", "degree", "neighbors") {
			_nw2guard `net', cmd(nwmultiplex `sub')
		}
		quietly _nwmissnote `net', other
		qui nwtomata `net', mat(__nwmx_V`i')
		mata: __nwmx_V`i' = editmissing(__nwmx_V`i', 0)
		mata: st_local("__r`i'", strofreal(rows(__nwmx_V`i')))
		mata: st_local("__c`i'", strofreal(cols(__nwmx_V`i')))
		if `__r`i'' != `__r1' | `__c`i'' != `__c1' {
			di as err "{p 0 0 2}{bf:`net'} has `__r`i'' x `__c`i'' nodes, {bf:`first'} has `__r1' x `__c1'; the layers must have the same nodes.{p_end}"
			capture mata: mata drop __nwmx_*
			exit 198
		}
		if "`is2mode'" == "true" {
			mata: __nwmx_m`i' = strtoreal(vec(`netobj'->get_modes()))
			if `i' > 1 {
				mata: st_local("__same", strofreal(all(__nwmx_m`i' :== __nwmx_m1)))
				if `__same' == 0 {
					di as err "{p 0 0 2}the two modes of {bf:`net'} differ from those of {bf:`first'}.{p_end}"
					capture mata: mata drop __nwmx_*
					exit 198
				}
			}
		}
		mata: __nwmx_B`i' = (__nwmx_V`i' :!= 0)
	}
	local N = `__r1'
	local directedlayers = ("`d0'" == "true")
	local twomode = ("`t0'" == "true")

	// the names of the nodes agree?
	_nwsyntax `first', max(1)
	mata: __nwmx_nn1 = `netobj'->get_nodenames()
	local namediff 0
	forvalues i = 2/`K' {
		local net : word `i' of `netlist'
		_nwsyntax `net', max(1)
		mata: st_local("__same", strofreal(cols(__nwmx_nn1) == cols(`netobj'->get_nodenames()) ? all(__nwmx_nn1 :== `netobj'->get_nodenames()) : 0))
		if `__same' == 0 local namediff 1
	}
	if `namediff' {
		di "{txt}{p 4 4 2}(note: the node names of the layers differ; nodes are matched by position){p_end}"
	}

	// the dyads that count: undirected pairs once, directed ordered pairs, two-mode cells between the modes
	if `twomode' {
		mata: __nwmx_W = ((__nwmx_m1 * J(1, `N', 1)) :!= (J(`N', 1, 1) * __nwmx_m1'))
		mata: __nwmx_W = uppertriangle(__nwmx_W, 0)
	}
	else {
		mata: __nwmx_W = J(`N', `N', 1) - I(`N')
		if !`directedlayers' mata: __nwmx_W = uppertriangle(__nwmx_W, 0)
	}
	mata: __nwmx_W = __nwmx_W :* 1
	mata: st_numscalar("__nwmx_D", sum(__nwmx_W))

	// the number of layers in which a pair is tied
	mata: __nwmx_C = J(rows(__nwmx_B1), cols(__nwmx_B1), 0)
	forvalues i = 1/`K' {
		mata: __nwmx_C = __nwmx_C + __nwmx_B`i'
	}

	if inlist("`sub'", "overlap", "degree", "neighbors") & `anyvalued' {
		di "{txt}(note: tie values are ignored; this measure is binary)"
	}
	local layers "`netlist'"

	if "`sub'" == "overlap" {
		tempname Cm Jm Mm Em
		matrix `Cm' = J(`K', `K', .)
		matrix `Jm' = J(`K', `K', .)
		matrix `Mm' = J(`K', `K', .)
		matrix `Em' = J(1, `K', .)
		local D = scalar(__nwmx_D)
		forvalues i = 1/`K' {
			mata: st_numscalar("__nwmx_n`i'", sum(__nwmx_B`i' :* __nwmx_W))
			matrix `Em'[1, `i'] = scalar(__nwmx_n`i')
		}
		forvalues i = 1/`K' {
			forvalues j = `i'/`K' {
				if `i' == `j' local c = scalar(__nwmx_n`i')
				else {
					mata: st_numscalar("__nwmx_c", sum(__nwmx_B`i' :* __nwmx_B`j' :* __nwmx_W))
					local c = scalar(__nwmx_c)
				}
				local u = scalar(__nwmx_n`i') + scalar(__nwmx_n`j') - `c'
				matrix `Cm'[`i', `j'] = `c'
				matrix `Cm'[`j', `i'] = `c'
				if `u' > 0 {
					matrix `Jm'[`i', `j'] = `c' / `u'
					matrix `Jm'[`j', `i'] = `c' / `u'
				}
				if `D' > 0 {
					matrix `Mm'[`i', `j'] = (`D' - `u' + `c') / `D'
					matrix `Mm'[`j', `i'] = (`D' - `u' + `c') / `D'
				}
			}
		}
		mata: st_numscalar("__nwmx_u", sum((__nwmx_C :>= 1) :* __nwmx_W))
		mata: st_numscalar("__nwmx_x", sum((__nwmx_C :== `K') :* __nwmx_W))
		matrix rownames `Cm' = `layers'
		matrix colnames `Cm' = `layers'
		matrix rownames `Jm' = `layers'
		matrix colnames `Jm' = `layers'
		matrix rownames `Mm' = `layers'
		matrix colnames `Mm' = `layers'
		matrix colnames `Em' = `layers'
		di
		di "{txt}  Layers: {res}`layers'"
		di "{txt}  Ties in the union of the layers: {res}" scalar(__nwmx_u) "{txt}   in all layers: {res}" scalar(__nwmx_x)
		di
		di "{txt}  Ties in layer (diagonal) and in both layers (off-diagonal)"
		matlist `Cm', format(%9.0g) lines(none)
		di
		di "{txt}  Jaccard index of the tie sets"
		matlist `Jm', format(%9.4f) lines(none)
		di
		di "{txt}  Simple matching coefficient"
		matlist `Mm', format(%9.4f) lines(none)
		return scalar nlayers = `K'
		return scalar nodes = `N'
		return scalar dyads = `D'
		return scalar union = scalar(__nwmx_u)
		return scalar intersection = scalar(__nwmx_x)
		return local layers "`layers'"
		return local directed = cond(`directedlayers', "true", "false")
		return matrix ties = `Em'
		return matrix common = `Cm'
		return matrix jaccard = `Jm'
		return matrix matching = `Mm'
	}

	if "`sub'" == "correlate" {
		tempname Rm
		matrix `Rm' = J(`K', `K', .)
		local src = cond("`binary'" != "", "B", "V")
		forvalues i = 1/`K' {
			mata: __nwmx_x`i' = select(vec(__nwmx_`src'`i'), vec(__nwmx_W) :== 1)
		}
		forvalues i = 1/`K' {
			forvalues j = `i'/`K' {
				// no pairs of nodes (a single node) or a layer with one value only: no correlation
				mata: st_numscalar("__nwmx_c", (rows(__nwmx_x`i') < 2 ? . : ((variance(__nwmx_x`i') == 0 | variance(__nwmx_x`j') == 0) ? . : correlation((__nwmx_x`i', __nwmx_x`j'))[1, 2])))
				matrix `Rm'[`i', `j'] = scalar(__nwmx_c)
				matrix `Rm'[`j', `i'] = scalar(__nwmx_c)
			}
		}
		matrix rownames `Rm' = `layers'
		matrix colnames `Rm' = `layers'
		di
		di "{txt}  Layers: {res}`layers'"
		di "{txt}  Pearson correlation of the " cond("`binary'" != "" | !`anyvalued', "tie indicators", "tie values") " over the dyads"
		matlist `Rm', format(%9.4f) lines(none)
		return scalar nlayers = `K'
		return scalar nodes = `N'
		return scalar dyads = scalar(__nwmx_D)
		return local layers "`layers'"
		return matrix corr = `Rm'
	}

	if inlist("`sub'", "degree", "neighbors") {
		// layer i: Z = the tie indicators the node sends (out), receives (in) or either (all);
		// Y = the degree: number of ties, for mode(all) on a directed layer sent plus received
		forvalues i = 1/`K' {
			mata: __nwmx_Z`i' = __nwmx_B`i' :* (J(`N', `N', 1) - I(`N'))
			if `directedlayers' & "`mode'" == "in" {
				mata: __nwmx_Z`i' = __nwmx_Z`i''
				mata: __nwmx_Y`i' = rowsum(__nwmx_Z`i')
			}
			else if `directedlayers' & "`mode'" == "all" {
				mata: __nwmx_Y`i' = rowsum(__nwmx_Z`i') + colsum(__nwmx_Z`i')'
				mata: __nwmx_Z`i' = ((__nwmx_Z`i' + __nwmx_Z`i'') :> 0)
			}
			else {
				mata: __nwmx_Y`i' = rowsum(__nwmx_Z`i')
			}
		}
		mata: __nwmx_O = J(`N', 1, 0)
		forvalues i = 1/`K' {
			mata: __nwmx_O = __nwmx_O + __nwmx_Y`i'
		}
		local vars ""
		if "`sub'" == "degree" {
			forvalues i = 1/`K' {
				local vars "`vars' `generate'_deg`i'"
			}
			local vars "`vars' `generate'_degall `generate'_part"
			mata: __nwmx_Q = J(`N', 1, 0)
			forvalues i = 1/`K' {
				mata: __nwmx_Q = __nwmx_Q + (__nwmx_Y`i' :/ __nwmx_O):^2
			}
			mata: __nwmx_Q = (`K' / (`K' - 1)) :* (1 :- __nwmx_Q)
		}
		else {
			mata: __nwmx_S = J(`N', `N', 0)
			forvalues i = 1/`K' {
				mata: __nwmx_S = __nwmx_S + __nwmx_Z`i'
			}
			mata: __nwmx_T = rowsum(__nwmx_S :> 0)
			local vars "`generate'_nbrs `generate'_redund"
			forvalues i = 1/`K' {
				local vars "`vars' `generate'_x`i'"
			}
			forvalues i = 1/`K' {
				local vars "`vars' `generate'_rel`i'"
			}
			forvalues i = 1/`K' {
				local vars "`vars' `generate'_xrel`i'"
			}
		}
		foreach v of local vars {
			capture confirm variable `v', exact
			if _rc == 0 & "`replace'" == "" {
				di as err "Variable {bf:`v'} already exists; specify {bf:replace}"
				exit 110
			}
			capture confirm new variable `v'
			if _rc {
				capture drop `v'
			}
			confirm new variable `v'
		}
		qui if _N < `N' {
			set obs `N'
		}
		_nwsyncrows `first'
		if "`sub'" == "degree" {
			forvalues i = 1/`K' {
				qui gen double `generate'_deg`i' = .
				mata: st_store((1::`N'), "`generate'_deg`i'", __nwmx_Y`i')
			}
			qui gen double `generate'_degall = .
			mata: st_store((1::`N'), "`generate'_degall", __nwmx_O)
			qui gen double `generate'_part = .
			mata: st_store((1::`N'), "`generate'_part", __nwmx_Q)
		}
		else {
			qui gen double `generate'_nbrs = .
			mata: st_store((1::`N'), "`generate'_nbrs", __nwmx_T)
			qui gen double `generate'_redund = .
			mata: st_store((1::`N'), "`generate'_redund", editmissing(1 :- __nwmx_T :/ __nwmx_O, 0))
			forvalues i = 1/`K' {
				qui gen double `generate'_x`i' = .
				mata: st_store((1::`N'), "`generate'_x`i'", rowsum(__nwmx_Z`i' :* (__nwmx_S :== 1)))
				qui gen double `generate'_rel`i' = .
				mata: st_store((1::`N'), "`generate'_rel`i'", editmissing(rowsum(__nwmx_Z`i') :/ __nwmx_T, 0))
				qui gen double `generate'_xrel`i' = .
				mata: st_store((1::`N'), "`generate'_xrel`i'", editmissing(rowsum(__nwmx_Z`i' :* (__nwmx_S :== 1)) :/ __nwmx_T, 0))
			}
		}
		di
		di "{txt}  Layers: {res}`layers'{txt}   nodes: {res}`N'" cond(`directedlayers', "{txt}   mode: {res}`mode'", "")
		di "{txt}  Variables created: {res}`vars'"
		return scalar nlayers = `K'
		return scalar nodes = `N'
		return local layers "`layers'"
		return local varlist "`vars'"
		return local mode = cond(`directedlayers', "`mode'", "")
	}

	if "`sub'" == "flatten" {
		if "`rule'" == "union" & `atleast' == 0 local atleast = 1
		if `atleast' != 0 {
			if `atleast' < 1 | `atleast' > `K' {
				di as err "{p 0 0 2}{bf:atleast()} must be between 1 and the number of layers (`K').{p_end}"
				capture mata: mata drop __nwmx_*
				exit 198
			}
		}
		// the result must not be one of the layers
		foreach l of local layers {
			if "`l'" == "`name'" {
				di as err "{p 0 0 2}{bf:name(`name')} is a layer; give the result another name.{p_end}"
				capture mata: mata drop __nwmx_*
				exit 483
			}
		}
		_nwreservedname `name'
		nwvalidate `name'
		local exists = ("`r(exists)'" == "true")
		if `exists' & "`replace'" == "" {
			di as err "{p 0 0 2}Network {bf:`name'} already exists; specify {bf:replace} or a different {bf:name()}.{p_end}"
			capture mata: mata drop __nwmx_*
			exit 483
		}
		if `atleast' != 0 {
			mata: __nwmx_F = (__nwmx_C :>= `atleast') :* 1
			local ruletxt "ties in at least `atleast' of `K' layers"
		}
		else if "`rule'" == "intersection" {
			mata: __nwmx_F = (__nwmx_C :== `K') :* 1
			local ruletxt "ties in all `K' layers"
		}
		else if "`rule'" == "count" {
			mata: __nwmx_F = __nwmx_C
			local ruletxt "number of layers with the tie"
		}
		else {
			local src = cond("`binary'" != "", "B", "V")
			mata: __nwmx_F = J(rows(__nwmx_C), cols(__nwmx_C), 0)
			forvalues i = 1/`K' {
				mata: __nwmx_F = __nwmx_F + __nwmx_`src'`i'
			}
			local ruletxt "sum of the tie values"
			if "`binary'" != "" local ruletxt "sum of the tie indicators"
		}
		_nwsyntax `first', max(1)
		mata: __nwmx_mod = `netobj'->get_modes()
		mata: __nwmx_d1 = `netobj'->get_description_mode1()
		mata: __nwmx_d2 = `netobj'->get_description_mode2()
		if `exists' _nwdropexact `name'
		local dopt = cond(`directedlayers', "directed", "undirected")
		nwset, mat(__nwmx_F) name(`name') `dopt' nodenames(__nwmx_nn1)
		_nwsyntax `name', max(1)
		if `twomode' {
			mata: `netobj'->set_2mode(1)
			mata: `netobj'->set_modes(__nwmx_mod)
			mata: `netobj'->set_description_mode1(__nwmx_d1)
			mata: `netobj'->set_description_mode2(__nwmx_d2)
		}
		if "`rule'" == "count" | "`rule'" == "sum" {
			mata: `netobj'->set_valued(any(__nwmx_F :!= 0 :& __nwmx_F :!= 1))
		}
		mata: st_numscalar("__nwmx_u", sum((__nwmx_F :!= 0) :* __nwmx_W))
		di
		di "{txt}  Layers: {res}`layers'"
		di "{txt}  Flattened network: {res}`name'{txt} (`ruletxt')"
		di "{txt}  Ties: {res}" scalar(__nwmx_u)
		return scalar nlayers = `K'
		return scalar nodes = `N'
		return scalar ties = scalar(__nwmx_u)
		return local layers "`layers'"
		return local netname "`name'"
	}
	capture mata: mata drop __nwmx_*
	capture scalar drop __nwmx_*
end
