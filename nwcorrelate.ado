
capture program drop nwcorrelate
program nwcorrelate
	// after an error the current network is the one it was before
	unw_defs
	local __nwc_cur ""
	capture mata: st_local("__nwc_cur", `nws'.get_current_name())
	capture confirm variable _nwinclude, exact
	local __nwc_hadinc = (_rc == 0)
	capture noisily _nwcorrelate_main `0'
	local __nwc_rc = _rc
	if `__nwc_rc' & !`__nwc_hadinc' capture drop _nwinclude
	if `__nwc_rc' & "`__nwc_cur'" != "" capture mata: `nws'.make_current_from_name("`__nwc_cur'")
	if `__nwc_rc' exit `__nwc_rc'
	capture confirm number 0
end

capture program drop _nwcorrelate_main
program _nwcorrelate_main
	syntax [anything] [, attribute(string) * ]

//(string) attribute(string) name(string) permutations(integer 100) save(string) ]

	// Consistency (moderate-severity pass, stat_models group): a
	// misspelled/nonexistent network name used to crash with a raw,
	// low-level Mata error ("subscript invalid", r3301) from inside
	// `_nwsyntax' itself, instead of this package's usual clean
	// "{err}...{txt}" message.
	unw_defs
	capture _nwsyntax `anything', min(1) max(2)
	if _rc != 0 {
		di "{err}One or more of the specified networks could not be found."
		exit `errNWsNotFound'
	}

	if "`attribute'"!= "" {
		local netname : word 1 of `netname'
		nwcorrelate_nets `netname', attribute(`attribute') `options'
	}
	if `networks' == 2 {
		_nwposnote `netname'
		nwcorrelate_nets `netname' , `options' 
	}
	if `networks' == 1 & "`attribute'" == ""{
		nwcorrelate_nodes `netname', `options'
	}
	capture mata: mata drop __nwcorrelate_*
	capture confirm number 0
end

