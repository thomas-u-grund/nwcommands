
capture program drop nwcontext
program nwcontext 
	version 9
	syntax [anything(name=netname)],  ATTRibute(string) [ stat(string) mode(string) GENerate(string) mat(string) noweight REPlace force ]
	_nwsyntax `netname', max(1)
	_nwmissnote `netname'
	// the statistics use the values as numbers, except the most common value (mode, modeego), which also takes text;
	// a string variable was read as all missing and gave an empty variable without an error (3.20.1)
	confirm variable `attribute'
	local __isstr 0
	capture confirm string variable `attribute'
	if !_rc local __isstr 1
	if `__isstr' & !inlist("`stat'", "mode", "modeego") {
		di "{err}{p 0 0 2}attribute() must be a numeric variable for this statistic: {bf:`attribute'} is a string variable. Only {bf:stat(mode)} and {bf:stat(modeego)} take text.{p_end}"
		exit 109
	}
	_nwdenseguard, command(nwcontext) nodes(`nodes') copies(3) alternative(Use nwaltergen, which computes mean, sum, min, max, sd and more of the neighbors' attribute from the stored ties and scales to millions of ties.) `force'
	
	if "`stat'" == "" {
		local stat = "mean"
	}
	
	_opts_oneof "mean max min sum sd mode meanego maxego minego sumego sdego modeego" "stat" "`stat'" 6556
	if "`mode'" == "" {
		local mode = "outgoing"
	}
	// "either" is the package-wide canonical term for this concept (see
	// NWCOMMANDS_COMMAND_STYLE.md and nwneighbor's own mode(), which
	// already used it) - accepted here as a synonym for the pre-existing
	// "both" and normalized to it immediately below, so the rest of this
	// command's logic (which checks the literal string "both") needs no
	// further changes and "both" keeps working exactly as before.
	_opts_oneof "incoming outgoing both either" "mode" "`mode'" 6556
	if "`mode'" == "either" {
		local mode "both"
	}
	
	// the result goes to a variable (generate()), to a Mata matrix (mat()), or to both
	if "`generate'" == "" & "`mat'" == "" {
		di "{err}option {bf:generate()} or {bf:mat()} required."
		exit 198
	}
	if "`generate'" != "" {
		capture confirm variable `generate', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`generate'} already exists; use {bf:replace}"
			exit 110
		}
		capture confirm new variable `generate'
		if _rc capture drop `generate'
	}
	
	_nwdatasync `netname'
	_nwsyntax `netname', max(1)

	if ("`stat'" == "") {
		local stat = "mean"
	}
	
	if ("`weight'" == "noweight"){
		local net_matrix (*`netobj'->get_matrix_unvalued())
	}
	else {
		local net_matrix (*`netobj'->get_matrix())
	}
	
	if inlist("`stat'", "mode", "modeego") {
		_nwcontext_mode `netname', attribute(`attribute') stat(`stat') direction(`mode') isstring(`__isstr') netmatrix(`net_matrix') generate(`generate') mat(`mat')
		exit
	}

	mata: __nwcontext_attr = J(`nodes', 1, 0)
	if `nodes' >= _N {
		local validCase = _N
		mata: __nwcontext_attr[(1::`validCase')] = st_data((1,`validCase'), "`attribute'")
	}
	else {
		mata: __nwcontext_attr[(1::`nodes')] = st_data((1,`nodes'), "`attribute'")
	}
	
	if ("`mode'" == "incoming") {
		local net_matrix (`net_matrix')'
	}
	if ("`mode'" == "both") {
		// a neighbour in either direction counts once, with the larger of the two tie values
		local net_matrix (((`net_matrix')' + `net_matrix' + abs((`net_matrix')' - `net_matrix')) / 2)
	}
	mata: st_local("__nwc_omit", strofreal(sum((editmissing(`net_matrix', 0) :!= 0) :* (J(`nodes', 1, 1) * (__nwcontext_attr :>= .)')), "%18.0g"))
	if `__nwc_omit' > 0 {
		di "{txt}{p 0 0 2}(`__nwc_omit' " cond(`__nwc_omit' == 1, "tie points", "ties point") " to a node whose `attribute' is missing; the statistic uses the other neighbors){p_end}"
	}
	local net_matrix ((`net_matrix') :* (__nwcontext_attr :!= .)')
	mata: __nwcontext_contextNet = (`net_matrix')
	mata: _editmissing(__nwcontext_attr,0)
	mata: _editmissing(__nwcontext_contextNet, 0)

	if ("`stat'" == "mean"){
		mata: __nwcontext_context = (__nwcontext_contextNet * __nwcontext_attr) :/ (rowsum(__nwcontext_contextNet))
	}
	
	if ("`stat'" == "meanego"){
		mata: _diag(__nwcontext_contextNet, 1)
		// BUGFIX: referenced the undeclared Mata variables `contextNet'/
		// `attr' instead of `__nwcontext_contextNet'/`__nwcontext_attr' (the names actually
		// populated earlier in this program, used by every other stat
		// branch) - always failed with "variable not found", r(3499).
		mata: __nwcontext_context = (__nwcontext_contextNet * __nwcontext_attr) :/ (rowsum(__nwcontext_contextNet))
	}
	
	if ("`stat'" == "sd"){
		mata: __nwcontext_netVal = rowsum(__nwcontext_contextNet)
		mata: __nwcontext_avgContext = (__nwcontext_contextNet * __nwcontext_attr) :/ __nwcontext_netVal
		mata: _editvalue(__nwcontext_contextNet,0,.)
		mata: __nwcontext_diffContext = (__nwcontext_contextNet :* __nwcontext_attr') :- __nwcontext_avgContext
		mata: __nwcontext_context = sqrt(rowsum(__nwcontext_diffContext :* __nwcontext_diffContext):/rowsum(__nwcontext_contextNet))
		mata: mata drop __nwcontext_netVal __nwcontext_diffContext __nwcontext_avgContext 
	}
	
	if ("`stat'" == "sdego"){
		mata: _diag(__nwcontext_contextNet, 1)
		mata: __nwcontext_netVal = rowsum(__nwcontext_contextNet)
		mata: __nwcontext_avgContext = (__nwcontext_contextNet * __nwcontext_attr) :/ __nwcontext_netVal
		mata: _editvalue(__nwcontext_contextNet,0,.)
		mata: __nwcontext_diffContext = (__nwcontext_contextNet :* __nwcontext_attr') :- __nwcontext_avgContext
		mata: __nwcontext_context = sqrt(rowsum(__nwcontext_diffContext :* __nwcontext_diffContext):/rowsum(__nwcontext_contextNet))
		mata: mata drop __nwcontext_netVal __nwcontext_diffContext __nwcontext_avgContext 
	}
	
	if ("`stat'" == "max"){
		mata: _editvalue(__nwcontext_contextNet,0,.)
		mata: __nwcontext_context = rowmax(__nwcontext_contextNet :* __nwcontext_attr')
	}
	
	if ("`stat'" == "maxego"){
		// BUGFIX: a stray trailing "4" after the closing paren made this
		// a Mata syntax error ("invalid syntax", r(3000)) on every call,
		// unlike the four other identical `_diag(__nwcontext_contextNet, 1)' calls
		// elsewhere in this file.
		mata: _diag(__nwcontext_contextNet, 1)
		mata: _editvalue(__nwcontext_contextNet,0,.)
		mata: __nwcontext_context = rowmax(__nwcontext_contextNet :* __nwcontext_attr')
	}
	
	if ("`stat'" == "min"){	
		mata: _editvalue(__nwcontext_contextNet,0,.)
		mata: __nwcontext_context = rowmin(__nwcontext_contextNet :* __nwcontext_attr')
	}
	
	if ("`stat'" == "minego"){	
		mata: _diag(__nwcontext_contextNet, 1)
		mata: _editvalue(__nwcontext_contextNet,0,.)
		mata: __nwcontext_context = rowmin(__nwcontext_contextNet :* __nwcontext_attr')
	}
	
	if ("`stat'" == "sum"){
		mata: __nwcontext_context = (__nwcontext_contextNet * __nwcontext_attr) 
	}
	
	if ("`stat'" == "sumego"){
		mata: _diag(__nwcontext_contextNet, 1)
		mata: __nwcontext_context = (__nwcontext_contextNet * __nwcontext_attr) 
	}
	
	//mata: _editvalue(__nwcontext_context,0,.)
	if "`mat'" != "" {
		mata: `mat' = __nwcontext_context
	}
	if "`generate'" != "" {
		qui generate double `generate' = .
		mata: st_store((1, `nodes'), "`generate'",__nwcontext_context)
	}
	capture mata: mata drop __nwcontext_*
end

// stat(mode), stat(modeego): the most common value among the neighbors, counted by tie values unless noweight.
// Two or more values equally common give a missing value, as egen's mode() does without options. direction() is
// nwcontext's mode()
capture program drop _nwcontext_mode
program _nwcontext_mode
	syntax anything(name=netname), attribute(string) stat(string) direction(string) isstring(integer) netmatrix(string asis) [generate(string) mat(string)]
	_nwsyntax `netname', max(1)
	local net_matrix `netmatrix'
	// netmatrix refers to the network object of the caller
	if "`direction'" == "incoming" local net_matrix (`net_matrix')'
	if "`direction'" == "both" local net_matrix (((`net_matrix')' + `net_matrix' + abs((`net_matrix')' - `net_matrix')) / 2)
	tempname levs code res nties nomit
	if `isstring' mata: `levs' = uniqrows(select(st_sdata((1::`nodes'), "`attribute'"), st_sdata((1::`nodes'), "`attribute'") :!= ""))
	else mata: `levs' = uniqrows(select(st_data((1::`nodes'), "`attribute'"), st_data((1::`nodes'), "`attribute'") :< .))
	if `isstring' mata: `code' = nw_context_codes_s(st_sdata((1::`nodes'), "`attribute'"), `levs')
	else mata: `code' = nw_context_codes_r(st_data((1::`nodes'), "`attribute'"), `levs')
	mata: `res' = nw_context_mode(editmissing(`net_matrix', 0), `code', "`stat'" == "modeego", `nties' = ., `nomit' = .)
	mata: st_local("__ties", strofreal(`nties', "%18.0g")); st_local("__omit", strofreal(`nomit', "%18.0g"))
	if `__omit' > 0 {
		di "{txt}{p 0 0 2}(`__omit' " cond(`__omit' == 1, "tie points", "ties point") " to a node whose `attribute' is missing; the statistic uses the other neighbors){p_end}"
	}
	if `__ties' > 0 {
		di "{txt}{p 0 0 2}(`__ties' " cond(`__ties' == 1, "node has", "nodes have") " two or more equally common values; the result is missing there){p_end}"
	}
	if "`generate'" != "" {
		if `isstring' {
			// as wide as the longest value (writing from Mata does not widen a string variable)
			mata: st_local("__w", strofreal(max((1 \ strlen(`levs')))))
			if `__w' > 2045 qui generate strL `generate' = ""
			else qui generate str`__w' `generate' = ""
			mata: nw_context_store_s("`generate'", `res', `levs', `nodes')
			qui compress `generate'
		}
		else {
			qui generate double `generate' = .
			mata: nw_context_store_r("`generate'", `res', `levs', `nodes')
			local __lab : value label `attribute'
			if "`__lab'" != "" label values `generate' `__lab'
		}
	}
	if "`mat'" != "" {
		if `isstring' mata: `mat' = nw_context_pick_s(`res', `levs')
		else mata: `mat' = nw_context_pick_r(`res', `levs')
	}
	foreach __m in `levs' `code' `res' `nties' `nomit' {
		capture mata: mata drop `__m'
	}
end

capture mata: mata drop nw_context_codes_s()
capture mata: mata drop nw_context_codes_r()
capture mata: mata drop nw_context_mode()
capture mata: mata drop nw_context_pick_s()
capture mata: mata drop nw_context_pick_r()
capture mata: mata drop nw_context_store_s()
capture mata: mata drop nw_context_store_r()
mata:
real colvector nw_context_codes_s(string colvector s, string matrix lev)
{
	real colvector code
	real scalar k

	code = J(rows(s), 1, .)
	for (k = 1; k <= rows(lev); k++) code[selectindex(s :== lev[k])] = J(sum(s :== lev[k]), 1, k)
	return(code)
}
real colvector nw_context_codes_r(real colvector s, real matrix lev)
{
	real colvector code
	real scalar k

	code = J(rows(s), 1, .)
	for (k = 1; k <= rows(lev); k++) code[selectindex(s :== lev[k])] = J(sum(s :== lev[k]), 1, k)
	return(code)
}
// the code of the most common value among the neighbors of every node (row of M: the weight of each tie);
// ties: the number of nodes with two or more equally common values; omitted: ties to a node without a value
real colvector nw_context_mode(real matrix M, real colvector code, real scalar ego, real scalar ties, real scalar omitted)
{
	real scalar i, j, n, K, w
	real colvector res
	real rowvector tally, best

	n = rows(code)
	K = max(code)
	res = J(n, 1, .)
	ties = omitted = 0
	for (i = 1; i <= n; i++) {
		tally = J(1, (K < . ? K : 0), 0)
		for (j = 1; j <= n; j++) {
			w = M[i, j]
			if (ego & i == j) w = 1
			if (w == 0) continue
			if (code[j] >= .) {
				if (i != j) omitted++
				continue
			}
			tally[code[j]] = tally[code[j]] + w
		}
		if (length(tally) == 0) continue
		if (max(tally) <= 0) continue
		best = selectindex(tally :>= max(tally) - 1e-10)
		if (length(best) == 1) res[i] = best[1]
		else ties++
	}
	return(res)
}
string colvector nw_context_pick_s(real colvector res, string matrix lev)
{
	string colvector out
	real scalar i

	out = J(rows(res), 1, "")
	for (i = 1; i <= rows(res); i++) if (res[i] < .) out[i] = lev[res[i]]
	return(out)
}
real colvector nw_context_pick_r(real colvector res, real matrix lev)
{
	real colvector out
	real scalar i

	out = J(rows(res), 1, .)
	for (i = 1; i <= rows(res); i++) if (res[i] < .) out[i] = lev[res[i]]
	return(out)
}
void nw_context_store_s(string scalar v, real colvector res, string matrix lev, real scalar n)
{
	st_sstore((1::n), v, nw_context_pick_s(res, lev))
}
void nw_context_store_r(string scalar v, real colvector res, real matrix lev, real scalar n)
{
	st_store((1::n), v, nw_context_pick_r(res, lev))
}
end
