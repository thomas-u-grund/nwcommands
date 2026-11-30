*! _nwrowalign: make sure node attributes are read in a network's node order
capture program drop _nwrowalign
program _nwrowalign
	// _nwrowalign net1 [net2 ...]
	//
	// Commands such as nwsaom and nwergm read node attributes by row
	// position (st_data(1::nodes, var)), so rows 1..nodes of the data
	// must be in the node order of the network(s) being analysed.
	// Declaring a network whose node order differs (e.g. a different
	// node set) re-sorts the rows (datasync), which leaves the rows out
	// of the node order of the networks declared before it.  This
	// helper
	//   (1) refuses networks that list their nodes in different orders
	//       (their matrices would be combined position by position), and
	//   (2) re-sorts the rows into the first network's node order when
	//       they are not in it already (attributes move with their node
	//       labels, so nothing is misaligned), with a note.
	syntax anything(name=netnames)
	unw_defs
	gettoken first rest : netnames
	_nwsyntax `first', max(1) other(ra0)
	local i 0
	foreach net of local rest {
		local ++i
		_nwsyntax `net', max(1) other(ra`i')
		mata: st_local("__same", strofreal(nw_same_nodeorder(`ra0netobj', `ra`i'netobj')))
		if `__same' != 1 {
			di "{err}{p 0 0 2}networks {bf:`first'} and {bf:`net'} do not list the same nodes in the same order; declare them with the same node labels in the same order.{p_end}"
			exit 198
		}
	}
	mata: st_local("__al", strofreal(nw_rows_aligned(`ra0netobj', "`nw_nodename'")))
	// rows after the node rows that name a node again: the rows cannot be matched (which of the two holds the values?)
	if `__al' == 1 & _N > `ra0nodes' {
		capture confirm string variable `nw_nodename', exact
		if _rc == 0 {
			mata: st_local("__dup", nw_rows_repeated(`ra0netobj'->get_nodenames(), "`nw_nodename'"))
			if `"`__dup'"' != "" {
				di as err `"{p 0 0 2}node {bf:`__dup'} of network {bf:`first'} is in more than one row of the data (variable {bf:`nw_nodename'}), so the rows cannot be matched to the nodes. The data must have one row per node: drop the extra rows, or reshape the data to wide form.{p_end}"'
				exit 459
			}
		}
	}
	// without node names nothing says that the rows are in order: _nwdatasync decides (and stops for data that
	// cannot be matched)
	local __named 0
	capture confirm string variable `nw_nodename', exact
	if _rc == 0 {
		qui count if `nw_nodename' != ""
		local __named = r(N) > 0
	}
	if !`__named' & _N > 0 {
		_nwdatasync `first'
		local __al 1
	}
	if `__al' != 1 {
		qui _nwdatasync `first'
		mata: st_local("__al", strofreal(nw_rows_aligned(`ra0netobj', "`nw_nodename'")))
		if `__al' != 1 {
			di "{err}{p 0 0 2}the rows of the data are not in the node order of network {bf:`first'} (variable {bf:`nw_nodename'}), so node attributes cannot be matched to its nodes; see {help _nwdatasync}.{p_end}"
			exit 459
		}
		di "{txt}(data sorted into the node order of network {res}`first'{txt})"
	}
end

capture mata: mata drop nw_rows_repeated()
mata:
// the first node name that appears again in a row after the node rows (rows 1..n hold the names in node order)
string scalar nw_rows_repeated(string rowvector names, string scalar v)
{
	string colvector rest
	transmorphic A
	real scalar i, n

	n = cols(names)
	rest = st_sdata((n + 1 :: st_nobs()), v)
	A = asarray_create()
	for (i = 1; i <= n; i++) asarray(A, names[i], 1)
	for (i = 1; i <= rows(rest); i++) {
		if (rest[i] != "") if (asarray_contains(A, rest[i])) return(rest[i])
	}
	return("")
}
end
