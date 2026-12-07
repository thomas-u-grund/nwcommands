*! nwdiffuse: diffusion and contagion on a network: exposure, thresholds, adoption curve, hazard data, simulation (3.28.0)
capture program drop nwdiffuse
program nwdiffuse, rclass
	version 15
	gettoken sub 0 : 0, parse(" ,")
	if !inlist("`sub'", "exposure", "threshold", "curve", "long", "simulate") {
		di "{err}Subcommand {bf:`sub'} not allowed; use {bf:exposure}, {bf:threshold}, {bf:curve}, {bf:long} or {bf:simulate}."
		exit 198
	}
	capture noisily nwdiffuse_`sub' `0'
	local rc = _rc
	return add
	foreach m in __nwdif_toa __nwdif_G __nwdif_C __nwdif_share __nwdif_count __nwdif_x __nwdif_ep __nwdif_curve __nwdif_RS __nwdif_RI __nwdif_RR __nwdif_RF __nwdif_lo __nwdif_hi {
		capture mata: mata drop `m'
	}
	if `rc' exit `rc'
end

// ---------------------------------------------------------------------------------------------
// shared set-up: reads the networks (one, or one per period) into __nwdif_G and the adoption
// times into __nwdif_toa; returns n, t0, t1, T in r()
// ---------------------------------------------------------------------------------------------
capture program drop _nwdiffuse_setup
program _nwdiffuse_setup, rclass
	syntax [anything(name=netlist)] , [TOA(varname numeric) ADOPT(varlist numeric) T0(string) T1(string) ///
		valued incoming self nonet]
	if "`toa'" == "" & "`adopt'" == "" {
		di "{err}Specify {bf:toa()} (time of adoption) or {bf:adopt()} (one 0/1 variable per period)."
		exit 198
	}
	if "`toa'" != "" & "`adopt'" != "" {
		di "{err}Specify {bf:toa()} or {bf:adopt()}, not both."
		exit 198
	}
	local vflag = ("`valued'" != "")
	local oflag = ("`incoming'" == "")
	local sflag = ("`self'" != "")
	local n = _N
	local k = 0
	if "`nonet'" == "" {
		if "`netlist'" == "" {
			_nwsyntax, max(100)
		}
		else _nwsyntax `netlist', max(100)
		local names "`netname'"
		local k : word count `names'
		local first : word 1 of `names'
		_nwsyntax `first', max(1)
		local n = `nodes'
		if _N < `n' {
			di "{err}The data set has `=_N' observations, the network has `n' nodes: observation {it:i} must hold node {it:i}."
			exit 198
		}
	}
	// toa(), adopt() and the kept variables are read by row position: the rows must be in node order, and several
	// networks (one per period) must list the nodes in the same order
	if "`nonet'" == "" _nwrowalign `names'
	// adoption times
	local T0 = .
	if "`t0'" != "" {
		capture confirm integer number `t0'
		if _rc {
			di "{err}t0() must be an integer."
			exit 198
		}
		local T0 = `t0'
	}
	if "`toa'" != "" {
		tempname v
		mata: __nwdif_toa = st_data((1::`n'), "`toa'")
		mata: st_local("bad", strofreal(any(__nwdif_toa :< . :& __nwdif_toa :!= floor(__nwdif_toa))))
		if `bad' {
			di "{err}{bf:`toa'} must hold whole numbers (periods) or missing (never adopts)."
			exit 198
		}
		mata: st_local("tmin", strofreal(min(__nwdif_toa)))
		mata: st_local("tmax", strofreal(max(__nwdif_toa)))
		mata: st_local("nobs", strofreal(sum(__nwdif_toa :< .)))
		if `nobs' == 0 {
			di "{err}Nobody adopts: {bf:`toa'} is missing for all nodes."
			exit 198
		}
		if `T0' >= . local T0 = `tmin'
		local T1 = `tmax'
		if "`t1'" != "" {
			capture confirm integer number `t1'
			if _rc {
				di "{err}t1() must be an integer."
				exit 198
			}
			local T1 = `t1'
		}
		if `tmin' < `T0' | `tmax' > `T1' {
			di "{err}{bf:`toa'} runs from `tmin' to `tmax', outside t0()=`T0' to t1()=`T1'."
			exit 198
		}
	}
	else {
		local T : word count `adopt'
		if `T0' >= . local T0 = 1
		local T1 = `T0' + `T' - 1
		mata: __nwdif_x = st_data((1::`n'), "`adopt'")
		mata: st_local("bad", strofreal(any(__nwdif_x :>= . ) | any(__nwdif_x :!= 0 :& __nwdif_x :!= 1)))
		if `bad' {
			di "{err}The variables in {bf:adopt()} must be 0 or 1 without missing values."
			exit 198
		}
		mata: st_local("bad", strofreal(any(__nwdif_x[., 2::cols(__nwdif_x)] :< __nwdif_x[., 1::(cols(__nwdif_x)-1)])))
		if `bad' {
			di "{err}Adoption cannot be undone: a variable in {bf:adopt()} is 0 after an earlier 1."
			exit 198
		}
		mata: __nwdif_toa = nw_dif_toafromcum(__nwdif_x, `T0')
		mata: st_local("nobs", strofreal(sum(__nwdif_toa :< .)))
		if `nobs' == 0 {
			di "{err}Nobody adopts in the variables of {bf:adopt()}."
			exit 198
		}
	}
	local T = `T1' - `T0' + 1
	if `k' > 0 {
		if `k' != 1 & `k' != `T' {
			di "{err}Give one network, or one network for each of the `T' periods (`k' given)."
			exit 198
		}
		mata: __nwdif_G = J(`n', 0, .)
		local i = 0
		foreach nm of local names {
			local ++i
			_nwsyntax `nm', max(1)
			_nw2guard `nm', cmd(nwdiffuse)
			if `nodes' != `n' {
				di "{err}The networks have different numbers of nodes."
				exit 198
			}
			nwtomatafast `nm'
			mata: __nwdif_G = __nwdif_G, nw_dif_clean(`r(mata)', `n', `vflag', `oflag', `sflag')
			mata: st_local("neg", strofreal(min(__nwdif_G) < 0))
			if `neg' {
				di "{err}Negative tie values are not allowed."
				exit 198
			}
		}
	}
	return scalar n = `n'
	return scalar t0 = `T0'
	return scalar t1 = `T1'
	return scalar T = `T'
	return scalar k = `k'
	return scalar adopters = `nobs'
	mata: __nwdif_C = nw_dif_cum(__nwdif_toa, `T0', `T')
	mata: __nwdif_share = J(0, 0, .)
	mata: __nwdif_count = J(0, 0, .)
end

