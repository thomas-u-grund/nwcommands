*! _nwrestorenames: give the rows of the data their node names again (nwsync, id() | byposition)
capture program drop _nwrestorenames
program _nwrestorenames
	syntax anything(name=netname) [, id(varname) byposition]
	if "`id'" != "" & "`byposition'" != "" {
		di as err "options {bf:id()} and {bf:byposition} cannot be combined"
		exit 198
	}
	local idvar `id'
	_nwsyntax `netname', max(1)
	if "`byposition'" != "" {
		capture confirm string variable _nwnode, exact
		if _rc == 0 {
			qui count if _nwnode != ""
			if r(N) > 0 {
				di as err "{p 0 0 2}the data have node names already (variable {bf:_nwnode}), so there is nothing to restore; {bf:nwsync `netname', label} puts the rows into node order{p_end}"
				exit 110
			}
		}
		if _N != `nodes' {
			di as err "{p 0 0 2}{bf:byposition} needs one row per node, in node order: network {bf:`netname'} has `nodes' nodes, the data have `=_N' rows. Use {bf:id()}, or load your data again and merge them by node name.{p_end}"
			exit 459
		}
		mata: nw_restore_names(`netobj'->get_nodenames()')
		di as txt "{p 0 0 2}(node names of network {bf:`netname'} given to the rows by position: row {it:i} is now node {it:i}){p_end}"
	}
	else {
		mata: nw_restore_from(`netobj'->get_nodenames()', "`idvar'")
		if `__nwr_dup' != 0 {
			di as err `"{p 0 0 2}node {bf:`__nwr_dupname'} is in more than one row of variable {bf:`idvar'}; it must name each row's node, and no node twice. Nothing was changed.{p_end}"'
			exit 459
		}
		if `__nwr_matched' == 0 {
			di as err "{p 0 0 2}no value of variable {bf:`idvar'} is the name of a node of network {bf:`netname'} (see {bf:nwname `netname'}, r(labs)). Nothing was changed.{p_end}"
			exit 459
		}
		di as txt "{p 0 0 2}(node names restored from variable {bf:`idvar'}: `__nwr_matched' of `nodes' nodes found their row){p_end}"
		if `__nwr_other' > 0 {
			di as txt "{p 0 0 2}(note: `__nwr_other' rows have a value of {bf:`idvar'} that is no node of the network; check the spelling){p_end}"
		}
	}
	char _dta[nwnamed] 1
end

capture mata: mata drop nw_restore_names()
capture mata: mata drop nw_restore_from()
capture mata: mata drop nw_restore_write()
mata:
// writes the strings s (one per row) into _nwnode, with a width that holds them
void nw_restore_write(string colvector s) {
	string scalar tmp
	real scalar idx

	tmp = st_tempname()
	(void) st_addvar(max(40 \ max(strlen(s))), tmp)
	st_sstore(., tmp, s)
	// (after the new variable: dropping the only variable would drop the observations)
	idx = _st_varindex("_nwnode")
	if (idx < .) st_dropvar(idx)
	st_varrename(tmp, "_nwnode")
}
void nw_restore_names(string colvector names) {
	nw_restore_write(names)
}
// the rows get the values of variable v as their node names. Numbers are node names as they are (1, 2, ...) or with
// the n that nwset puts in front of numeric identifiers (n1, n2, ...)
void nw_restore_from(string colvector names, string scalar v) {
	string colvector s, alt
	real colvector x
	transmorphic A
	real scalar i, k, hits, althits, matched, other, dup
	string scalar dupname

	A = asarray_create()
	for (i = 1; i <= rows(names); i++) asarray(A, names[i], 0)
	if (st_isstrvar(v)) s = st_sdata(., v)
	else {
		x = st_data(., v)
		s = strofreal(x, "%18.0g")
		s = strtrim(s)
		s = s :* (x :< .)
		alt = ("n" :+ s) :* (x :< .)
		hits = althits = 0
		for (i = 1; i <= rows(s); i++) {
			hits = hits + asarray_contains(A, s[i])
			althits = althits + asarray_contains(A, alt[i])
		}
		if (althits > hits) s = alt
	}
	matched = other = dup = 0
	dupname = ""
	for (i = 1; i <= rows(s); i++) {
		if (s[i] == "") continue
		if (!asarray_contains(A, s[i])) other++
		else {
			k = asarray(A, s[i])
			if (k > 0) {
				dup = 1
				dupname = s[i]
			}
			else {
				asarray(A, s[i], i)
				matched++
			}
		}
	}
	st_local("__nwr_matched", strofreal(matched))
	st_local("__nwr_other", strofreal(other))
	st_local("__nwr_dup", strofreal(dup))
	st_local("__nwr_dupname", dupname)
	if (!dup & matched > 0) nw_restore_write(s)
}
end
