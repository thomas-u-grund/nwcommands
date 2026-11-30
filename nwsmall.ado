capture program drop nwsmall
program nwsmall
	// BUGFIX: `name(string)' was missing from this syntax line entirely
	// - the body below already references `` `name' `` (defaulting to
	// the hardcoded "small" when empty), but with no way to declare it
	// on the command line at all, that local could never actually be
	// set by a caller: every single nwsmall call silently ignored any
	// name() a caller tried to pass and produced a network hardcoded to
	// "small" every time (a second call without a different name(),
	// wanted or not, would collide). Found while restoring nwgenerate's
	// own small( shortcut, which failed outright with "option name()
	// not allowed" the moment it tried to pass one - not a new bug,
	// this file's own body already assumed the option existed. Added
	// here to match its own sibling nwring.ado, which already declares
	// name(string) correctly.
	// plain replace is taken off first: next to noreplace, -syntax- would accept it without reporting it
	syntax anything(name=nodes) [, REPlace *]
	local __replace `replace'
	local 0 `"`nodes', `options'"'
	syntax anything(name=nodes), k(integer) [ weights(string) ntimes(integer 1) labs(string) name(string) prob(string) shortcuts(string) undirected noreplace xvars]
	
	// BUGFIX: this `di "{err}..."' had no `error' call after it - an
	// out-of-range prob() printed the message but then fell straight
	// through into actually generating the network anyway (with the
	// invalid probability), returning rc==0 as if nothing were wrong.
	// Confirmed directly (nwsmall 10, k(2) prob(1.5) printed the
	// message and still returned _rc==0) before this fix.
	if "`prob'" != "" {
		if (`prob' > 1) | (`prob' < 0){
			di "{err}Probability needs to be between 0 and 1.{txt}"
			exit 198
		}
	}
	// The `density' block that used to sit here was genuinely dead code:
	// nwsmall.ado's own `syntax' line never declares a `density()'
	// option at all (nwsmall.sthlp only ever documented `prob()'/
	// `shortcuts()'), so `"`density'" != ""' could never be true
	// regardless of caller input - confirmed via nwsmall.sthlp having no
	// density() entry anywhere. Removed rather than wired up (adding a
	// real density() option would be new functionality, not a bug fix -
	// see nwring.ado's own identical "out of scope" note for its
	// removed prob()).
	local directed = ("`undirected'" == "")

	// BUGFIX: an unspecified name() has always been documented/expected
	// to auto-rename on collision ("small", "small_1", ...) rather than
	// require replace() - see nwrandom.ado's/nwpref.ado's own identical
	// fix (harmonisation unit 126/129) for the full root cause. Resolved
	// the same way: only when the caller did NOT supply name(),
	// pre-resolve the actual (possibly auto-incremented) target name via
	// nwvalidate before nwset ever sees it.
	local name_was_given = ("`name'" != "")
	if "`name'" == "" {
		local name "small"
	}
	if !`name_was_given' {
		nwvalidate `name'
		local name = r(validname)
	}
	
	if `ntimes' != 1 {
		di in smcl as txt "{p}"
		qui nwset
		local oldnetlist `r(nets)'
		local __stem "`name'"
		if !`name_was_given' {
			local __stem "small"
		}
		_nwtimesnames, stem(`__stem') times(`ntimes') given(`name_was_given') `__replace'
		forvalues i = 1/`ntimes'{
			if mod(`i', 25) == 0 {
				di in smcl as txt "...`i'"
			}
			// BUGFIX: was `stub(`stub')' - nwsmall's own syntax line
			// never declares a `stub' option at all, so this stray
			// token made EVERY ntimes()>1 call crash with r(198)
			// "option stub() not allowed" - identical root cause to
			// nwring.ado's own bug. Also forwards `weights' now, which
			// this recursive call never did (ntimes()>1 always came
			// back unweighted regardless of weights() - see
			// nwrandom.ado's/nwpref.ado's own identical fix).
			nwsmall `nodes', k(`k') name(`: word `i' of `__ntnames'') shortcuts(`shortcuts') prob(`prob') weights(`weights') labs(`labs') `xvars' `undirected' `__replace'
		}
		// Feature parity (moderate-severity pass, generators_structural
		// group): only nwrandom exposed r(netlist) for its own ntimes()>1
		// case; nwpref/nwlattice/nwring/nwsmall all share the identical
		// convention but never returned it.
		qui nwset
		local newnetlist `r(nets)'
		local netlist "`__ntnames'"
		mata: st_rclear()
		mata: st_global("r(netlist)", "`netlist'")
		exit
	}
	
	
	// BUGFIX: was a bare `exit' (no return code) - the message printed
	// but the command returned rc==0, and (confirmed directly) created
	// no network at all while claiming success, exactly the same
	// disguised-silent-failure class already fixed elsewhere in this
	// package for the identical "prints an error, forgets to actually
	// error()" mistake (see nwevcent.ado's own header comment). This is
	// a required-option-combination failure, which this package's own
	// registry (unw_defs.ado) documents Stata's reserved 198 as the
	// package-wide convention for.
	if ("`prob'"=="" & "`shortcuts'"==""){
		di "{err}either {it:prob}() or {it:shortcuts}() missing"
		exit 198
	}
	
	if "`weights'" == "" & `nodes' > 2000 & ("`prob'" == "" | "`shortcuts'" == "") {
		tempname __nwtrip
		if "`prob'" != "" {
			mata: `__nwtrip' = nw_small_prob_triplets(`nodes', `k', `prob', `directed')
		}
		else {
			mata: `__nwtrip' = nw_small_sk_triplets(`nodes', `k', `shortcuts', `directed')
		}
		mata: st_rclear()
		if "`__replace'" != "" {
			capture nwdrop `name'
		}
		_nwsetsparse, triplets(`__nwtrip') nodes(`nodes') name(`name') labs(`labs') `undirected'
		capture mata: mata drop `__nwtrip'
	}
	else {
		tempname __nwnew
		if "`prob'" != "" {
			mata: `__nwnew' = smallworldprob(`nodes', `k', `prob', `directed')
		}
		if "`shortcuts'" != "" {
			mata: `__nwnew' = smallworldsk(`nodes', `k', `shortcuts', `directed')
		}
	
		if "`weights'" != "" {
			tempname w
			// weights() are probabilities of the tie values 1, 2, ...; they are normalised to sum to one first (as nwrandom)
			capture mata: `w' = (`weights') :/ sum((`weights'))
			capture mata: `w' = rdiscrete(`nodes', `nodes', `w')
			if _rc != 0 {
				// BUGFIX: see nwrandom.ado's own header comment on this
				// identical block for the full explanation - this used to
				// print the message and fall through, silently producing an
				// unweighted network while claiming success.
				di "{err}Could not sample tie weights, check option {bf:weights()}.{txt}"
				exit 198
			}
			if "`undirected'" != "" {
				mata: `w' = lowertriangle(`w',0)
				mata: `w' = `w' + `w''
			}
			capture mata: `__nwnew' = `__nwnew' :* `w'
		}
	
		mata: st_rclear()
		if "`__replace'" != "" {
			capture nwdrop `name'
		}
		nwset, mat(`__nwnew') labs(`labs') name(`name') `undirected' nwgenerated
	}
	if "`xvars'" == "" {
		nwload, xvars
	}
	else {
		nwload, keepuser
	}
	mata: st_global("r(netlist)", "`name'")
