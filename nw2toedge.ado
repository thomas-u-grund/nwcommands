capture program drop nw2toedge
program nw2toedge
	version 9
	syntax [anything(name=netname)][, isolates0 compress upper egovars(varlist) altervars(varlist)  ///
	ego(name) alter(name) full ignore2mode ALLpairs]

	unw_defs
	_nwsyntax `netname', max(9999)
	local nets `netname'
	// a two-mode network is written as its ties by default (a row for every pair of nodes of different modes,
	// zero cells included, is what allpairs gives): read back with nwfromedge, twomode or nw2fromedge the list
	// then gives the same network
	if "`is2mode'" == "true" & "`allpairs'" == "" {
		local compress compress
	}


	if "`ego'" == "" {
		local ego = "`nw_ego'"
	}
	if "`alter'" == "" {
		local alter = "`nw_alter'"
	}

	foreach net in `nets' {
		_nwdatasync `net'
	}

	// Deal with two-mode networks
	if "`is2mode'" == "true"  & "`ignore2mode'" == ""{
		local egovars "`nw_mode' `egovars'"
		local altervars "`nw_mode' `altervars'"
	}

	// Handle attributes of nodes
	qui if "`egovars'" != "" {
		preserve
		tempfile fromfile
		keep `nw_nodename' `egovars'
		foreach var of varlist `egovars' {
			rename `var' `var'`ego'
		}
		save `fromfile'
		restore
	}

	qui if "`altervars'" != "" {
		preserve
		tempfile tofile
		keep `nw_nodename' `altervars'
		foreach var of varlist `altervars' {
			rename `var' `var'`alter'
		}
		save `tofile'
		restore
	}


	// Check if there is at least one directed network in the list
	qui foreach net in `nets' {
		_nwsyntax `net'
		if "`directed'" == "true" {
			local full = "full"
		}
	}

	local i = 0
	local __early 0
	qui foreach net in `nets' {
		_nwsyntax `net'
		tempfile __nwedgelist`i'

		if "`upper'" != "" & "`directed'" == "true" {
			noi di "{txt}Warning! Network {res}`net'{txt} is directed. Option {res}upper{txt} surpressed."
		}
		// compress with ONE network: list only the stored ties (see nwtoedge);
		// otherwise every dyad - of a two-mode network only those between
		// the modes, the only ones kept at the end
		local __sparseok 0
		local __cross = ("`is2mode'" == "true" & "`ignore2mode'" == "" & `: word count `nets'' == 1)
		if "`compress'" != "" & `: word count `nets'' == 1 {
			if `__cross' {
				mata: st_local("__sparseok", strofreal(`netobj'->edgelist_sparse_ok_cross()))
			}
			else {
				mata: st_local("__sparseok", strofreal(`netobj'->edgelist_sparse_ok()))
			}
		}
		if `__sparseok' {
			mata: __nwedgelist`i' = (`netobj'->get_edgelist_sparse((("`upper'" != "" | "`directed'" == "false") & "`full'" == "")))[,(1::5)]
			preserve
			drop _all
			tempvar include
			tempvar transp
			getmata (`ego' `alter' `net' `include' `transp') = __nwedgelist`i', force
			destring `include', replace force
			capture drop if `include' != 1
			capture drop `include'
			destring `net', replace force
			mata: mata drop __nwedgelist`i'
			save `__nwedgelist`i''
			restore
			local __early 1
		}
		else {
			preserve
			drop _all
			// ego, alter and value straight into variables (see nwtoedge)
			mata: `netobj'->edgelist_full_to_vars((("`upper'" != "" | "`directed'" == "false") & "`full'" == ""), "`ego'", "`alter'", "`net'", `__cross')
			compress `net'
			save `__nwedgelist`i''
			restore
			if `__cross' local __early 1
		}
		local i = `i' + 1
	}

	qui drop _all
	qui use `__nwedgelist0'

	qui forvalues j = 1/`=`i'-1' {
		merge m:n (`ego' `alter') using `__nwedgelist`j'', nogenerate
	}

	// two-mode network: the mode-1 node of a tie between the modes is always
	// _ego and the mode-2 node _alter (nw2fromedge _ego _alter rebuilds it)
	// not with full, which lists both (i,j) and (j,i): turning the second one round would list each tie twice
	if "`is2mode'" == "true" & "`ignore2mode'" == "" & "`full'" == "" {
		local __tw_first : word 1 of `nets'
		_nwsyntax `__tw_first'
		mata: nw2toedge_mode1ego("`ego'", "`alter'", `netobj'->get_nodenames(), `netobj'->get_modes())
	}

	qui if trim("`egovars'") != "" {
		capture drop `nw_nodename'
		gen `nw_nodename' = `ego'
		merge m:n (`nw_nodename') using `fromfile', nogenerate `=cond(`__early', "keep(master match)", "")'
	}
	qui if trim("`altervars'") != "" {
		capture drop `nw_nodename'
		gen `nw_nodename' = `alter'
		merge m:n (`nw_nodename') using `tofile', nogenerate `=cond(`__early', "keep(master match)", "")'
	}
	capture drop `nw_nodename'
	// an edge list has no node rows: the data are not data that lost their node names
	char _dta[nwnamed]
	sort `ego' `alter'
	qui if "`compress'" != "" {
		tempvar t
		gen `t' = 0
		foreach net in `nets' {
			replace `t' = `t' + abs(`net')
		}
		drop if `t' == 0
	}

	foreach net in `nets' {
		capture drop if `net' == `missing2'
	}
	// BUGFIX: this used to run unconditionally, but the `nw_mode'`ego'/
	// `nw_mode'`alter' variables it references only exist when the
	// two-mode block above (line ~94) actually ran - which it
	// deliberately skips when `ignore2mode' is given, since the whole
	// point of that option is to bypass 2-mode-specific handling. Any
	// two-mode network combined with `ignore2mode' crashed ("variable
	// not found") as a result - a completely ordinary, easily-triggered
	// combination. Guarded with the same condition as the block that
	// actually creates those variables.
	if "`is2mode'" == "true" & "`ignore2mode'" == "" {
		qui keep if `nw_mode'`ego' != `nw_mode'`alter'
	}

	// level labels and the modes of isolated nodes travel with the list (nw2fromedge restores them)
	if `: word count `nets'' == 1 & "`is2mode'" == "true" {
		_nwsyntax `nets', max(1)
		mata: st_local("__tm_d1", `netobj'->get_description_mode1())
		mata: st_local("__tm_d2", `netobj'->get_description_mode2())
		char _dta[nwtoedge_mode1desc] `"`__tm_d1'"'
		char _dta[nwtoedge_mode2desc] `"`__tm_d2'"'
		mata: st_local("__tm_iso", nw_isolate_modes_string(`netobj'))
		char _dta[nwtoedge_modes] `"`__tm_iso'"'
		mata: st_local("__tm_all", `netobj'->get_isolate_source_string())
		if `"`__tm_all'"' != "" char _dta[nwtoedge_nodes] `"`__tm_all'"'
	}
end

capture mata: mata drop nw2toedge_mode1ego()
mata:
void nw2toedge_mode1ego(string scalar ev, string scalar av, string rowvector nm, string rowvector md)
{
	transmorphic A
	string colvector e, a
	real colvector sw
	real scalar i
	string scalar ie, ia

	A = asarray_create()
	asarray_notfound(A, "")
	for (i = 1; i <= min((cols(nm), cols(md))); i++) asarray(A, nm[i], md[i])
	e = st_sdata(., ev)
	a = st_sdata(., av)
	sw = J(rows(e), 1, 0)
	for (i = 1; i <= rows(e); i++) {
		ie = asarray(A, e[i])
		ia = asarray(A, a[i])
		sw[i] = (ie == "2" & ia == "1")
	}
	if (!any(sw)) return
	sw = selectindex(sw)
	// both id variables get the same width, so that no label is cut
	if (st_vartype(ev) != st_vartype(av) & st_vartype(ev) != "strL" & st_vartype(av) != "strL") {
		stata("quietly recast str" + strofreal(max((strtoreal(substr(st_vartype(ev), 4, .)), strtoreal(substr(st_vartype(av), 4, .))))) + " " + ev + " " + av)
	}
	st_sstore(sw, ev, a[sw])
	st_sstore(sw, av, e[sw])
}
end
