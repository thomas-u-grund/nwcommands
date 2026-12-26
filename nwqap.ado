
capture program drop nwqap
program nwqap, eclass
syntax [anything (name=formula)] [, detail type(string) typeoptions(string) mode(string) PERMutations(integer 500) save(string) predict(string) plot name(string) qapspp force GSAVing(string asis) EXPort(string asis) REPlace *]
	// predict() names a new network: checked now, before the permutations are run
	if "`replace'" != "" & "`predict'" == "" {
		di "{err}Option {bf:replace} is only used with {bf:predict()}."
		exit 198
	}
	if "`predict'" != "" {
		quietly nwvalidate `predict'
		if "`r(exists)'" == "true" {
			if "`replace'" == "" {
				di "{err}{p 0 0 2}Network {bf:`predict'} already exists. Specify option {bf:replace} to overwrite it, or choose another name.{p_end}"
				exit 483
			}
			if `: list predict in formula' {
				di "{err}{p 0 0 2}{bf:predict(`predict')} is a network of the model; give the fitted values another name.{p_end}"
				exit 483
			}
		}
	}
	// name(), gsaving(), export() and graph options (the plot options of the plot convention; saving() is not used: save() writes the permutation data)
	local __uname `"`name'"'
	_nw_gfinish check, plot(`plot') name(`name') nameok saving(`gsaving') export(`export') gopts(`"`options'"') default(qap) cmd(nwqap)
	local name `"`r(name)'"'
	local __sv `"`r(saving)'"'
	local __ex `"`r(export)'"'

    set more off

	mata: st_rclear()
	
	if "`type'" == "" {
		local type = "logit"
	}
	
	capture unabcmd `type'
	if _rc {
		di "{err}{p 0 0 2}type(): {bf:`type'} is not a Stata command; give an estimation command such as logit or regress.{p_end}"
		exit 198
	}
	foreach __nwq_m of local mode {
		if !inlist("`__nwq_m'", "same", "dist", "absdist", "distinv", "absdistinv", "sender", "receiver") {
			di "{err}{p 0 0 2}mode(): {bf:`__nwq_m'} is not allowed; choose from same, dist, absdist, distinv, absdistinv, sender and receiver.{p_end}"
			exit 198
		}
	}
	if `permutations' < 1 {
		di "{err}Option {bf:permutations()} must be 1 or more."
		exit 198
	}

	// Get general information.
	local vars = wordcount("`formula'")
	if (`vars' < 1) {
		di "{err}Formula wrongly specified."
		exit 198
	}
	// without an independent variable there is nothing to semi-partial; the constant has the plain p-value
	if `vars' == 1 local qapspp ""
	
	local net = word("`formula'", 1)
	// Consistency (moderate-severity pass, stat_models group): a
	// misspelled/nonexistent network name used to crash with a raw,
	// low-level Mata error ("subscript invalid", r3301) from inside
	// `_nwsyntax' itself, instead of this package's usual clean
	// "{err}...{txt}" message.
	unw_defs
	capture _nwsyntax `net', max(1)
	if _rc != 0 {
		di "{err}Network {bf:`net'} not found."
		exit `errNWsNotFound'
	}
	_nw2guard `net', cmd(nwqap)
	_nwdenseguard, command(nwqap) nodes(`nodes') copies(15) alternative(QAP regresses the dyads of the networks, one observation per pair of nodes: `=`nodes'*(`nodes'-1)' here. Use a part of the network (nwsubset, nwego) or nwcorrelate for the correlation of two networks.) `force'
	nwtomata `net', mat(__nwqap_dvnet)

	// Binary-outcome regression commands (logit is this command's own
	// default) treat any nonzero dependent-variable value as a positive
	// outcome, per Stata's own documented semantics for these commands -
	// so a valued/weighted dependent network's tie strength is silently
	// collapsed to "tie present vs. absent" by the regression command
	// itself, not by any code in this .ado. Warned explicitly here
	// rather than left silent, per this package's harmonisation
	// standard; a genuine weighted-QAP alternative is a separate,
	// larger roadmap item (see docs/CERTIFICATION.md), not implemented
	// by this warning.
	if "`valued'" == "true" & inlist("`type'", "logit", "probit", "cloglog", "scobit") {
		di "{txt}Note: {bf:`net'} is a valued/weighted network, but {bf:`type'} treats any"
		di "{txt}nonzero tie value as a positive outcome - tie {it:strength} is not used."
		di "{txt}Pass {bf:type()} with a regression command appropriate for a continuous"
		di "{txt}outcome (e.g. {bf:type(regress)}) to model tie strength itself."
	}

	// Generate dataset in long format.
	mata: __nwqap_datalong = J((`nodes' * `nodes'),`vars', 0)
	
	local i = 1
	local t = 1
	
	local prefix ""
	
	foreach entry in `formula' {
		nwvalidate `entry'
		// DV or IV is network
		if (r(exists) == "true") {
			nwname `entry'
			local nextname "`r(netname)'"
			if r(nodes) != `nodes' {
				di "{err}Networks of different size."
				exit 6056
			}
			_nwposnote `net' `nextname'
			nwtomata `entry', mat(__nwqap_onenet)
			mata: _diag(__nwqap_onenet, J(rows(__nwqap_onenet), 1, .))
			mata: __nwqap_temp = transformIntoLong(__nwqap_onenet)
			mata: __nwqap_datalong[,`i'] = __nwqap_temp
			local i = `i' + 1
			local prefix "`prefix' `nextname'"
		}
		// Assume IV to be a variable.
		else {
			confirm variable `entry'
			// Make network out of IV.
			tokenize `mode'
			// BUGFIX: without network(`net'), nwexpand falls back to its
			// own default node names ("n1".."nK"), which do not match
			// `net''s own node names (e.g. "g1".."g54") already loaded in
			// the active dataset. nwexpand's own internal nwload(,xvars)
			// call then tries to sync the active dataset to this
			// mismatched-node-name network via _nwdatasync's merge -
			// which, on a 0% name match, appends every node as an
			// unmatched observation instead of merging in place, silently
			// doubling the dataset and leaving every OTHER variable
			// (including a second IV's own attribute column, if this
			// formula has more than one) reading back as entirely
			// missing on the next attempt. Passing network(`net') makes
			// nwexpand reuse `net''s own real node names, so the merge is
			// a genuine one-to-one match instead of a wholesale miss -
			// confirmed directly: two nwexpand calls in the same session
			// only corrupt each other's data when network() is omitted.
			// nwexpand reads the attribute by row position: align row i of the data with node i of `net' first
			if "`__synced'" == "" {
				_nwdatasync `net'
				local __synced 1
			}
			tempname __expnet
			nwexpand `entry', name(`__expnet') mode("``t''") nodes(`nodes') network(`net') keepmissing nomissnote
			if r(nmissing_nodes) > 0 di "{txt}{p 0 0 2}(`entry' is missing for `=r(nmissing_nodes)' of `nodes' nodes){p_end}"
			nwtomata `__expnet', mat(__nwqap_onenet)
			mata: _diag(__nwqap_onenet, J(rows(__nwqap_onenet), 1, .))
			mata: __nwqap_temp = transformIntoLong(__nwqap_onenet)
			mata: __nwqap_datalong[,`i'] = __nwqap_temp
			local i = `i' + 1
			nwdrop `__expnet'
			if "``t''" == "" {
				local prefix "`prefix' same_`entry'"
			}
			else {
				local prefix "`prefix' ``t''_`entry'"
			}
			local t = `t' + 1
		}
	}
		
	local __dups : list dups formula
	if "`__dups'" != "" {
		di "{err}{p 0 0 2}{bf:`__dups'} appears more than once in the model.{p_end}"
		exit 198
	}

	// dyads with a missing value in any of the networks are left out by the regression
	mata: st_local("__nwq_nmiss", strofreal(sum(rowmissing(select(__nwqap_datalong, _nwqap_diagmask(`nodes'))) :> 0), "%18.0g"))

	preserve
	drop _all
	local obs = `nodes' * `nodes'
	qui set obs `obs'
	qui foreach entry in `formula' {
		gen `entry' = .
	}
	mata: st_store(.,.,__nwqap_datalong)
		
	tempname memhold
    tempfile results
	
	qui gen `net'_original = `net'
	qui replace `net' = .
	
	quietly postfile `memhold' `formula' using `results', replace

	// Fast routes for the permutations; same draws, same estimates as fitting the model to all dyads each time.
	//   ols     (regress): only X'y changes with a permutation, and it is a sum over the ties
	//   grouped (logit, logistic, probit, cloglog): predictors with few distinct value patterns; the model is fitted to
	//           one row per pattern and outcome with frequency weights, and a permutation changes the weights only
	// Everything else (typeoptions(), other commands, missing values, collinear or many-valued predictors) refits all dyads.
	local __nwq_fast ""
	local __nwq_cmd "`type'"
	capture unabcmd `type'
	if _rc == 0 local __nwq_cmd "`r(cmd)'"
	if `"`typeoptions'"' == "" & `vars' > 1 {
		if "`__nwq_cmd'" == "regress" local __nwq_fast "ols"
		if inlist("`__nwq_cmd'", "logit", "logistic", "probit", "cloglog") local __nwq_fast "grouped"
	}
	if "`__nwq_fast'" != "" {
		mata: __nwqap_fast = _nwqap_fast_setup(__nwqap_datalong, __nwqap_dvnet, `nodes', "`__nwq_fast'")
		mata: st_local("__nwq_ok", strofreal(__nwqap_fast.ok))
		if !`__nwq_ok' local __nwq_fast ""
	}
	local __nwq_frame = c(frame)
	local __nwq_wt ""
	if "`__nwq_fast'" == "grouped" {
		tempname __nwq_small
		tempvar __nwq_f
		frame create `__nwq_small'
		local __nwq_frame "`__nwq_small'"
		frame `__nwq_small' {
			mata: st_local("__nwq_rows", strofreal(2 * rows(__nwqap_fast.U), "%18.0g"))
			qui set obs `__nwq_rows'
			qui foreach entry in `formula' {
				gen `entry' = .
			}
			mata: st_store(., tokens(st_local("formula")), (J(rows(__nwqap_fast.U), 1, 1), __nwqap_fast.U \ J(rows(__nwqap_fast.U), 1, 0), __nwqap_fast.U))
			qui gen double `__nwq_f' = 0
		}
		local __nwq_wt "[fweight = `__nwq_f']"
	}
	
	// Run regression on permutations.
	set more off
	di 
	local perm_running 1
	capture noisily frame `__nwq_frame' {
	qui forvalues j = 1/`permutations' {
		if `j' == 1 & "`detail'" != "" {
			noisily di "{txt}Permutation: 1 out of `permutations'"
		}
		if `j' / 50 >= `perm_running' {
			if "`detail'" != "" noisily di "{txt}Permutation: `=`perm_running'*50' out of `permutations'"
			local perm_running = `perm_running' + 1
		}
		// A permutation can, by chance, produce a fully degenerate
		// (no-variation) dependent network - the chosen regression
		// command then can't fit it (e.g. logit's "outcome does not
		// vary") and previously aborted the entire nwqap call rather
		// than just that one permutation. Retried with a fresh draw
		// instead, up to a generous attempt cap; only a pathologically
		// small/structured network should ever exhaust it.
		local permattempts = 0
		local permok = 0
		while `permok' == 0 {
			local permattempts = `permattempts' + 1
			if "`__nwq_fast'" == "ols" {
				mata: st_matrix("__nwqap_temp_coeff", _nwqap_fast_ols(__nwqap_fast, unorder(`nodes')))
			}
			else if "`__nwq_fast'" == "grouped" {
				mata: st_store(., "`__nwq_f'", _nwqap_fast_weights(__nwqap_fast, unorder(`nodes')))
				capture `type' `formula' `__nwq_wt'
			}
			else {
				mata: __nwqap_perm_net = permute_net(__nwqap_dvnet)
				mata: __nwqap_net_long = transformIntoLong(__nwqap_perm_net)
				mata: st_store(., "`net'", __nwqap_net_long)
				capture `type' `formula', `typeoptions'
			}
			if "`__nwq_fast'" == "ols" | _rc == 0 {
				local permok = 1
			}
			else if `permattempts' >= 20 {
				noi di "{err}{p 0 0 2}Permutation `j' produced a degenerate dependent network (no variation) on 20 consecutive draws; aborting.{p_end}"
				exit _rc
			}
		}

		if "`__nwq_fast'" != "ols" mat __nwqap_temp_coeff = e(b)
		if "`__nwq_fast'" == "" {
			capture local __nwq_x = _b[_cons]
			if _rc {
				noi di "{err}{p 0 0 2}{bf:nwqap} needs a model with a constant; {bf:type(`type')} with these {bf:typeoptions()} has none.{p_end}"
				exit 198
			}
		}
		local post_txt = ""
		local varsminus = `vars' - 1
		forvalues i = 1/`varsminus' {
			local post_txt = "`post_txt' (`=strtrim(string(round(__nwqap_temp_coeff[1,`i'], 0.0001),"%9.0g"))')"
		}
		local __nwq_cons = cond("`__nwq_fast'" == "", "_b[_cons]", "__nwqap_temp_coeff[1,`vars']")
		local post_txt ="(`=strtrim(string(round(`__nwq_cons', 0.0001),"%9.0g"))') `post_txt'"
		post `memhold' `post_txt'
	}
	}
	local __nwq_rc = _rc
	if "`__nwq_fast'" == "grouped" frame drop `__nwq_small'
	capture mata: mata drop __nwqap_fast
	if `__nwq_rc' exit `__nwq_rc'
	postclose `memhold'
	
	// Run regression with original data.
	qui replace `net' = `net'_original
	// BUGFIX: this call was never captured (and, without `detail', ran
	// `quietly' too - suppressing even Stata's own native error text),
	// so if the REAL (non-permuted) data can't be fit by `type' (e.g.
	// perfect prediction/separation - a real possibility on a small or
	// highly structured network, unlike the permutation loop above,
	// which already retries a degenerate permutation draw rather than
	// failing outright), nwqap aborted completely silently after
	// already spending the full `permutations' budget - only a bare
	// "r(2000);" printed, no diagnostic text at all. Captured and given
	// a clear message instead.
	if "`detail'" != "" {
		capture noisily `type' `formula', `typeoptions'
	}
	else {
		capture quietly `type' `formula', `typeoptions'
	}
	if _rc != 0 {
		di "{err}{p 0 0 2}The observed-data model could not be fit ({bf:`type' `formula'} failed, error `=_rc') - this can happen with perfect prediction/separation, a fully degenerate dependent network, or a misspecified model. Try {bf:detail} to see the underlying regression command's own error text.{p_end}"
		exit _rc
	}
	mat __nwqap_reg_results = e(b)

	// predict(): captured HERE, not after the eclass ereturn post further
	// down - this is the one point in the whole program where the
	// dyad-level long-format dataset is still the active dataset AND
	// `type''s own live estimation results (e(sample) etc.) genuinely
	// correspond to it, so `type''s own native predict (whatever default
	// statistic it reports - Pr(y=1) for logit/probit, the fitted mean
	// for regress, etc.) is meaningful. Every later step (`restore' back
	// to the original node-level dataset, this program's own `ereturn
	// post' of QAP-permutation-based e(V)) intentionally does not touch
	// Stata's native estimation-sample bookkeeping, so a plain postestimation
	// `predict' typed by the user after nwqap returns would not work -
	// this is why the previous version of this file explicitly did not
	// offer one; genuine dyad-level fitted values are captured directly,
	// on demand, instead.
	// Always captured (not only with predict()): the postestimation
	// command  predict newnetname  after nwqap (see nwqap_p.ado) builds
	// the fitted-value network from it.
	tempvar __nw_fittedvar
	capture qui predict `__nw_fittedvar'
	local __nw_havefit = (_rc == 0)
	if `__nw_havefit' {
		mata: __nwqap_fitted_long = st_data(., "`__nw_fittedvar'")
	}
	else if "`predict'" != "" {
		di "{err}predict() is not available for {bf:type(`type')}."
		exit 198
	}

	// Calculate p-values.
	use `results', clear
	if "`save'" != "" {
		save "`save'", replace
	}	
	matrix __nwqap_pvalues = J(1, `vars', .)
	// QAP-based variance of each coefficient, from its own permutation
	// distribution - not a classical OLS/logit variance (which is
	// exactly what QAP permutation testing exists to avoid trusting:
	// dyadic network data violates the independent-observations
	// assumption those classical formulas need). Used below to post a
	// genuinely valid e(V) for eclass/postestimation support, rather
	// than either fabricating an invalid classical one or leaving
	// postestimation commands like `test'/`lincom' unusable.
	matrix __nwqap_permvar = J(1, `vars', .)
	// plot(): one histogram-plus-reference-line panel per coefficient,
	// each built the SAME way R's sna::plot.qaptest() draws a single
	// coefficient's own permutation null - a dashed line at the
	// observed (real-data) coefficient against a histogram of its
	// `permutations' QAP-permutation draws (the `entry' variable
	// already loaded into the active dataset by `use `results'' above).
	// Built INSIDE this same loop (not a second pass over `formula')
	// since `orig_result' is already computed here for the p-value
	// calculation immediately below - reusing it rather than
	// recomputing the same `entry'-to-column mapping a second time.
	// Grayscale by design, matching every other plot this package
	// produces (Stata Journal figures must stay legible in black and
	// white).
	// BUGFIX: panel titles used the raw `entry' loop token (a literal
	// word from the typed formula() - the dependent variable's own
	// name, or a bare nodal-attribute name like "smoke1") rather than
	// the actual fitted coefficient name it corresponds to. The
	// dependent-variable token's own iteration (`entry'=="`net'")
	// computes results for the CONSTANT (__nwqap_reg_results[1,`vars'], the
	// last column) - correct data, but a panel titled "glasgow2" for
	// what is really the model's own constant is misleading, not
	// merely stylistic; likewise a bare nodal attribute like "smoke1"
	// is fit as "same_smoke1" (mode()'s own dyadic expansion) and
	// should say so.
	//
	// `__nwqap_reg_results' (== e(b) from the internal `type' `formula'' call,
	// captured above) is NOT a source for these names - its columns
	// are named after the literal formula() tokens (e.g. plain
	// "smoke1"), since that is what was actually regressed; the
	// "same_"/mode()-prefixed display name is cosmetic, applied only
	// to the matrices `nwqap' hands back to the user afterwards
	// (`ivnames', built from `prefix' below). `prefix' itself is
	// already fully built by this point (populated token-by-token in
	// the formula-processing loop above, one token per formula()
	// word including `net' itself in first position) and is exactly
	// what the results table two hundred lines down uses for the same
	// purpose (``k'' there, after `tokenize "`prefix'"') - reused here
	// via `: word' instead, since tokenizing `prefix' this early would
	// clobber the positional locals this loop and the rest of the
	// program still rely on.
	local __combine_list ""
	local k = 1
	qui foreach entry in `formula' {
		if ("`entry'" == "`net'") {
			local orig_result = __nwqap_reg_results[1,`vars']
			local __coefname "_cons"
		}
		else {
			local orig_result = __nwqap_reg_results[1,`k']
			local __coefname : word `=`k'+1' of `prefix'
		}

		if "`plot'" != "" {
			tempname __g
			// See nwcug.ado's own plot block for why the reference
			// line is a foreground plot layer (hidden fixed-0/1
			// second y-axis) rather than xline() - xline() draws
			// behind the histogram's solid fcolor() bars, hiding the
			// line wherever a bar covers it.
			_nw_gfinish title "`__coefname'", size(small) noblack
			local __pttl `"`r(t)'"'
			twoway (histogram `entry', fcolor(gs14) lcolor(gs8)) ///
				(scatteri 0 `orig_result' 1 `orig_result', recast(line) ///
					lcolor(black) lwidth(thick) lpattern(dash) yaxis(2)), ///
				yscale(off axis(2) range(0 1)) ///
				`__pttl' ///
				xtitle("") ytitle("") ///
				legend(off) nodraw name(`__g', replace)
			local __combine_list `"`__combine_list' `__g'"'
		}

		local novariation = "false"
		sum `entry'
		// captured immediately - the count calls below are also
		// r-class and would otherwise overwrite r(Var)/r(mean) before
		// this loop iteration gets to use them
		local entryvar = r(Var)
		// one permutation has no variance; e(V) cannot hold a missing value
		if missing(`entryvar') local entryvar = 0
		if (`r(sd)' == 0) {
			local novariation = "true"
		}
		local diff = abs(r(mean) - `orig_result')
		local upper_mark = r(mean) + `diff'
		local lower_mark = r(mean) - `diff'
		count if `entry' > `upper_mark'
		local upper = r(N)
		count if `entry' < `lower_mark'
		local lower = r(N)
		local outer = `upper' + `lower'
		count
		local total = r(N)
		// plus-one (Monte Carlo) correction: the observed value counts as one more draw of the null
		local p = (`outer' + 1) / (`total' + 1)
		if "`novariation'" == "true" {
			local p = "."
		}
		if ("`entry'" == "`net'") {
			mat __nwqap_pvalues[1,`vars'] = `p'
			mat __nwqap_permvar[1,`vars'] = `entryvar'
		}
		else {
			mat __nwqap_pvalues[1,`k'] = `p'
			mat __nwqap_permvar[1,`k'] = `entryvar'
			local k = `k' + 1
		}
	}
	if "`plot'" != "" {
		if "`name'" == "" {
			local name "qap"
		}
		_nw_gfinish title "QAP permutation null distributions", size(medium) noblack gopts(`"`options'"')
		local __ttl `"`r(t)'"'
		graph combine `__combine_list', cols(2) ///
			`__ttl' ///
			name(`name', replace) `options'
		_nw_gfinish save, name(`name') saving(`"`__sv'"') export(`"`__ex'"')
		foreach __g of local __combine_list {
			capture graph drop `__g'
		}
	}

	// qapspp: double semi-partialling (Dekker, Krackhardt & Snijders 2007, see the Mata code below). Replaces the
	// p-value and the permutation variance of every independent variable; the constant keeps those of the plain
	// permutation. The test is always a linear (OLS) one, also when the coefficients come from logit or probit.
	if "`qapspp'" != "" {
		tempname __dspt
		matrix `__dspt' = J(1, `=`vars'-1', .)
		forvalues k = 1/`=`vars'-1' {
			mata: __nwqap_dsp_res = _nwqap_dsp_pvalue(__nwqap_datalong, `nodes', `k', `permutations')
			mata: st_matrix("__nwqap_dsp_one", __nwqap_dsp_res)
			mat __nwqap_pvalues[1,`k'] = __nwqap_dsp_one[1,1]
			// a predictor that is a linear combination of the others has no p-value; e(V) cannot hold a missing value
			mat __nwqap_permvar[1,`k'] = cond(missing(__nwqap_dsp_one[1,2]), 0, __nwqap_dsp_one[1,2])
			mat `__dspt'[1,`k'] = __nwqap_dsp_one[1,3]
			matrix drop __nwqap_dsp_one
		}
	}

	restore
	if "`plot'" != "" {
		di as txt "{p 0 0 2}(plot saved as {bf:`name'}; each panel is one coefficient's histogram of `permutations' QAP-permutation draws, dashed line marks the observed coefficient){p_end}"
	}

	// predict(): reshape the dyad-level fitted values captured earlier
	// back into an n x n matrix (transformOutOfLong() - the exact inverse
	// of transformIntoLong()'s own column-major convention) and materialize
	// them as a new network via nwset. The diagonal is forced to a clean 0
	// rather than left holding whatever Stata's own predict returned for
	// the diagonal's fully-missing predictors (always missing, since every
	// network/attribute IV column has its own diagonal set missing before
	// estimation - see the `_diag(onenet, ...)' calls above).
	//
	// BUGFIX: `predict()' is a derived-output slot (like nwpermute's own
	// generate(), not the caller's primary network identity the way
	// nwset's/nwgenerate's own name() is) - repeating the same predict()
	// name across calls is expected to auto-rename, not error (see
	// cscripts/test_nwqap.do's own explicit collision-handling case). This
	// used to work because nwset's own name() collision auto-renamed
	// unconditionally; once nwset.ado's own guard was tightened
	// (harmonisation unit 116: an explicit name() collision now errors
	// unless replace is given, since name() there IS the caller's primary
	// network identity) an explicit predict(`predict') collision started
	// raising an uncaught r(6099) instead of the auto-rename this option
	// has always been documented to do. Resolved the same way as
	// nwuse.ado's own identical `nwappend, force' case: pre-resolve the
	// actual (possibly auto-incremented) target name via nwvalidate before
	// calling nwset, so nwset is only ever asked to create under a name
	// already confirmed free.
	capture mata: mata drop __nwqapfit
	if `__nw_havefit' {
		mata: __nwqap_fitted_mat = transformOutOfLong(__nwqap_fitted_long, `nodes')
		mata: _diag(__nwqap_fitted_mat, J(`nodes', 1, 0))
		// kept for the postestimation command  predict newnetname
		mata: __nwqapfit = __nwqap_fitted_mat
		local __nw_fit_directed "`directed'"
		local __nw_fit_labs `"`labs'"'
	}
	if "`predict'" != "" {
		if "`replace'" != "" {
			_nwdropexact `predict'
		}
		if "`directed'" == "true" {
			qui nwset, mat(__nwqap_fitted_mat) name(`predict') directed labs(`labs')
		}
		else {
			qui nwset, mat(__nwqap_fitted_mat) name(`predict') undirected labs(`labs')
		}
	}
	if `__nw_havefit' {
		mata: mata drop __nwqap_fitted_long __nwqap_fitted_mat
	}

	//  Display results.
	local max_l = 0
	tokenize "`prefix'"
	if `max_l' < 20 {
		local max_l = 20
	}
	di 
	di 
	qui nwsummarize `net'
	local dyads = `r(nodes)' * `r(nodes)' - `r(nodes)' 
	di "{txt}Multiple Regression Quadratic Assignment Procedure"
	di
	if "`qapspp'" != "" {
		di "{txt}  Estimation{col 25}={res}  QAP, double semi-partialling"
	}
	else {
		di "{txt}  Estimation{col 25}={res}  QAP" 
	}
	di "{txt}  Regression{col 25}={res}  `type'"
	di "{txt}  Permutations{col 25}={res}  `permutations'"  
	di "{txt}  Number of vertices{col 25}=  {res}`r(nodes)'" 
	if r(directed) == "true" {
		di "{txt}  Number of arcs{col 25}=  {res}`r(arcs)'" 
	}
	if r(directed) == "false" {
		di "{txt}  Number of edges{col 25}=  {res}`r(edges)'"
	}
	//di "{txt}  Number of dyads{col 25}=  {res}`dyads'"
	di 
	di "{txt}{hline `=`max_l' + 3'}{c TT}{hline 25}"
	di "{col 2}{ralign `=`max_l'+1':`net'}{col `=`max_l' + 4'}{c |}{col `=`max_l' + 11'}Coef.{col `=`max_l' + 20'}P-value"
	di "{hline `=`max_l' + 3'}{c +}{hline 25}"
	// string(..., "%9.0g"): a rounded value such as .957 is not exact in binary and was shown as .9570000000000001
	local constant = strtrim(string(round(__nwqap_reg_results[1,`=`vars''], 0.001), "%9.0g"))

	forvalues k=2/`vars'{
		local coeff = strtrim(string(round(float(__nwqap_reg_results[1,`=`k'-1']), 0.001), "%9.0g"))
		local pvalue = strtrim(string(round(float(__nwqap_pvalues[1,`=`k'-1']),0.001), "%9.0g"))
		di as text "{txt}{col 2}{ralign `=`max_l'+1':``k''}{col `=`max_l' + 4'}{c |}{col `=`max_l' + 5'}{ralign 11:{res}`coeff'}{col `=`max_l' + 20'}{ralign 5:`pvalue'}"
	}
	di "{txt}{col 2}{ralign `=`max_l'+1':_cons}{col `=`max_l' + 4'}{c |}{col `=`max_l' + 5'}{ralign 11:{res}`constant'}"
	di "{txt}{hline `=`max_l' + 3'}{c BT}{hline 25}"
	if `__nwq_nmiss' > 0 {
		di "{txt}{p 0 0 2}(`__nwq_nmiss' of `dyads' dyads have a missing value in one of the networks or attributes and are left out of the regression; in each permutation, the dyads that are then missing are left out){p_end}"
	}
	di "{error}`message'"

	// eclass integration: e(b)/e(V) are posted properly (via
	// ereturn post, using the already-tokenized IV names from the
	// display loop above) rather than left as bare st_matrix writes,
	// so estimates store/estimates table/ereturn list all work as
	// expected for an estimation command. e(V) is a diagonal matrix
	// built from each coefficient's own QAP-permutation variance
	// (computed above, alongside the p-values) - not the classical
	// OLS/logit covariance, which would be actively misleading here:
	// dyadic network data violates the independent-observations
	// assumption those formulas require, which is the entire reason
	// QAP permutation testing exists in the first place. Fitted dyad-level
	// values (predict()) are captured separately, earlier in this program
	// (see that block's own header comment) - a native postestimation
	// predict cannot work after THIS ereturn post, since it runs against
	// the current (node-level) dataset, not the transient dyad-level one
	// type()'s own estimation actually ran against.
	local ivnames ""
	forvalues k=2/`vars' {
		local ivnames "`ivnames' ``k''"
	}
	tempname b V
	matrix `b' = __nwqap_reg_results
	matrix `V' = diag(__nwqap_permvar)
	// Some regression commands (e.g. logit) attach their own equation
	// name (their depvar) to e(b)'s column stripe, while regress does
	// not - a bare "matrix colnames" call preserves any equation name
	// already on the stripe rather than clearing it (per Stata's own
	// documented behaviour), so `b' and `V' could end up with mismatched
	// stripes (one eq-qualified, one not) depending on `type''s own
	// convention. Blanked explicitly first so the two always match,
	// regardless of the regression command used.
	matrix coleq `b' = _
	matrix coleq `V' = _
	matrix roweq `V' = _
	matrix colnames `b' = `ivnames' _cons
	matrix colnames `V' = `ivnames' _cons
	matrix rownames `V' = `ivnames' _cons
	ereturn post `b' `V', depname(`net') obs(`=`dyads'-`__nwq_nmiss'')
	ereturn local cmd "nwqap"
	ereturn local title "Multivariate regression quadratic assignment procedure (QAP)"
	ereturn local depvar "`net'"
	ereturn local qap_regcmd "`type'"
	if `__nw_havefit' {
		ereturn local predict "nwqap_p"
		ereturn local fit_directed "`__nw_fit_directed'"
		ereturn local fit_labs `"`__nw_fit_labs'"'
	}
	ereturn scalar permutations = `permutations'
	ereturn scalar nmissing = `__nwq_nmiss'
	ereturn matrix pvalues __nwqap_pvalues
	if "`qapspp'" != "" {
		matrix colnames `__dspt' = `ivnames'
		ereturn matrix dsp_t = `__dspt'
	}
	capture matrix drop __nwqap_reg_results __nwqap_permvar __nwqap_temp_coeff
	capture mata: mata drop __nwqap_datalong __nwqap_onenet __nwqap_dvnet
	capture mata: mata drop __nwqap_net_long __nwqap_perm_net

	capture mata: mata drop __nwqap_*
	capture confirm number 0
end

capture mata mata drop transformIntoLong()
capture mata mata drop permute_net()
capture mata mata drop transformOutOfLong()
mata:	
real matrix transformIntoLong(real matrix mymat){ 
	size = rows(mymat)
	mymatlong = J((size * size), 1, 0)
	for (j = 1 ; j <= size; j++) {
		startindex = ((j-1) * size) + 1
		endindex = (j*size) 
		mymatlong[|startindex,1\endindex,1|] = mymat[,j]
	}
	return(mymatlong)
}

real matrix permute_net(real matrix nwadj) {
	nsize = rows(nwadj)
	permutationVec = unorder(nsize)
	return (nwadj[permutationVec, permutationVec])
}

/*
	Inverse of transformIntoLong() above: reshapes a dyad-indexed long
	column vector back into an n x n matrix, using the identical
	column-major indexing convention (column j occupies long-format rows
	(j-1)*n+1 .. j*n) - used by predict()'s own fitted-value network
	reconstruction below.
*/
real matrix transformOutOfLong(real matrix veclong, real scalar size){
	real matrix mymat
	real scalar j, startindex, endindex

	mymat = J(size, size, 0)
	for (j = 1; j <= size; j++) {
		startindex = ((j-1) * size) + 1
		endindex = (j * size)
		mymat[,j] = veclong[|startindex,1\endindex,1|]
	}
	return(mymat)
}
end

// Fast routes of the permutation loop (see the program). X and y are rounded to float, the type of the variables that the
// full regression uses. Dyad (i,j) is row (j-1)*n+i; under the permutation p a tie from a to b moves to (ip[a], ip[b]) with
// ip = invorder(p), as in y[p,p]. Dyads with a missing predictor are the same in every permutation and are left out once;
// a missing tie value in the dependent network moves with the permutation, so that case refits all dyads.
capture mata mata drop _nwqap_fast()
capture mata mata drop _nwqap_fast_setup()
capture mata mata drop _nwqap_fast_rows()
capture mata mata drop _nwqap_fast_ols()
capture mata mata drop _nwqap_fast_weights()
mata:
struct _nwqap_fast {
	real scalar ok, n, N
	real colvector a, b, v, id, total, valid
	real matrix X, U, V
	real rowvector xbar
}

struct _nwqap_fast scalar _nwqap_fast_setup(real matrix datalong, real matrix Y, real scalar n, string scalar type)
{
	struct _nwqap_fast scalar S
	real matrix X, Sxx
	real colvector offdiag, valid, y, cell, o, first, id, x
	real scalar j, G

	S.ok = 0
	S.n = n
	// many-valued predictors: leave at once when a sample of the dyads already has too many patterns for grouping
	if (type != "ols") {
		X = floatround(datalong[range(1, n * n, max((1, floor(n * n / 50000)))), 2..cols(datalong)])
		if (2 * rows(uniqrows(X)) > 20000) return(S)
	}
	offdiag = _nwqap_diagmask(n)
	X = floatround(datalong[, 2..cols(datalong)])
	// the dyads that enter every fit: off the diagonal, all predictors observed
	y = floatround(vec(Y))
	if (sum((y :>= .) :& offdiag)) return(S)
	// a dependent network that does not vary (empty, complete, constant): nothing to gain, fit all dyads
	x = select(y, offdiag)
	if (type != "ols") x = (x :!= 0)
	if (min(x) == max(x)) return(S)
	x = J(0, 1, .)
	valid = offdiag :& (rowmissing(X) :== 0)
	S.N = sum(valid)
	if (S.N <= cols(X) + 1) return(S)
	cell = selectindex((y :!= 0) :& offdiag)
	S.a = mod(cell :- 1, n) :+ 1
	S.b = floor((cell :- 1) :/ n) :+ 1
	S.v = y[cell]
	y = cell = J(0, 1, .)
	offdiag = J(0, 1, .)
	if (type == "ols") {
		// rows with a missing value (the diagonal) are left out by quadcross()
		cell = selectindex(!valid)
		X[cell, ] = J(rows(cell), cols(X), .)
		S.valid = valid
		S.xbar = J(1, cols(X), 0)
		for (j = 1; j <= cols(X); j++) S.xbar[j] = quadsum(X[, j]) / S.N
		Sxx = quadcrossdev(X, S.xbar, X, S.xbar)
		S.V = invsym(Sxx)
		if (diag0cnt(S.V)) return(S)
		swap(S.X, X)
	}
	else {
		cell = selectindex(!valid)
		X[cell, ] = J(rows(cell), cols(X), .)
		o = order(X, 1..cols(X))[|1 \ S.N|]
		first = J(S.N, 1, 0)
		first[1] = 1
		for (j = 1; j <= cols(X); j++) {
			x = X[o, j]
			first[|2 \ S.N|] = first[|2 \ S.N|] :| (x[|2 \ S.N|] :!= x[|1 \ S.N - 1|])
		}
		x = J(0, 1, .)
		id = runningsum(first)
		G = id[S.N]
		// worth it only if the grouped data set is much smaller than the full one
		if (2 * G > 20000 | 8 * G > S.N) return(S)
		S.U = X[select(o, first), ]
		X = J(0, 0, .)
		first = J(0, 1, .)
		S.id = J(n * n, 1, .)
		S.id[o] = id
		S.total = J(G, 1, 0)
		for (j = 1; j <= S.N; j++) S.total[id[j]] = S.total[id[j]] + 1
	}
	S.ok = 1
	return(S)
}

// the rows of the long format that hold a tie after the permutation p
real colvector _nwqap_fast_rows(struct _nwqap_fast scalar S, real colvector p)
{
	real colvector ip
	ip = invorder(p)
	return((ip[S.b] :- 1) :* S.n :+ ip[S.a])
}

// OLS coefficients, constant last
real rowvector _nwqap_fast_ols(struct _nwqap_fast scalar S, real colvector p)
{
	real colvector b, v, rows_, keep
	real rowvector xy
	real scalar ysum
	xy = J(1, cols(S.xbar), 0)
	ysum = 0
	if (rows(S.v)) {
		rows_ = _nwqap_fast_rows(S, p)
		keep = selectindex(S.valid[rows_])
		// length(): selectindex() of one dyad that drops out is 1 x 0, not 0 x 1
		if (length(keep)) {
			v = S.v[keep]
			rows_ = rows_[keep]
			ysum = quadsum(v)
			xy = quadcross(v, S.X[rows_, ]) - ysum * S.xbar
		}
	}
	b = S.V * xy'
	return((b', ysum / S.N - S.xbar * b))
}

// frequencies of (outcome 1, pattern) and then (outcome 0, pattern)
real colvector _nwqap_fast_weights(struct _nwqap_fast scalar S, real colvector p)
{
	real colvector s, g
	real scalar k
	s = J(rows(S.total), 1, 0)
	if (rows(S.v)) {
		g = S.id[_nwqap_fast_rows(S, p)]
		for (k = 1; k <= rows(g); k++) if (g[k] < .) s[g[k]] = s[g[k]] + 1
	}
	return(s \ (S.total - s))
}
end

// qapspp: double semi-partialling of Dekker, Krackhardt & Snijders (2007). For the tested predictor x_k:
// (1) residualize x_k on the other predictors and the constant; (2) permute the rows and columns of this residual
// matrix together; (3) regress the unchanged dependent network on the other predictors, the constant and the
// permuted residual; (4) keep the t statistic of the permuted residual. The observed t statistic (the same
// regression with the residual not permuted) is the OLS t statistic of x_k in the full linear model. t is used
// because it is (asymptotically) pivotal; raw slopes are not. The same procedure as netlm(nullhyp = "qapspp") of
// the R package sna.
capture mata mata drop _nwqap_diagmask()
capture mata mata drop _nwqap_ols_resid_full()
capture mata mata drop _nwqap_ols_coef()
capture mata mata drop _nwqap_resid()
capture mata mata drop _nwqap_dsp_t()
capture mata mata drop _nwqap_dsp_pvalue()
capture mata mata drop _nwqap_dsp_one()
capture mata mata drop _nwqap_dsp_pvalue_miss()
mata:
// 1 off the diagonal of the long format, 0 on it: the diagonal is the only source of missing values here
real colvector _nwqap_diagmask(real scalar nodes) {
	real colvector offdiag
	real scalar j
	offdiag = J(nodes*nodes, 1, 1)
	for (j=1; j<=nodes; j++) offdiag[(j-1)*nodes+j, 1] = 0
	return(offdiag)
}

// residual of the columns of v from their least-squares fit on Z (Z holds the constant); ZZi = invsym(Z'Z)
real matrix _nwqap_resid(real matrix v, real matrix Z, real matrix ZZi) {
	return(v - Z * (ZZi * cross(Z, v)))
}

// (slope, t) of the added regressor x in the regression of y on (Z, x), by the Frisch-Waugh-Lovell theorem:
// ry is the residual of y on Z, rx the residual of x on Z, df the residual degrees of freedom of the full model.
// xx0, the sum of squares of x before partialling out Z, tells whether x is (numerically) a combination of Z
real rowvector _nwqap_dsp_t(real colvector ry, real colvector rx, real scalar df, real scalar xx0) {
	real scalar xx, b, ssr, yy

	xx = quadcross(rx, rx)
	if (xx <= 1e-12 * xx0) return((., .))
	b = quadcross(rx, ry) / xx
	yy = quadcross(ry, ry)
	ssr = yy - b^2 * xx
	// an exact fit: the t statistic is unbounded
	if (ssr <= 1e-14 * yy) return((b, (b >= 0 ? 1 : -1) * 1e300))
	return((b, b / sqrt(ssr / df / xx)))
}

// (slope, t) of x added to Z, on the dyads where y, Z and x are all observed
real rowvector _nwqap_dsp_one(real colvector y, real matrix Z, real colvector x) {
	real colvector sel, ys, xs
	real matrix Zs, ZZi
	real scalar df

	sel = selectindex(rowmissing((y, Z, x)) :== 0)
	if (rows(sel) <= cols(Z) + 1) return((., .))
	ys = y[sel]
	xs = x[sel]
	Zs = Z[sel, .]
	ZZi = invsym(cross(Zs, Zs))
	df = rows(sel) - (cols(Zs) - diag0cnt(ZZi)) - 1
	return(_nwqap_dsp_t(_nwqap_resid(ys, Zs, ZZi), _nwqap_resid(xs, Zs, ZZi), df, quadcross(xs, xs)))
}

// double semi-partialling with missing values. The observed t statistic is that of the linear regression on the
// dyads where the dependent network and all independent variables are observed (the same dyads as the printed
// coefficients). x_k is residualized with the fit on those dyads, for every dyad whose independent variables are
// observed; in each draw the permuted residuals decide, with y and Z, which dyads enter that regression.
real rowvector _nwqap_dsp_pvalue_miss(real matrix datalong, real scalar nodes,
		real scalar k, real scalar permutations)
{
	real scalar j, i, count, valid, obsabs
	real colvector rows_, y, xk, e, e_full, ep_full, slopes, full, xobs
	real matrix Z, ZZi, E, g
	real rowvector obs, draw

	rows_ = selectindex(_nwqap_diagmask(nodes))
	y = datalong[rows_, 1]
	xk = datalong[rows_, k + 1]
	Z = J(rows(rows_), 1, 1)
	for (j = 2; j <= cols(datalong); j++) {
		if (j != k + 1) Z = Z, datalong[rows_, j]
	}
	full = selectindex(rowmissing((y, Z, xk)) :== 0)
	xobs = selectindex(rowmissing((Z, xk)) :== 0)
	if (rows(full) <= cols(Z) + 1) return((., ., .))
	ZZi = invsym(cross(Z[full, .], Z[full, .]))
	g = ZZi * cross(Z[full, .], xk[full])
	e = J(rows(rows_), 1, .)
	e[xobs] = xk[xobs] - Z[xobs, .] * g
	obs = _nwqap_dsp_one(y, Z, e)
	if (obs[2] >= .) return((., ., .))

	e_full = J(nodes*nodes, 1, 0)
	e_full[rows_] = e
	E = transformOutOfLong(e_full, nodes)

	obsabs = abs(obs[2]) * (1 - 1e-10)
	count = valid = 0
	slopes = J(permutations, 1, .)
	for (i = 1; i <= permutations; i++) {
		ep_full = transformIntoLong(permute_net(E))
		draw = _nwqap_dsp_one(y, Z, ep_full[rows_])
		slopes[i] = draw[1]
		if (draw[2] < .) {
			valid++
			if (abs(draw[2]) >= obsabs) count++
		}
	}
	return(((count + 1) / (valid + 1), variance(select(slopes, slopes :< .)), obs[2]))
}

// For the independent variable k (column k+1 of datalong; column 1 is the dependent network): (p, variance of the
// permutation slopes, observed t). Two-sided: the share of |t*| at least as large as |t|, the observed draw counted.
real rowvector _nwqap_dsp_pvalue(real matrix datalong, real scalar nodes,
		real scalar k, real scalar permutations)
{
	real scalar j, i, df, xx0, count, obsabs
	real colvector offdiag, rows_, y, xk, e, e_full, ry, ep, ep_full, slopes
	real matrix Z, ZZi, E, A
	real rowvector obs, draw
	pointer(real colvector) rowvector ia, ib, val
	real colvector sel, p, q, gy
	real scalar xx, xy, yy, ee, b, ssr, t, s

	offdiag = _nwqap_diagmask(nodes)
	rows_ = selectindex(offdiag)
	// missing values besides the diagonal: the version that leaves dyads out, draw by draw
	if (missing(datalong[rows_, .])) return(_nwqap_dsp_pvalue_miss(datalong, nodes, k, permutations))
	y = datalong[rows_, 1]
	xk = datalong[rows_, k + 1]
	Z = J(rows(rows_), 1, 1)
	for (j=2; j<=cols(datalong); j++) {
		if (j != k + 1) Z = Z, datalong[rows_, j]
	}
	ZZi = invsym(cross(Z, Z))
	// residual degrees of freedom: observations minus the rank of (Z, x_k)
	df = rows(rows_) - (cols(Z) - diag0cnt(ZZi)) - 1

	ry = _nwqap_resid(y, Z, ZZi)
	e = _nwqap_resid(xk, Z, ZZi)
	xx0 = quadcross(e, e)
	obs = _nwqap_dsp_t(ry, e, df, quadcross(xk, xk))
	if (obs[2] >= .) return((., ., .))

	e_full = J(nodes*nodes, 1, 0)
	e_full[rows_] = e
	E = transformOutOfLong(e_full, nodes)

	obsabs = abs(obs[2]) * (1 - 1e-10)
	count = 0
	slopes = J(permutations, 1, .)

	// sparse dependent network and predictors: every sum of a draw comes from their nonzero cells. ry is orthogonal to Z, so
	// with x* the permuted residual and q = Z'x*: rx'ry = x*'y - q'gy and rx'rx = x*'x* - q'(Z'Z)^-1 q; x*'x* and the sum of x*
	// do not depend on the permutation
	A = y
	if (cols(Z) > 1) A = y, Z[, 2..cols(Z)]
	if (4 * sum(A :!= 0) < rows(y)) {
		ia = ib = val = J(1, cols(A), NULL)
		for (j = 1; j <= cols(A); j++) {
			sel = selectindex(A[, j] :!= 0)
			// a predictor (or dependent network) without ties: its sums stay 0
			val[j] = &(J(0, 1, .))
			if (!length(sel)) continue
			ia[j] = &(mod(rows_[sel] :- 1, nodes) :+ 1)
			ib[j] = &(floor((rows_[sel] :- 1) :/ nodes) :+ 1)
			val[j] = &(A[sel, j])
		}
		gy = ZZi * cross(Z, y)
		yy = quadcross(ry, ry)
		ee = quadcross(e, e)
		q = J(cols(Z), 1, quadsum(e))
		for (i=1; i<=permutations; i++) {
			p = unorder(nodes)
			xy = 0
			for (j = 1; j <= cols(A); j++) {
				s = 0
				if (rows(*val[j])) s = quadcross(*val[j], e_full[(p[*ib[j]] :- 1) :* nodes :+ p[*ia[j]]])
				if (j == 1) xy = s
				else q[j] = s
			}
			xx = ee - q' * ZZi * q
			if (xx <= 1e-12 * xx0) continue
			xy = xy - q' * gy
			b = xy / xx
			ssr = yy - b^2 * xx
			t = (ssr <= 1e-14 * yy ? (b >= 0 ? 1 : -1) * 1e300 : b / sqrt(ssr / df / xx))
			slopes[i] = b
			if (abs(t) >= obsabs) count++
		}
		return(((count + 1) / (permutations + 1), variance(slopes), obs[2]))
	}

	for (i=1; i<=permutations; i++) {
		ep_full = transformIntoLong(permute_net(E))
		ep = ep_full[rows_]
		draw = _nwqap_dsp_t(ry, _nwqap_resid(ep, Z, ZZi), df, xx0)
		slopes[i] = draw[1]
		if (draw[2] < . & abs(draw[2]) >= obsabs) count++
	}
	return(((count + 1) / (permutations + 1), variance(slopes), obs[2]))
}
end
	
*! v1.5.0 __ 17 Sep 2015 __ 13:09:53
*! v1.5.1 __ 17 Sep 2015 __ 14:54:23