// the notes that say how the networks were read: direction, tie values, self-loops, missing ties
capture program drop _nwdiffuse_notes
program _nwdiffuse_notes
	syntax [anything(name=netlist)] [, V(integer 0) OUT(integer 1) S(integer 0)]
	// v(2): option valued given with model(sir) or model(sis), which read every tie as 1
	local __optv = cond(`v' == 1, "valued", "")
	local __opti = cond(`out', "", "incoming")
	local __opts = cond(`s', "self", "")
	if "`netlist'" == "" {
		_nwsyntax, max(1000)
	}
	else _nwsyntax `netlist', max(1000)
	local names "`netname'"
	local anydir 0
	local anyval 0
	local anyloop 0
	local nmiss 0
	foreach nm of local names {
		_nwsyntax `nm', max(1)
		if "`directed'" == "true" local anydir 1
		if "`valued'" == "true" local anyval 1
		if "`selfloops'" == "true" {
			tempname __lp
			mata: st_numscalar("`__lp'", sum(`netobj'->edgelist()[., 1] :== `netobj'->edgelist()[., 2]))
			if scalar(`__lp') > 0 local anyloop 1
		}
		_nwmissnote `nm', quiet
		local nmiss = `nmiss' + r(nmissing)
	}
	if `anydir' {
		if "`__opti'" == "" {
			di "{txt}{p 2 2 2}(directed network: the exposure of a node comes from the nodes it sends ties to; option {bf:incoming} uses the nodes it receives ties from){p_end}"
		}
		else {
			di "{txt}{p 2 2 2}(directed network: the exposure of a node comes from the nodes it receives ties from){p_end}"
		}
	}
	else {
		di "{txt}{p 2 2 2}(undirected network){p_end}"
	}
	if `anyval' & "`__optv'" == "" & `v' == 2 {
		di "{txt}{p 2 2 2}(valued network: tie values ignored, every tie counts as 1; {bf:valued} has no effect with sir and sis){p_end}"
	}
	else if `anyval' & "`__optv'" == "" {
		di "{txt}{p 2 2 2}(valued network: tie values ignored, every tie counts as 1; option {bf:valued} weights by the tie values){p_end}"
	}
	if `anyval' & "`__optv'" != "" {
		di "{txt}{p 2 2 2}(valued network: exposure weighted by the tie values){p_end}"
	}
	if `anyloop' & "`__opts'" == "" {
		di "{txt}{p 2 2 2}(self-loops ignored; option {bf:self} counts them){p_end}"
	}
	if `nmiss' > 0 {
		di "{txt}{p 2 2 2}(`nmiss' missing ties treated as 0){p_end}"
	}
end

capture program drop _nwdiffuse_newvars
program _nwdiffuse_newvars
	args stub t0 t1 replace
	forvalues t = `t0'/`t1' {
		if `t' < 0 {
			di "{err}Variable names need non-negative period numbers; recode the periods (see t0())."
			exit 198
		}
		capture confirm variable `stub'`t', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`stub'`t'} already exists; specify {bf:replace}"
			exit 110
		}
		else {
			capture drop `stub'`t'
		}
	}
end