capture program drop nwcorrelate_nodes
program nwcorrelate_nodes
	syntax [anything(name=netname)] [, name(string) context(string) UNDirected DIRected replace nwreplace]
	// _nwsyntax exports a local named directed: keep the options under other names
	local _ud_opts `undirected' `directed'
	_nwsyntax `netname'
	_nwmissnote `netname', other
	_nw2guard `netname', cmd(nwcorrelate)
	// the node-by-node correlations are computed with about 25 dense n x n matrices at once (5,000 nodes: 10 s and
	// 5.1 GB; 10,000 nodes: more than 12 GB), so a larger network is refused before any of them is allocated
	if `nodes' > 7000 {
		di "{err}{p 0 0 2}nwcorrelate of the nodes of network {bf:`netname'} needs about 25 dense `nodes' x `nodes' matrices (about `=round(`nodes'^2*205/1e9, .1)' GB) and is refused above 7,000 nodes.{p_end}"
		exit 484
	}
	if "`context'" == "" {
		local context = "outgoing"
	}
	_opts_oneof "outgoing incoming both" "context" "`context'" 6556
	
	// the default result _corr is overwritten; a name given in name() only with replace
	local __given = ("`name'" != "")
	if "`name'" == "" {
		local name = "_corr"
	}
	_nwtargetcheck `name', source(`netname') given(`__given') `replace' `nwreplace'
	
	_nwdropexact `name'

	if "`context'" == "outgoing" {
		local neighborhood = 1
	}
	if "`context'" == "incoming" {
		local neighborhood = 2
	}
	if "`context'" == "both" {
		local neighborhood = 3
	}

	_nwsyntax `netname'
	local origname "`netname'"
	
	// the matrix is formed once (as an expression nwset would evaluate it four times); the native kernel (plugin generation 12 or
	// later) forms it from the sparse tie lists, an older plugin leaves correlate_nodes()
	tempname __nwcor
	mata: `__nwcor' = nw_corrnative(`netobj', `neighborhood')
	mata: st_local("__fast", strofreal(rows(`__nwcor') > 0))
	if !`__fast' {
		mata: `__nwcor' = `netobj'->correlate_nodes(`neighborhood')
	}
	// a pair in which the profile of a node, without the cells of the pair, is constant has no correlation (missing, as in R)
	mata: `__nwcor' = nw_corrconst(`netobj', `neighborhood', `__nwcor')
	// the correlations between the nodes: the new network carries their names
	tempname __nwcor_nm
	mata: `__nwcor_nm' = `netobj'->get_nodenames()
	nwset, mat(`__nwcor') name("`name'") `_ud_opts' nodenames(`__nwcor_nm')
	capture mata: mata drop `__nwcor' `__nwcor_nm'
	_nwsyntax
	
	mata: st_rclear()
	mata: st_numscalar("r(avg_corr)", ( sum(*`netobj'->get_matrix()) / (rows(*`netobj'->get_matrix()) * cols(*`netobj'->get_matrix()) - missing(*`netobj'->get_matrix()))))
	
	mata: st_global("r(name)", "`origname'")
	mata: st_global("r(corrname)", "`netname'")
	mata: st_global("r(context)", "`context'")
	di 
	di "{txt}  Network name: {res}`r(name)'"
	di "{txt}  Correlation network: {res}`r(corrname)'"
	di "{hline 40}"
	di "{txt}    Context definition: {res}`r(context)'"
	di "{txt}    Average correlation between nodes: {res}`=strtrim(string(round((`r(avg_corr)')*1000)/1000,"%9.0g"))'"
end


capture program drop nwcorrelate_nets	
program nwcorrelate_nets
syntax [anything(name=netnames)] [, ifcond(string) keepexpand replace context(string) mode(string) ATTRibute(string) PERMutations(integer 1) SAVe(string asis) force NOPlot NAME(string) SAVing(string asis) EXPort(string asis) *]
unw_defs
	if `permutations' < 0 {
		di "{err}Option {bf:permutations()} must not be negative."
		exit 198
	}
	// plot-convention options: the density plot is drawn as before whenever permutations() > 1; noplot switches it off;
	// name(), saving() and export() need the plot. (Options that went to kdensity before still do; they are not checked.)
	local __uname `"`name'"'
	local __plotflag ""
	if `permutations' > 1 & "`noplot'" == "" local __plotflag "plot"
	_nw_gfinish check, plot(`__plotflag') name(`name') nameok saving(`saving') export(`export') default(correlate) cmd(nwcorrelate)
	local __gn `"`r(name)'"'
	local __sv `"`r(saving)'"'
	local __ex `"`r(export)'"'
	
	if "`mode'" == "" {
		local mode = "same"
	}
	
	// Consistency (moderate-severity pass, stat_models group): a
	// misspelled/nonexistent network name used to crash with a raw,
	// low-level Mata error ("subscript invalid", r3301) from inside
	// `_nwsyntax' itself, instead of this package's usual clean
	// "{err}...{txt}" message - a very plausible everyday typo.
	capture _nwsyntax `netnames', max(2) min(1)
	if _rc != 0 {
		di "{err}One or more of the specified networks could not be found."
		exit `errNWsNotFound'
	}
	local netname1 : word 1 of `netname'
	local netname2 : word 2 of `netname'
	
	// under keepexpand the attribute network is kept as mode_varname, or under the next free name when that is taken;
	// with replace the old mode_varname is overwritten (dropped before netobj is looked up, because a drop moves the
	// stored networks)
	local __keepname "`mode'_`attribute'"
	if "`attribute'" != "" & "`keepexpand'" != "" {
		if "`replace'" != "" {
			_nwtargetcheck `__keepname', source(`netname1') given(0)
			_nwdropexact `__keepname'
		}
		else {
			_nwdefaultname `__keepname'
			local __keepname "`__freename'"
		}
	}

	_nwdatasync `netname1'
	
	_nwsyntax `netname1'
	local netnodes1 `nodes'
	_nwdenseguard, command(nwcorrelate) nodes(`nodes') copies(9) alternative(The correlation of two networks is taken over all pairs of nodes. Use a part of the network (nwsubset, nwego).) `force'
	local netobj1 `netobj'
	
	if "`attribute'" != "" {
		confirm variable `attribute'
		// the expanded network is a temporary network unless keepexpand asks to keep it
		if "`keepexpand'" != "" {
			local __expnet "`__keepname'"
		}
		else {
			tempname __expnet
		}
		// a pair with an unknown value is left out of the correlation
		nwexpand `attribute', nodes(`netnodes1') network(`netname1') mode(`mode') name(`__expnet') keepmissing nomissnote
		if r(nmissing_nodes) > 0 {
			di "{txt}{p 0 0 2}(`attribute' is missing for `=r(nmissing_nodes)' of `netnodes1' nodes: pairs with such a node are left out of the correlation){p_end}"
		}
		local netname2 = "`__expnet'"
		local netname2show = "`mode'_`attribute'"
		if "`keepexpand'" != "" local netname2show "`__keepname'"
	}
	else {
		local netname2show "`netname2'"
	}
	
	_nwsyntax `netname2'
	_nwmissnote `netname1', pairs
	_nwmissnote `netname2', pairs
	local netnodes2 `nodes'
	local netobj2 `netobj'
	
	if `netnodes1' != `netnodes2' {
		// Error-code coherence pass: `errNWsSizeMismatch' (6056,
		// unw_defs.ado) already names this exact situation for several
		// sibling commands (nwplot/nwqap/nwturnover) - consolidated
		// onto it instead of this file's own separate, undocumented
		// `100'.
		di "{err}Networks of different size.{txt}"
		exit `errNWsSizeMismatch'
	}
	
	
	local bandwidth `= 1 / `netnodes1''

	// Return the names and id's of the networks that are correlated with each other.
	mata: st_rclear()
	mata: st_global("r(name_2)", "`netname2show'")
	mata: st_global("r(name_1)", "`netname1'")
	
	// Calculate correlation of two networks.
	mata: st_numscalar("r(corr)",correlate_nets((*`netobj1'->get_matrix()), (*`netobj2'->get_matrix()))	)
	local corr `r(corr)'
	// BUGFIX: an undefined observed correlation (e.g. one of the two
	// networks/attribute-expanded networks has zero variance - exactly
	// the case this command's own .sthlp already warns about for the
	// default mode(same) on a continuous/all-distinct attribute) used
	// to crash the permutation branch several lines below with a
	// confusing, low-level Mata syntax error ("unexpected end of line
	// <istmt> incomplete", r3000) - `corr' ends up genuinely empty
	// (not even a "." missing token), so `if `corr' > 0' expands to an
	// operand-less comparison. Caught here with a clear message instead.
	if "`corr'" == "" | "`corr'" == "." {
		di "{err}{p 0 0 2}Correlation is undefined (one of the two networks has zero variance).{p_end}"
		if "`attribute'" != "" & "`keepexpand'" == "" _nwdropexact `netname2'
		exit 198
	}
	
	// Calculate correlations of network2 with permutations of network1
	if (`permutations' > 1) {
		mata: __nwcorrelate_corr_reps = correlate_nets_rep(`permutations', (*`netobj1'->get_matrix()), (*`netobj2'->get_matrix()))
		capture _return drop _all
		tempname myr
		_return hold `myr'
		
		preserve
		drop _all
		
		getmata correlation = __nwcorrelate_corr_reps, double
		capture mata: mata drop __nwcorrelate_corr_reps
		
		qui gen observed = `corr'
		if `"`save'"' != "" {
			// save(): quoted or unquoted file name, paths with spaces allowed
			local savefile `save'
			if !regexm(`"`savefile'"', "\.dta$") local savefile `"`savefile'.dta"'
			qui save `"`savefile'"', replace
			// print the real location (a relative name is saved in the working directory)
			local savefull `"`savefile'"'
			if substr(`"`savefile'"', 1, 1) != "/" & substr(`"`savefile'"', 2, 1) != ":" & substr(`"`savefile'"', 1, 1) != "~" {
				local savefull `"`c(pwd)'/`savefile'"'
			}
			di `"{txt}QAP results saved as: {res}`savefull'"'
		}
	
		qui count
		local count_total `r(N)'

		qui count if correlation >= `corr'
		local count_ge `r(N)'
		qui count if correlation <= `corr'
		local count_le `r(N)'
		local count_out = min(`count_ge', `count_le')
		
		// plus-one (Monte Carlo) correction: the observed correlation counts as one more draw of the null;
		// two-sided, as the other permutation tests: twice the smaller tail, at most 1
		mata: __nwcorrelate_pvalue = min((1, 2 * (`count_out' + 1) / (`count_total' + 1)))
		
		_pctile correlation, percentiles(2.5 97.5)
		mata: __nwcorrelate_lb = `r(r1)'
		mata: __nwcorrelate_ub = `r(r2)'
		
		qui sum correlation
		local xmin = r(min)
		local xmax = r(max)
		
		if `corr' < `xmin' {
			local xmin = `corr'
		}
		if `corr' > `xmax' {
			local xmax = `corr'
		}
		
		if "`noplot'" == "" {
			local __nopt ""
			if `"`__uname'`__sv'`__ex'"' != "" local __nopt `"name(`__gn', replace)"'
			kdensity correlation, xscale(range(`xmin' `xmax')) bwidth(`bandwidth') title("Corr(`netname1', `netname2show')") ytitle("density") xline(`corr',lpattern(dash)) xlabel(#5) note(`"based on `permutations' QAP permutations of networks `netname1' and `netname2show'"') `__nopt' `options'
			if `"`__nopt'"' != "" _nw_gfinish save, name(`__gn') saving(`"`__sv'"') export(`"`__ex'"')
		}

		restore
		_return restore `myr'
	
		mata: st_numscalar("r(lb)", __nwcorrelate_lb)
		mata: st_numscalar("r(ub)", __nwcorrelate_ub)
		mata: st_numscalar("r(pvalue)", __nwcorrelate_pvalue)
		capture mata: mata drop __nwcorrelate_lb __nwcorrelate_ub __nwcorrelate_pvalue
	}
	
	// Stata-style display (3.20.1)
	di
	if "`r(pvalue)'" != "" {
		di as txt "Network correlation" _col(50) "Permutations" _col(66) "=" as res %11.0fc `permutations'
	}
	else {
		di as txt "Network correlation"
	}
	di as txt "Network 1: " as res "`r(name_1)'"
	di as txt "Network 2: " as res "`r(name_2)'"
	di
	if "`r(pvalue)'" != "" {
		di as txt "{hline 58}"
		di as txt " Correlation     P-value   [95% permutation interval]"
		di as txt "{hline 58}"
		di as res "  " %10.0g r(corr) "  " %10.4f r(pvalue) "      " %10.0g r(lb) "  " %10.0g r(ub)
		di as txt "{hline 58}"
	}
	else {
		di as txt "{hline 13}"
		di as txt " Correlation"
		di as txt "{hline 13}"
		di as res "  " %10.0g r(corr)
		di as txt "{hline 13}"
	}
	_return hold r1
	if "`attribute'" != "" {
		if "`keepexpand'" == "" {
			_nwdropexact `netname2'
		}
	}
	_return restore r1
end

capture mata: mata drop nw_corrconst()
mata:
// The correlation of two profiles is undefined when one of them is constant (zero variance) after the cells of the pair are
// removed; the result matrix C gets a missing value there, as R's cor() does (off-diagonal cells only).
real matrix nw_corrconst(pointer(class nw_def scalar) scalar p, real scalar nb, real matrix C)
{
	real matrix A, V, Z
	real colvector od, id, so, si
	real scalar n, m

	n = rows(C)
	if (n < 3 | rows(C) != cols(C)) return(C)
	A = *p->get_matrix()
	_diag(A, J(n, 1, 0))
	od = rowsum(A); so = rowsum(A:^2)
	id = colsum(A)'; si = colsum(A:^2)'
	if (nb == 1) {
		m = n - 2
		V = m :* (so :- A:^2) :- (od :- A):^2
		Z = abs(V) :<= 1e-12 :* m :* (so :- A:^2)
	}
	else if (nb == 2) {
		m = n - 2
		V = m :* (si :- (A'):^2) :- (id :- A'):^2
		Z = abs(V) :<= 1e-12 :* m :* (si :- (A'):^2)
	}
	else {
		m = 2 * (n - 2)
		V = m :* ((so :- A:^2) :+ (si :- (A'):^2)) :- ((od :- A) :+ (id :- A')):^2
		Z = abs(V) :<= 1e-12 :* m :* ((so :- A:^2) :+ (si :- (A'):^2))
	}
	A = .; V = .
	Z = Z :| Z'
	_diag(Z, J(n, 1, 0))
	return(C :/ (1 :- Z))
}
end

capture mata: mata drop nw_corrnative()
mata:
// Native node-by-node similarities (kernel 51 of the nwgraph plugin, plugin generation 12 or later): the base matrix of the
// pairs without a tie and without a shared neighbour from per-node vectors, the other cells from the sparse tie lists.  A 0 x 0
// matrix when the kernel is not available (older plugin, no plugin, a network with missing values, set NW_NOFASTKERNELS): the
// caller then keeps the Mata code.
real matrix nw_corrnative(pointer(class nw_def scalar) scalar p, real scalar nb)
{
	real matrix el, S, r, info
	real colvector a, u, ii, jj, vv, iso
	real rowvector aux
	real scalar n, st, start, cnt, blk, k

	if (st_global("NW_NOFASTKERNELS") != "") return(J(0, 0, .))
	if (nwg_comb_version() < 12) return(J(0, 0, .))
	n = p->get_nodes()
	if (n < 3) return(J(0, 0, .))
	// a tie of missing value is a tie in the Mata code but is not stored as one: only a network without such cells goes to the kernel
	if (p->is_dense_built()) {
		if (missing(*p->get_matrix()) > sum(diagonal(*p->get_matrix()) :>= .)) return(J(0, 0, .))
	}
	el = p->edgelist()
	if (rows(el) > 0) {
		if (any(el[., 3] :>= .)) return(J(0, 0, .))
		el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :!= 0))
	}
	r = nwg_comb(51, n, el, J(0, 1, .), (1, nb, 0, 0, 2), aux, st)
	if (st != 0 | rows(r) != n | cols(r) != 4) return(J(0, 0, .))
	// (the global NW_SIMMODE = dense or sparse forces one of the two ways, for the tests)
	if (st_global("NW_SIMMODE") == "dense" | (st_global("NW_SIMMODE") != "sparse" & aux[1] > 0.3 * n * n)) {
		// dense graph: the cells are returned as blocks of columns
		S = J(n, n, .)
		blk = max((1, min((1000, floor(4e6 / n)))))
		for (start = 1; start <= n; start = start + blk) {
			cnt = min((blk, n - start + 1))
			r = nwg_comb(51, n, el, J(0, 1, .), (1, nb, start, cnt, 0), aux, st)
			if (st != 0 | rows(r) != n | cols(r) != cnt) return(J(0, 0, .))
			S[., start::(start + cnt - 1)] = r
		}
		return(S)
	}
	a = r[., 1]
	u = r[., 2]
	S = -(u * u')
	start = 1
	while (start <= n) {
		r = nwg_comb(51, n, el, J(0, 1, .), (1, nb, start, 2000000, 1), aux, st)
		if (st != 0 | cols(r) != 3 | aux[1] <= start) return(J(0, 0, .))
		if (rows(r) > 0) {
			ii = r[., 1]
			jj = r[., 2]
			vv = r[., 3]
			info = panelsetup(jj, 1)
			for (k = 1; k <= rows(info); k++) S[ii[|info[k, 1] \ info[k, 2]|], jj[info[k, 1]]] = vv[|info[k, 1] \ info[k, 2]|]
		}
		start = aux[1]
	}
	return(S)
}
end
