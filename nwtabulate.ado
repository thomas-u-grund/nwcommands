
capture program drop nwtabulate
program nwtabulate
	syntax [anything(name=netname)] [, attribute(varname) *]
	// a string attribute (3.20.1): tabulate's matrow()/matcol() need numbers,
	// so the command runs once more with the variable encoded (the value
	// labels show the strings) and the string is put back afterwards
	if "`attribute'" != "" {
		capture confirm string variable `attribute'
		if !_rc {
			_nwstrcat `attribute' : nwtabulate `0'
			exit
		}
	}
	_nwsyntax `netname', max(9999)
	if `networks' > 2 {
		di "{err}Maximum two networks allowed.{txt}"
		exit 198
	}
	local __vndone 0
	// the note is for the table by attribute(), which counts ties; the other tables show the tie values
	if "`attribute'" != "" forvalues __vi = 1/2 {
		local __vn : word `__vi' of `netname'
		if `__vndone' == 0 & (`__vi' == 1 | "`__vn'" != "") {
			_nwvaluednote `__vn'
			if r(shown) == 1 {
				noi di `"`r(msg)'"'
				local __vndone 1
			}
		}
	}

	if `networks' == 1 & "`attribute'" == "" {
		nwtab1 `netname', `options'
	}
	if `networks' == 2 {
		nwtab2 `netname', `options'
	}
	if "`attribute'" != "" {
		_nwsyntax `netname', max(1)
		nwtab3 `netname', attribute(`attribute') `options'
	}
end


capture program drop nwtab1
program nwtab1
	
	syntax [anything] , [selfloop force *]
	preserve
	
	_nwsyntax `anything'
	if "`directed'" == "false" {
		local upper = "upper"
	}
	_nwedgelabs `anything'
	local edgelabs r(edgelabs)
	
	// the distinct tie values and their dyad counts (zeros counted, not
	// listed), tabulated with frequency weights: the table of listing all
	// N x N dyads without the N x N rows
	_nwsyntax `netname'
	_nwmissnote `netname', pairs
	drop _all
	tempvar freq
	// a network held as a matrix (two-mode, or built from one) is counted column by column: listing all
	// its cells at once needs many times the memory of the matrix itself
	mata: nw_tab1_counts(`netobj', ("`directed'" == "false"), "`netname'", "`freq'")
	qui compress `netname'
	qui summarize `freq', meanonly
	local ndyads = r(sum)
	
	local ident = length("`netname'") + 20
	di
	di "{txt}   Network:  {res}`netname'{txt}{col `ident'}Directed : {res}`directed'{txt}"
	di "{txt}                           {txt}{col `ident'}Selfloops: {res}`selfloops'{txt}"
	capture label def elab `edgelabs'
	capture label val `netname' elab
	if `ndyads' > 2147483647 {
		// more dyads than Stata's frequency weights hold (2,147,483,647): the same table written out here
		tempvar pct cum
		qui gen double `pct' = 100 * `freq' / `ndyads'
		qui gen double `cum' = sum(`pct')
		local vl : value label `netname'
		di
		di "{txt}{ralign 12:`netname'} {c |}{ralign 16:Freq.}{ralign 10:Percent}{ralign 10:Cum.}"
		di "{hline 13}{c +}{hline 36}"
		forvalues r = 1/`=_N' {
			local v = `netname'[`r']
			local vs = string(`v', "%12.0g")
			if "`vl'" != "" {
				local lab : label `vl' `v', strict
				if `"`lab'"' != "" local vs `"`lab'"'
			}
			di "{txt}{ralign 12:`vs'} {c |}{res}{ralign 16:" string(`freq'[`r'], "%16.0fc") "}{ralign 10:" string(`pct'[`r'], "%9.2f") "}{ralign 10:" string(`cum'[`r'], "%9.2f") "}"
		}
		di "{txt}{hline 13}{c +}{hline 36}"
		di "{txt}{ralign 12:Total} {c |}{res}{ralign 16:" string(`ndyads', "%16.0fc") "}{ralign 10:100.00}"
	}
	else {
		tab `netname' [fweight = `freq'], `options'
	}
	restore
end


capture program drop nwtab2
program nwtab2
	syntax anything(name=netname) [, eiplot eiplotoptions(string) unvalued plot plotoptions(string) permutations(integer 100) save(string) NAME(string) SAVing(string asis) EXPort(string asis) force *]
	// name(), saving() and export() of the two pictures (plot: name_plot, eiplot: name_eiplot); the pictures stay unnamed when none of the three is given
	local __uname `"`name'"'
	_nw_gfinish check, plot(`plot'`eiplot') name(`name') saving(`saving') export(`export') default(tabulate) cmd(nwtabulate)
	local __gn `"`r(name)'"'
	local __sv `"`r(saving)'"'
	local __ex `"`r(export)'"'
	local __named = (`"`__uname'`__sv'`__ex'"' != "")
	local __both = ("`plot'" != "" & "`eiplot'" != "")
	local __alw ""
	if `__both' local __alw "always"
	local __nopt_plot ""
	local __nopt_ei ""
	if `__named' {
		local __nopt_plot "name(`__gn'_plot, replace)"
		local __nopt_ei "name(`__gn'_eiplot, replace)"
	}

		
	
	local netname0 `netname'
	_nwsyntax `netname', max(2) min(2)
	// the two networks are listed pair by pair (one row per pair of nodes): refuse before the list is made
	local __copies = 14
	local __n = 0
	foreach net in `netname' {
		_nwsyntax `net'
		local __n = max(`__n', `nodes')
		if "`directed'" == "true" local __copies = 18
		if "`is2mode'" == "true" local __copies = max(`__copies', 16)
	}
	_nwdenseguard, command(nwtabulate) nodes(`__n') copies(`__copies') alternative(Two networks are compared over every pair of nodes. Tabulate one network at a time, or a part of both networks (nwsubset).) `force'
	local netname `netname0'
	_nwsyntax `netname', max(2) min(2)
	local upper = "upper"
	foreach net in `netname' {
		_nwsyntax `net'
		_nwmissnote `net', pairs
		if "`directed'" == "true" {
			local upper = ""
		}
	}
	
	preserve
	nwtoedge `netname0', `upper' aggregate
	
	local net1: word 1 of `netname0'
	local net2: word 2 of `netname0'
	if "`unvalued'" != "" {
		// unvalued: every tie counts as 1, whatever its value
		qui replace `net1' = (`net1' != 0) if !missing(`net1')
		qui replace `net2' = (`net2' != 0) if !missing(`net2')
	}
	else {
		_nwedgelabs `net1'
		capture label def elab1 `r(edgelabs)'
		capture label val `net1' elab1
	
		_nwedgelabs `net2'
		capture label def elab2 `r(edgelabs)'
		capture label val `net2' elab2
	}

	local ident = length("`netname'") + 20
	di
	_nwsyntax `net1'
	local netobj1 `netobj'
	di "{txt}   Network1:  {res}`net1'{txt}{col `ident'}Directed : {res}`directed'{txt}"
	di "{txt}                           {txt}{col `ident'}Selfloops: {res}`selfloops'{txt}"
	_nwsyntax `net2'
	local netobj2 `netobj'
	di "{txt}   Network2:  {res}`net2'{txt}{col `ident'}Directed : {res}`directed'{txt}"
	di "{txt}                           {txt}{col `ident'}Selfloops: {res}`selfloops'{txt}"

	tempname tableres tablecol tablerow
	tabulate `netname0', matcell(`tableres') matcol(`tablecol') matrow(`tablerow') `options'
	
	capture qui matrix list `tableres'
	if _rc != 0 {
		exit
	}
	
	if "`plot'" != "" {
		_nwtabplot `net1' `net2', horizontal plotregion(margin(b = 0)) `__nopt_plot' `plotoptions'
		if `__named' _nw_gfinish save, graphs(`__gn'_plot) saving(`"`__sv'"') export(`"`__ex'"') `__alw'
	}
	
	tempname __nwtable __nwcol __nwrow __nwinternal __nwexternal __nwei_index 
	mata: `__nwtable' = st_matrix("`tableres'")
	mata: `__nwcol' = st_matrix("`tablecol'")
	mata: `__nwrow' = st_matrix("`tablerow'")
	// internal = the cells whose row and column are the same value: tabulate drops empty rows and columns, so the diagonal is not
	mata: `__nwinternal' = sum(`__nwtable' :* ((`__nwrow' * J(1, cols(`__nwtable'), 1)) :== (J(rows(`__nwtable'), 1, 1) * `__nwcol')))
	mata: `__nwexternal' = sum(`__nwtable') - `__nwinternal'
	mata: `__nwei_index' = (`__nwexternal' - `__nwinternal') / (`__nwexternal' + `__nwinternal')
	
	mata: st_global("r(netname1)", "`net1'")
	mata: st_global("r(netname2)", "`net2'")
	mata: st_numscalar("r(EI_index)", floatround(`__nwei_index'))
	mata: st_matrix("r(table)", `__nwtable')
	mata: st_matrix("r(col)", `__nwcol')
	mata: st_matrix("r(row)", `__nwrow')
	
    mata: mata drop `__nwtable' `__nwcol' `__nwrow' `__nwinternal' `__nwexternal' `__nwei_index' 
	
	local EI_index = `r(EI_index)'

	tempname EI_qap out pvalue
	capture _return drop res1
	_return hold res1
	
	qui if `permutations' > 1  {

		if "`unvalued'" != "" {
			mata: `EI_qap' = rep_EInet(`permutations', (editmissing(`netobj1'->get_matrix_copy(), 0) :!= 0), (editmissing(`netobj2'->get_matrix_copy(), 0) :!= 0))
		}
		else {
			mata: `EI_qap' = rep_EInet(`permutations', `netobj1'->get_matrix_copy(), `netobj2'->get_matrix_copy())
		}
		if `EI_index' > 0 {
			mata: `out' = sum(`EI_qap' :>= `EI_index')
		}
		else {
			mata: `out' = sum(`EI_qap' :<= `EI_index')	
		}
		mata: `pvalue' = `out' / `permutations'
		mata: mata drop `out'
		
		drop _all
		getmata EI_simulated = `EI_qap'
		gen EI_observed = `EI_index'
		if "`save'"!= "" {
			di "QAP results saved as: `save'" 
			save "`save'", replace
		}
		
		qui sum EI_simulated
		local xmin = min(`EI_index',r(min))
		local xmax = max(`EI_index',r(max))
		local bandwidth `= 1 / `nodes''
		if "`eiplot'" != "" {
			kdensity EI_simulated, xscale(range(`xmin' `xmax')) title("") bwidth(`bandwidth') ytitle("Density") xtitle("E-I Index") xline(`EI_index',lpattern(dash)) xlabel(#5) note(`"based on `permutations' QAP permutations of network `net1'"') `__nopt_ei' `eiplotoptions'
			if `__named' _nw_gfinish save, graphs(`__gn'_eiplot) saving(`"`__sv'"') export(`"`__ex'"') `__alw'
		}		
	}
	_return restore res1
	capture mata: st_numscalar("r(EI_pvalue)", floatround(`pvalue'))

    capture mata: mata drop `EI_out' `pvalue'  `EI_qap'
	di "{txt}   E-I Index: {res}" _continue
	di round(float(`r(EI_index)'),0.001) _continue
	// without permutations (permutations(1)) there is no p-value
	if "`r(EI_pvalue)'" != "" {
		di "{txt}   p-value: {res}" _continue
		di round(float(`r(EI_pvalue)'),0.001)
	}
	else di ""

	restore

end



capture program drop nwtab3
program nwtab3
	// unvalued is accepted: this table counts ties, whatever their values
	syntax anything(name=netname), attribute(varname) [, eiplot eiplotoptions(string) unvalued plot plotoptions(string) permutations(integer 100) save(string) NAME(string) SAVing(string asis) EXPort(string asis) force *]
	// name(), saving() and export() of the two pictures (plot: name_plot, eiplot: name_eiplot); the pictures stay unnamed when none of the three is given
	local __uname `"`name'"'
	_nw_gfinish check, plot(`plot'`eiplot') name(`name') saving(`saving') export(`export') default(tabulate) cmd(nwtabulate)
	local __gn `"`r(name)'"'
	local __sv `"`r(saving)'"'
	local __ex `"`r(export)'"'
	local __named = (`"`__uname'`__sv'`__ex'"' != "")
	local __both = ("`plot'" != "" & "`eiplot'" != "")
	local __alw ""
	if `__both' local __alw "always"
	local __nopt_plot ""
	local __nopt_ei ""
	if `__named' {
		local __nopt_plot "name(`__gn'_plot, replace)"
		local __nopt_ei "name(`__gn'_eiplot, replace)"
	}

		
	
	_nwsyntax `netname', max(1) min(1)
	// the permutation test of a network held as a matrix (two-mode, or built from one) permutes the whole matrix
	if `permutations' > 1 {
		mata: st_local("__ties", strofreal(nw_ties_only(`netobj')))
		if !`__ties' _nwdenseguard, command(nwtabulate) nodes(`nodes') copies(7) alternative(The permutation test works on the whole matrix of this network. Specify permutations(1) for the table and the E-I index without the test.) `force'
	}
	
	local upper = "upper"
	foreach net in `netname' {
		_nwsyntax `net'
		if "`directed'" == "true" {
			local upper = ""
		}
	}
	
	preserve	
	
	local ident = length("`netname'") + 20
	di ""
	di "{txt}   Network:  {res}`netname'{txt}{col `ident'}Directed : {res}`directed'{txt}"
	di "{txt}                           {txt}{col `ident'}Selfloops: {res}`selfloops'{txt}"

	di "{txt}   Attribute:  {res}`attribute'{txt}"
	
	// compress: only the ties are listed (the table below counts ties only), not all N x N dyads
	nwtoedge `netname', egovars(`attribute') altervars(`attribute') full compress aggregate

	unw_defs
	_nwsyntax `netname'
	
	qui keep if `netname' != 0 & `netname' != .
	qui count if missing(`attribute'`nw_ego') | missing(`attribute'`nw_alter')
	if r(N) > 0 {
		di "{txt}{p 4 4 2}(left out of the table and the E-I index: " r(N) " " cond(r(N) == 1, "entry", "entries") " of the tie list with a node whose `attribute' is missing){p_end}"
	}
	tempname tableres tablecol tablerow
	if "`directed'" != "true" {
		tempvar __lo __hi
		qui gen double `__lo' = min(`attribute'`nw_ego', `attribute'`nw_alter') if !missing(`attribute'`nw_ego', `attribute'`nw_alter')
		qui gen double `__hi' = max(`attribute'`nw_ego', `attribute'`nw_alter') if !missing(`attribute'`nw_ego', `attribute'`nw_alter')
		qui replace `attribute'`nw_ego' = `__lo' if !missing(`__lo')
		qui replace `attribute'`nw_alter' = `__hi' if !missing(`__hi')
	}
	if "`directed'" == "true" {
		tabulate `attribute'`nw_ego' `attribute'`nw_alter'  , matcell(`tableres') matcol(`tablecol') matrow(`tablerow') `options'
	}
	else {	
		// the list holds both directions of every tie (sorted by ego): one row per tie, a self-loop once
		tabulate `attribute'`nw_ego' `attribute'`nw_alter' if `nw_ego' <= `nw_alter', matcell(`tableres') matcol(`tablecol') matrow(`tablerow') `options'
	}
	
	if "`plot'" != "" {
		_nwtabplot `attribute'`nw_ego' `attribute'`nw_alter', horizontal plotregion(margin(b = 0)) `__nopt_plot' `plotoptions'
		if `__named' _nw_gfinish save, graphs(`__gn'_plot) saving(`"`__sv'"') export(`"`__ex'"') `__alw'
	}
	
	tempname __nwtable __nwcol __nwrow __nwinternal __nwexternal __nwei_index 
	mata: `__nwtable' = st_matrix("`tableres'")
	mata: `__nwcol' = st_matrix("`tablecol'")
	mata: `__nwrow' = st_matrix("`tablerow'")
	// internal = the cells whose row and column are the same value: tabulate drops empty rows and columns, so the diagonal is not
	mata: `__nwinternal' = sum(`__nwtable' :* ((`__nwrow' * J(1, cols(`__nwtable'), 1)) :== (J(rows(`__nwtable'), 1, 1) * `__nwcol')))
	mata: `__nwexternal' = sum(`__nwtable') - `__nwinternal'
	mata: `__nwei_index' = (`__nwexternal' - `__nwinternal') / (`__nwexternal' + `__nwinternal')
	
	// BUGFIX: was `r(netname1)'/`r(netname2)' set from `net1'/`net2' -
	// copy-pasted verbatim from nwtab2 (the network+network branch
	// above), but this program (nwtab3, the network+attribute branch)
	// has only one network and one attribute, and never defines `net1'/
	// `net2' anywhere in its own scope - both always came back missing
	// (.), silently, since `capture'-free `mata:' calls referencing an
	// undefined local just interpolate an empty string rather than
	// erroring. Replaced with this program's own actual identifiers.
	mata: st_global("r(netname)", "`netname'")
	mata: st_global("r(attribute)", "`attribute'")
	mata: st_numscalar("r(EI_index)", floatround(`__nwei_index'))
	mata: st_matrix("r(table)", `__nwtable')
	mata: st_matrix("r(col)", `__nwcol')
	mata: st_matrix("r(row)", `__nwrow')

	capture mata: mata drop `__nwtable' `__nwcol' `__nwrow' `__nwinternal' `__nwexternal' `__nwei_index' 
	
	local EI_index = `r(EI_index)'

	tempname EI_qap out pvalue
	capture _return drop res1
	_return hold res1
	
	restore
	preserve
	
	_nwdatasync `netname'
	
	tempvar group
	egen `group' = group(`attribute')
	
	qui if `permutations' > 1  {
		_nwsyntax `netname'
		mata: `EI_qap' = rep_EIattr_net(`permutations', `netobj', st_data((1::`nodes'),"`group'"))
		if `EI_index' > 0 {
			mata: `out' = sum(`EI_qap' :>= `EI_index')
		}
		else {
			mata: `out' = sum(`EI_qap' :<= `EI_index')	
		}
		mata: `pvalue' = `out' / `permutations'
		mata: mata drop `out'
		
		drop _all
		getmata EI_simulated = `EI_qap'
		gen EI_observed = `EI_index'
		if "`save'"!= "" {
			di "QAP results saved as: `save'" 
			save "`save'", replace
		}
		
		qui sum EI_simulated
		local xmin = min(`EI_index',r(min))
		local xmax = max(`EI_index',r(max))
		local bandwidth `= 1 / `nodes''
		if "`eiplot'" != "" {
			kdensity EI_simulated, xscale(range(`xmin' `xmax')) title("") bwidth(`bandwidth') ytitle("Density") xtitle("E-I Index") xline(`EI_index',lpattern(dash)) xlabel(#5) note(`"based on `permutations' QAP permutations of network `net1'"') `__nopt_ei' `eiplotoptions'
			if `__named' _nw_gfinish save, graphs(`__gn'_eiplot) saving(`"`__sv'"') export(`"`__ex'"') `__alw'
		}		
	}

	restore
	
	_return restore res1
	
	capture mata: st_numscalar("r(EI_pvalue)", floatround(`pvalue'))
	capture mata: mata drop `EI_out' `pvalue'  `EI_qap'
		
	
	di "{txt}   E-I Index: {res}" _continue
	di round(float(`r(EI_index)'),0.001) _continue
	// without permutations (permutations(1)) there is no p-value
	if "`r(EI_pvalue)'" != "" {
		di "{txt}   p-value: {res}" _continue
		di round(float(`r(EI_pvalue)'),0.001)
	}
	else di ""
	di ""


end



capture mata : mata drop nw_tab1_counts()
capture mata : mata drop rep_EInet()
capture mata : mata drop rep_EIattr()

mata:
// The distinct tie values and their dyad counts, as variables vval and vfreq: the result of value_counts_to_vars(),
// without the copies of the whole matrix when the network is held as one.
void nw_tab1_counts(pointer(class nw_def scalar) scalar p, real scalar undirected, string scalar vval, string scalar vfreq)
{
	pointer(real matrix) scalar e
	real matrix uc
	real colvector w
	real scalar n, j, noself, last

	if (p->edgelist_sparse_ok()) {
		p->value_counts_to_vars(undirected, vval, vfreq, 0)
		return
	}
	e = p->get_matrix()
	n = rows(*e)
	noself = (p->is_selfloop() == "false")
	uc = J(0, 2, 0)
	last = 0
	for (j = 1; j <= n; j++) {
		w = (*e)[., j]
		if (noself) w[j] = .
		// undirected: each pair once (row >= column)
		if (undirected) w = w[|j \ n|]
		// the two cells of weight 0 keep two distinct values in every column (dropped at the end)
		uc = uc \ nw_group_counts(w \ 0 \ ., J(rows(w), 1, 1) \ 0 \ 0)
		if (rows(uc) > 2 * last + 100000 | j == n) {
			uc = nw_group_counts(uc[., 1], uc[., 2])
			last = rows(uc)
		}
	}
	uc = uc \ (0, 0) \ (., 0)
	uc = nw_group_counts(uc[., 1], uc[., 2])
	// values stored as float come out as typed, then values that coincide afterwards are merged
	uc = nw_group_counts(nw_typedvalue(uc[., 1]) \ 0 \ ., uc[., 2] \ 0 \ 0)
	uc = select(uc, uc[., 2] :> 0)
	st_addobs(rows(uc))
	st_store(., st_addvar("double", vval), uc[., 1])
	st_store(., st_addvar("double", vfreq), uc[., 2])
}

// see rep_EIvar_net() in nwmixing.ado: the permutations act on the stored ties of a large network
real matrix rep_EIattr_net(real scalar reps, pointer(class nw_def scalar) scalar p, real matrix attr)
{
	real matrix el
	real colvector perm, inv, A, intern, extern, tot
	real scalar n, i, total

	if (!nw_ties_only(p)) return(rep_EIattr(reps, p->get_matrix_copy(), attr))
	n = p->get_nodes()
	el = p->edgelist()
	total = rows(el)
	intern = J(reps, 1, 0)
	inv = J(n, 1, .)
	tot = J(reps, 1, total)
	for (i = 1; i <= reps; i++) {
		perm = unorder(n)
		inv[perm] = (1::n)
		A = attr[inv]
		// two missing values are not one group: a tie with a missing value is not counted at all
		intern[i] = sum((A[el[., 1]] :== A[el[., 2]]) :& (A[el[., 1]] :< .))
		if (missing(attr)) tot[i] = sum((A[el[., 1]] :< .) :& (A[el[., 2]] :< .))
	}
	extern = tot :- intern
	return((extern :- intern) :/ (extern :+ intern))
}

real matrix rep_EInet(real scalar reps, real matrix net1, real matrix net2) {
	real scalar nsize, total, EI, i
	real matrix intern, extern, permutationVec, perm_net
	
	net1 = (net1:!=0 :& net1 !=.)
	nsize = cols(net1)
	
	total = nsize * (nsize - 1)
	intern = J(reps, 1, 0)
	extern = J(reps, 1, 0)
	
	for (i = 1; i <= reps; i ++) {
		permutationVec = unorder(nsize)
		perm_net = net1[permutationVec, permutationVec]
		intern[i] = sum(perm_net :== net2)
	}
	extern = total :- intern
	EI = (extern :- intern) :/ (extern :+ intern)
	return(EI)
}

real matrix rep_EIattr(real scalar reps, real matrix net1, real matrix attr) {
	real scalar nsize, total, EI, i
	real matrix tot, intern, extern, permutationVec, perm_net, attr1, attr2
	
	// BUGFIX: this read `net1 != .' (no colon: ONE comparison of the whole matrix, true whenever any cell
	// differs from missing), so the missing diagonal counted as a tie in every cell, total and internal count
	// alike, which shifted the whole simulated E-I distribution and biased the permutation p-value (the same
	// defect nwmixing had until 2026-09-30).  Elementwise now.
	net1 = (net1:!=0 :& net1 :!= .)
	nsize = cols(net1)
	total = sum(net1)
	
	intern = J(reps, 1, 0)
	extern = J(reps, 1, 0)
	tot = J(reps, 1, total)
	
	attr1 = J(1,nsize,attr)
	attr2 = J(nsize,1,attr')
	
	for (i = 1; i <= reps; i ++) {
		permutationVec = unorder(nsize)
		perm_net = net1[permutationVec, permutationVec]
		intern[i] = sum(perm_net :* ((attr1:== attr2) :& (attr1 :< .)))
		if (missing(attr)) tot[i] = sum(perm_net :* ((attr1 :< .) :& (attr2 :< .)))
	}
	extern = tot :- intern
	EI = (extern :- intern) :/ (extern :+ intern)
	return(EI)
}
end

