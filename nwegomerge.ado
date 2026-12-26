*! version 1.0.0  16dec2026  Thomas U. Grund
*! several ego networks (or any networks) as one network: the same node is the same person
capture program drop nwegomerge
program define nwegomerge, rclass
	version 17.0
	_nwlibcheck
	syntax [anything(name=netlist)] [, NAME(name) ID(varname) EGO(varname) EGOTie(varname numeric) ///
		LOOSE KEEPApart(string asis) SAME(string asis) replace ]
	if "`name'" == "" local name merged
	if `"`netlist'"' == "" local netlist _all
	nwunab netlist : `netlist'
	local netlist : list netlist - name
	local n : word count `netlist'
	if !`n' {
		di as err "no networks to merge"
		exit 198
	}
	_nwexists `name'
	if `__nwexists' {
		if "`replace'" == "" {
			di as err "network {bf:`name'} already exists; use {bf:replace} or {bf:name()}"
			exit 110
		}
	}
	local directed 0
	forvalues i = 1/`n' {
		local net : word `i' of `netlist'
		quietly nwname `net'
		local labs`i' `"`r(labs)'"'
		if "`r(directed)'" == "true" local directed 1
	}
	local k 0
	foreach pair of local same {
		local ++k
		local same`k' `"`pair'"'
	}
	// quotes around the pattern are not part of it
	local keepapart `keepapart'
	mata: _nwegomerge(tokens(st_local("netlist")), `k')
	if `__nwexists' quietly nwdrop `name'
	quietly nwset, mat(_nwem_A) name(`name') `=cond(`directed', "directed", "undirected")' nodenames(_nwem_N)
	quietly _nwdatasync `name'
	mata: _nwegomerge_vars()
	mata: mata drop _nwem_A _nwem_N _nwem_isego _nwem_seen
	quietly nwname `name'
	local nodes = r(nodes)
	di as txt "Network " as res "`name'" as txt ": " as res `nodes' as txt " nodes from " as res `n' as txt " networks."
	di as txt "Node variables: {res:isego} (is the ego of a network), {res:mentions} (networks that name the node)" ///
		cond("`id'" != "", ", {res:`id'}", "") "."
	return local netname `name'
	return scalar nodes = `nodes'
	return scalar networks = `n'
end

version 17.0
mata:
// what two names are compared by
string scalar _nwegomerge_key(string scalar s, real scalar loose)
{
	string scalar k

	if (!loose) return(ustrtrim(s))
	// capitals, accents and punctuation do not count
	k = ustrregexra(ustrnormalize(s, "nfd"), "\p{M}", "")
	return(ustrtrim(ustrregexra(ustrlower(k), "[^\p{L}\p{N}]+", " ")))
}

void _nwegomerge(string rowvector nets, real scalar pairs)
{
	external real matrix _nwem_A
	external string rowvector _nwem_N
	external real colvector _nwem_isego, _nwem_seen
	transmorphic same, id, in, used
	string colvector node, person, egoname, shown, mine
	string rowvector labs
	string scalar a, b, pair, pattern, me
	real colvector egotie, isego, seen, rows
	real matrix M, E
	real scalar loose, directed, d, i, j, p, q, k, r

	loose = st_local("loose") != ""
	pattern = st_local("keepapart")
	node = st_sdata(., "_nwnode")
	person = node
	if (st_local("id") != "") {
		if (st_isstrvar(st_local("id"))) person = st_sdata(., st_local("id"))
		else person = strofreal(st_data(., st_local("id")), "%18.0g")
	}
	egoname = J(st_nobs(), 1, "")
	if (st_local("ego") != "") {
		if (st_isstrvar(st_local("ego"))) egoname = st_sdata(., st_local("ego"))
		else egoname = strofreal(st_data(., st_local("ego")), "%18.0g")
	}
	egotie = J(st_nobs(), 1, 1)
	if (st_local("egotie") != "") egotie = st_data(., st_local("egotie"))

	same = asarray_create()                                   // accepted spellings, from same()
	for (i = 1; i <= pairs; i++) {
		pair = st_local("same" + strofreal(i))
		p = strpos(pair, "=")
		if (!p) _error(198, "same() takes pairs such as " + char(34) + "T. Grund = Thomas Grund" + char(34))
		a = _nwegomerge_key(substr(pair, 1, p - 1), loose)
		b = _nwegomerge_key(substr(pair, p + 1, .), loose)
		if (a != b) asarray(same, a, b)
	}
	id = asarray_create()
	shown = J(0, 1, "")
	isego = seen = J(0, 1, 0)
	E = J(0, 3, .)
	directed = 0
	for (d = 1; d <= cols(nets); d++) {
		labs = tokens(st_local("labs" + strofreal(d)), ",")
		labs = select(labs, labs :!= ",")
		if (!cols(labs)) continue
		stata("quietly nwtomata " + nets[d] + ", mat(_nwem_M)")
		M = *findexternal("_nwem_M")
		rows = J(cols(labs), 1, .)
		me = ""
		for (i = 1; i <= cols(labs); i++) {
			r = selectindex(node :== labs[i])[1]
			rows[i] = r
			if (me == "") me = egoname[r]
		}
		in = asarray_create("real")
		// 0 is the ego of this network, then everybody in it
		for (i = (me == ""); i <= cols(labs); i++) {
			a = i ? person[rows[i]] : me
			b = _nwegomerge_key(a, loose)
			for (k = 0; asarray_contains(same, b) & k < 50; k++) b = asarray(same, b)
			// no name, or a word that means somebody else in every network: not joined
			if (b == "" | (pattern != "" & ustrregexm(b, "^(" + pattern + ")$"))) b = char(1) + strofreal(d) + " " + (i ? b : "ego")
			if (!asarray_contains(id, b)) {
				shown = shown \ a
				isego = isego \ 0
				seen = seen \ 0
				asarray(id, b, rows(shown))
			}
			q = asarray(id, b)
			asarray(in, i, q)
			if (!i) isego[q] = 1
		}
		mine = J(0, 1, "")
		for (i = 1; i <= cols(labs); i++) {
			q = asarray(in, i)
			// counted once for each network that names the node, the network's own ego left out
			if (!anyof(mine, strofreal(q)) & (me == "" ? 1 : q != asarray(in, 0))) {
				seen[q] = seen[q] + 1
				mine = mine \ strofreal(q)
			}
			if (me != "") {
				p = asarray(in, 0)
				if (p != q & egotie[rows[i]] != 0) E = E \ (p, q, 1)
			}
			for (j = 1; j <= cols(labs); j++) {
				if (M[i, j] != 0 & M[i, j] < . & asarray(in, j) != q) E = E \ (q, asarray(in, j), M[i, j])
			}
		}
	}
	stata("capture mata: mata drop _nwem_M")
	directed = strtoreal(st_local("directed"))
	// missing until a tie is seen: the largest of the values seen, also if all are negative
	_nwem_A = J(rows(shown), rows(shown), .)
	for (i = 1; i <= rows(E); i++) {
		_nwem_A[E[i, 1], E[i, 2]] = max((_nwem_A[E[i, 1], E[i, 2]], E[i, 3]))
		if (!directed) _nwem_A[E[i, 2], E[i, 1]] = _nwem_A[E[i, 1], E[i, 2]]
	}
	_editmissing(_nwem_A, 0)
	used = asarray_create()                                   // every node needs a name of its own
	for (i = 1; i <= rows(shown); i++) {
		a = subinstr(shown[i], ",", " ")                      // commas separate names
		if (a == "") a = "unnamed"
		b = a
		for (k = 2; asarray_contains(used, b); k++) b = a + "_" + strofreal(k)
		asarray(used, b, 1)
		shown[i] = b
	}
	_nwem_N = shown'
	_nwem_isego = isego
	_nwem_seen = seen
}

void _nwegomerge_vars()
{
	external string rowvector _nwem_N
	external real colvector _nwem_isego, _nwem_seen
	string colvector node
	string scalar v
	real scalar i, r, w

	node = st_sdata(., "_nwnode")
	v = st_local("id")
	if (v != "") {
		if (!st_isstrvar(v)) v = ""
		else {
			w = min((max(strlen(_nwem_N)), 2045))
			if (st_vartype(v) != "strL") {
				if (strtoreal(substr(st_vartype(v), 4, .)) < w) stata("quietly recast str" + strofreal(w) + " " + v)
			}
		}
	}
	if (_st_varindex("isego") >= .) (void) st_addvar("byte", "isego")
	if (_st_varindex("mentions") >= .) (void) st_addvar("long", "mentions")
	for (i = 1; i <= cols(_nwem_N); i++) {
		r = selectindex(node :== _nwem_N[i])[1]
		if (v != "") st_sstore(r, v, _nwem_N[i])
		st_store(r, "isego", _nwem_isego[i])
		st_store(r, "mentions", _nwem_seen[i])
	}
}
end