// ---------------------------------------------------------------------------------------------
capture program drop nwdiffuse_exposure
program nwdiffuse_exposure, rclass
	syntax [anything(name=netlist)] , [TOA(varname numeric) ADOPT(varlist numeric) T0(string) T1(string) ///
		GENerate(string) COUnt(string) LAG(integer 0) valued incoming self replace]
	if "`generate'" == "" & "`count'" == "" {
		di "{err}Specify {bf:generate(stub)} for the share of adopting neighbours, {bf:count(stub)} for their number, or both."
		exit 198
	}
	if `lag' < 0 {
		di "{err}lag() must be 0 or larger."
		exit 198
	}
	local so ""
	foreach o in toa adopt t0 t1 {
		if "``o''" != "" local so "`so' `o'(``o'')"
	}
	_nwdiffuse_setup `netlist', `so' `valued' `incoming' `self'
	local n = r(n)
	local t0 = r(t0)
	local t1 = r(t1)
	local T = r(T)
	if r(k) == 0 {
		di "{err}A network is needed."
		exit 198
	}
	foreach stub in `generate' `count' {
		_nwdiffuse_newvars `stub' `t0' `t1' "`replace'"
	}
	mata: nw_dif_expo(__nwdif_G, `n', __nwdif_C, `lag', __nwdif_share, __nwdif_count)
	forvalues j = 1/`T' {
		local t = `t0' + `j' - 1
		if "`generate'" != "" {
			quietly generate double `generate'`t' = .
			mata: st_store((1::`n'), "`generate'`t'", __nwdif_share[., `j'])
			label variable `generate'`t' "Exposure (share of adopting neighbours), period `t'"
		}
		if "`count'" != "" {
			quietly generate double `count'`t' = .
			mata: st_store((1::`n'), "`count'`t'", __nwdif_count[., `j'])
			label variable `count'`t' "Exposure (adopting neighbours), period `t'"
		}
	}
	_nwdiffuse_notes `netlist', v(`=("`valued'" != "")') out(`=("`incoming'" == "")') s(`=("`self'" != "")')
	di "{txt}Exposure computed for periods {res}`t0'{txt} to {res}`t1'{txt}, lag `lag'; variables {res}`generate'`t0'{txt}...{res}`generate'`t1'"
	return scalar n = `n'
	return scalar t0 = `t0'
	return scalar t1 = `t1'
	return scalar periods = `T'
	return scalar lag = `lag'
end

// ---------------------------------------------------------------------------------------------
capture program drop nwdiffuse_threshold
program nwdiffuse_threshold, rclass
	syntax [anything(name=netlist)] , [TOA(varname numeric) ADOPT(varlist numeric) T0(string) T1(string) ///
		GENerate(string) COUnt(string) LAG(integer 0) valued incoming self replace]
	if "`generate'" == "" & "`count'" == "" {
		di "{err}Specify {bf:generate(newvar)} for the threshold (share) or {bf:count(newvar)} for the number of adopting neighbours."
		exit 198
	}
	if `lag' < 0 {
		di "{err}lag() must be 0 or larger."
		exit 198
	}
	local so ""
	foreach o in toa adopt t0 t1 {
		if "``o''" != "" local so "`so' `o'(``o'')"
	}
	_nwdiffuse_setup `netlist', `so' `valued' `incoming' `self'
	local n = r(n)
	local t0 = r(t0)
	local T = r(T)
	if r(k) == 0 {
		di "{err}A network is needed."
		exit 198
	}
	foreach v in `generate' `count' {
		capture confirm variable `v', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`v'} already exists; specify {bf:replace}"
			exit 110
		}
		capture drop `v'
	}
	mata: nw_dif_expo(__nwdif_G, `n', __nwdif_C, `lag', __nwdif_share, __nwdif_count)
	if "`generate'" != "" {
		quietly generate double `generate' = .
		mata: st_store((1::`n'), "`generate'", nw_dif_atadoption(__nwdif_share, __nwdif_toa, `t0'))
		label variable `generate' "Threshold: share of adopting neighbours at adoption"
	}
	if "`count'" != "" {
		quietly generate double `count' = .
		mata: st_store((1::`n'), "`count'", nw_dif_atadoption(__nwdif_count, __nwdif_toa, `t0'))
		label variable `count' "Number of adopting neighbours at adoption"
	}
	_nwdiffuse_notes `netlist', v(`=("`valued'" != "")') out(`=("`incoming'" == "")') s(`=("`self'" != "")')
	if "`generate'" != "" {
		quietly summarize `generate'
		return scalar mean = r(mean)
		return scalar N = r(N)
		di "{txt}Threshold of `r(N)' adopters (lag `lag'): mean {res}" %6.4f r(mean)
	}
	return scalar lag = `lag'
end

// ---------------------------------------------------------------------------------------------
capture program drop nwdiffuse_curve
program nwdiffuse_curve, rclass
	// plot is a synonym of graph; plot(cumulative|new|both) chooses the picture (plot, graph: the cumulative proportion as always;
	// new: bars of the new adopters per period; both: the two side by side); name() without it stays ignored as before, saving() and export()
	// need it; the graph stays unnamed unless name(), saving() or export() is given
	local __ptype "cumulative"
	if regexm(`"`0'"', "(^|[ ,])[Pp][Ll][Oo][Tt][ ]*\(([^)]*)\)") {
		local __ptype = lower(trim(regexs(2)))
		local __pm = regexs(0)
		local __pg = regexs(1)
		local 0 : subinstr local 0 `"`__pm'"' `"`__pg'plot"', count(local __pc)
		if !inlist("`__ptype'", "cumulative", "new", "both") {
			di as err "{p 0 0 2}nwdiffuse curve: plot(`__ptype') is not allowed; use {bf:plot(cumulative)}, {bf:plot(new)} or {bf:plot(both)}.{p_end}"
			exit 198
		}
	}
	syntax [anything(name=netlist)] , [TOA(varname numeric) ADOPT(varlist numeric) T0(string) T1(string) ///
		GRAPH PLOT MATrix(name) silent NAME(string) SAVing(string asis) EXPort(string asis) *]
	if "`plot'" != "" local graph "graph"
	local __uname `"`name'"'
	_nw_gfinish check, plot(`graph') name(`name') nameok saving(`saving') export(`export') default(diffuse) cmd(nwdiffuse curve)
	local __gn `"`r(name)'"'
	local __sv `"`r(saving)'"'
	local __ex `"`r(export)'"'
	local __nopt ""
	if `"`__uname'`__sv'`__ex'"' != "" & "`graph'" != "" local __nopt `"name(`__gn', replace)"'
	local nn "nonet"
	if "`netlist'" != "" local nn ""
	local so ""
	foreach o in toa adopt t0 t1 {
		if "``o''" != "" local so "`so' `o'(``o'')"
	}
	_nwdiffuse_setup `netlist', `so' `nn'
	local n = r(n)
	local t0 = r(t0)
	local t1 = r(t1)
	local T = r(T)
	local nadopt = r(adopters)
	tempname Cv
	mata: nw_dif_curve(__nwdif_C, `t0', "`Cv'")
	matrix colnames `Cv' = period adopters proportion rate new
	if "`silent'" == "" {
		di "{hline 52}"
		di "{txt}  Period  Adopters  Proportion      Rate  New"
		forvalues j = 1/`T' {
			di "{res}" %8.0f `Cv'[`j',1] %10.0f `Cv'[`j',2] %12.4f `Cv'[`j',3] %10.4f `Cv'[`j',4] %5.0f `Cv'[`j',5]
		}
		di "{hline 52}"
	}
	if "`graph'" != "" {
		preserve
		quietly {
			drop _all
			svmat double `Cv', names(col)
			if "`__ptype'" == "cumulative" {
				twoway line proportion period, ytitle("Proportion of adopters") xtitle("Period") `__nopt' `options'
			}
			else {
				// the new adopters per period as bars (integers on the count axis)
				local __go `"`options'"'
				_nw_gfinish blk "Period", kind(xtitle) gopts(`"`__go'"')
				local __xt `"`r(t)'"'
				_nw_gfinish blk "New adopters", kind(ytitle) gopts(`"`__go'"')
				local __yt `"`r(t)'"'
				local __xl "xlabel(, format(%9.0f))"
				if `T' <= 20 local __xl "xlabel(`=`Cv'[1,1]'(1)`=`Cv'[`T',1]', format(%9.0f))"
				// the count axis of the bars starts at 0 with integer labels (nice step 1, 2, 5, 10, ...)
				summarize new, meanonly
				local __top = max(r(max), 1)
				local __k = max(1, cond(`__top'/1 <= 5, 1, cond(`__top'/2 <= 5, 2, cond(`__top'/5 <= 5, 5, ceil(`__top'/5)))))
				if `__k' > 5 {
					local __p = 10^floor(log10(`__k'))
					local __k = ceil(`__k' / `__p') * `__p'
				}
				local __top = ceil(`__top' / `__k') * `__k'
				local __yl "yscale(range(0 `__top')) ylabel(0(`__k')`__top', angle(0) format(%9.0f))"
				if "`__ptype'" == "new" {
					_nw_gfinish title "New adopters per period", gopts(`"`__go'"')
					twoway bar new period, barwidth(0.8) fcolor(gs10) lcolor(gs4) `__xl' `__yl' ///
						`__xt' `__yt' `r(t)' graphregion(color(white)) `__nopt' `options'
				}
				else {
					// both: the cumulative proportion and the new adopters, side by side
					tempname __g1 __g2
					// xlabel() of the user applies to both panels
					if regexm(`"`options'"', "(^|[ ,])xlabel[ ]*\(((\([^)]*\)|[^()])*)\)") {
						local __xl "xlabel(`=regexs(2)')"
						local options : subinstr local options `"`=regexs(0)'"' " ", all
					}
					_nw_gfinish blk "Proportion of adopters", kind(ytitle)
					local __yt1 `"`r(t)'"'
					_nw_gfinish title "Cumulative adoption", size(medsmall)
					twoway line proportion period, lcolor(gs4) `__xl' ylabel(, angle(0)) `__xt' `__yt1' `r(t)' ///
						graphregion(color(white)) nodraw name(`__g1', replace)
					_nw_gfinish title "New adopters per period", size(medsmall)
					twoway bar new period, barwidth(0.8) fcolor(gs10) lcolor(gs4) `__xl' `__yl' ///
						`__xt' `__yt' `r(t)' graphregion(color(white)) nodraw name(`__g2', replace)
					_nw_gfinish title "Diffusion curve", gopts(`"`__go'"')
					graph combine `__g1' `__g2', cols(2) `r(t)' graphregion(color(white)) `__nopt' `options'
					graph drop `__g1' `__g2'
				}
			}
		}
		restore
		if `"`__nopt'"' != "" _nw_gfinish save, name(`__gn') saving(`"`__sv'"') export(`"`__ex'"')
	}
	if "`matrix'" != "" matrix `matrix' = `Cv'
	return matrix curve = `Cv'
	return scalar n = `n'
	return scalar t0 = `t0'
	return scalar t1 = `t1'
	return scalar adopters = `nadopt'
end

// ---------------------------------------------------------------------------------------------
capture program drop nwdiffuse_long
program nwdiffuse_long, rclass
	syntax [anything(name=netlist)] , [TOA(varname numeric) ADOPT(varlist numeric) T0(string) T1(string) ///
		LAG(integer 1) valued incoming self clear KEEP(varlist)]
	if "`clear'" == "" {
		di "{err}{bf:nwdiffuse long} replaces the data in memory by the person-period data; specify {bf:clear} (use {bf:preserve} to keep the data)."
		exit 4
	}
	if `lag' < 0 {
		di "{err}lag() must be 0 or larger."
		exit 198
	}
	local so ""
	foreach o in toa adopt t0 t1 {
		if "``o''" != "" local so "`so' `o'(``o'')"
	}
	_nwdiffuse_setup `netlist', `so' `valued' `incoming' `self'
	local n = r(n)
	local t0 = r(t0)
	local T = r(T)
	if r(k) == 0 {
		di "{err}A network is needed."
		exit 198
	}
	foreach v of local keep {
		capture confirm numeric variable `v'
		if _rc {
			di "{err}keep(): {bf:`v'} is not numeric."
			exit 108
		}
	}
	mata: nw_dif_expo(__nwdif_G, `n', __nwdif_C, `lag', __nwdif_share, __nwdif_count)
	tempname K
	mata: `K' = J(`n', 0, .)
	if "`keep'" != "" mata: `K' = st_data((1::`n'), "`keep'")
	// person-period rows: periods t0+lag ... min(toa, t1), the period of adoption last
	mata: st_local("nrows", strofreal(nw_dif_long(__nwdif_share, __nwdif_count, __nwdif_toa, `t0', `T', `lag', `K', "__nwdif_x")))
	if `nrows' == 0 {
		mata: mata drop `K'
		di "{err}No person-period rows: every adopter adopts before period `=`t0'+`lag''."
		exit 198
	}
	quietly clear
	quietly set obs `nrows'
	quietly generate double node = .
	quietly generate double period = .
	quietly generate byte adopt = .
	quietly generate double exposure = .
	quietly generate double nexposed = .
	local kv ""
	foreach v of local keep {
		quietly generate double `v' = .
		local kv "`kv' `v'"
	}
	mata: st_store(., tokens("node period adopt exposure nexposed `keep'"), __nwdif_x)
	mata: mata drop `K'
	label variable node "Node number"
	label variable period "Period"
	label variable adopt "Adopts in this period (1) or not yet (0)"
	label variable exposure "Share of adopting neighbours (lag `lag')"
	label variable nexposed "Number of adopting neighbours (lag `lag')"
	_nwdiffuse_notes `netlist', v(`=("`valued'" != "")') out(`=("`incoming'" == "")') s(`=("`self'" != "")')
	quietly count if adopt == 1
	di "{txt}Person-period data: {res}`nrows'{txt} rows, {res}`r(N)'{txt} adoptions, exposure lagged by {res}`lag'{txt} period(s)."
	return scalar rows = `nrows'
	return scalar events = r(N)
	return scalar lag = `lag'
end

// ---------------------------------------------------------------------------------------------
capture program drop nwdiffuse_simulate
program nwdiffuse_simulate, rclass
	// plot is for model(sir) and model(sis); plot(counts|proportion) chooses the scale; name(), saving() and export()
	// need it (as in nwdiffuse curve); the graph stays unnamed unless name(), saving() or export() is given
	local __ptype "counts"
	if regexm(`"`0'"', "(^|[ ,])[Pp][Ll][Oo][Tt][ ]*\(([^)]*)\)") {
		local __ptype = lower(trim(regexs(2)))
		local __pm = regexs(0)
		local __pg = regexs(1)
		local 0 : subinstr local 0 `"`__pm'"' `"`__pg'plot"', count(local __pc)
		if !inlist("`__ptype'", "counts", "proportion") {
			di as err "{p 0 0 2}nwdiffuse simulate: plot(`__ptype') is not allowed; use {bf:plot(counts)} or {bf:plot(proportion)}.{p_end}"
			exit 198
		}
	}
	syntax [anything(name=netlist)] , Model(string) GENerate(string) [PRob(real -1) THReshold(real -1) ///
		THRESHOLDVar(varname numeric) NSeeds(integer 0) SEEDVar(varname numeric) SPont(real 0) STEPs(integer 20) ///
		SEED(string) valued incoming self replace ///
		BEta(real -1) GAmma(real -1) RECovery(string) STATE(string) REPs(integer 1) ///
		PLOT NAME(string) SAVing(string asis) EXPort(string asis) *]
	if !inlist("`model'", "cascade", "threshold", "fraction", "sir", "sis") {
		di "{err}model() must be {bf:cascade}, {bf:threshold}, {bf:fraction}, {bf:sir} or {bf:sis}."
		exit 198
	}
	local epi = inlist("`model'", "sir", "sis")
	if "`plot'" == "" & `"`options'"' != "" {
		gettoken __o1 : options, parse(" (")
		di as err "option `__o1' not allowed"
		exit 198
	}
	if !`epi' & ("`plot'" != "" | `reps' != 1) {
		di as err "plot and reps() apply to model(sir) and model(sis) only."
		exit 198
	}
	if `reps' < 1 {
		di as err "reps() must be at least 1."
		exit 198
	}
	local __uname `"`name'"'
	_nw_gfinish check, plot(`plot') name(`name') saving(`saving') export(`export') default(diffuse) cmd(nwdiffuse simulate)
	local __gn `"`r(name)'"'
	local __sv `"`r(saving)'"'
	local __ex `"`r(export)'"'
	local __nopt ""
	if `"`__uname'`__sv'`__ex'"' != "" & "`plot'" != "" local __nopt `"name(`__gn', replace)"'
	if !`epi' & (`beta' >= 0 | `gamma' >= 0 | "`recovery'" != "" | "`state'" != "") {
		di "{err}beta(), gamma(), recovery() and state() apply to model(sir) and model(sis) only."
		exit 198
	}
	if `epi' {
		if `beta' <= 0 | `beta' > 1 {
			di "{err}model(`model') needs beta() between 0 (exclusive) and 1: the probability that an infectious neighbour infects the node in one step."
			exit 198
		}
		if `gamma' < 0 | `gamma' > 1 {
			di "{err}model(`model') needs gamma() between 0 and 1: the probability that an infectious node recovers in one step."
			exit 198
		}
		if `prob' >= 0 {
			di "{err}prob() does not apply to model(`model'); use beta()."
			exit 198
		}
		if `threshold' >= 0 | "`thresholdvar'" != "" {
			di "{err}threshold() does not apply to model(`model')."
			exit 198
		}
		foreach o in recovery state {
			if "``o''" != "" {
				capture confirm name ``o''
				if _rc {
					di "{err}`o'() must be a valid variable name."
					exit 198
				}
			}
		}
		if "`recovery'" != "" & "`recovery'" == "`generate'" | "`state'" != "" & "`state'" == "`generate'" | ///
			"`state'" != "" & "`state'" == "`recovery'" {
			di "{err}generate(), recovery() and state() need different names."
			exit 198
		}
	}
	if `spont' < 0 | `spont' > 1 {
		di "{err}spont() must be a probability between 0 and 1."
		exit 198
	}
	if `steps' < 1 {
		di "{err}steps() must be at least 1."
		exit 198
	}
	if "`model'" == "cascade" {
		if `prob' <= 0 | `prob' > 1 {
			di "{err}model(cascade) needs prob() between 0 (exclusive) and 1: the probability that an adopter passes on to one neighbour."
			exit 198
		}
		if `threshold' >= 0 | "`thresholdvar'" != "" {
			di "{err}threshold() does not apply to model(cascade)."
			exit 198
		}
	}
	else if !`epi' {
		if `prob' >= 0 {
			di "{err}prob() applies to model(cascade) only."
			exit 198
		}
		if "`thresholdvar'" == "" & `threshold' <= 0 {
			di "{err}model(`model') needs threshold(#) larger than 0 (or thresholdvar()): the number (threshold) or share (fraction) of adopting neighbours needed."
			exit 198
		}
		if "`model'" == "fraction" & `threshold' > 1 {
			di "{err}model(fraction): threshold() is a share between 0 and 1."
			exit 198
		}
	}
	if `nseeds' <= 0 & "`seedvar'" == "" & `spont' == 0 {
		di "{err}Specify {bf:nseeds()}, {bf:seedvar()} or {bf:spont()}: nobody would adopt."
		exit 198
	}
	if `nseeds' > 0 & "`seedvar'" != "" {
		di "{err}Specify {bf:nseeds()} or {bf:seedvar()}, not both."
		exit 198
	}
	capture confirm variable `generate', exact
	if _rc == 0 & "`replace'" == "" {
		di "{err}Variable {bf:`generate'} already exists; specify {bf:replace}"
		exit 110
	}
	foreach o in recovery state {
		if "``o''" != "" {
			capture confirm variable ``o'', exact
			if _rc == 0 & "`replace'" == "" {
				di "{err}Variable {bf:``o''} already exists; specify {bf:replace}"
				exit 110
			}
		}
	}
	local vflag = ("`valued'" != "")
	local oflag = ("`incoming'" == "")
	local sflag = ("`self'" != "")
	local thv "`thresholdvar'"
	local thr = `threshold'
	// networks: one network (the same in every step) or one per step
	_nwsyntax `netlist', max(1000)
	local names "`netname'"
	local k : word count `names'
	local first : word 1 of `names'
	_nwsyntax `first', max(1)
	local n = `nodes'
	if _N < `n' {
		di "{err}The data set has `=_N' observations, the network has `n' nodes: observation {it:i} must hold node {it:i}."
		exit 198
	}
	if `k' != 1 & `k' != `steps' {
		di "{err}Give one network, or one network for each of the steps() = `steps' (`k' given)."
		exit 198
	}
	// thresholdvar() and seedvar() are read, and the result is written, by row position
	_nwrowalign `names'
	if `nseeds' > `n' {
		di "{err}nseeds() is larger than the number of nodes."
		exit 198
	}
	if "`thresholdvar'" != "" {
		mata: __nwdif_x = st_data((1::`n'), "`thresholdvar'")
		mata: st_local("bad", strofreal(any(__nwdif_x :>= .) | any(__nwdif_x :<= 0)))
		if `bad' {
			di "{err}thresholdvar() must be larger than 0 and without missing values."
			exit 198
		}
		if "`model'" == "fraction" {
			mata: st_local("bad", strofreal(any(__nwdif_x :> 1)))
			if `bad' {
				di "{err}thresholdvar() for model(fraction) must be shares between 0 and 1."
				exit 198
			}
		}
	}
	else mata: __nwdif_x = J(`n', 1, `=cond(`threshold' > 0, `threshold', 1)')
	mata: __nwdif_G = J(`n', 0, .)
	// one network and model(sir) or model(sis): the ties are read from the stored tie list (no n x n matrix), so that
	// networks of tens of thousands of nodes can be simulated; the random numbers drawn are the same as with the matrix
	local sparse = (`epi' & `k' == 1)
	mata: __nwdif_ptr = J(0, 1, .); __nwdif_src = J(0, 1, .)
	foreach nm of local names {
		_nwsyntax `nm', max(1)
		_nw2guard `nm', cmd(nwdiffuse)
		if `nodes' != `n' {
			di "{err}The networks have different numbers of nodes."
			exit 198
		}
		if `sparse' {
			mata: st_local("neg", strofreal(nw_dif_edges(`netobj'->edgelist(), `n', `oflag', `sflag')))
		}
		else {
			nwtomatafast `nm'
			mata: __nwdif_G = __nwdif_G, nw_dif_clean(`r(mata)', `n', `vflag', `oflag', `sflag')
		}
	}
	if !`sparse' mata: st_local("neg", strofreal(min(__nwdif_G) < 0))
	if `neg' {
		di "{err}Negative tie values are not allowed."
		exit 198
	}
	tempname S
	mata: `S' = J(`n', 1, 0)
	if "`seedvar'" != "" {
		mata: `S' = st_data((1::`n'), "`seedvar'")
		mata: st_local("bad", strofreal(any(`S' :>= . ) | any(`S' :!= 0 :& `S' :!= 1)))
		if `bad' {
			mata: mata drop `S'
			di "{err}seedvar() must be 0/1 without missing values."
			exit 198
		}
	}
	if "`seed'" != "" {
		capture set seed `seed'
		if _rc {
			di "{err}seed() must be a whole number from 0 to 2147483647."
			exit 198
		}
	}
	if `nseeds' > 0 mata: `S'[order((runiform(`n', 1), (1::`n')), (1, 2))[1::`nseeds']] = J(`nseeds', 1, 1)
	if `epi' {
		mata: __nwdif_RS = J(`reps', `steps' + 1, .); __nwdif_RI = __nwdif_RS; __nwdif_RR = __nwdif_RS; __nwdif_RF = J(`reps', 2, .)
		forvalues __rr = 1/`reps' {
			if `__rr' > 1 & `nseeds' > 0 {
				mata: `S' = J(`n', 1, 0)
				mata: `S'[order((runiform(`n', 1), (1::`n')), (1, 2))[1::`nseeds']] = J(`nseeds', 1, 1)
			}
			mata: __nwdif_ep = nw_dif_epidemic(__nwdif_G, __nwdif_src, __nwdif_ptr, `n', "`model'", `beta', `gamma', `S', `spont', `steps')
			mata: nw_dif_epistore(__nwdif_ep, `__rr')
		}
		mata: mata drop `S'
		mata: __nwdif_toa = __nwdif_ep[., 1]
	}
	else {
		mata: __nwdif_toa = nw_dif_simulate(__nwdif_G, `n', "`model'", `=cond(`prob' > 0, `prob', 0)', __nwdif_x, `S', `spont', `steps')
		mata: mata drop `S'
	}
	capture drop `generate'
	quietly generate double `generate' = .
	mata: st_store((1::`n'), "`generate'", __nwdif_toa)
	if `epi' {
		label variable `generate' "Simulated period of infection (seeds: 1)"
		if "`recovery'" != "" {
			capture drop `recovery'
			quietly generate double `recovery' = .
			mata: st_store((1::`n'), "`recovery'", __nwdif_ep[., 2])
			label variable `recovery' "Simulated period of recovery"
		}
		if "`state'" != "" {
			capture drop `state'
			quietly generate double `state' = .
			mata: st_store((1::`n'), "`state'", __nwdif_ep[., 3])
			label variable `state' "State at the end (0 susceptible, 1 infectious, 2 recovered)"
		}
		// the last run: peak and its period
		mata: st_local("peak", strofreal(max(__nwdif_curve[., 3])))
		mata: st_local("peakt", strofreal(__nwdif_curve[selectindex(__nwdif_curve[., 3] :== max(__nwdif_curve[., 3]))[1], 1]))
		if `reps' > 1 {
			mata: st_local("mfs", strofreal(mean(__nwdif_RF[., 1]))); st_local("mpk", strofreal(mean(__nwdif_RF[., 2])))
			mata: nw_dif_epiband()
		}
		tempname CV CLO CHI
		mata: st_matrix("`CV'", __nwdif_curve)
		matrix colnames `CV' = period S I R
		if `reps' > 1 {
			mata: st_matrix("`CLO'", __nwdif_lo); st_matrix("`CHI'", __nwdif_hi)
			matrix colnames `CLO' = period S I R
			matrix colnames `CHI' = period S I R
		}
		if "`plot'" != "" {
			preserve
			quietly {
				drop _all
				svmat double `CV', names(col)
				local __k 0
				if `reps' > 1 {
					svmat double `CLO', names(lo)
					svmat double `CHI', names(hi)
				}
				local __sc "Number of nodes"
				if "`__ptype'" == "proportion" {
					local __sc "Proportion of nodes"
					local __sv2 "S I R"
					if `reps' > 1 local __sv2 "S I R lo2 lo3 lo4 hi2 hi3 hi4"
					foreach v of local __sv2 {
						replace `v' = `v' / `n'
					}
				}
				local __go `"`options'"'
				_nw_gfinish blk "Period", kind(xtitle) gopts(`"`__go'"')
				local __xt `"`r(t)'"'
				_nw_gfinish blk "`__sc'", kind(ytitle) gopts(`"`__go'"')
				local __yt `"`r(t)'"'
				local mu = upper("`model'")
				if `reps' > 1 _nw_gfinish title "`mu' epidemic: mean of `reps' runs and 10th to 90th percentile", gopts(`"`__go'"')
				else _nw_gfinish title "`mu' epidemic", gopts(`"`__go'"')
				local __tt `"`r(t)'"'
				local __bands ""
				local __lines ""
				local __leg ""
				local __np 0
				local __cols "navy cranberry forest_green"
				local __lab `""Susceptible" "Infectious" "Recovered""'
				local __vars "S I R"
				local __ix 2 3 4
				if "`model'" == "sis" {
					local __vars "S I"
					local __ix 2 3
				}
				local __m 0
				foreach v of local __vars {
					local ++__m
					local c : word `__m' of `__cols'
					local j : word `__m' of `__ix'
					if `reps' > 1 {
						local __bands `"`__bands' (rarea lo`j' hi`j' period, color(`c'%20) lwidth(vthin))"'
						local ++__np
					}
				}
				local __m 0
				foreach v of local __vars {
					local ++__m
					local c : word `__m' of `__cols'
					local lb : word `__m' of `__lab'
					local __lines `"`__lines' (line `v' period, lcolor(`c') lwidth(medthick))"'
					local ++__np
					local __leg `"`__leg' `__np' "`lb'""'
				}
				twoway `__bands' `__lines', legend(order(`__leg') rows(1)) `__xt' `__yt' `__tt' ///
					graphregion(color(white)) `__nopt' `options'
			}
			restore
			if `"`__nopt'"' != "" _nw_gfinish save, name(`__gn') saving(`"`__sv'"') export(`"`__ex'"')
		}
	}
	else label variable `generate' "Simulated period of adoption (seeds: 1)"
	_nwdiffuse_notes `netlist', v(`=`vflag' * (1 + `epi')') out(`oflag') s(`sflag')
	quietly summarize `generate'
	local nad = r(N)
	local last = r(max)
	local pct : display %5.1f 100*`nad'/`n'
	if `epi' {
		local mu = upper("`model'")
		if `reps' > 1 {
			local mfsd : display %7.2f `mfs'
			local mpkd : display %7.2f `mpk'
			di "{txt}Simulated `mu' epidemic on `n' nodes, `reps' runs: mean of {res}`=trim("`mfsd'")'{txt} nodes ever infected and mean peak of {res}`=trim("`mpkd'")'{txt} infectious (the variables and the other results are those of the last run)"
		}
		else di "{txt}Simulated `mu' epidemic on `n' nodes: {res}`nad'{txt} infected (`pct'%), peak of {res}`peak'{txt} infectious in period {res}`peakt'{txt}, last infection in period {res}`last'"
	}
	else di "{txt}Simulated `model' diffusion on `n' nodes: {res}`nad'{txt} adopters (`pct'%), last adoption in period {res}`last'"
	return scalar n = `n'
	return scalar adopters = `nad'
	return scalar share = `nad' / `n'
	return scalar lastperiod = `last'
	return local model "`model'"
	if `epi' {
		return scalar beta = `beta'
		return scalar gamma = `gamma'
		return scalar peak = `peak'
		return scalar peakperiod = `peakt'
		if `reps' > 1 {
			return scalar reps = `reps'
			return scalar mean_adopters = `mfs'
			return scalar mean_peak = `mpk'
			return matrix curve_lo = `CLO'
			return matrix curve_hi = `CHI'
		}
		return matrix curve = `CV'
	}
end

capture mata: mata drop nw_dif_clean() nw_dif_toafromcum() nw_dif_cum() nw_dif_expo() nw_dif_atadoption()
capture mata: mata drop nw_dif_curve() nw_dif_long() nw_dif_simulate() nw_dif_slice() nw_dif_epidemic() nw_dif_epistore() nw_dif_epiband() nw_dif_edges() nw_dif_spcount()
mata:
// influence matrix B: B[i,j] is the weight with which the behaviour of j reaches i (outgoing: the ties of i)
real matrix nw_dif_clean(real matrix A0, real scalar n, real scalar valued, real scalar outgoing, real scalar self)
{
	real matrix B
	B = editmissing(A0[1::n, 1::n], 0)
	if (!self) B = B - diag(diagonal(B))
	if (!valued) B = (B :!= 0)
	if (!outgoing) B = B'
	return(B)
}

real colvector nw_dif_toafromcum(real matrix X, real scalar t0)
{
	real colvector toa
	real scalar i, T
	T = cols(X)
	toa = J(rows(X), 1, .)
	for (i = 1; i <= rows(X); i++) {
		if (any(X[i, .] :== 1)) toa[i] = t0 + min(selectindex(X[i, .] :== 1)) - 1
	}
	return(toa)
}

// cumulative adoption: node adopted in or before the period (a missing toa is never smaller)
real matrix nw_dif_cum(real colvector toa, real scalar t0, real scalar T)
{
	real matrix C
	real scalar t
	C = J(rows(toa), T, 0)
	for (t = 1; t <= T; t++) C[., t] = (toa :<= (t0 + t - 1))
	return(C)
}

real matrix nw_dif_slice(real matrix G, real scalar n, real scalar t)
{
	if (cols(G) == n) return(G)
	return(G[., ((t - 1) * n + 1)::(t * n)])
}

// exposure in period t: ties (graph of period t-lag) to the adopters of period t-lag, as netdiffuseR's exposure(lags=);
// share of the ties, and count
void nw_dif_expo(real matrix G, real scalar n, real matrix C, real scalar lag, real matrix share, real matrix count)
{
	real scalar t, T
	real matrix B
	real colvector cnt, rs
	T = cols(C)
	share = J(n, T, .)
	count = J(n, T, .)
	for (t = 1; t <= T; t++) {
		if (t - lag < 1) continue
		B = nw_dif_slice(G, n, t - lag)
		cnt = B * C[., t - lag]
		rs = rowsum(B)
		count[., t] = cnt
		share[., t] = cnt :/ (rs + (rs :== 0))
	}
}

real colvector nw_dif_atadoption(real matrix E, real colvector toa, real scalar t0)
{
	real colvector r
	real scalar i, j
	r = J(rows(toa), 1, .)
	for (i = 1; i <= rows(toa); i++) {
		j = toa[i] - t0 + 1
		if (toa[i] < . & j >= 1 & j <= cols(E)) r[i] = E[i, j]
	}
	return(r)
}

void nw_dif_curve(real matrix C, real scalar t0, string scalar name)
{
	real scalar T, t
	real colvector q, rate, newa
	real matrix M
	T = cols(C)
	q = colsum(C)'
	// rate: growth of the cumulative number of adopters; missing when nobody had adopted before (T = 1: no earlier period)
	newa = q
	rate = J(T, 1, 0)
	if (T > 1) {
		newa = q - (0 \ q[1::(T-1)])
		for (t = 2; t <= T; t++) {
			if (q[t-1] > 0) rate[t] = (q[t] - q[t-1]) / q[t-1]
			else if (q[t] > 0) rate[t] = .
		}
	}
	M = ((t0::(t0 + T - 1)), q, q / rows(C), rate, newa)
	st_matrix(name, M)
}

// person-period rows; x: node, period, adopt, exposure, nexposed, then the kept variables
real scalar nw_dif_long(real matrix share, real matrix count, real colvector toa, real scalar t0, real scalar T,
	real scalar lag, real matrix K, string scalar xname)
{
	real scalar i, t, tend, r, nr
	real matrix X
	nr = 0
	for (i = 1; i <= rows(toa); i++) {
		tend = (toa[i] < . ? toa[i] - t0 + 1 : T)
		if (tend >= 1 + lag) nr = nr + (tend - lag)
	}
	if (nr == 0) return(0)
	X = J(nr, 5 + cols(K), .)
	r = 0
	for (i = 1; i <= rows(toa); i++) {
		tend = (toa[i] < . ? toa[i] - t0 + 1 : T)
		for (t = 1 + lag; t <= tend; t++) {
			r++
			X[r, 1] = i
			X[r, 2] = t0 + t - 1
			X[r, 3] = (toa[i] < . & t == tend)
			X[r, 4] = share[i, t]
			X[r, 5] = count[i, t]
			if (cols(K) > 0) X[r, 6::cols(X)] = K[i, .]
		}
	}
	external real matrix __nwdif_x
	__nwdif_x = X
	return(nr)
}

// synchronous simulation; returns the period of adoption (seeds: 1)
real colvector nw_dif_simulate(real matrix G, real scalar n, string scalar model, real scalar prob,
	real colvector thr, real colvector seeds, real scalar spont, real scalar steps)
{
	real colvector toa, act, newact, cnt, rs, add
	real matrix B
	real scalar t
	toa = J(n, 1, .)
	toa[selectindex(seeds :== 1)] = J(sum(seeds :== 1), 1, 1)
	act = (toa :< .)
	newact = act
	for (t = 2; t <= steps + 1; t++) {
		B = nw_dif_slice(G, n, t - 1)
		if (model == "cascade") {
			// every node that adopted in the previous period gets one chance per neighbour (weights are ignored)
			cnt = (B :!= 0) * newact
			add = (cnt :> 0) :& (runiform(n, 1) :< (1 :- (1 - prob) :^ cnt))
		}
		else {
			cnt = B * act
			if (model == "fraction") {
				rs = rowsum(B)
				cnt = cnt :/ (rs + (rs :== 0))
			}
			add = cnt :>= thr
		}
		if (spont > 0) add = add :| (runiform(n, 1) :< spont)
		add = add :& (act :== 0)
		newact = add
		toa[selectindex(add)] = J(sum(add), 1, t)
		act = act :| add
		if (sum(add) == 0 & spont == 0 & (model == "cascade" | cols(G) == n)) break
	}
	return(toa)
}

// the ties of one network as arrays for the epidemic: src holds, for each tie, the node whose state reaches the other end, and the ties
// are sorted by the node that is reached; ptr[i]..ptr[i+1]-1 are the entries of node i (ptr has n+1 rows, never empty). Returns 1 if a
// tie value is negative (self-loops are dropped unless self; missing and 0 are no ties, as in nw_dif_clean).
real scalar nw_dif_edges(real matrix E, real scalar n, real scalar outgoing, real scalar self)
{
	external real matrix __nwdif_ptr, __nwdif_src
	real colvector r, c, o
	real scalar k, m, i
	if (rows(E) > 0) E = select(E, E[., 3] :< . :& E[., 3] :!= 0 :& (self :| E[., 1] :!= E[., 2]))
	m = rows(E)
	if (m > 0) if (min(E[., 3]) < 0) return(1)
	// node i is reached from j when i has a tie to j (outgoing), or from the nodes that send a tie to it (incoming)
	if (m > 0) {
		r = (outgoing ? E[., 1] : E[., 2])
		c = (outgoing ? E[., 2] : E[., 1])
		o = order(r, 1)
		r = r[o]
		__nwdif_src = c[o]
	}
	else {
		r = J(0, 1, .)
		__nwdif_src = J(0, 1, .)
	}
	__nwdif_ptr = J(n + 1, 1, m + 1)
	for (k = m; k >= 1; k--) __nwdif_ptr[r[k]] = k
	for (i = n; i >= 1; i--) if (__nwdif_ptr[i] > __nwdif_ptr[i + 1]) __nwdif_ptr[i] = __nwdif_ptr[i + 1]
	return(0)
}

// number of infectious nodes among the ones that reach node i
real colvector nw_dif_spcount(real colvector src, real colvector ptr, real colvector inf)
{
	real colvector cs
	if (rows(src) == 0) return(J(rows(ptr) - 1, 1, 0))
	cs = 0 \ runningsum(inf[src])
	return(cs[ptr[|2 \ rows(ptr)|]] - cs[ptr[|1 \ rows(ptr) - 1|]])
}

// synchronous SIR or SIS epidemic; returns (period of first infection, period of recovery, final state), seeds infected
// in period 1; the curve (period, S, I, R) is left in the external __nwdif_curve
real matrix nw_dif_epidemic(real matrix G, real colvector src, real colvector ptr, real scalar n, string scalar model,
	real scalar beta, real scalar gamma, real colvector seeds, real scalar spont, real scalar steps)
{
	real colvector toa, trec, st, inf, cnt, add, rec
	real matrix B
	real scalar t, sir
	external real matrix __nwdif_curve
	sir = (model == "sir")
	toa = J(n, 1, .)
	trec = J(n, 1, .)
	st = J(n, 1, 0)
	st[selectindex(seeds :== 1)] = J(sum(seeds :== 1), 1, 1)
	toa[selectindex(st :== 1)] = J(sum(st :== 1), 1, 1)
	__nwdif_curve = J(steps + 1, 4, .)
	__nwdif_curve[1, .] = (1, sum(st :== 0), sum(st :== 1), sum(st :== 2))
	for (t = 2; t <= steps + 1; t++) {
		inf = (st :== 1)
		if (sum(inf) > 0 | spont > 0) {
			if (rows(ptr) > 0) cnt = nw_dif_spcount(src, ptr, inf)
			else {
				B = nw_dif_slice(G, n, t - 1)
				cnt = (B :!= 0) * inf
			}
			add = (st :== 0) :& (runiform(n, 1) :< (1 :- (1 - beta) :^ cnt))
			if (spont > 0) add = add :| ((st :== 0) :& (runiform(n, 1) :< spont))
			rec = inf :& (runiform(n, 1) :< gamma)
			if (any(add)) {
				toa[selectindex(add :& (toa :>= .))] = J(sum(add :& (toa :>= .)), 1, t)
				st[selectindex(add)] = J(sum(add), 1, 1)
			}
			if (any(rec)) {
				trec[selectindex(rec)] = J(sum(rec), 1, t)
				st[selectindex(rec)] = J(sum(rec), 1, (sir ? 2 : 0))
			}
		}
		__nwdif_curve[t, .] = (t, sum(st :== 0), sum(st :== 1), sum(st :== 2))
	}
	return((toa, trec, st))
}

// keep the curve of replication r (S, I, R by period) and its final size and peak
void nw_dif_epistore(real matrix ep, real scalar r)
{
	external real matrix __nwdif_curve, __nwdif_RS, __nwdif_RI, __nwdif_RR, __nwdif_RF
	__nwdif_RS[r, .] = __nwdif_curve[., 2]'
	__nwdif_RI[r, .] = __nwdif_curve[., 3]'
	__nwdif_RR[r, .] = __nwdif_curve[., 4]'
	__nwdif_RF[r, .] = (sum(ep[., 1] :< .), max(__nwdif_curve[., 3]))
}

// mean curve over the replications in __nwdif_curve; nearest-rank 10th and 90th percentile in __nwdif_lo and __nwdif_hi
void nw_dif_epiband()
{
	external real matrix __nwdif_curve, __nwdif_RS, __nwdif_RI, __nwdif_RR, __nwdif_lo, __nwdif_hi
	real scalar k, j, m, nr, lo, hi
	real matrix R
	real colvector v
	nr = rows(__nwdif_RS)
	m = cols(__nwdif_RS)
	lo = max((1, ceil(0.1 * nr)))
	hi = min((nr, ceil(0.9 * nr)))
	__nwdif_curve = (1::m), mean(__nwdif_RS)', mean(__nwdif_RI)', mean(__nwdif_RR)'
	__nwdif_lo = __nwdif_hi = __nwdif_curve
	for (k = 1; k <= 3; k++) {
		if (k == 1) R = __nwdif_RS
		else if (k == 2) R = __nwdif_RI
		else R = __nwdif_RR
		for (j = 1; j <= m; j++) {
			v = sort(R[., j], 1)
			__nwdif_lo[j, k + 1] = v[lo]
			__nwdif_hi[j, k + 1] = v[hi]
		}
	}
}
end
