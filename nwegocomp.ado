*! nwegocomp: composition of the ego networks by a node attribute (categorical or continuous)
capture program drop nwegocomp
program nwegocomp, rclass
	version 14
	syntax [anything(name=netname)] , ATTribute(varname) GENerate(string) [TYPE(string) TIes(string) IGNOREown WEIGHTing(string) replace]

	_nwsyntax `netname', max(1)
	_nw2guard `netname', cmd(nwegocomp)
	_nwdenseguard, command(nwegocomp) nodes(`nodes') copies(3) alternative(Compute it for a part of the network (nwsubset, nwkeepnodes).)
	_nwmissnote `netname', pairs
	local __nmiss = r(nmissing)

	capture confirm names `generate'
	if _rc {
		di "{err}{bf:generate()} must be a valid variable name (it is used as the start of the names of the new variables)."
		exit 198
	}
	if "`ties'" == "" local ties "any"
	if !inlist("`ties'", "any", "out", "in", "reciprocated") {
		di "{err}{bf:ties()} must be any, out, in or reciprocated."
		exit 198
	}
	if "`weighting'" == "" local weighting "analytic"
	if !inlist("`weighting'", "analytic", "none", "multiply") {
		di "{err}{bf:weighting()} must be analytic, none or multiply."
		exit 198
	}
	capture confirm string variable `attribute'
	local isstr = (_rc == 0)
	if "`type'" == "" local type = cond(`isstr', "categorical", "continuous")
	else if substr("categorical", 1, max(3, length("`type'"))) == "`type'" local type "categorical"
	else if substr("continuous", 1, max(3, length("`type'"))) == "`type'" local type "continuous"
	else {
		di "{err}{bf:type()} must be categorical or continuous."
		exit 198
	}
	if "`type'" == "continuous" & `isstr' {
		di "{err}A string variable is a categorical attribute; {bf:type(continuous)} needs a numeric variable."
		exit 198
	}
	if "`type'" == "categorical" & ("`weighting'" != "analytic") {
		di "{err}{bf:weighting()} is an option of a continuous attribute."
		exit 198
	}
	if "`type'" == "continuous" & "`ignoreown'" != "" {
		di "{err}{bf:ignoreown} is an option of a categorical attribute."
		exit 198
	}
	if _N < `nodes' {
		di "{err}{p 0 0 2}The data set has fewer observations (`=_N') than the network has nodes (`nodes').{p_end}"
		exit 2001
	}
	_nwsyncrows `netname'

	local note ""
	if "`type'" == "continuous" & !`isstr' {
		qui count if `attribute' < . & `attribute' != round(`attribute') in 1/`nodes'
		if r(N) == 0 {
			tempname __nk
			mata: st_numscalar("`__nk'", rows(uniqrows(select(st_data(1::`nodes', "`attribute'"), st_data(1::`nodes', "`attribute'") :< .))))
			if scalar(`__nk') <= 5 local note "(`attribute' has `=scalar(`__nk')' whole-number values and is treated as continuous; use type(categorical) if they are category codes)"
		}
	}

	tempname G V
	local labname : value label `attribute'
	if "`type'" == "categorical" {
		mata: `G' = nwegoc_codes("`attribute'", `nodes', `isstr', "`labname'")
		local K = `__nwegoc_K'
		if `K' == 0 {
			di "{err}{it:`attribute'} has no non-missing value among the nodes of the network."
			exit 198
		}
		local vars ""
		local labs ""
		forvalues k = 1/`K' {
			local vars `vars' `generate'_f`k'
			local labs `"`labs' "count (tie-weighted) of alters in category `k': `__nwegoc_c`k''""'
		}
		forvalues k = 1/`K' {
			local vars `vars' `generate'_p`k'
			local labs `"`labs' "proportion of alters in category `k': `__nwegoc_c`k''""'
		}
		local vars `vars' `generate'_blau `generate'_iqv
		local labs `"`labs' "Blau index of the alters' categories" "IQV of the alters' categories""'
	}
	else {
		local vars `generate'_avg `generate'_sum `generate'_min `generate'_max `generate'_sd `generate'_estsd `generate'_cv `generate'_num `generate'_wnum
		local labs `""mean of `attribute' among alters" "sum of `attribute' among alters" "minimum of `attribute' among alters" "maximum of `attribute' among alters" "standard deviation of `attribute' among alters" "estimated standard deviation of `attribute' among alters" "coefficient of variation of `attribute' among alters" "number of alters" "weighted number of alters""'
	}

	foreach v of local vars {
		capture confirm new variable `v'
		if _rc {
			if "`replace'" == "" {
				di "{err}Variable {it:`v'} already exists. Use option {bf:replace}.{txt}"
				exit 110
			}
			drop `v'
		}
	}

	if "`type'" == "categorical" {
		mata: nwegoc_cat(*`netobj'->get_matrix(), `G', `K', "`ties'", ("`ignoreown'" != ""), tokens(`"`vars'"'))
	}
	else {
		mata: `V' = st_data(1::`nodes', "`attribute'")
		mata: nwegoc_con(*`netobj'->get_matrix(), `V', "`ties'", "`weighting'", tokens(`"`vars'"'))
		mata: mata drop `V'
	}
	local i = 0
	foreach v of local vars {
		local ++i
		local l : word `i' of `labs'
		label variable `v' `"`l'"'
	}
	capture mata: mata drop `G'

	di "{hline 40}"
	di "{txt}  Network name: {res}`netname'"
	di "{hline 40}"
	di "{txt}    Ego-network composition by {res}`attribute'{txt} (`type')"
	local tlabel = cond("`ties'" == "any", "the nodes it has a tie with in either direction", cond("`ties'" == "out", "the nodes it sends ties to", cond("`ties'" == "in", "the nodes it receives ties from", "the nodes it has a reciprocated tie with")))
	di "{txt}{p 3 3 2}(the alters of a node are `tlabel'; ties with a value of 0 or less are not ties){p_end}"
	if "`directed'" == "false" {
		di "{txt}{p 3 3 2}(undirected network){p_end}"
	}
	if `__nmiss' > 0 {
		di "{txt}{p 3 3 2}(a pair with a missing tie value is left out for ego){p_end}"
	}
	if "`note'" != "" di "{txt}{p 3 3 2}`note'{p_end}"
	if "`type'" == "categorical" {
		di "{txt}{p 3 3 2}(`K' categories of `attribute'; `generate'_f# and `generate'_p# are the count and the share of the alters in category #){p_end}"
		tempname fq
		matrix `fq' = __nwegoc_freq
		matrix drop __nwegoc_freq
		local cats ""
		forvalues k = 1/`K' {
			local cats `"`cats' `__nwegoc_c`k''"'
		}
		di as txt "{hline 40}"
		di as txt "   #  category" _col(30) "nodes" _col(40) "share"
		forvalues k = 1/`K' {
			di as txt %4.0f `k' "  " as res abbrev("`__nwegoc_c`k''", 20) _col(30) %5.0f `fq'[`k',1] _col(40) %6.3f `fq'[`k',2]
		}
		di as txt "{hline 40}"
		matrix colnames `fq' = nodes share
		return matrix freq = `fq'
		return scalar ncat = `K'
		summarize `generate'_blau `generate'_iqv
	}
	else {
		summarize `generate'_avg `generate'_sd `generate'_num
	}
	return scalar nodes = `nodes'
	return local type "`type'"
	return local ties "`ties'"
	return local attribute "`attribute'"
	return local vars "`vars'"
	if "`type'" == "continuous" return local weighting "`weighting'"
	capture confirm variable `generate'_blau, exact
end

capture mata: mata drop nwegoc_row()
capture mata: mata drop nwegoc_codes()
capture mata: mata drop nwegoc_cat()
capture mata: mata drop nwegoc_con()
mata:
// the ties of ego i to every node, as a row vector: out = the ties ego sends, in = the ties ego receives,
// any = the larger of the two values, reciprocated = the smaller of the two; a missing value in either cell of the pair
// makes the pair missing (any, reciprocated); the diagonal is left out by the callers
real rowvector nwegoc_row(real matrix M, real scalar i, string scalar ties)
{
	real rowvector a, b, v, a0, b0, ok
	real scalar n
	a = M[i, .]
	b = M[., i]'
	if (ties == "out") return(a)
	if (ties == "in") return(b)
	a0 = editmissing(a, 0)
	b0 = editmissing(b, 0)
	if (ties == "any") v = colmax(a0 \ b0)
	else v = colmin(a0 \ b0)
	ok = !((a :>= .) :| (b :>= .))
	// division by 0 gives missing: the pair is missing where a cell of it is missing
	return(v :/ ok)
}

// codes of the categories of the attribute (0 = missing), sorted by value; sets the locals __nwegoc_K, __nwegoc_c#
// and the Stata matrix __nwegoc_freq (count, share of the nodes with a value)
real colvector nwegoc_codes(string scalar var, real scalar n, real scalar isstr, string scalar labname)
{
	real colvector g, f, rv, rkeys
	real scalar K, k
	string colvector sv, keys
	string scalar lab

	g = J(n, 1, 0)
	if (isstr) {
		sv = st_sdata(1::n, var)
		keys = uniqrows(select(sv, sv :!= ""))
		K = (rows(select(sv, sv :!= "")) > 0 ? rows(keys) : 0)
		for (k = 1; k <= K; k++) {
			g = g + k :* (sv :== keys[k])
			st_local("__nwegoc_c" + strofreal(k), keys[k])
		}
	}
	else {
		rv = st_data(1::n, var)
		K = sum(rv :< .)
		if (K > 0) {
			rkeys = uniqrows(select(rv, rv :< .))
			K = rows(rkeys)
		}
		for (k = 1; k <= K; k++) {
			g = g + k :* (rv :== rkeys[k])
			lab = ""
			if (labname != "") lab = st_vlmap(labname, rkeys[k])
			if (lab == "") lab = strofreal(rkeys[k])
			st_local("__nwegoc_c" + strofreal(k), lab)
		}
	}
	f = J(K, 1, 0)
	for (k = 1; k <= K; k++) f[k] = sum(g :== k)
	st_local("__nwegoc_K", strofreal(K))
	if (K > 0) st_matrix("__nwegoc_freq", (f, f :/ sum(f)))
	return(g)
}

void nwegoc_cat(real matrix M, real colvector g, real scalar K, string scalar ties, real scalar ignoreown, string rowvector vnames)
{
	real scalar n, i, k
	real matrix fr, pr, R
	real colvector tot, het, iqv
	real rowvector x, valid
	n = rows(M)
	if (K == 0) {
		fr = J(n, 0, 0)
	}
	else fr = J(n, K, 0)
	for (i = 1; i <= n; i++) {
		x = nwegoc_row(M, i, ties)
		valid = (x :< .) :& (x :> 0) :& (g' :> 0)
		valid[i] = 0
		if (ignoreown & g[i] > 0) valid = valid :& (g' :!= g[i])
		x = editmissing(x, 0)
		for (k = 1; k <= K; k++) fr[i, k] = sum(x :* valid :* (g' :== k))
	}
	tot = rowsum(fr)
	pr = J(n, K, .)
	for (i = 1; i <= n; i++) if (tot[i] > 0) pr[i, .] = fr[i, .] :/ tot[i]
	het = J(n, 1, .)
	for (i = 1; i <= n; i++) if (tot[i] > 0) het[i] = 1 - sum(pr[i, .] :^ 2)
	if (K > 1) iqv = het :/ (1 - 1 / K)
	else {
		iqv = J(n, 1, .)
		for (i = 1; i <= n; i++) if (tot[i] > 0) iqv[i] = 0
	}
	R = (fr, pr, het, iqv)
	(void) st_addvar("double", vnames)
	st_store((1::n), vnames, R)
}

void nwegoc_con(real matrix M, real colvector val, string scalar ties, string scalar weighting, string rowvector vnames)
{
	real scalar n, i, k, sw, mu, mcssq, variance, sdv, estsd, cv
	real matrix R
	real rowvector x
	real colvector js, v, w
	n = rows(M)
	R = J(n, 9, .)
	for (i = 1; i <= n; i++) {
		x = nwegoc_row(M, i, ties)
		js = vec(selectindex((x :< .) :& (x :> 0) :& (val' :< .)))
		js = select(js, js :!= i)
		k = rows(js)
		if (k == 0) {
			R[i, 8] = 0
			R[i, 9] = 0
			continue
		}
		v = val[js]
		w = (x')[js]
		if (weighting == "multiply") v = v :* w
		if (weighting != "analytic") w = J(k, 1, 1)
		sw = sum(w)
		mu = sum(w :* v) / sw
		mcssq = sum(w :* (v :- mu) :^ 2)
		variance = mcssq / sw
		sdv = variance > 0 ? sqrt(variance) : 0
		estsd = k > 1 ? sqrt(mcssq / ((k - 1) * sw / k)) : 0
		cv = abs(mu) > 1e-12 ? sdv / mu : 0
		R[i, .] = (mu, sum(v), min(v), max(v), sdv, estsd, cv, k, sw)
	}
	(void) st_addvar("double", vnames)
	st_store((1::n), vnames, R)
}
end