end

capture mata: mata drop smallworldsk()
capture mata: mata drop smallworldprob()
capture mata: mata drop insideBand()

mata: 
real matrix smallworldsk(nodes, k, shortcuts, directed){
	real matrix net, rewires, blub, blub2
	real scalar rows, i, j, y, alreadyRewired, rx_old, ry_old, wrongPick, ry,sign
	
	// generate ring lattice
	net = J(nodes, nodes, 0)
	rows = (1::nodes)
	for (i = 1; i<=k; i++) {
		y = (editvalue(mod((rows' :+ i), (nodes)),0,nodes))'
		for (j = 1; j<= rows(y); j++){
			net[j, y[j,1]] = 1
		}
		y = (editvalue(mod((rows' :- i), (nodes)),0,nodes))'
		for (j = 1; j<= rows(y); j++){
			net[j, y[j,1]] = 1
		}
	}
	
	// initial list of ties to rewire
	rewires = runiform(shortcuts, 2)
	rewires[,1] = ceil(rewires[,1]:* nodes)
	
	if (directed == 0) {
		blub = ceil(rewires[,2]:*k)
		blub2 = editvalue(mod((rewires[,1] :+ blub), nodes), 0, nodes)
		rewires[,2] = blub2[,1]
	}
	if (directed == 1) {
		sign = round(runiform(shortcuts,1))
		sign = J(shortcuts,1,1) :- (sign :* 2) 
		rewires[,2] = editvalue(mod((rewires[,1] :+ (ceil(rewires[,2]:*k):*sign)), nodes),0,nodes)
	}
	
	alreadyRewired = 0
	for (i = 1; i<= shortcuts; i++) {		
		//make sure that tie to rewire is valid
		alreadyRewired = 1
		while (alreadyRewired == 1){
			alreadyRewired = 0
			if (net[rewires[i,1],rewires[i,2]] == 0){
				alreadyRewired = 1
			
				rewires[i,1] = ceil(runiform(1,1) * nodes)
				if (directed == 0) {
					rewires[i,2] = runiform(1,1)
					rewires[i,2] = editvalue(mod(rewires[i,1] :+ ceil(rewires[i,2]:*k), nodes), 0, nodes)
				}
				if (directed == 1) {
					sign = round(runiform(1,1))
					sign = 1 :- (sign :* 2) 
					rewires[i,2] = editvalue(mod(rewires[i,1] :+ (ceil(rewires[i,2]:*k):*sign), nodes),0,nodes)
				}
			}
		}	
		
		rx_old = rewires[i,1]
		ry_old = rewires[i,2]
		
		//require new tie
		wrongPick = 1
		while(wrongPick == 1){
			wrongPick = 0
			ry = ceil(runiform(1,1) :* nodes)
			wrongPick = (((insideBand(nodes, k, rx_old, ry)) == 1) | (net[rx_old, ry] != 0)) 
		}
		net[rx_old,ry] = 1
		if (directed == 0) {
			net[ry,rx_old] = 1
		}
		
		// delete old tie
		net[rx_old,ry_old ] = 0
		if (directed == 0) {
			net[ry_old ,rx_old ] = 0
		}		
	}
	
	return(net)
}

real scalar insideBand(nodes, k, ego, alter) {
	real scalar inside
	
	inside = 0
	
	if (((ego - alter) <= k) & (ego >= alter)) {
		inside = 1
	}
	
	if (((ego - alter) > k ) & (((alter + nodes) - ego) <= k)) {
		inside = 1
	}

	if (((alter - ego) <= k) & (alter >= ego)) {
		inside = 1
	}
	
	if (((alter - ego) > k) & (((ego + nodes) - alter) <= k)) {
		inside = 1
	}
	if (ego == alter){
		inside = 1
	}
	return(inside)
} 

real matrix smallworldprob(nodes, k, prob, directed) {
	real matrix net
	real scalar rows, i, y, j, ego, alter, wrongPick, alter_new
	// generate ring lattice
	net = J(nodes, nodes, 0)
	rows = (1::nodes)
	for (i = 1; i<=k; i++) {
		y = (editvalue(mod((rows' :+ i), (nodes)),0,nodes))'
		for (j = 1; j<= rows(y); j++){
			net[j, y[j,1]] = 1
		}
		y = (editvalue(mod((rows' :- i), (nodes)),0,nodes))'
		for (j = 1; j<= rows(y); j++){
			net[j, y[j,1]] = 1
		}
	}
	// undirected network
	if (directed == 0) {
		// loop through all nodes
		for (ego = 1; ego<= rows(y); ego++){
			// loop through all undirected ties for each node
			for (i = 1; i <= k; i++) {
				alter = mod((ego + i), nodes)
				if (alter == 0) {
					alter = nodes
				}
				
				// undirected tie to potentially rewire between ego and alter
				if (runiform(1,1) <= prob){
				
					// find new tie
					wrongPick = 1
					while(wrongPick == 1){
						wrongPick = 0
						alter_new = ceil(runiform(1,1) :* nodes)
						wrongPick = (((insideBand(nodes, k, ego, alter_new)) == 1) | (net[ego, alter_new] != 0)) 
					}
					
					
					//rewire undirected tie from ego to alter
					net[ego, alter] = 0
					net[alter, ego] = 0
					net[ego, alter_new] = 1
					net[alter_new, ego] = 1	
				}
			}
		}
	}
	
	// directed network
	if (directed == 1) {
		// loop through all nodes
		for (ego = 1; ego<= rows(y); ego++){
			// loop through all directed ties for each node
			for (i = (-k); i <= k; i++) {
				// exclude self-loops
				if (i != 0) {
					
					alter = mod((ego + i), nodes)
					if (alter == 0) {
						alter = nodes
					}
					// directed tie to potentially rewire between ego and alter
					if (runiform(1,1) <= prob){
					
						// find new tie
						wrongPick = 1
						while(wrongPick == 1){
							wrongPick = 0
							alter_new = ceil(runiform(1,1) :* nodes)
							wrongPick = (((insideBand(nodes, k, ego, alter_new)) == 1) | (net[ego, alter_new] != 0)) 
						}
					
						//rewire directed tie from ego to alter
						net[ego, alter] = 0
						net[ego, alter_new] = 1
					}
				}
			}
		}
	}
	
	return(net)
}
end

