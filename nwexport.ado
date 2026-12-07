
capture program drop nwexport
program nwexport, rclass
	version 9
	syntax [anything(name=netname)], type(string) [FName(string asis) replace AGGregate ATTRibutes(varlist)]	
	
	_nwsyntax `netname', max(1)
	_opts_oneof "pajek ucinet gml edgelist graphml gexf dot vna" "type" "`type'" 6556

	// a temporal network: only the edge list can hold the times; the other formats refuse unless the aggregation over
	// all times is asked for
	if "`istemporal'" == "true" & "`aggregate'" == "" {
		if "`type'" != "edgelist" | "`is2mode'" == "true" {
			if "`type'" == "edgelist" {
				di "{err}{p 0 0 2}Network {bf:`netname'} is temporal (`temporaltype'): the edge list of a two-mode network cannot hold times. Use {help nwsave} to keep the temporal network, or specify {bf:aggregate} to export the ties aggregated over all times.{p_end}"
			}
			else {
				di "{err}{p 0 0 2}Network {bf:`netname'} is temporal (`temporaltype'): the format {bf:`type'} cannot hold times. Use {bf:type(edgelist)} to write the times (one-mode networks), {help nwsave} to keep the temporal network, or specify {bf:aggregate} to export the ties aggregated over all times.{p_end}"
			}
			exit 198
		}
	}

	if `"`fname'"' == "" {
		local fname = "`netname'"
	}
	// fname() may be given in quotes, and with the ending of the format (which is added in any case)
	if substr(`"`fname'"', 1, 2) == char(96) + char(34) local fname = substr(`"`fname'"', 3, length(`"`fname'"') - 4)
	else if substr(`"`fname'"', 1, 1) == char(34) local fname = substr(`"`fname'"', 2, length(`"`fname'"') - 2)
	local __nwx_end = cond("`type'" == "pajek", ".net", cond("`type'" == "ucinet", ".dl", cond("`type'" == "gml", ".gml", cond("`type'" == "edgelist", ".txt", cond("`type'" == "graphml", ".graphml", cond("`type'" == "gexf", ".gexf", cond("`type'" == "dot", ".dot", cond("`type'" == "vna", ".vna", ""))))))))
	if "`__nwx_end'" != "" & lower(substr(`"`fname'"', -length("`__nwx_end'"), .)) == "`__nwx_end'" {
		local fname = substr(`"`fname'"', 1, length(`"`fname'"') - length("`__nwx_end'"))
	}

	di `"{txt}Exporting network: {it:`netname'}"'
	// the data synchronisation of the writers may move a variable: keep the order
	local __nwx_order ""
	if c(k) > 0 unab __nwx_order : _all
	local ending ""
	local __nwx_rc 0
	if "`type'" == "pajek" {
		 capture noisily qui _nwexport_pajek `netname', fname(`fname') `replace'
		 local __nwx_rc = _rc
		 local ending ".net"
	}
	if "`type'" == "ucinet" {
		 capture noisily qui _nwexport_ucinet `netname', fname(`fname') `replace'
		 local __nwx_rc = _rc
		 local ending ".dl"
	}
	if "`type'" == "gml" {
		 capture noisily qui _nwexport_gml `netname', fname(`fname') `replace'
		 local __nwx_rc = _rc
		 local ending ".gml"
	}
	if "`type'" == "edgelist" {
		 capture noisily qui _nwexport_edgelist `netname', fname(`fname') `replace' `aggregate'
		 local __nwx_rc = _rc
		 local ending ".txt"
	}
	if inlist("`type'", "graphml", "gexf", "dot", "vna") {
		 capture noisily qui _nwexport_xchg `type' `netname', fname(`fname') `replace' attributes(`attributes')
		 local __nwx_rc = _rc
		 local ending ".`type'"
	}
	if "`__nwx_order'" != "" capture order `__nwx_order'
	if `__nwx_rc' exit `__nwx_rc'
	mata: st_local("__nwx_q", strofreal(any(strpos(`netobj'->get_nodenames(), char(34)))))
	if `__nwx_q' {
		di "{txt}{p 0 0 2}(note: double quotes in node names are written as apostrophes){p_end}"
	}
	di `"{txt}Saved as file: {it:`fname'`ending'}"'
end


capture program drop _nwexport_pajek
program _nwexport_pajek
	syntax [anything(name=netname)], fname(string) [replace]
	
	unw_defs
	_nwsyntax `netname'
	_nwdatasync `netname'
	
	tempvar _running
	tempfile f
	
	preserve
	keep if _n <= `nodes'
	// a two-mode network is written in Pajek's bipartite form: "*Vertices n n1", the n1 nodes of the first mode come
	// first, and every tie is listed from its first-mode node to its second-mode node
	local __n1 0
	if "`is2mode'" == "true" {
		tempvar __md __ord
		_nwexport_modevar `nw_mode', generate(`__md')
		qui count if `__md' == 1
		local __n1 = r(N)
		gen long `__ord' = _n
		sort `__md' `__ord'
	}
	gen `_running' = _n
	// labels are written in double quotes, so a double quote inside a label becomes an apostrophe
	tempvar __lab
	gen strL `__lab' = subinstr(`nw_nodename', char(34), "'", .)
	qui compress `__lab'
	keep `nw_nodename' `_running' `__lab'
	save `f', replace
	tempname expfile

	// the file is created (and refused if it exists without replace) here;
	// the vertex block and the tie rows are then written in blocks by Mata
	file open `expfile' using "`fname'.net", write `replace'
	file close `expfile'
	if "`is2mode'" == "true" {
		mata: nw_exp_pajek_vertices(st_local("fname") + ".net", "`__lab'", `nodes', `__n1')
	}
	else {
		mata: nw_exp_pajek_vertices(st_local("fname") + ".net", "`__lab'", `nodes')
	}
	drop `__lab'

	qui nwtoedge `netname', compress aggregate
	qui keep if `netname' != 0
	// merge m:1 orders the rows of one alter arbitrarily; fix the order
	// (by alter label, then ego label) so a file is reproducible
	tempvar _rk
	sort `nw_alter' `nw_ego'
	gen long `_rk' = _n
	gen `nw_nodename' = `nw_ego'
	merge m:1 `nw_nodename' using `f'
	drop if _merge != 3
	drop _merge 
	drop `nw_ego'
	rename `_running' `nw_ego'
	drop `nw_nodename'
	
	gen `nw_nodename' = `nw_alter'
	merge m:1 `nw_nodename' using `f'
	drop if _merge != 3
	drop _merge `nw_alter'
	rename `_running' `nw_alter'
	drop `nw_nodename'
	local ties = _N
	drop if `netname' == .
	if "`is2mode'" == "true" {
		tempvar __a
		qui gen double `__a' = `nw_ego'
		qui replace `nw_ego' = `nw_alter' if `__a' > `__n1'
		qui replace `nw_alter' = `__a' if `__a' > `__n1'
	}
	sort `_rk'
	local __head "*Edges"
	if "`directed'" == "true" local __head "*Arcs"
	// a binary one-mode network is written without tie values, so that it is read back as binary
	if "`valued'" == "false" & "`is2mode'" != "true" {
		mata: nwx_exp_pairs(st_local("fname") + ".net", "`nw_ego'", "`nw_alter'", 0, "`__head'", char(10))
	}
	else {
		mata: nwx_exp_ties(st_local("fname") + ".net", "`nw_ego'", "`nw_alter'", "`netname'", 0, "`__head'", char(10))
	}
	restore
	// the level labels of a two-mode network: Pajek's format has no place for mode names, but a comment line
	// (starting with %) is ignored by Pajek and by the other readers; nwimport reads the labels back from it
	if "`is2mode'" == "true" {
		_nwexport_levels `netname'
		if "`r(has)'" == "1" {
			tempfile __tmp
			mata: nwx_insert_lines(st_local("fname") + ".net", st_local("__tmp"), "pajek", st_global("r(d1)"), st_global("r(d2)"))
			qui copy "`__tmp'" "`fname'.net", replace
		}
	}
end


capture program drop _nwexport_ucinet
program _nwexport_ucinet
	syntax [anything(name=netname)], fname(string) [replace]
	
	unw_defs
	_nwsyntax `netname'
	_nwdatasync `netname'
	// a two-mode network is written as a rectangular matrix (nr rows = first mode, nc columns = second mode) with
	// row and column labels; nwimport reads it back as a two-mode network
	if "`is2mode'" == "true" {
		capture confirm file "`fname'.dl"
		if _rc == 0 & "`replace'" == "" {
			di "{err}file `fname'.dl already exists"
			exit 602
		}
		mata: nwx_exp_ucinet_rect(st_local("fname") + ".dl", `netobj')
		exit
	}
	
	tempvar _running
	tempfile f
	
	preserve
	keep if _n <= `nodes'
	gen `_running' = _n
	keep `nw_nodename' `_running'
	save `f', replace
	tempname expfile
	
	file open `expfile' using "`fname'.dl", write `replace'
	file close `expfile'
	// labels with a blank are written in double quotes
	mata: nwx_exp_ucinet_head(st_local("fname") + ".dl", `netobj'->get_nodenames())

	qui nwtoedge `netname', compress aggregate
	qui keep if `netname' != 0
	// merge m:1 orders the rows of one alter arbitrarily; fix the order
	// (by alter label, then ego label) so a file is reproducible
	tempvar _rk
	sort `nw_alter' `nw_ego'
	gen long `_rk' = _n
	gen `nw_nodename' = `nw_ego'
	merge m:1 `nw_nodename' using `f'
	drop if _merge != 3
	drop _merge 
	drop `nw_ego'
	rename `_running' `nw_ego'
	drop `nw_nodename'
	
	gen `nw_nodename' = `nw_alter'
	merge m:1 `nw_nodename' using `f'
	drop if _merge != 3
	drop _merge `nw_alter'
	rename `_running' `nw_alter'
	drop `nw_nodename'
	local ties = _N
	drop if `netname' == .
	sort `_rk'
	if "`valued'" == "false" {
		mata: nwx_exp_pairs(st_local("fname") + ".dl", "`nw_ego'", "`nw_alter'", ("`directed'" == "false"), "", char(10))
	}
	else {
		mata: nwx_exp_ties(st_local("fname") + ".dl", "`nw_ego'", "`nw_alter'", "`netname'", ("`directed'" == "false"), "", char(10))
	}
	restore
end


// GML export - matches the token-based dialect nwimport's own
// _nwimport_gml() parses (a `graph [ node [ id N label "..." ] edge [
// source N target N ] ]' subset, not the full GML spec): a plain,
// minimal writer, following the exact same nwtoedge-based row-building
// pattern _nwexport_pajek/_nwexport_ucinet already use above. Edge
// weight is written as a `value' attribute (real GML practice) but
// nwimport's own GML reader never reads it back - disclosed in this
// file's own .sthlp, not silently lost.
capture program drop _nwexport_gml
program _nwexport_gml
	syntax [anything(name=netname)], fname(string) [replace]

	unw_defs
	_nwsyntax `netname'
	_nwdatasync `netname'

	tempname expfile
	file open `expfile' using "`fname'.gml", write `replace'
	file close `expfile'
	tempvar __lab
	qui gen strL `__lab' = subinstr(`nw_nodename', char(34), "'", .)
	qui compress `__lab'
	if "`is2mode'" == "true" {
		// the attribute nwmode (1 or 2) of every node keeps the two modes
		tempvar __md
		_nwexport_modevar `nw_mode', generate(`__md')
		mata: nw_exp_gml_nodes(st_local("fname") + ".gml", ("`directed'" == "true"), "`__lab'", `nodes', "`__md'")
	}
	else {
		mata: nw_exp_gml_nodes(st_local("fname") + ".gml", ("`directed'" == "true"), "`__lab'", `nodes')
	}
	drop `__lab'

	// `nw_ego'/`nw_alter' (nwtoedge's own output) are node LABELS, not
	// numeric positions (confirmed directly the same way
	// _nwexport_pajek's own header comment already documents) - GML's
	// `source'/`target' need the numeric `id' declared in each node
	// block above, so labels are remapped back to 1..`nodes' the same
	// merge-against-a-name/position-lookup-table way _nwexport_pajek
	// already does, not reimplemented differently.
	tempvar _running
	tempfile f
	preserve
	keep if _n <= `nodes'
	gen `_running' = _n
	keep `nw_nodename' `_running'
	save `f', replace

	qui nwtoedge `netname', compress aggregate
	// `!= 0' alone lets nwtoedge's own diagonal self-rows through
	// whenever they hold a MISSING tie value rather than a real 0 (`.'
	// is not `== 0') - confirmed directly (a real, self-loop-free test
	// network still exported a spurious "Alice Alice ." edge) - matches
	// _nwexport_pajek's own already-correct `drop if `netname' == .'
	// step (further down that program), not reimplemented differently.
	qui keep if `netname' != 0 & `netname' != .
	tempvar _rk
	sort `nw_alter' `nw_ego'
	gen long `_rk' = _n
	gen `nw_nodename' = `nw_ego'
	merge m:1 `nw_nodename' using `f'
	drop if _merge != 3
	drop _merge `nw_ego' `nw_nodename'
	rename `_running' `nw_ego'

	gen `nw_nodename' = `nw_alter'
	merge m:1 `nw_nodename' using `f'
	drop if _merge != 3
	drop _merge `nw_alter' `nw_nodename'
	rename `_running' `nw_alter'

	sort `_rk'
	if "`valued'" == "false" & "`is2mode'" != "true" {
		mata: nwx_exp_gml_pairs(st_local("fname") + ".gml", "`nw_ego'", "`nw_alter'")
	}
	else {
		mata: nwx_exp_gml_edges(st_local("fname") + ".gml", "`nw_ego'", "`nw_alter'", "`netname'")
	}
	restore
	// the level labels of a two-mode network are graph attributes (nwmodelabel1, nwmodelabel2), written after the
	// line "directed"
	if "`is2mode'" == "true" {
		_nwexport_levels `netname'
		if "`r(has)'" == "1" {
			tempfile __tmp
			mata: nwx_insert_lines(st_local("fname") + ".gml", st_local("__tmp"), "gml", st_global("r(d1)"), st_global("r(d2)"))
			qui copy "`__tmp'" "`fname'.gml", replace
		}
	}
end


// Plain tab-delimited (ego, alter, value) edgelist export - node
// LABELS, not positions (unlike pajek/gml above, which both need a
// numeric vertex id) - matches nwimport's own type(edgelist) default
// tab-delimited auto-detection (_nwimport_edgelist.ado) directly, no
// numeric id/lookup step needed on either side of the round-trip.
capture program drop _nwexport_edgelist
program _nwexport_edgelist
	syntax [anything(name=netname)], fname(string) [replace AGGregate]

	unw_defs
	_nwsyntax `netname'
	// temporal network: one row per event (snapshot observation, interval) with the time column(s) last:
	// ego alter [value] time, or ego alter [value] start end; nwimport reads it back with the option eventtime, time or interval
	if "`istemporal'" == "true" & "`aggregate'" == "" {
		local __tx_type "`temporaltype'"
		preserve
		qui nwtoedge `netname', time ego(ego) alter(alter)
		if "`__tx_type'" == "interval" local __tx_cols "_start _end"
		else local __tx_cols "_time"
		capture confirm variable _value
		local __tx_v = cond(_rc == 0, "_value", "")
		keep ego alter `__tx_v' `__tx_cols'
		foreach __tx_x in ego alter {
			capture confirm string variable `__tx_x'
			if _rc == 0 qui replace `__tx_x' = subinstr(`__tx_x', char(34), "'", .)
		}
		order ego alter `__tx_v' `__tx_cols'
		export delimited using "`fname'.txt", delimiter(tab) novarnames `replace'
		restore
		exit
	}
	_nwdatasync `netname'
	_nwexport_levels `netname'
	local __lv1 `"`r(d1)'"'
	local __lv2 `"`r(d2)'"'
	local __haslv = ("`r(has)'" == "1")

	preserve
	qui nwtoedge `netname', compress aggregate
	// `!= 0' alone lets nwtoedge's own diagonal self-rows through
	// whenever they hold a MISSING tie value rather than a real 0 - see
	// _nwexport_gml's own identical comment above.
	qui keep if `netname' != 0 & `netname' != .
	// `nw_ego'/`nw_alter' (nwtoedge's own output) are ALREADY the node
	// LABELS themselves (confirmed directly - a string-labeled test
	// network's own `_ego'/`_alter' held "Alice"/"Bob", not a numeric
	// position), unlike pajek/gml's own numeric vertex-id requirement -
	// no lookup/remapping needed here at all, matching nwimport's own
	// type(edgelist) importer, which reads ego/alter as plain labels.
	rename `netname' value
	if "`is2mode'" == "true" {
		// a two-mode network: every row runs from the first-mode node to the second-mode node and carries the two mode
		// numbers (1 and 2) in two more columns; nwimport recognises the five columns
		tempvar __swap __t
		qui gen str244 `__t' = `nw_ego'
		qui gen byte `__swap' = (`nw_mode'`nw_ego' == "2")
		qui replace `nw_ego' = `nw_alter' if `__swap'
		qui replace `nw_alter' = `__t' if `__swap'
		keep `nw_ego' `nw_alter' value
		qui replace `nw_ego' = subinstr(`nw_ego', char(34), "'", .)
		qui replace `nw_alter' = subinstr(`nw_alter', char(34), "'", .)
		// the two columns hold the numbers 1 and 2, or the level labels of the network when it has any (then
		// nwimport restores the labels)
		if `__haslv' {
			qui gen str244 mode_ego = `"`__lv1'"'
			qui gen str244 mode_alter = `"`__lv2'"'
		}
		else {
			qui gen byte mode_ego = 1
			qui gen byte mode_alter = 2
		}
		rename `nw_ego' ego
		rename `nw_alter' alter
		order ego alter value mode_ego mode_alter
		export delimited using "`fname'.txt", delimiter(tab) novarnames `replace'
		restore
		exit
	}
	keep `nw_ego' `nw_alter' value
	qui replace `nw_ego' = subinstr(`nw_ego', char(34), "'", .)
	qui replace `nw_alter' = subinstr(`nw_alter', char(34), "'", .)
	// a binary network: ego and alter only, read back as binary
	if "`valued'" == "false" drop value
	rename `nw_ego' ego
	rename `nw_alter' alter
	export delimited using "`fname'.txt", delimiter(tab) novarnames `replace'
	restore
end

// numeric mode (1 or 2) of the nodes of the data set into a new variable (the mode variable may be string or numeric)
capture program drop _nwexport_modevar
program _nwexport_modevar
	syntax varname, GENerate(name)
	capture confirm string variable `varlist'
	if _rc == 0 {
		qui gen byte `generate' = real(`varlist')
	}
	else {
		qui gen byte `generate' = `varlist'
	}
