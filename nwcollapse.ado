
capture program drop nwcollapse
program nwcollapse
	// when the command stops, the data, the networks and the current network are as before
	unw_defs
	local __nwc_before ""
	local __nwc_cur ""
	capture mata: st_local("__nwc_before", invtokens(`nws'.get_names()))
	capture mata: st_local("__nwc_cur", `nws'.get_current_name())
	preserve
	capture noisily _nwcollapse_main `0'
	local __nwc_rc = _rc
	if `__nwc_rc' {
		local __nwc_after ""
		capture mata: st_local("__nwc_after", invtokens(`nws'.get_names()))
		local __nwc_new : list __nwc_after - __nwc_before
		foreach __nwc_n of local __nwc_new {
			_nwdropexact `__nwc_n'
		}
		if "`__nwc_cur'" != "" capture mata: `nws'.make_current_from_name("`__nwc_cur'")
		exit `__nwc_rc'
	}
	restore, not
	capture confirm number 0
end

capture program drop _nwcollapse_main
program _nwcollapse_main
	syntax [anything] [, generate(string) name(string) replace by(varname) label(varname) *]
	_nwnameopt, name(`name') generate(`generate') replace(`replace')
	// without name(), the network is changed in place: replace is accepted and has nothing to overwrite
	if !`__byname' local replace ""
	
	preserve
	gettoken stat netname : anything, parse(")")
	if "`netname'" == "" {
		local netname "`stat'"
		local stat = "" 
	}
	else {
		local netname = substr("`netname'", 3,.)
		local stat = substr("`stat'",2,.)
	}

	if "`stat'" == "" {
		local stat = "max"
	}
	if "`label'" != "" & "`by'" == "" {
		di "{err}option label() needs option by()"
		exit 198
	}
	_nwsyntax `netname'
	// BUGFIX: collapsing a two-mode network used to silently produce a
	// result reported as an ordinary one-mode network (mode2 flipped
	// from true to false, with no error, warning, or documented
	// behavior) - the row-grouping logic below has no notion of mode at
	// all, so it freely collapsed mode-1 and mode-2 nodes together.
	// Rejected outright with a clear error instead, matching how
	// commands elsewhere in the package that are not meaningful for
	// two-mode networks refuse them explicitly (`errTwoModeUnsupported',
	// 6088, unw_defs.ado - declared package-wide but, until now, never
	// actually used anywhere).
	_nw2guard `netname', cmd(nwcollapse)
	local original `netname'

	// Stata's collapse is applied to the list of ALL dyads (one row per ordered pair of nodes, the zero cells
	// included, since a group's mean or median depends on them); nwtoedge refuses more than 50,000,000 rows.
	// That limit applies to the way through the list of all dyads (see below); sum, mean, max, min and count with by() do not need it.

	
	// the working copy has a temporary name (it cannot clash with a network of the user) and is dropped at the end
	tempname __nwcolcopy
	nwduplicate `original', name(`__nwcolcopy')
	_nwdatasync `__nwcolcopy'
	_nwsyntax `__nwcolcopy'
	local __srcvalued "`valued'"
	// the collapsed network keeps the directedness of the original (nwfromedge
	// would otherwise guess it from whether the collapsed list is symmetric)
	local __dirflag "forcedirected"
	if "`directed'" == "false" local __dirflag "undirected"
	tempvar by_group by_dummy
	gen `by_dummy' = 1
	qui replace `by_dummy' = . if _n > `nodes'
	tempvar running
	gen `running' = _n
	bys `by': egen `by_group' = total(`by_dummy')
	sort `running'
	qui replace _nwnode = "new_" + _nwnode if `by_group' > 1
	// label(): the merged nodes get the value of a node variable as their label; the map from the by()
	// value to the new label is kept in two files and applied to the collapsed edge list below
	tempfile __nwc_mapf __nwc_mapt
	if "`label'" != "" {
		tempvar __nwc_lab __nwc_first __nwc_def __nwc_new __nwc_dup
		capture confirm string variable `label'
		if _rc == 0 {
			qui gen strL `__nwc_lab' = strtrim(`label')
		}
		else {
			local __nwc_vl : value label `label'
			if "`__nwc_vl'" != "" {
				qui decode `label', generate(`__nwc_lab')
			}
			else {
				qui gen strL `__nwc_lab' = string(`label', "%18.0g") if !missing(`label')
			}
			qui replace `__nwc_lab' = strtrim(`__nwc_lab')
		}
		qui replace `__nwc_lab' = "" if `running' > `nodes'
		qui bys `by' (`running'): gen strL `__nwc_first' = `__nwc_lab'[1] if `running' <= `nodes'
		// the default label (first node of the group, prefix new_ for a merged node) where the label variable is empty
		qui bys `by' (`running'): gen strL `__nwc_def' = _nwnode[1] if `running' <= `nodes'
		qui gen strL `__nwc_new' = cond(`__nwc_first' != "", `__nwc_first', `__nwc_def') if `running' <= `nodes'
		sort `running'
		tempname __nwc_fr
		qui frame put `by' `__nwc_new' if `running' <= `nodes', into(`__nwc_fr')
		frame `__nwc_fr' {
			qui bys `by': keep if _n == 1
			qui bys `__nwc_new': gen byte `__nwc_dup' = _N > 1 & _n == 1
			qui count if `__nwc_dup'
			local __nwc_ndup = r(N)
			if `__nwc_ndup' > 0 qui levelsof `__nwc_new' if `__nwc_dup', local(__nwc_dups) clean
			rename `by' `by'_fromid
			rename `__nwc_new' __nwc_nl_from
			qui drop `__nwc_dup'
			qui save `"`__nwc_mapf'"'
			rename `by'_fromid `by'_toid
			rename __nwc_nl_from __nwc_nl_to
			qui save `"`__nwc_mapt'"'
		}
		frame drop `__nwc_fr'
		if `__nwc_ndup' > 0 {
			di "{err}{p 0 0 2}label(`label') gives the same label to more than one group of by(`by'): `__nwc_dups'. Node labels must be unique; use a label variable that differs between the groups.{p_end}"
			exit 198
		}
		sort `running'
	}
	nwname `__nwcolcopy', newlabsfromvar(_nwnode)
	
	// Fast path (sum, mean, max, min, count with by()): the statistic of every pair of groups is computed from the
	// existing ties and the numbers of pairs, so the list of all N*N dyads is never built. It gives the table that
	// nwtoedge ... aggregate followed by collapse gives. Other statistics, options for collapse, a missing by()
	// or many groups (more than 2,000) take the way through the list of all dyads below.
	local __fast 0
	if "`by'" != "" & `"`options'"' == "" & "$NW_COLLAPSE_SLOW" == "" & inlist("`stat'", "sum", "mean", "max", "min", "count") {
		tempvar __gid
		qui egen long `__gid' = group(`by') if `running' <= `nodes', missing
		qui summ `__gid', meanonly
		if r(max) <= 2000 local __fast 1
	}
	if `__fast' {
		local __bytype : type `by'
		mata: nwcol_prep("_nwnode", "`__gid'", "`by'", `nodes')
		nwtoedge `__nwcolcopy', ego(_fromid) alter(_toid) compress
		char _dta[nwtoedge_nodes] ""
		capture noisily mata: nwcol_run("`__nwcolcopy'", "`stat'", ("`directed'" == "false"), "`__bytype'", "`by'")
		local __nwcrc = _rc
		capture mata: mata drop nwcol_names nwcol_gid nwcol_by
		if `__nwcrc' {
			qui nwdrop `__nwcolcopy'
			exit `__nwcrc'
		}
	}
	else {
		if `nodes' * `nodes' > 5e7 {
			di "{err}{p 0 0 2}nwcollapse applies Stata's collapse to every pair of nodes (`=`nodes'*`nodes'' rows for the `nodes' nodes of {bf:`netname'}, zero cells included) and is refused above 50,000,000 rows (7,071 nodes).{p_end}"
			di "{err}{p 0 0 2}Collapse a part of the network (nwsubset, nwkeepnodes) or count the ties between the groups from the edge list ({bf:nwtoedge, compress}) with Stata's {bf:collapse}.{p_end}"
			exit 484
		}
		nwtoedge `__nwcolcopy', egovars(`by') altervars(`by') ego(_fromid) alter(_toid) aggregate
		// Isolate preservation (#5) is for a genuine round trip back to the
		// SAME node set nwtoedge started from - wrong here, where the whole
		// point is collapsing several original nodes into fewer new ones.
		// Left attached, nwfromedge below would "restore" every original
		// node the collapse() step deliberately merged away as if they were
		// lost isolates. Clear it so nwfromedge treats this edgelist as it
		// would any other with no such history.
		char _dta[nwtoedge_nodes] ""

		tempvar _newfrom _newto

		keep _fromid _toid `__nwcolcopy' `by'_fromid `by'_toid
		capture noisily collapse (`stat') `__nwcolcopy' (firstnm) _fromid _toid , by(`by'_fromid `by'_toid) `options'
		if _rc {
			local __nwcrc = _rc
			qui nwdrop `__nwcolcopy'
			exit `__nwcrc'
		}
	}
	if "`label'" != "" {
		qui merge m:1 `by'_fromid using `"`__nwc_mapf'"', keep(1 3) nogenerate
		qui merge m:1 `by'_toid using `"`__nwc_mapt'"', keep(1 3) nogenerate
		qui replace _fromid = __nwc_nl_from if __nwc_nl_from != ""
		qui replace _toid = __nwc_nl_to if __nwc_nl_to != ""
		drop __nwc_nl_from __nwc_nl_to
	}
	
	// name() with the network's own name and replace is the change in place
	if "`generate'" == "`original'" & "`replace'" != "" local generate ""
	if "`generate'" != "" {
		if "`replace'" != "" {
			_nwdropexact `generate'
		}
		qui nwfromedge _fromid _toid `__nwcolcopy', name(`generate') `__dirflag'
	}
	else {
		nwdrop `original'
		qui nwfromedge _fromid _toid `__nwcolcopy', name(`original') `__dirflag'
	}
	// the collapsed network keeps the Valued flag of the original; it becomes valued if the collapse creates values
	// other than 0 and 1 (for example (sum) of a binary network)
	local __tgt "`original'"
	if "`generate'" != "" local __tgt "`generate'"
	_nwsyntax `__tgt', max(1)
	mata: `netobj'->set_valued(("`__srcvalued'" == "true") | `netobj'->check_valued())
	nwdrop `__nwcolcopy'
	restore
end

capture mata: mata drop nwcol_prep()
capture mata: mata drop nwcol_run()
mata:
void nwcol_prep(string scalar nv, string scalar gv, string scalar bv, real scalar n)
{
	external string colvector nwcol_names
	external real colvector nwcol_gid
	external transmorphic colvector nwcol_by
	nwcol_names = st_sdata((1::n), nv)
	nwcol_gid = st_data((1::n), gv)
	if (st_isstrvar(bv)) nwcol_by = st_sdata((1::n), bv)
	else nwcol_by = st_data((1::n), bv)
}

// the table nwtoedge (all dyads) + collapse (stat) by the groups of the two nodes would give, from the ties alone;
// the data in memory is the list of the ties (_fromid, _toid, value; the lower triangle if undirected)
void nwcol_run(string scalar netv, string scalar stat, real scalar und, string scalar bytype, string scalar bv)
{
	external string colvector nwcol_names
	external real colvector nwcol_gid
	external transmorphic colvector nwcol_by
	real scalar n, G, k, i, nt, a, b, g, lo, hi, mid, nrow, r, m, z, val, w
	real colvector v, f, t, cnt, minidx, seen, first, start, flat, fill, rows_a, rows_b
	real matrix S, NZ, NM, MX, MN, R, D, Astar
	string colvector fn, tn, outf, outt
	string scalar ft
	transmorphic scalar H
	transmorphic colvector bf, bt
	real colvector cols, rk, p, PA, SA, bestp

	n = rows(nwcol_names)
	G = max(nwcol_gid)
	nt = st_nobs()
	fn = st_sdata(., "_fromid")
	tn = st_sdata(., "_toid")
	v = st_data(., netv)
	H = asarray_create("string")
	for (i = 1; i <= n; i++) asarray(H, nwcol_names[i], i)
	S = J(G, G, 0); NZ = S; NM = S; MX = J(G, G, .); MN = J(G, G, .)
	for (k = 1; k <= nt; k++) {
		if (!asarray_contains(H, fn[k]) | !asarray_contains(H, tn[k])) _error(3300, "nwcollapse: a tie names a node that is not in the network")
		i = asarray(H, fn[k]); w = asarray(H, tn[k])
		if (i == w) continue
		a = nwcol_gid[i]; b = nwcol_gid[w]
		if (missing(v[k])) NM[a, b] = NM[a, b] + 1
		else if (v[k] != 0) {
			NZ[a, b] = NZ[a, b] + 1
			S[a, b] = S[a, b] + v[k]
			if (missing(MX[a, b])) {
				MX[a, b] = v[k]
				MN[a, b] = v[k]
			}
			else {
				if (v[k] > MX[a, b]) MX[a, b] = v[k]
				if (v[k] < MN[a, b]) MN[a, b] = v[k]
			}
		}
	}
	// groups: sizes, first node, the nodes in order
	cnt = J(G, 1, 0)
	minidx = J(G, 1, .)
	for (i = 1; i <= n; i++) {
		g = nwcol_gid[i]
		cnt[g] = cnt[g] + 1
		if (missing(minidx[g])) minidx[g] = i
	}
	start = J(G + 1, 1, 1)
	for (g = 1; g <= G; g++) start[g + 1] = start[g] + cnt[g]
	flat = J(n, 1, 0)
	fill = start[|1 \ G|]
	for (i = 1; i <= n; i++) {
		g = nwcol_gid[i]
		flat[fill[g]] = i
		fill[g] = fill[g] + 1
	}
	// the list of all dyads is sorted by the names of the two nodes (as text), so the first row of a pair of groups
	// starts at the node of the first group whose name comes first, among those that have a row with the second group
	p = order(nwcol_names, 1)
	rk = J(n, 1, 0)
	rk[p] = (1::n)
	PA = J(n, 1, 0)
	SA = J(n, 1, 0)
	for (g = 1; g <= G; g++) {
		for (i = start[g]; i < start[g + 1]; i++) {
			PA[i] = (i == start[g] ? flat[i] : (rk[flat[i]] < rk[PA[i - 1]] ? flat[i] : PA[i - 1]))
		}
		for (i = start[g + 1] - 1; i >= start[g]; i--) {
			SA[i] = (i == start[g + 1] - 1 ? flat[i] : (rk[flat[i]] < rk[SA[i + 1]] ? flat[i] : SA[i + 1]))
		}
	}
	// rows of the list of all dyads per pair of groups (the diagonal is a row with a missing value)
	D = J(G, G, 0)
	if (und) {
		R = J(G, G, 0)
		seen = J(G, 1, 0)
		for (i = 1; i <= n; i++) {
			g = nwcol_gid[i]
			seen[g] = seen[g] + 1
			R[g, .] = R[g, .] + seen'
			D[g, g] = D[g, g] + 1
		}
	}
	else {
		R = cnt * cnt'
		for (g = 1; g <= G; g++) D[g, g] = cnt[g]
	}
	nrow = 0
	for (a = 1; a <= G; a++) for (b = 1; b <= G; b++) if (R[a, b] > 0) nrow++
	outf = J(nrow, 1, ""); outt = J(nrow, 1, "")
	val = .
	cols = J(nrow, 1, .)
	rows_a = J(nrow, 1, .); rows_b = J(nrow, 1, .)
	first = J(G, 1, .)
	for (g = 1; g <= G; g++) first[g] = flat[start[g]]
	r = 0
	for (a = 1; a <= G; a++) {
		for (b = 1; b <= G; b++) {
			if (R[a, b] <= 0) continue
			r++
			rows_a[r] = a; rows_b[r] = b
			// the first row of the pair in the list
			if (und) {
				// the rows have a node of a that is not before the first node of b (by node number)
				lo = start[a]; hi = start[a + 1] - 1
				while (lo < hi) {
					mid = floor((lo + hi) / 2)
					if (flat[mid] >= minidx[b]) hi = mid
					else lo = mid + 1
				}
				w = SA[lo]
				// the first partner of that node: the node of b with the first name among those not after it
				lo = start[b]; hi = start[b + 1] - 1
				while (lo < hi) {
					mid = ceil((lo + hi) / 2)
					if (flat[mid] <= w) lo = mid
					else hi = mid - 1
				}
				outt[r] = nwcol_names[PA[lo]]
			}
			else {
				w = SA[start[a]]
				outt[r] = nwcol_names[SA[start[b]]]
			}
			outf[r] = nwcol_names[w]
			m = R[a, b] - D[a, b] - NM[a, b]
			z = m - NZ[a, b]
			if (stat == "sum") val = S[a, b]
			else if (stat == "count") val = m
			else if (stat == "mean") val = (m > 0 ? S[a, b] / m : .)
			else if (stat == "max") {
				if (NZ[a, b] > 0) val = (z > 0 ? max((MX[a, b], 0)) : MX[a, b])
				else val = (z > 0 ? 0 : .)
			}
			else {
				if (NZ[a, b] > 0) val = (z > 0 ? min((MN[a, b], 0)) : MN[a, b])
				else val = (z > 0 ? 0 : .)
			}
			cols[r] = val
		}
	}
	st_dropvar(.)
	st_addobs(nrow)
	ft = "str" + strofreal(max((1, max(strlen(nwcol_names)))))
	if (max(strlen(nwcol_names)) > 2045) ft = "strL"
	(void) st_addvar(("double", ft, ft, bytype, bytype), (netv, "_fromid", "_toid", bv + "_fromid", bv + "_toid"))
	st_store(., netv, cols)
	st_sstore(., "_fromid", outf)
	st_sstore(., "_toid", outt)
	if (substr(bytype, 1, 3) == "str") {
		bf = J(nrow, 1, ""); bt = bf
		for (r = 1; r <= nrow; r++) {
			bf[r] = nwcol_by[first[rows_a[r]]]
			bt[r] = nwcol_by[first[rows_b[r]]]
		}
		st_sstore(., bv + "_fromid", bf)
		st_sstore(., bv + "_toid", bt)
	}
	else {
		bf = J(nrow, 1, .); bt = bf
		for (r = 1; r <= nrow; r++) {
			bf[r] = nwcol_by[first[rows_a[r]]]
			bt[r] = nwcol_by[first[rows_b[r]]]
		}
		st_store(., bv + "_fromid", bf)
		st_store(., bv + "_toid", bt)
	}
}
end
