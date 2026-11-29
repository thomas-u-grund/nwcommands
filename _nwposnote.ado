*! _nwposnote: say so when two networks that are combined node by node do not list the same nodes
capture program drop _nwposnote
program _nwposnote
	// _nwposnote net1 net2 [net3 ...]
	//
	// Networks with the same node names share one node order (nw_align_to_networks() in unw_core.do). When the sets
	// of names differ, node i of one network can only be compared with node i of the other: say so. The same when
	// the same names still stand in another order (two-mode networks that put a name in different modes, or a
	// network replaced by nwreplacemat). Nothing is said for the temporary networks of commands and networks of different size. r() is
	// left alone.
	tempname held
	_return hold `held'
	capture noisily _nwposnote_work `0'
	local rc = _rc
	_return restore `held'
	if `rc' exit `rc'
end

capture program drop _nwposnote_work
program _nwposnote_work
	syntax anything(name=netnames)
	gettoken first rest : netnames
	if substr("`first'", 1, 2) == "__" exit
	_nwsyntax `first', max(1) other(pa)
	local done "`first'"
	local i 0
	foreach net of local rest {
		if substr("`net'", 1, 2) == "__" | `: list net in done' continue
		local done "`done' `net'"
		local ++i
		_nwsyntax `net', max(1) other(pb`i')
		mata: st_local("diff", strofreal(nw_names_differ(`panetobj'->get_nodenames(), `pb`i'netobj'->get_nodenames())))
		if `diff' == 2 {
			noisily di as txt "{p 0 0 2}(note: networks {bf:`first'} and {bf:`net'} have node names in common but list them in another order; node i of one is compared with node i of the other, not name with name; see {help nwattributes}.){p_end}"
		}
		if `diff' == 1 {
			noisily di as txt "{p 0 0 2}(note: networks {bf:`first'} and {bf:`net'} do not have the same node names; node i of one is compared with node i of the other; see {help nwattributes}.){p_end}"
		}
	}
end

capture mata: mata drop nw_names_differ()
mata:
// 0: the same names in the same order (or another size); 1: other names; 2: the same names in another order
real scalar nw_names_differ(string rowvector a, string rowvector b) {
	if (cols(a) != cols(b)) return(0)
	if (a == b) return(0)
	if (sort(a', 1) == sort(b', 1)) return(2)
	return(1)
}
end
