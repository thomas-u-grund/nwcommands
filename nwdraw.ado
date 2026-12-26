*! version 1.0.0  14dec2026  nwdraw: draw a network on screen and send it to Stata
* Copyright (C) 2026 Thomas U. Grund; part of nwcommands, free software under the GNU General Public License, version 3 (file LICENSE).

capture program drop nwdraw
program define nwdraw, rclass
	version 17.0
	syntax [anything(name=netname)] [using/] [, NAME(string) REPLACE DIRected ATTRibutes(varlist) MAP ///
		SECtors(string asis) RINgs(string asis) KINds(string) NWCLEAR SCHeme(string) AUTOsend HTML(string) ///
		COLor(string) SYMbol(string) SIze(string) LAYout(string) LABel(varname) NOMAPbox ]
	_nwlibcheck
	// the colours of the nodes are those of nwplot: its graph scheme
	if "`scheme'" == "" local scheme "s1network"
	if `"`using'"' != "" & `"`netname'`attributes'`sectors'`rings'`kinds'"' != "" {
		di as err "with {bf:using}, give only {bf:name()}, {bf:replace} and {bf:nwclear}"
		exit 198
	}
	if `"`sectors'"' != "" local map map
	// rings(): a number of rings, or one name for each ring from the inside out
	local nr : word count `rings'
	capture confirm integer number `rings'
	if !_rc local nr = `rings'
	if `"`rings'"' == "" local nr 3
	if `nr' < 1 | `nr' > 6 {
		di as err "rings() takes 1 to 6 rings"
		exit 198
	}
	capture confirm integer number `rings'
	if !_rc | `"`rings'"' == "" {
		local rings
		forvalues i = 1/`nr' {
			local rings `rings' `i'
		}
	}
	if `"`sectors'"' == "" local sectors family friends work others
	local nk : word count `kinds'
	if `nk' > 6 {
		di as err "kinds() takes at most 6 kinds of ties"
		exit 198
	}
	foreach k of local kinds {
		confirm name x_`k'
	}
	if `"`name'"' != "" confirm name `name'

	if `"`using'"' != "" {
		confirm file `"`using'"'
		// nwclear is done by the loading routine, after the file has been read
		_nwdraw_load `"`using'"', name(`name') `replace' `nwclear'
		return add
		exit
	}

	// ------------------------------------------------------------ what is on the canvas at the start
	local n 0
	local isdir = ("`directed'" != "")
	tempname A
	mata: `A' = J(0, 0, 0)
	mata: _nwdraw_names = J(0, 1, "")
	mata: _nwdraw_vals = J(0, 0, "")
	mata: _nwdraw_xy = J(0, 2, .)
	mata: _nwdraw_K = J(0, 4, .)
	if `"`netname'"' != "" {
		if "`nwclear'" != "" {
			di as err "nwclear cannot be used when a network is opened for editing"
			exit 198
		}
		_nwsyntax `netname', max(1)
		quietly nwname `netname'
		local netname `r(netname)'
		local n = r(nodes)
		if "`r(mode2)'" == "true" {
			di as err "nwdraw does not edit two-mode networks"
			exit 198
		}
		if "`r(temporal)'" == "true" {
			di as err "nwdraw does not edit temporal networks"
			exit 198
		}
		if `n' > 300 {
			di as err "{p 0 0 2}`netname' has `n' nodes; drawing by hand works for up to 300 nodes{p_end}"
			exit 198
		}
		if "`r(directed)'" == "true" local isdir 1
		if `"`name'"' == "" {
			local name `netname'
			local replace replace
		}
		nwtomata `netname', mat(`A')
		// kinds of ties of an earlier drawing: one network <name>_<kind> each
		if "`kinds'" == "" local kinds : char _dta[nwdraw_`netname']
		_nwdatasync `netname'
		// name, group, and position of an earlier drawing, then the attributes asked for
		local keepvars
		// positions of a map and of a plain canvas are not alike: use them only on the same kind
		capture confirm variable nwd_ring, exact
		local mapxy = !_rc
		if `mapxy' {
			quietly count if !missing(nwd_ring)
			local mapxy = r(N) > 0
		}
		local xy
		if `mapxy' == ("`map'" != "") local xy nwd_x nwd_y
		foreach v in nwd_group nwd_shape nwd_ego `xy' `attributes' {
			capture confirm variable `v', exact
			if !_rc local keepvars `keepvars' `v'
		}
		local keepvars : list uniq keepvars
		_nwsyntax `netname', max(1)
		mata: _nwdraw_names = colshape(`netobj'->get_nodenames(), 1)
		mata: _nwdraw_read(tokens("`keepvars'"))
		local k 0
		foreach kind of local kinds {
			local ++k
			capture nwname `netname'_`kind'
			if _rc {
				// a single kind has no network of its own: the network itself holds its ties
				if `: word count `kinds'' == 1 mata: _nwdraw_addkind(`A', `k', `isdir')
				continue
			}
			tempname B
			nwtomata `netname'_`kind', mat(`B')
			mata: _nwdraw_addkind(`B', `k', `isdir')
			mata: mata drop `B'
		}
	}
	else if `"`attributes'"' != "" {
		di as err "attributes() needs a network to edit"
		exit 198
	}

	// ------------------------------------------------------------ the look of nwplot
	// a network that exists is shown as nwplot would draw it; nwplot works it out, nothing is redone here
	local look
	local usepos 0
	local usecolor 0
	local useshape 0
	local lookopts
	foreach o in color symbol size layout label {
		if `"``o''"' != "" local lookopts `lookopts' `o'(``o'')
	}
	if `"`lookopts'"' != "" & (`"`netname'"' == "" | "`map'" != "") {
		di as err "color(), symbol(), size(), layout() and label() are for a network that exists, not for a new drawing or a map"
		exit 198
	}
	if `"`netname'"' != "" & "`map'" == "" & `n' > 0 {
		tempfile look page2
		// the default layout is random and nwplot sets its scheme: neither is to outlast this
		local rng = c(rngstate)
		local graphscheme = c(scheme)
		capture quietly nwplot `netname', `lookopts' scheme(`scheme') interactive noopen ///
			movieexport("`look'") fname("`page2'.html") nodraw
		local rc = _rc
		quietly set scheme `graphscheme'
		set rngstate `rng'
		if `rc' {
			if `"`lookopts'"' != "" {
				// say what is wrong with the options
				nwplot `netname', `lookopts' scheme(`scheme') nodraw
				exit `rc'
			}
			local look
		}
		else {
			// what was chosen before wins over the default, and an option wins over both
			capture confirm variable nwd_x nwd_y, exact
			local usepos = _rc | `"`layout'"' != ""
			capture confirm variable nwd_group, exact
			local usecolor = _rc | `"`color'"' != ""
			capture confirm variable nwd_shape, exact
			local useshape = _rc | `"`symbol'"' != ""
		}
	}

	// ------------------------------------------------------------ write the page
	capture findfile nwdraw_template.html
	if _rc {
		di as err "nwdraw_template.html was not found on the ado-path; reinstall nwcommands"
		exit 601
	}
	local template `"`r(fn)'"'
	local tmp "`c(tmpdir)'"
	if !inlist(substr("`tmp'", -1, 1), "/", "\") local tmp "`tmp'/"
	tempfile stem
	mata: st_local("id", pathbasename(st_local("stem")))
	local page "`tmp'nwdraw_`id'.html"
	local answer "`tmp'nwdraw_`id'.nwdraw"
	if `"`html'"' != "" local page `"`html'"'
	// the node colours of nwplot: p1 to p6 of the graph scheme in use
	mata: _nwdraw_colors = _nwdraw_scheme(st_local("scheme"))
	mata: _nwdraw_page(st_local("template"), st_local("page"), `A', `isdir', "`map'" != "", tokens(st_local("rings")), ///
		tokens(st_local("sectors")), tokens(st_local("kinds")), "`autosend'" != "")
	mata: mata drop `A' _nwdraw_names _nwdraw_vals _nwdraw_xy _nwdraw_K _nwdraw_colors
	mata: mata drop _nwdraw_attrs
	if `"`html'"' != "" exit

	capture erase "`answer'"
	capture erase "`answer'.error"
	mata: st_local("viewer", NweditViewerAvailable() ? "1" : "0")
	if `viewer' {
		capture _nwopenviewer "`page'", output("`answer'")
		if _rc local viewer 0
		else if "`r(usedviewer)'" != "1" local viewer 0
		else {
			local exe `"`r(viewercopy)'"'
			local htmlcopy `"`r(htmlcopy)'"'
		}
	}
	if !`viewer' {
		_nwopenviewer "`page'"
		di as txt "{p 0 0 2}The drawing page opens in your web browser. {bf:Send to Stata} saves the file {bf:drawing.nwdraw} in your downloads; then type{p_end}"
		di as txt `"{p 4 4 2}{bf:nwdraw using "}{it:folder}{bf:/drawing.nwdraw"`=cond("`name'" != "", ", name(`name') replace", "")'}{p_end}"'
		exit
	}
	di as txt "{p 0 0 2}Draw in the window that has opened, then press {bf:Send to Stata}. Stata waits; closing the window, or Break, cancels.{p_end}"
	while 1 {
		capture confirm file "`answer'"
		if !_rc continue, break
		capture confirm file "`answer'.error"
		if !_rc {
			capture erase "`answer'.error"
			di as txt "(the window was closed; nothing was sent)"
			exit
		}
		sleep 300
	}
	capture noisily _nwdraw_load "`answer'", name(`name') `replace' `nwclear'
	local rc = _rc
	if `rc' {
		di as txt `"the drawing is kept in `answer'"'
		exit `rc'
	}
	return add
	capture erase "`answer'"
	capture erase "`page'"
	capture erase `"`htmlcopy'"'
	capture erase `"`exe'"'
end

// reads what the page sent: makes the network and the node variables
capture program drop _nwdraw_load
program define _nwdraw_load, rclass
	version 17.0
	syntax anything(name=file) [, name(string) replace nwclear ]
	local file `file'
	mata: _nwdraw_parse(st_local("file"))
	if "`nwclear'" != "" nwclear
	if "`name'" == "" {
		local name drawn
		if "`replace'" == "" {
			local k 1
			capture nwname `name'
			while !_rc {
				local ++k
				local name drawn`k'
				capture nwname `name'
			}
		}
	}
	capture nwname `name'
	if !_rc {
		if "`replace'" == "" {
			di as err "network `name' already exists; use {bf:replace} or {bf:name()}"
			exit 110
		}
		quietly nwdrop `name'
	}
	local directed = cond(`isdir', "directed", "undirected")
	mata: _nwdraw_rnames = _nwdraw_names'
	quietly nwset, mat(_nwdraw_A) name(`name') `directed' nodenames(_nwdraw_rnames)
	quietly _nwdatasync `name'
	mata: _nwdraw_store("`name'")
	label define nwd_shape 1 "circle" 2 "square" 3 "triangle" 4 "diamond", replace
	label values nwd_shape nwd_shape
	capture confirm numeric variable nwd_ring, exact
	if !_rc & `"`ringnames'"' != "" {
		local i 0
		foreach r of local ringnames {
			local ++i
			label define nwd_ring `i' `"`r'"', modify
		}
		label define nwd_ring `=`i' + 1' "outside", modify
		label values nwd_ring nwd_ring
	}
	// one network for each kind of tie
	local kinds `"`kinds'"'
	local k 0
	foreach kind of local kinds {
		local ++k
		// a single kind: the network itself holds its ties
		if `: word count `kinds'' == 1 continue
		local kn = substr("`name'_`kind'", 1, 32)
		capture nwname `kn'
		if !_rc quietly nwdrop `kn'
		mata: _nwdraw_B = _nwdraw_kindmat(`k', `isdir')
		quietly nwset, mat(_nwdraw_B) name(`kn') `directed' nodenames(_nwdraw_rnames)
		mata: mata drop _nwdraw_B
		local kindnets `kindnets' `kn'
	}
	mata: mata drop _nwdraw_A _nwdraw_names _nwdraw_rnames _nwdraw_attrs _nwdraw_cells _nwdraw_T
	char _dta[nwdraw_`name'] `"`kinds'"'
	quietly nwset
	quietly nwname `name'
	local n = r(nodes)
	di as txt "Network " as res "`name'" as txt " (" as res "`directed'" as txt "): " as res `n' as txt " nodes, " ///
		as res `ties' as txt " ties."
	if "`kindnets'" != "" di as txt "One network for each kind of tie: " as res "`kindnets'"
	di as txt "Node variables: " as res "`made'"
	di as txt `"See it with: {stata nwplot `name', nodexy(nwd_x nwd_y) label(_nwnode)}"'
	return local netname `name'
	return local kindnets `kindnets'
	return local varlist `made'
	return scalar nodes = `n'
	return scalar ties = `ties'
end

mata:
// text for a JSON string inside a <script> block
string scalar _nwdraw_json(string scalar s)
{
	string scalar t

	t = subinstr(s, "\", "\\")
	t = subinstr(t, char(34), "\" + char(34))
	t = subinstr(t, "<", "<")
	t = subinstr(t, char(9), " ")
	t = subinstr(t, char(10), " ")
	t = subinstr(t, char(13), " ")
	return(char(34) + t + char(34))
}

// positions and attribute values of the nodes of a network, from the rows of the data that carry their names
void _nwdraw_read(string rowvector vars)
{
	external string colvector _nwdraw_names, _nwdraw_attrs
	external string matrix _nwdraw_vals, _nwdraw_fixed
	external real matrix _nwdraw_xy
	string colvector key, col
	real colvector row, x
	real scalar i, j, n, k, m

	n = rows(_nwdraw_names)
	key = st_sdata(., "_nwnode")
	row = J(n, 1, .)
	for (i = 1; i <= n; i++) {
		x = selectindex(key :== _nwdraw_names[i])
		if (rows(x)) row[i] = x[1]
	}
	_nwdraw_xy = J(n, 2, .)
	_nwdraw_vals = J(n, cols(vars), "")
	_nwdraw_fixed = J(n, 3, "")
	_nwdraw_attrs = J(0, 1, "")
	k = 0
	for (j = 1; j <= cols(vars); j++) {
		if (st_isstrvar(vars[j])) col = st_sdata(., vars[j])
		else col = strofreal(st_data(., vars[j]), "%18.0g")
		col = col :* (col :!= ".")
		if (vars[j] == "nwd_x" | vars[j] == "nwd_y") {
			for (i = 1; i <= n; i++) if (row[i] < .) _nwdraw_xy[i, 1 + (vars[j] == "nwd_y")] = strtoreal(col[row[i]])
		}
		else {
			if (vars[j] == "nwd_group" | vars[j] == "nwd_shape" | vars[j] == "nwd_ego") {
				m = vars[j] == "nwd_group" ? 1 : (vars[j] == "nwd_shape" ? 2 : 3)
				for (i = 1; i <= n; i++) if (row[i] < .) _nwdraw_fixed[i, m] = col[row[i]]
			}
			else {
				_nwdraw_attrs = _nwdraw_attrs \ vars[j]
				k++
				for (i = 1; i <= n; i++) if (row[i] < .) _nwdraw_vals[i, k] = col[row[i]]
			}
		}
	}
}

void _nwdraw_page(string scalar tmpl, string scalar page, real matrix A, real scalar directed,
	real scalar map, string rowvector rings, string rowvector sectors, string rowvector kinds, real scalar autosend)
{
	external string colvector _nwdraw_names, _nwdraw_attrs
	external string matrix _nwdraw_vals, _nwdraw_fixed
	external real matrix _nwdraw_xy, _nwdraw_K
	external string rowvector _nwdraw_colors
	string colvector html, attrs, nodes, ties
	string scalar s
	real scalar i, j, k, n, fh, group, shape
	real matrix typed

	n = rows(_nwdraw_names)
	attrs = J(0, 1, "")
	if (n) attrs = _nwdraw_attrs
	else _nwdraw_attrs = J(0, 1, "")
	nodes = J(n, 1, "")
	for (i = 1; i <= n; i++) {
		group = strtoreal(_nwdraw_fixed[i, 1])
		if (!(group >= 1 & group <= 6 & group == floor(group))) group = 1
		shape = strtoreal(_nwdraw_fixed[i, 2])
		if (!(shape >= 1 & shape <= 4 & shape == floor(shape))) shape = 1
		s = "{" + _nwdraw_json("name") + ":" + _nwdraw_json(_nwdraw_names[i]) + "," + _nwdraw_json("group") + ":" + strofreal(group)
		s = s + "," + _nwdraw_json("shape") + ":" + strofreal(shape) + "," + _nwdraw_json("ego") + ":" + (_nwdraw_fixed[i, 3] == "1" ? "1" : "0")
		// stored upwards as in a plot, drawn downwards as on a screen (the page is about 800 high)
		if (_nwdraw_xy[i, 1] < . & _nwdraw_xy[i, 2] < .) s = s + "," + _nwdraw_json("x") + ":" + strofreal(_nwdraw_xy[i, 1], "%12.1f") +
			"," + _nwdraw_json("y") + ":" + strofreal(800 - _nwdraw_xy[i, 2], "%12.1f")
		s = s + "," + _nwdraw_json("attrs") + ":{"
		for (k = 1; k <= rows(attrs); k++) s = s + (k > 1 ? "," : "") + _nwdraw_json(attrs[k]) + ":" + _nwdraw_json(_nwdraw_vals[i, k])
		nodes[i] = s + "}}"
	}
	ties = J(0, 1, "")
	// first the ties of each kind, then those of the network that have no kind
	typed = J(n, n, 0)
	for (k = 1; k <= rows(_nwdraw_K); k++) {
		i = _nwdraw_K[k, 1]
		j = _nwdraw_K[k, 2]
		typed[i, j] = 1
		if (!directed) typed[j, i] = 1
		if (A[i, j] == 0 | A[i, j] >= .) continue      // removed from the network since
		ties = ties \ ("[" + strofreal(i) + "," + strofreal(j) + "," + strofreal(_nwdraw_K[k, 4], "%18.0g") + "," + strofreal(_nwdraw_K[k, 3]) + "]")
	}
	for (i = 1; i <= n; i++) {
		for (j = (directed ? 1 : i + 1); j <= n; j++) {
			if (i == j | A[i, j] == 0 | A[i, j] >= . | typed[i, j]) continue
			ties = ties \ ("[" + strofreal(i) + "," + strofreal(j) + "," + strofreal(A[i, j], "%18.0g") + ",0]")
		}
	}
	a = ""
	for (k = 1; k <= rows(attrs); k++) a = a + (k > 1 ? "," : "") + _nwdraw_json(attrs[k])

	html = cat(tmpl)
	if (fileexists(page)) unlink(page)
	fh = fopen(page, "w")
	for (i = 1; i <= rows(html); i++) {
		if (strpos(html[i], "/*NWDRAW_DATA*/")) {
			fput(fh, "const DATA = {" + _nwdraw_json("directed") + ":" + strofreal(directed) + "," + _nwdraw_json("map") + ":" + strofreal(map) + ",")
			fput(fh, _nwdraw_json("rings") + ":" + _nwdraw_list(rings) + "," + _nwdraw_json("sectors") + ":" + _nwdraw_list(sectors) + ",")
			fput(fh, _nwdraw_json("colors") + ":" + _nwdraw_list(_nwdraw_colors) + ",")
			// nwedit: no switch to an interview map, unless the network is opened as one
			if (st_local("nomapbox") != "" & !map) fput(fh, _nwdraw_json("nomapbox") + ":1,")
			if (st_local("look") != "") {
				// Mata evaluates both sides of "&", and fileexists("") is an error
				if (fileexists(st_local("look"))) {
				// "<" must not end the script element the page keeps its data in
				fput(fh, _nwdraw_json("look") + ":" + subinstr(invtokens(cat(st_local("look"))', " "), "<", char(92) + "u003c") + ",")
				fput(fh, _nwdraw_json("use") + ":{" + _nwdraw_json("pos") + ":" + st_local("usepos") + "," + _nwdraw_json("color") + ":" + st_local("usecolor") + "," +
					_nwdraw_json("shape") + ":" + st_local("useshape") + "," + _nwdraw_json("caption") + ":" + (st_local("label") != "" ? "1" : "0") + "},")
			}
				}
			fput(fh, _nwdraw_json("kinds") + ":" + _nwdraw_list(kinds) + ",")
			fput(fh, _nwdraw_json("autosend") + ":" + strofreal(autosend) + "," + _nwdraw_json("attrs") + ":[" + a + "],")
			fput(fh, _nwdraw_json("nodes") + ":[")
			for (k = 1; k <= rows(nodes); k++) fput(fh, nodes[k] + (k < rows(nodes) ? "," : ""))
			fput(fh, "]," + _nwdraw_json("ties") + ":[")
			for (k = 1; k <= rows(ties); k++) fput(fh, ties[k] + (k < rows(ties) ? "," : ""))
			fput(fh, "]};")
		}
		else fput(fh, html[i])
	}
	fclose(fh)
}

// the tab-separated text of the page: a header line, the attribute names, node lines, tie lines
void _nwdraw_parse(string scalar file)
{
	external real matrix _nwdraw_A
	external string colvector _nwdraw_names, _nwdraw_attrs
	external string matrix _nwdraw_cells
	external real matrix _nwdraw_T
	string colvector L
	string rowvector f, kinds, rings
	real scalar i, n, a, b, v, directed, nties, k, kind

	L = cat(file)
	if (!rows(L)) _error(610, "the file is not a drawing of nwdraw")
	f = _nwdraw_split(L[1])
	if (cols(f) < 4 | f[1] != "nwdraw") {
		errprintf("%s is not a drawing made by nwdraw\n", file)
		exit(610)
	}
	directed = (f[3] == "1")
	f = _nwdraw_split(L[2])
	_nwdraw_attrs = J(0, 1, "")
	for (k = 2; k <= cols(f); k++) if (f[k] != "") _nwdraw_attrs = _nwdraw_attrs \ f[k]
	f = _nwdraw_split(L[3])
	kinds = J(1, 0, "")
	for (k = 2; k <= cols(f); k++) if (f[k] != "") kinds = kinds, f[k]
	f = _nwdraw_split(L[4])
	rings = J(1, 0, "")
	for (k = 2; k <= cols(f); k++) rings = rings, f[k]
	st_local("kinds", invtokens(kinds))
	st_local("ringnames", invtokens(char(34) :+ rings :+ char(34)))
	n = sum(substr(L, 1, 2) :== ("N" + char(9)))
	if (!n) {
		errprintf("the drawing has no node\n")
		exit(610)
	}
	// group, x, y, ring, sector, shape, tie to "you", then the attributes
	_nwdraw_cells = J(n, 7 + rows(_nwdraw_attrs), "")
	_nwdraw_T = J(0, 4, .)
	_nwdraw_names = J(n, 1, "")
	_nwdraw_A = J(n, n, 0)
	nties = 0
	k = 0
	for (i = 5; i <= rows(L); i++) {
		f = _nwdraw_split(L[i])
		if (f[1] == "N") {
			k++
			f = f, J(1, max((0, 9 + rows(_nwdraw_attrs) - cols(f))), "")
			_nwdraw_names[k] = f[2]
			_nwdraw_cells[k, .] = f[|3 \ 9 + rows(_nwdraw_attrs)|]
		}
		else if (f[1] == "T" & cols(f) >= 4) {
			a = strtoreal(f[2])
			b = strtoreal(f[3])
			v = strtoreal(f[4])
			if (!(a >= 1 & a <= n & b >= 1 & b <= n & a != b & v < .)) continue
			kind = cols(f) >= 5 ? strtoreal(f[5]) : 0
			if (!(kind >= 0 & kind <= cols(kinds))) kind = 0
			_nwdraw_T = _nwdraw_T \ (a, b, v, kind)
			// the network itself holds every pair with a tie of any kind, with the largest value
			if (_nwdraw_A[a, b] == 0) nties++
			if (_nwdraw_A[a, b] == 0 | v > _nwdraw_A[a, b]) _nwdraw_A[a, b] = v
			if (!directed) _nwdraw_A[b, a] = _nwdraw_A[a, b]
		}
	}
	f = sort(_nwdraw_names, 1)'
	for (i = 2; i <= cols(f); i++) {
		if (f[i] == f[i - 1]) {
			errprintf("two nodes of the drawing have the name %s; node names must differ\n", f[i])
			exit(198)
		}
	}
	st_local("isdir", strofreal(directed))
	st_local("ties", strofreal(nties))
}

string rowvector _nwdraw_split(string scalar line)
{
	string rowvector out
	real scalar p
	string scalar rest

	out = J(1, 0, "")
	rest = line
	while ((p = strpos(rest, char(9)))) {
		out = out, substr(rest, 1, p - 1)
		rest = substr(rest, p + 1, .)
	}
	return((out, rest))
}

// node variables, matched to the rows of the data by node name
void _nwdraw_store(string scalar net)
{
	external string colvector _nwdraw_names, _nwdraw_attrs
	external string matrix _nwdraw_cells
	string colvector key, vars, col, made
	real colvector row, x, num
	real scalar i, j, n, isnum

	n = rows(_nwdraw_names)
	key = st_sdata(., "_nwnode")
	row = J(n, 1, .)
	for (i = 1; i <= n; i++) {
		x = selectindex(key :== _nwdraw_names[i])
		if (rows(x)) row[i] = x[1]
	}
	vars = ("nwd_group" \ "nwd_x" \ "nwd_y" \ "nwd_ring" \ "nwd_sector" \ "nwd_shape" \ "nwd_ego" \ _nwdraw_attrs)
	made = J(0, 1, "")
	for (j = 1; j <= rows(vars); j++) {
		col = _nwdraw_cells[., j]
		if ((j == 4 | j == 5 | j == 7) & all(col :== "")) {
			// not a map now: empty what an earlier map left for these nodes
			if (_st_varindex(vars[j]) < .) {
				for (i = 1; i <= n; i++) {
					if (row[i] >= .) continue
					if (st_isstrvar(vars[j])) st_sstore(row[i], vars[j], "")
					else st_store(row[i], vars[j], .)
				}
			}
			continue
		}
		num = strtoreal(col)
		isnum = all((num :< .) :| (col :== "") :| (col :== "."))
		if (_st_varindex(vars[j]) < .) {
			// keep the type of an existing variable; change it only if the new values do not fit
			if (st_isstrvar(vars[j]) == isnum) {
				stata("capture drop " + vars[j])
				_nwdraw_new(vars[j], isnum, col)
			}
		}
		else _nwdraw_new(vars[j], isnum, col)
		// an existing text variable may be too narrow for the new values
		if (st_isstrvar(vars[j]) & st_vartype(vars[j]) != "strL") {
			if (strtoreal(substr(st_vartype(vars[j]), 4, .)) < min((max(strlen(col)), 2045))) {
				stata("quietly recast str" + strofreal(min((max(strlen(col)), 2045))) + " " + vars[j])
			}
		}
		for (i = 1; i <= n; i++) {
			if (row[i] >= .) continue
			if (st_isstrvar(vars[j])) st_sstore(row[i], vars[j], col[i])
			else st_store(row[i], vars[j], num[i])
		}
		made = made \ vars[j]
	}
	st_local("made", invtokens(made'))
}

// a JSON list of texts
string scalar _nwdraw_list(string rowvector x)
{
	string scalar s
	real scalar k

	s = ""
	for (k = 1; k <= cols(x); k++) s = s + (k > 1 ? "," : "") + _nwdraw_json(x[k])
	return("[" + s + "]")
}

// the colours p1 to p6 of a graph scheme as #rrggbb; red, blue, green, orange, cyan, magenta (nwplot) where a scheme file does not say
string rowvector _nwdraw_scheme(string scalar scheme)
{
	string rowvector name, out
	string colvector L
	string scalar file, next
	real scalar i, k, depth

	name = J(1, 6, "")
	next = scheme
	// a scheme may take its colours from another one (#include)
	for (depth = 1; depth <= 5 & next != ""; depth++) {
		file = findfile("scheme-" + next + ".scheme")
		next = ""
		if (file == "") break
		L = cat(file)
		L = subinstr(L, char(9), " ")
		for (i = rows(L); i >= 1; i--) {
			if (regexm(L[i], "^[ ]*color[ ]+p([1-6])[ ]+(" + char(34) + "[^" + char(34) + "]*" + char(34) + "|[^ ]+)")) {
				k = strtoreal(regexs(1))
				if (name[k] == "") name[k] = subinstr(regexs(2), char(34), "")
			}
			else if (regexm(L[i], "^[ ]*#include[ ]+([A-Za-z0-9_]+)")) next = regexs(1)
		}
		if (all(name :!= "")) break
	}
	out = ("#ff0000", "#0000ff", "#00ff00", "#ff8000", "#00ffff", "#ff00ff")
	for (k = 1; k <= 6; k++) {
		file = _nwdraw_hex(name[k])
		if (file != "") out[k] = file
	}
	return(out)
}

// a colour given by name (color-<name>.style) or as "r g b"; "" if it cannot be read
string scalar _nwdraw_hex(string scalar colour)
{
	string scalar file, rgb
	string colvector L
	real rowvector v
	real scalar i

	if (colour == "") return("")
	rgb = colour
	if (!regexm(rgb, "^[0-9]+[ ]+[0-9]+[ ]+[0-9]+$")) {
		file = findfile("color-" + colour + ".style")
		if (file == "") return("")
		L = cat(file)
		rgb = ""
		L = subinstr(L, char(9), " ")
		for (i = 1; i <= rows(L); i++) {
			if (regexm(L[i], "rgb[ ]+" + char(34) + "([0-9]+[ ]+[0-9]+[ ]+[0-9]+)" + char(34))) rgb = regexs(1)
		}
		if (rgb == "") return("")
	}
	v = strtoreal(tokens(rgb))
	if (cols(v) != 3) return("")
	return("#" + _nwdraw_byte(v[1]) + _nwdraw_byte(v[2]) + _nwdraw_byte(v[3]))
}

string scalar _nwdraw_byte(real scalar x)
{
	string scalar h

	h = "0123456789abcdef"
	return(substr(h, floor(x / 16) + 1, 1) + substr(h, mod(x, 16) + 1, 1))
}

// the ties of one kind, taken from its network
void _nwdraw_addkind(real matrix B, real scalar kind, real scalar directed)
{
	external real matrix _nwdraw_K
	external string colvector _nwdraw_names
	real scalar i, j, n

	n = rows(_nwdraw_names)
	if (rows(B) != n) return
	for (i = 1; i <= n; i++) {
		for (j = (directed ? 1 : i + 1); j <= n; j++) {
			if (i != j & B[i, j] != 0 & B[i, j] < .) _nwdraw_K = _nwdraw_K \ (i, j, kind, B[i, j])
		}
	}
}

real matrix _nwdraw_kindmat(real scalar kind, real scalar directed)
{
	external real matrix _nwdraw_T
	external string colvector _nwdraw_names
	real matrix B
	real scalar k, n

	n = rows(_nwdraw_names)
	B = J(n, n, 0)
	for (k = 1; k <= rows(_nwdraw_T); k++) {
		if (_nwdraw_T[k, 4] != kind) continue
		B[_nwdraw_T[k, 1], _nwdraw_T[k, 2]] = _nwdraw_T[k, 3]
		if (!directed) B[_nwdraw_T[k, 2], _nwdraw_T[k, 1]] = _nwdraw_T[k, 3]
	}
	return(B)
}

void _nwdraw_new(string scalar v, real scalar isnum, string colvector col)
{
	real scalar idx

	if (isnum) idx = st_addvar("double", v)
	else idx = st_addvar("str" + strofreal(min((2045, max((1 \ strlen(col)))))), v)
}
end