end


// the level labels of a two-mode network: r(has) = 1 when both are set, differ and are not the defaults "mode 1" / "mode 2"
capture program drop _nwexport_levels
program _nwexport_levels, rclass
	syntax [anything(name=netname)]
	unw_defs
	_nwsyntax `netname'
	mata: st_local("__d1", `netobj'->get_description_mode1())
	mata: st_local("__d2", `netobj'->get_description_mode2())
	// no double quote inside a label (it would end the quoted label in the files)
	local __d1 = subinstr(`"`__d1'"', `"""', "'", .)
	local __d2 = subinstr(`"`__d2'"', `"""', "'", .)
	local __has = (`"`__d1'"' != "" & `"`__d2'"' != "" & `"`__d1'"' != `"`__d2'"' & !(`"`__d1'"' == "mode 1" & `"`__d2'"' == "mode 2"))
	return local has "`__has'"
	return local d1 `"`__d1'"'
	return local d2 `"`__d2'"'
end

capture mata: mata drop nwx_insert_lines()
capture mata: mata drop nwx_exp_pairs()
capture mata: mata drop nwx_exp_ucinet_head()
capture mata: mata drop nwx_exp_ucinet_rect()
capture mata: mata drop nwx_dl_quote()
capture mata: mata drop nwx_exp_gml_pairs()
capture mata: mata drop nwx_exp_ties()
capture mata: mata drop nwx_exp_gml_edges()
mata:
// a label of a UCINET file: in double quotes when it holds a blank or a sign that separates labels
string rowvector nwx_dl_quote(string rowvector names)
{
	string rowvector q
	real scalar i

	q = subinstr(names, char(34), "'")
	for (i = 1; i <= cols(q); i++) {
		if (strpos(q[i], " ") | strpos(q[i], ",") | strpos(q[i], ";") | strpos(q[i], "=") | strpos(q[i], char(9))) q[i] = char(34) + q[i] + char(34)
	}
	return(q)
}

// two-mode network: a rectangular full matrix (rows the first mode, columns the second) with row and column labels
void nwx_exp_ucinet_rect(string scalar fname, pointer(class nw_def scalar) scalar p)
{
	real matrix W
	real colvector i1, i2
	real scalar fh, i
	string scalar nl
	string rowvector nm, md

	nl = char(10)
	nm = nwx_dl_quote(p->get_nodenames())
	md = p->get_modes()
	i1 = selectindex(md' :== "1")
	i2 = selectindex(md' :== "2")
	W = editmissing((*p->get_matrix())[i1, i2], 0)
	(void) _unlink(fname)
	fh = fopen(fname, "w")
	fwrite(fh, "dl nr=" + strofreal(rows(i1), "%18.0g") + " nc=" + strofreal(rows(i2), "%18.0g") + nl + "format = fullmatrix" + nl)
	fwrite(fh, "row labels:" + nl + invtokens(nm[i1'], ",") + nl + "col labels:" + nl + invtokens(nm[i2'], ",") + nl + "data:" + nl)
	for (i = 1; i <= rows(i1); i++) {
		fwrite(fh, invtokens(strofreal(W[i, .], "%18.0g")) + nl)
	}
	fclose(fh)
}

void nwx_exp_ucinet_head(string scalar fname, string rowvector names)
{
	real scalar fh
	string scalar nl
	string rowvector q

	nl = char(10)
	q = nwx_dl_quote(names)
	(void) _unlink(fname)
	fh = fopen(fname, "w")
	fwrite(fh, "dl n=" + strofreal(cols(names), "%18.0g") + nl + "format = edgelist1" + nl + "labels:" + nl + invtokens(q, ",") + nl + "data:")
	fclose(fh)
}

// ties of a binary network: "ego alter" per line (both directions with both = 1)
void nwx_exp_pairs(string scalar fname, string scalar vk, string scalar vl, real scalar both, string scalar head, string scalar tail)
{
	real scalar fh, n, a, b, chunk
	string scalar nl
	string colvector ks, ls, s

	nl = char(10)
	fh = fopen(fname, "a")
	fwrite(fh, head)
	n = st_nobs()
	chunk = 200000
	for (a = 1; a <= n; a = a + chunk) {
		b = min((a + chunk - 1, n))
		ks = strofreal(st_data((a::b), vk), "%18.0g")
		ls = strofreal(st_data((a::b), vl), "%18.0g")
		s = nl :+ ks :+ " " :+ ls
		if (both) s = s :+ (nl :+ ls :+ " " :+ ks)
		fwrite(fh, invtokens(s', ""))
	}
	fwrite(fh, tail)
	fclose(fh)
}

void nwx_exp_ties(string scalar fname, string scalar vk, string scalar vl, string scalar vv, real scalar both, string scalar head, string scalar tail)
{
	real scalar fh, n, a, b, chunk
	string scalar nl
	string colvector ks, ls, vs, s

	nl = char(10)
	fh = fopen(fname, "a")
	fwrite(fh, head)
	n = st_nobs()
	chunk = 200000
	for (a = 1; a <= n; a = a + chunk) {
		b = min((a + chunk - 1, n))
		ks = strofreal(st_data((a::b), vk), "%18.0g")
		ls = strofreal(st_data((a::b), vl), "%18.0g")
		vs = nwxc_num(st_data((a::b), vv))
		s = nl :+ ks :+ " " :+ ls :+ " " :+ vs
		if (both) s = s :+ (nl :+ ls :+ " " :+ ks :+ " " :+ vs)
		fwrite(fh, invtokens(s', ""))
	}
	fwrite(fh, tail)
	fclose(fh)
}

// GML edges of a valued network: the tie values with a leading zero and as many digits as the value needs
void nwx_exp_gml_edges(string scalar fname, string scalar vk, string scalar vl, string scalar vv)
{
	real scalar fh, n, a, b, chunk
	string scalar nl
	string colvector s

	nl = char(10)
	fh = fopen(fname, "a")
	n = st_nobs()
	chunk = 200000
	for (a = 1; a <= n; a = a + chunk) {
		b = min((a + chunk - 1, n))
		s = ("  edge [" + nl + "    source ") :+ strofreal(st_data((a::b), vk), "%18.0g") :+ (nl + "    target ") :+ strofreal(st_data((a::b), vl), "%18.0g") :+ (nl + "    value ") :+ nwxc_num(st_data((a::b), vv)) :+ (nl + "  ]" + nl)
		fwrite(fh, invtokens(s', ""))
	}
	fwrite(fh, "]" + nl)
	fclose(fh)
}

// GML edges of a binary network: source and target, no value
void nwx_exp_gml_pairs(string scalar fname, string scalar vk, string scalar vl)
{
	real scalar fh, n, a, b, chunk
	string scalar nl
	string colvector s

	nl = char(10)
	fh = fopen(fname, "a")
	n = st_nobs()
	chunk = 200000
	for (a = 1; a <= n; a = a + chunk) {
		b = min((a + chunk - 1, n))
		s = ("  edge [" + nl + "    source ") :+ strofreal(st_data((a::b), vk), "%18.0g") :+ (nl + "    target ") :+ strofreal(st_data((a::b), vl), "%18.0g") :+ (nl + "  ]" + nl)
		fwrite(fh, invtokens(s', ""))
	}
	fwrite(fh, "]" + nl)
	fclose(fh)
}

// copies file fname to tmp with the level label lines of a two-mode network (kind pajek: one comment line at the
// top; gml: two graph attributes after the first two lines)
void nwx_insert_lines(string scalar fname, string scalar tmp, string scalar kind, string scalar d1, string scalar d2)
{
	real scalar fh, fo, k, after
	string scalar line, buf, q
	string colvector add

	q = char(34)
	if (kind == "pajek") {
		after = 0
		add = "% nwcommands level labels " + q + d1 + q + " " + q + d2 + q
	}
	else {
		after = 2
		add = ("  nwmodelabel1 " + q + d1 + q \ "  nwmodelabel2 " + q + d2 + q)
	}
	(void) _unlink(tmp)
	fh = fopen(fname, "r")
	fo = fopen(tmp, "w")
	for (k = 1; k <= after; k++) {
		line = fget(fh)
		fput(fo, line)
	}
	for (k = 1; k <= rows(add); k++) fput(fo, add[k])
	while (1) {
		buf = fread(fh, 1000000)
		if (buf == J(0, 0, "")) break
		fwrite(fo, buf)
	}
	fclose(fh)
	fclose(fo)
}
end


capture program drop _nwexport_xchg
program _nwexport_xchg
	// GraphML, GEXF, Graphviz DOT and VNA writers of nwexport. The nodes (labels, mode of a two-mode network, node
	// variables given in attributes()) are written first, the ties after them, in blocks by Mata.
	version 14
	syntax anything(name=args), fname(string) [replace ATTRibutes(varlist)]
	gettoken kind netname : args

	unw_defs
	_nwsyntax `netname'
	_nwdatasync `netname'

	local ext = cond("`kind'" == "graphml", ".graphml", cond("`kind'" == "gexf", ".gexf", cond("`kind'" == "dot", ".dot", ".vna")))
	// node variables: not the node names themselves, and only as many rows as there are nodes
	local attrs ""
	foreach v of local attributes {
		if "`v'" != "`nw_nodename'" & "`v'" != "`nw_mode'" & "`v'" != "`nw_included'" {
			local attrs "`attrs' `v'"
		}
	}
	local attrs = strtrim("`attrs'")
	// names that the files use themselves: nwmode (the modes) and, in GraphML and GEXF, label (the node name)
	foreach v of local attrs {
		if "`v'" == "nwmode" | ("`v'" == "label" & inlist("`kind'", "graphml", "gexf")) {
			di "{err}{p 0 0 2}The variable {bf:`v'} cannot be written as a node variable to a {bf:`kind'} file: the name is used for `=cond("`v'" == "nwmode", "the modes of a two-mode network", "the node names")'. Rename the variable.{p_end}"
			exit 198
		}
	}

	tempname expfile
	file open `expfile' using `"`fname'`ext'"', write `replace'
	file close `expfile'

	tempvar __md
	local md ""
	if "`is2mode'" == "true" {
		_nwexport_modevar `nw_mode', generate(`__md')
		local md "`__md'"
	}
	local d1 ""
	local d2 ""
	if "`is2mode'" == "true" {
		_nwexport_levels `netname'
		if "`r(has)'" == "1" {
			local d1 `"`r(d1)'"'
			local d2 `"`r(d2)'"'
		}
	}

	mata: nwxc_head("`kind'", st_local("fname") + st_local("ext"), ("`directed'" == "true"), ("`valued'" == "true"), "`nw_nodename'", `nodes', "`md'", "`attrs'", st_local("d1"), st_local("d2"))

	// the ties: nwtoedge gives node labels; they are replaced by the positions 1..nodes
	tempvar _running
	tempfile f
	preserve
	keep if _n <= `nodes'
	gen `_running' = _n
	keep `nw_nodename' `_running'
	save `f', replace

	qui nwtoedge `netname', compress aggregate
	qui keep if `netname' != 0 & `netname' != .
	tempvar _rk
	sort `nw_alter' `nw_ego'
	gen long `_rk' = _n
	gen `nw_nodename' = `nw_ego'
	merge m:1 `nw_nodename' using `f'
	drop if _merge != 3
	drop _merge `nw_ego' `nw_nodename'
	rename `_running' `nw_ego'

	gen `nw_nodename' = `nw_alter'
	merge m:1 `nw_nodename' using `f'
	drop if _merge != 3
	drop _merge `nw_alter' `nw_nodename'
	rename `_running' `nw_alter'
	sort `_rk'

	mata: nwxc_ties("`kind'", st_local("fname") + st_local("ext"), "`nw_ego'", "`nw_alter'", "`netname'", ("`directed'" == "true"), ("`valued'" == "true"), `nodes', "`attrs'")
	restore
end


capture mata: mata drop nwxc_xml()
capture mata: mata drop nwxc_dotq()
capture mata: mata drop nwxc_dotid()
capture mata: mata drop nwxc_vnaq()
capture mata: mata drop nwxc_num()
capture mata: mata drop nwxc_head()
capture mata: mata drop nwxc_ties()
capture mata: mata drop nwxc_attrtype()
capture mata: mata drop nwxc_keep()
mata:
// text for an XML attribute value or element: the five predefined entities, line breaks and tabs as character
// references, other control characters removed
string colvector nwxc_xml(string colvector s)
{
	string colvector t
	real scalar i

	t = subinstr(s, "&", "&amp;")
	t = subinstr(t, "<", "&lt;")
	t = subinstr(t, ">", "&gt;")
	t = subinstr(t, char(34), "&quot;")
	t = subinstr(t, "'", "&apos;")
	t = subinstr(t, char(10), "&#10;")
	t = subinstr(t, char(13), "&#13;")
	t = subinstr(t, char(9), "&#9;")
	for (i = 1; i <= 31; i++) {
		if (i == 9 | i == 10 | i == 13) continue
		t = subinstr(t, char(i), "")
	}
	return(t)
}

// a name or value of a DOT file: always in double quotes
string colvector nwxc_dotq(string colvector s)
{
	string colvector t
	real scalar i

	t = subinstr(s, char(92), char(92) + char(92))
	t = subinstr(t, char(34), char(92) + char(34))
	t = subinstr(t, char(10), char(92) + "n")
	t = subinstr(t, char(13), "")
	for (i = 1; i <= 31; i++) {
		if (i == 10 | i == 13) continue
		t = subinstr(t, char(i), "")
	}
	return(char(34) :+ t :+ char(34))
}

// a name of a VNA file: in double quotes (a double quote becomes an apostrophe, line breaks and tabs a blank)
string colvector nwxc_vnaq(string colvector s)
{
	string colvector t

	t = subinstr(s, char(34), "'")
	t = subinstr(t, char(10), " ")
	t = subinstr(t, char(13), " ")
	t = subinstr(t, char(9), " ")
	return(char(34) :+ t :+ char(34))
}

// an attribute name of a DOT file: in quotes where it is a keyword of the language
string scalar nwxc_dotid(string scalar s)
{
	if (anyof(("node", "edge", "graph", "digraph", "subgraph", "strict"), strlower(s))) return(char(34) + s + char(34))
	return(s)
}

// numbers as text, with 15 digits (a missing value as "")
string colvector nwxc_num(real colvector x)
{
	string colvector s
	real vector i

	s = strtrim(strofreal(x, "%21.15g"))
	// 15 digits where they give the number back exactly, otherwise 17
	i = selectindex((x :< .) :& (strtoreal(s) :!= x))
	if (length(i) > 0) s[i] = strtrim(strofreal(x[i], "%21.17g"))
	// a leading zero (.5 as 0.5): not every reader takes ".5"
	i = selectindex(substr(s, 1, 1) :== ".")
	if (length(i) > 0) s[i] = "0" :+ s[i]
	i = selectindex(substr(s, 1, 2) :== "-.")
	if (length(i) > 0) s[i] = "-0" :+ substr(s[i], 2, .)
	s = subinstr(s, "e+0", "e+")
	s = subinstr(s, "e-0", "e-")
	s = subinstr(s, "e+0", "e+")
	s = subinstr(s, "e-0", "e-")
	if (any(x :>= .)) s[selectindex(x :>= .)] = J(sum(x :>= .), 1, "")
	return(s)
}

// the text where the condition holds, otherwise empty
string colvector nwxc_keep(real colvector c, string colvector a)
{
	string colvector t

	t = a
	if (any(c :== 0)) t[selectindex(c :== 0)] = J(sum(c :== 0), 1, "")
	return(t)
}

// 0 string, 1 integer, 2 double (by the storage type of the variable)
real scalar nwxc_attrtype(string scalar v)
{
	string scalar t

	t = st_vartype(v)
	if (st_isstrvar(v)) return(0)
	if (t == "byte" | t == "int" | t == "long") return(1)
	return(2)
}

// everything before the ties
void nwxc_head(string scalar kind, string scalar fname, real scalar directed, real scalar valued, string scalar vlab, real scalar n, string scalar vmode, string scalar attrs, string scalar d1, string scalar d2)
{
	real scalar fh, j, k, na, i, a, b, chunk
	string scalar nl, q, t, dir
	string colvector lab, s, v
	real colvector md, x
	string rowvector an
	real rowvector at

	external string colvector nwxc_lab
	nl = char(10)
	q = char(34)
	lab = st_sdata((1::n), vlab)
	nwxc_lab = lab
	md = J(0, 1, .)
	if (vmode != "") md = st_data((1::n), vmode)
	an = tokens(attrs)
	na = cols(an)
	at = J(1, na, 0)
	for (j = 1; j <= na; j++) at[j] = nwxc_attrtype(an[j])
	fh = fopen(fname, "a")
	chunk = 100000

	if (kind == "graphml") {
		dir = (directed ? "directed" : "undirected")
		fput(fh, "<?xml version=" + q + "1.0" + q + " encoding=" + q + "UTF-8" + q + "?>")
		fput(fh, "<graphml xmlns=" + q + "http://graphml.graphdrawing.org/xmlns" + q + " xmlns:xsi=" + q + "http://www.w3.org/2001/XMLSchema-instance" + q + " xsi:schemaLocation=" + q + "http://graphml.graphdrawing.org/xmlns http://graphml.graphdrawing.org/xmlns/1.0/graphml.xsd" + q + ">")
		fput(fh, "  <key id=" + q + "v_label" + q + " for=" + q + "node" + q + " attr.name=" + q + "label" + q + " attr.type=" + q + "string" + q + "/>")
		if (vmode != "") fput(fh, "  <key id=" + q + "v_nwmode" + q + " for=" + q + "node" + q + " attr.name=" + q + "nwmode" + q + " attr.type=" + q + "int" + q + "/>")
		for (j = 1; j <= na; j++) {
			t = (at[j] == 0 ? "string" : (at[j] == 1 ? "int" : "double"))
			fput(fh, "  <key id=" + q + "v_" + an[j] + q + " for=" + q + "node" + q + " attr.name=" + q + an[j] + q + " attr.type=" + q + t + q + "/>")
		}
		if (valued) fput(fh, "  <key id=" + q + "e_weight" + q + " for=" + q + "edge" + q + " attr.name=" + q + "weight" + q + " attr.type=" + q + "double" + q + "/>")
		if (d1 != "") {
			fput(fh, "  <key id=" + q + "g_nwmodelabel1" + q + " for=" + q + "graph" + q + " attr.name=" + q + "nwmodelabel1" + q + " attr.type=" + q + "string" + q + "/>")
			fput(fh, "  <key id=" + q + "g_nwmodelabel2" + q + " for=" + q + "graph" + q + " attr.name=" + q + "nwmodelabel2" + q + " attr.type=" + q + "string" + q + "/>")
		}
		fput(fh, "  <graph id=" + q + "G" + q + " edgedefault=" + q + dir + q + ">")
		if (d1 != "") {
			fput(fh, "    <data key=" + q + "g_nwmodelabel1" + q + ">" + nwxc_xml(d1) + "</data>")
			fput(fh, "    <data key=" + q + "g_nwmodelabel2" + q + ">" + nwxc_xml(d2) + "</data>")
		}
		for (a = 1; a <= n; a = a + chunk) {
			b = min((a + chunk - 1, n))
			s = ("    <node id=" + q + "n") :+ strofreal((a - 1)::(b - 1), "%18.0g") :+ (q + ">" + nl + "      <data key=" + q + "v_label" + q + ">") :+ nwxc_xml(lab[a::b]) :+ "</data>" :+ nl
			if (vmode != "") s = s :+ ("      <data key=" + q + "v_nwmode" + q + ">") :+ strofreal(md[a::b], "%18.0g") :+ "</data>" :+ nl
			for (j = 1; j <= na; j++) {
				if (at[j] == 0) {
					v = st_sdata((a::b), an[j])
					s = s :+ nwxc_keep(v :!= "", ("      <data key=" + q + "v_" + an[j] + q + ">") :+ nwxc_xml(v) :+ "</data>" :+ nl)
				}
				else {
					x = st_data((a::b), an[j])
					v = nwxc_num(x)
					s = s :+ nwxc_keep(x :< ., ("      <data key=" + q + "v_" + an[j] + q + ">") :+ v :+ "</data>" :+ nl)
				}
			}
			s = s :+ "    </node>" :+ nl
			fwrite(fh, invtokens(s', ""))
		}
	}
	else if (kind == "gexf") {
		dir = (directed ? "directed" : "undirected")
		fput(fh, "<?xml version=" + q + "1.0" + q + " encoding=" + q + "UTF-8" + q + "?>")
		fput(fh, "<gexf xmlns=" + q + "http://gexf.net/1.3" + q + " version=" + q + "1.3" + q + ">")
		fput(fh, "  <meta>")
		fput(fh, "    <creator>nwcommands</creator>")
		fput(fh, "  </meta>")
		fput(fh, "  <graph mode=" + q + "static" + q + " defaultedgetype=" + q + dir + q + ">")
		k = na + (vmode != "")
		if (k > 0) {
			fput(fh, "    <attributes class=" + q + "node" + q + " mode=" + q + "static" + q + ">")
			i = 0
			if (vmode != "") {
				fput(fh, "      <attribute id=" + q + "0" + q + " title=" + q + "nwmode" + q + " type=" + q + "integer" + q + "/>")
				i = 1
			}
			for (j = 1; j <= na; j++) {
				t = (at[j] == 0 ? "string" : (at[j] == 1 ? "integer" : "double"))
				fput(fh, "      <attribute id=" + q + strofreal(i + j - 1, "%18.0g") + q + " title=" + q + an[j] + q + " type=" + q + t + q + "/>")
			}
			fput(fh, "    </attributes>")
		}
		fput(fh, "    <nodes>")
		for (a = 1; a <= n; a = a + chunk) {
			b = min((a + chunk - 1, n))
			s = ("      <node id=" + q) :+ strofreal((a - 1)::(b - 1), "%18.0g") :+ (q + " label=" + q) :+ nwxc_xml(lab[a::b]) :+ q
			if (k > 0) {
				s = s :+ ">" :+ nl :+ "        <attvalues>" :+ nl
				if (vmode != "") s = s :+ ("          <attvalue for=" + q + "0" + q + " value=" + q) :+ strofreal(md[a::b], "%18.0g") :+ q :+ "/>" :+ nl
				for (j = 1; j <= na; j++) {
					if (at[j] == 0) {
						v = st_sdata((a::b), an[j])
						s = s :+ nwxc_keep(v :!= "", ("          <attvalue for=" + q + strofreal(i + j - 1, "%18.0g") + q + " value=" + q) :+ nwxc_xml(v) :+ q :+ "/>" :+ nl)
					}
					else {
						x = st_data((a::b), an[j])
						v = nwxc_num(x)
						s = s :+ nwxc_keep(x :< ., ("          <attvalue for=" + q + strofreal(i + j - 1, "%18.0g") + q + " value=" + q) :+ v :+ q :+ "/>" :+ nl)
					}
				}
				s = s :+ "        </attvalues>" :+ nl :+ "      </node>" :+ nl
			}
			else {
				s = s :+ "/>" :+ nl
			}
			fwrite(fh, invtokens(s', ""))
		}
		fput(fh, "    </nodes>")
		fput(fh, "    <edges>")
	}
	else if (kind == "dot") {
		dir = (directed ? "digraph" : "graph")
		fput(fh, dir + " nw {")
		for (a = 1; a <= n; a = a + chunk) {
			b = min((a + chunk - 1, n))
			s = ("  ") :+ nwxc_dotq(lab[a::b])
			if (vmode != "" | na > 0) {
				s = s :+ " ["
				t = ""
				if (vmode != "") s = s :+ "nwmode=" :+ strofreal(md[a::b], "%18.0g") :+ ", "
				for (j = 1; j <= na; j++) {
					if (at[j] == 0) {
						v = st_sdata((a::b), an[j])
						s = s :+ nwxc_keep(v :!= "", nwxc_dotid(an[j]) + "=" :+ nwxc_dotq(v) :+ ", ")
					}
					else {
						x = st_data((a::b), an[j])
						v = nwxc_num(x)
						s = s :+ nwxc_keep(x :< ., nwxc_dotid(an[j]) + "=" :+ v :+ ", ")
					}
				}
				s = s :+ "]"
				s = subinstr(s, ", ]", "]")
				s = subinstr(s, " []", "")
			}
			s = s :+ ";" :+ nl
			fwrite(fh, invtokens(s', ""))
		}
	}
	else {
		// VNA
		t = "ID"
		if (vmode != "") t = t + " nwmode"
		for (j = 1; j <= na; j++) t = t + " " + an[j]
		fput(fh, "*Node data")
		fput(fh, t)
		for (a = 1; a <= n; a = a + chunk) {
			b = min((a + chunk - 1, n))
			s = nwxc_vnaq(lab[a::b])
			if (vmode != "") s = s :+ " " :+ strofreal(md[a::b], "%18.0g")
			for (j = 1; j <= na; j++) {
				if (at[j] == 0) {
					v = st_sdata((a::b), an[j])
					v = subinstr(v, q, "'")
					v = subinstr(v, char(10), " ")
					v = subinstr(v, char(13), " ")
					v = subinstr(v, char(9), " ")
					s = s :+ " " :+ q :+ v :+ q
				}
				else {
					x = st_data((a::b), an[j])
					v = nwxc_num(x)
					if (any(x :>= .)) v[selectindex(x :>= .)] = J(sum(x :>= .), 1, "NA")
					s = s :+ " " :+ v
				}
			}
			s = s :+ nl
			fwrite(fh, invtokens(s', ""))
		}
	}
	fclose(fh)
}

// the ties (positions 1..n in vk and vl, the value in vv) and the end of the file
void nwxc_ties(string scalar kind, string scalar fname, string scalar vk, string scalar vl, string scalar vv, real scalar directed, real scalar valued, real scalar n, string scalar attrs)
{
	real scalar fh, m, a, b, chunk, e0
	string scalar nl, q, arrow
	string colvector s, ks, ls, w, lab
	real colvector kk, ll, x

	external string colvector nwxc_lab
	nl = char(10)
	q = char(34)
	fh = fopen(fname, "a")
	m = st_nobs()
	chunk = 100000
	if (kind == "dot") lab = nwxc_dotq(nwxc_lab)
	if (kind == "vna") lab = nwxc_vnaq(nwxc_lab)
	if (kind == "vna") {
		fput(fh, "*Tie data")
		fput(fh, "from to strength")
	}
	for (a = 1; a <= m; a = a + chunk) {
		b = min((a + chunk - 1, m))
		kk = st_data((a::b), vk)
		ll = st_data((a::b), vl)
		x = st_data((a::b), vv)
		ks = strofreal(kk :- 1, "%18.0g")
		ls = strofreal(ll :- 1, "%18.0g")
		w = nwxc_num(x)
		e0 = a - 1
		if (kind == "graphml") {
			s = ("    <edge id=" + q + "e") :+ strofreal((e0 :+ (1::(b - a + 1))) :- 1, "%18.0g") :+ (q + " source=" + q + "n") :+ ks :+ (q + " target=" + q + "n") :+ ls :+ q
			if (valued) s = s :+ ">" :+ nl :+ ("      <data key=" + q + "e_weight" + q + ">") :+ w :+ "</data>" :+ nl :+ "    </edge>" :+ nl
			else s = s :+ "/>" :+ nl
		}
		else if (kind == "gexf") {
			s = ("      <edge id=" + q) :+ strofreal((e0 :+ (1::(b - a + 1))) :- 1, "%18.0g") :+ (q + " source=" + q) :+ ks :+ (q + " target=" + q) :+ ls :+ q
			if (valued) s = s :+ (" weight=" + q) :+ w :+ q
			s = s :+ "/>" :+ nl
		}
		else if (kind == "dot") {
			arrow = (directed ? " -> " : " -- ")
			s = "  " :+ lab[kk] :+ arrow :+ lab[ll]
			if (valued) s = s :+ " [weight=" :+ w :+ "]"
			s = s :+ ";" :+ nl
		}
		else {
			s = lab[kk] :+ " " :+ lab[ll] :+ " " :+ w :+ nl
			if (!directed) s = s :+ nwxc_keep(kk :!= ll, lab[ll] :+ " " :+ lab[kk] :+ " " :+ w :+ nl)
		}
		fwrite(fh, invtokens(s', ""))
	}
	if (kind == "graphml") fput(fh, "  </graph>" + nl + "</graphml>")
	if (kind == "gexf") fput(fh, "    </edges>" + nl + "  </graph>" + nl + "</gexf>")
	if (kind == "dot") fput(fh, "}")
	fclose(fh)
	rmexternal("nwxc_lab")
}
end
