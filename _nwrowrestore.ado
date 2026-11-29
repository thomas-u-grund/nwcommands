*! _nwrowrestore: restore the node order of data that were sorted, before a new network is built from them
capture program drop _nwrowrestore
program _nwrowrestore
	// A command that builds a NEW network from a node variable (nwexpand
	// without network()) has no network of its own to align to.  When the
	// rows carry the node names of a network in memory but no longer in its
	// node order (after sort or merge), they are put back into that order
	// first; otherwise node i of the new network would be row i of the
	// sorted data while its name would belong to another node.  The current
	// network is tried first.  Rows that follow the order of any network,
	// or that carry no network's node names, are left as they are.
	unw_defs
	capture confirm string variable `nw_nodename'
	if _rc exit
	capture _nwsyntax, other(rr)
	if _rc exit
	local current "`rrnetname'"
	_nwsyntax _all, max(999999) other(ra)
	local nets : list current | ranetname
	// rows that are in the node order of some network carry an order to keep
	foreach net of local nets {
		_nwsyntax `net', max(1) other(rn)
		if `rnnodes' > _N continue
		mata: st_local("__al", strofreal(nw_rows_aligned(`rnnetobj', "`nw_nodename'")))
		if `__al' == 1 exit
	}
	// otherwise: the first network (the current one first) whose node names are exactly the names in the data
	foreach net of local nets {
		_nwsyntax `net', max(1) other(rn)
		mata: st_local("__same", strofreal(sort(select(st_sdata(., "`nw_nodename'"), st_sdata(., "`nw_nodename'") :!= ""), 1) == sort((`rnnetobj'->get_nodenames())', 1)))
		if `__same' == 1 {
			_nwrowalign `net'
			exit
		}
	}
end
