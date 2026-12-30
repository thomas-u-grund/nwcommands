*! _nwgroupcent: group centrality of sets of nodes (Everett and Borgatti), for the group() option of nwdegree, nwcloseness and nwbetween
*! version 3.65.0  29dec2026
capture program drop _nwgroupcent
program _nwgroupcent, rclass
	version 12
	syntax anything(name=netname), measure(string) group(varname) cmd(string) [SYMmetrize REVerse force silent]
	unw_defs
	_nwsyntax `netname', max(9999)
	if `networks' > 1 {
		di "{err}{p 0 0 2}{bf:`cmd', group()} works on one network at a time.{p_end}"
		exit 198
	}
	if "`is2mode'" == "true" {
		di "{err}{p 0 0 2}{bf:`cmd', group()} needs a one-mode network; project the two-mode network first (nw2project).{p_end}"
		exit 6088
	}
	local __dir = ("`directed'" == "true" & "`symmetrize'" == "")
	local __symd = ("`directed'" == "true" & "`symmetrize'" != "")
	local __val = ("`valued'" == "true")
	local __n = `nodes'
	local __nobj "`netobj'"
	_nwmissnote `netname'
	_nwrowalign `netname'
	mata: st_local("__gen", strofreal(nwg_comb_version()))
	if `__gen' < 19 {
		di "{err}{p 0 0 2}{bf:`cmd'} needs the compiled plugin of this version of nwcommands for your platform. See {help nwinstall}.{p_end}"
		exit 601
	}

	tempvar code first
	qui egen long `code' = group(`group') if _n <= `__n' & !missing(`group')
	qui su `code', meanonly
	local G = cond(r(N) == 0, 0, r(max))
	if `G' == 0 {
		di "{err}{p 0 0 2}{bf:group(`group')}: no node of the network has a value; the sets of nodes are the values of the variable (missing: in no set).{p_end}"
		exit 2000
	}
	// names of the rows: the value of the group
	local names ""
	forvalues g = 1/`G' {
		qui su `code' if `code' == `g', meanonly
		qui gen long `first' = _n if `code' == `g'
		qui su `first', meanonly
		local i = r(min)
		drop `first'
		capture confirm string variable `group'
		if _rc {
			local v = string(`group'[`i'])
			// whole numbers in full: 123456789 and 123456790 are different sets
			if `group'[`i'] == int(`group'[`i']) & abs(`group'[`i']) < 1e15 local v = string(`group'[`i'], "%17.0f")
		}
		else local v = `group'[`i']
		local nm = strtoname("g_" + `"`v'"')
		// values that give the same name ("a b" and "a_b", long values) are told apart by a number
		local base "`nm'"
		local j 1
		while `: list posof "`nm'" in names' {
			local ++j
			local nm = usubstr("`base'", 1, 31 - strlen("`j'")) + "_`j'"
		}
		local names "`names' `nm'"
	}
	tempname E R
	mata: `E' = nwgc_ties(`__nobj')
	mata: st_local("__m", strofreal(rows(`E'), "%18.0g"))
	if "`measure'" == "betweenness" & "`force'" == "" {
		local ops = `G' * `__n' * 2 * (`__n' + 2 * `__m')
		if `ops' / 3e8 > `nw_max_seconds' {
			di "{err}{p 0 0 2}{bf:`cmd', group()}: the betweenness of `G' sets in a network of `__n' nodes would take more than `=round(`nw_max_seconds'/60, .1)' minutes. Option {bf:force} runs it anyway.{p_end}"
			mata: mata drop `E'
			exit 484
		}
	}
	mata: `R' = nwgc_run(`E', st_data((1::`__n'), "`code'"), `__n', `__dir', `G', `=("`reverse'" != "")', `=("`measure'" == "betweenness")', "`cmd'")
	mata: mata drop `E'
	tempname T
	mata: st_matrix("`T'", nwgc_table(`R', "`measure'", `__n', `__dir'))
	mata: mata drop `R'
	if "`measure'" == "degree" {
		if `__dir' local cn "size outdegree n_outdegree indegree n_indegree"
		else local cn "size degree n_degree"
	}
	else if "`measure'" == "closeness" local cn "size farness reached closeness"
	else local cn "size betweenness n_betweenness"
	matrix colnames `T' = `cn'
	matrix rownames `T' = `names'
	return matrix table = `T', copy
	return scalar groups = `G'
	return scalar nodes = `__n'
	return local name "`netname'"
	return local directed = cond(`__dir', "true", cond(`__symd', "symmetrized", "false"))
	return local measure "`measure'"
	if "`silent'" == "" {
		di
		di "{txt}  Network name: {res}`netname'"
		di "{txt}  Group `measure' centrality of the sets defined by {res}`group'"
		matlist `T', format(%10.4g) border(top bottom) left(2)
		if `__dir' & "`measure'" == "closeness" {
			if "`reverse'" == "" di "{txt}{p 2 2 2}(directed network: distances from the set to the other nodes){p_end}"
			else di "{txt}{p 2 2 2}(directed network: distances from the other nodes to the set){p_end}"
		}
		else if `__dir' di "{txt}{p 2 2 2}(directed network: ties are followed in their direction){p_end}"
		else if `__symd' di "{txt}{p 2 2 2}(directed network symmetrized){p_end}"
		if `__val' di "{txt}{p 2 2 2}(valued network: the tie values are not used){p_end}"
		if "`measure'" == "closeness" di "{txt}{p 2 2 2}(closeness: nodes outside the set that are reached, divided by farness, the sum of their distances from the nearest member){p_end}"
	}
end

capture mata: mata drop nwgc_ties()
capture mata: mata drop nwgc_run()
capture mata: mata drop nwgc_table()
mata:
// the ties of a network: one row (from, to) for every tie with a value that is not missing and not 0, without self-loops
real matrix nwgc_ties(pointer(class nw_def scalar) scalar p)
{
	real matrix el
	el = p->edgelist()
	if (rows(el) == 0) return(J(0, 2, .))
	el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :!= 0))
	if (rows(el) == 0) return(J(0, 2, .))
	return(el[., (1, 2)])
}

real matrix nwgc_run(real matrix E, real colvector code, real scalar n, real scalar dir, real scalar G, real scalar rev, real scalar paths, string scalar cmd)
{
	real matrix r
	real rowvector aux
	real scalar st

	r = nwg_comb(68, n, E, editmissing(code, 0), (dir, G, rev, paths), aux, st)
	if (st != 0 | rows(r) != G | cols(r) != 6) nwg_fail(st, cmd)
	return(r)
}

// the columns of the table of one measure; a ratio with denominator 0 (the set is all of the network, or nothing is reached) is missing
real matrix nwgc_table(real matrix r, string scalar measure, real scalar n, real scalar dir)
{
	real colvector size, out, pairs
	size = r[., 1]
	out = n :- size
	if (measure == "degree") {
		if (dir) return((size, r[., 2], r[., 2] :/ out, r[., 3], r[., 3] :/ out))
		return((size, r[., 2], r[., 2] :/ out))
	}
	if (measure == "closeness") return((size, r[., 4], r[., 5], r[., 5] :/ r[., 4]))
	pairs = out :* (out :- 1)
	if (!dir) return((size, r[., 6] :/ 2, r[., 6] :/ pairs))
	return((size, r[., 6], r[., 6] :/ pairs))
}
end
