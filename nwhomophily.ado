
capture program drop nwhomophily
program def nwhomophily
	// `stub(string)' removed - it was accepted by syntax but never
	// referenced anywhere in this file's body (generated Stata variables
	// always used the package's own default naming regardless of any
	// stub() value), and the underlying nwdyadprob call this delegates to
	// has no stub()-equivalent option of its own to forward it to either -
	// wiring up a real implementation would mean extending nwdyadprob
	// too, out of scope for a moderate-severity doc/dead-option fix.
	syntax varlist(min=1), homophily(string) density(real) [mode(string) nodes(string) name(string) xvars undirected ntimes(integer 1) REPlace]
	_nwlibcheck
	
	local vc = wordcount("`varlist'")
	local hc = wordcount("`homophily'")
	local mc = wordcount("`'")
	
	if (`vc' != `hc') {
		di "{err}option {bf:homophily()} needs to have one entry for each variable in {it:varlist}."
		exit 198
	}
	
	if "`nodes'" == "" {
		local nodes = _N
		// count nonmissing values with -count- (3.20.1): -summarize- counted
		// 0 observations for a string variable, which nwexpand encodes itself
		foreach var of varlist `varlist' {
			qui count if !missing(`var')
			local temp = r(N)
			local nodes = min(`temp',`nodes')
		}
	}
	else {
		if `nodes' > `=_N' {
			di "{err}Not enough observations of variables: {bf:`varlist'}{txt}"
			exit 2001
		}
	}
	
	// BUGFIX: an unspecified name() has always been documented/expected
	// to auto-rename on collision ("homophily", "homophily_1", ...)
	// rather than require replace() - see nwrandom.ado's/nwpref.ado's own
	// identical fix (harmonisation unit 126/129/130) for the full root
	// cause. Resolved the same way: only when the caller did NOT supply
	// name(), pre-resolve the actual (possibly auto-incremented) target
	// name via nwvalidate before nwset ever sees it.
	// the dyad weights are drawn for all n*n dyads (nwdyadprob, density()): about 86 bytes per dyad (8.6 GB and about 70 s at
	// 10,000 nodes, measured on Linux with 3.61.2). Refused above 100,000,000 dyads (10,000 nodes): say so now, not after building several n x n matrices
	if `nodes' * `nodes' > 1e8 {
		di "{err}{p 0 0 2}nwhomophily weights all `=`nodes'*(`nodes'-1)' dyads of the `nodes' nodes (more than 100,000,000 rows; the matrices need about 86 bytes per dyad, 8.6 GB at 10,000 nodes). Above 10,000 nodes use nwrandom or nwset with ties you generate yourself.{p_end}"
		exit 484
	}

	local name_was_given = ("`name'" != "")
	if "`name'" == "" {
		local name "homophily"
	}
	if !`name_was_given' {
		nwvalidate `name'
		local name = r(validname)
	}

	//local gencmd "nwgenerate _tempassort ="
	
	tempname __temp0
	tempname __temp
	
	mata: `__temp0' = J(`nodes', `nodes', 0)
	forvalues i = 1/`vc'{
	
		local onevar = word("`varlist'",`i')
		local onehom = word("`homophily'",`i')
		local onemode = word("`mode'",`i')
		
		// a node without a value is in no group: its pairs count as "not the same" (nwexpand's default)
		nwexpand `onevar' if _n <= `nodes', mode(`onemode') name(_tempexpand) nomissnote
		
		_nwtomata _tempexpand, mat(`__temp')
		nwdrop _tempexpand
		
		mata: `__temp' = `__temp' :* `onehom'
		mata: `__temp0' = `__temp0' :+ `__temp'
		mata: mata drop `__temp'
	}
	mata: `__temp0' = exp(`__temp0')
	if !(`density' >= 0 & `density' <= 1) {
		di "{err}density() is a share of the dyads: give a number between 0 and 1."
		exit 198
	}
	// ntimes() with the default name: nwdyadprob takes the next free numbers after "homophily"
	local __stemopt ""
	if !`name_was_given' & `ntimes' != 1 {
		local name "homophily"
		local __stemopt "defaultstem"
	}
	nwdyadprob , mat(`__temp0') density(`density') name(`name') `undirected' `xvars' ntimes(`ntimes') `replace' `__stemopt'
	local __nwh_list `r(netlist)'
	mata: mata drop `__temp0'
	if `ntimes' != 1 {
		mata: st_rclear()
		mata: st_global("r(netlist)", "`__nwh_list'")
	}
	// `__temp' is already dropped at the end of the loop above (every
	// iteration cleans up after itself) - this used to be a second,
	// redundant drop of the same already-gone variable, crashing with
	// "__000001 not found" on every single call despite the command's
	// own actual logic (everything above this line) completing
	// correctly - confirmed directly via `set trace on`, which showed
	// a real network already built and summarized before this line
	// ever ran.

end
