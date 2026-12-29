
capture program drop nwrandom
program nwrandom
	// block models and LFR benchmark networks have options of their own
	// what stands in parentheses (labels, for example) is not looked at
	local __top `"`0'"'
	while regexm(`"`__top'"', "[(][^()]*[)]") {
		local __top = regexr(`"`__top'"', "[(][^()]*[)]", " ")
	}
	if regexm(`"`__top'"', ",(.*[ ,])?lfr( |,|$)") {
		_nwrandom_lfr `0'
		exit
	}
	if regexm(`"`0'"', ",(.*[ ,])?(blocks|blockprob|pin|pout)[(]") {
		_nwrandom_blocks `0'
		exit
	}
	// Trailing `*' wildcard removed - it was never referenced (`options''
	// does not appear anywhere in this file), so it only served to
	// silently accept and discard any misspelled/unrecognized option
	// instead of erroring, unlike every sibling generator in this group
	// (nwpref/nwlattice/nwring/nwsmall), none of which have this
	// wildcard and all of which correctly reject unknown options.
	// plain replace is taken off first: next to noreplace, -syntax- would accept it without reporting it
	syntax anything(name=nodes) [, REPlace *]
	local __replace `replace'
	local 0 `"`nodes', `options'"'
	syntax anything(name=nodes), [weights(string) selfloop ntimes(integer 1) Census(numlist integer min=1 max=3) Density(string) Prob(string) labs(string) NODENAMESmata(string) name(string) undirected directed xvars noreplace DEGree(string) OUTdegree(string) INdegree(string) SWAPS(integer -1)]
	unw_defs
	if "`directed'" != "" & "`undirected'" != "" {
		di "{err}Options {bf:directed} and {bf:undirected} cannot be combined."
		exit 198
	}
	
	if `ntimes' < 1 {
		di "{err}Option {bf:ntimes()} must be 1 or more."
		exit 198
	}
	capture confirm integer number `nodes'
	if !_rc {
		if `nodes' < 1 local __badn 1
	}
	else local __badn 1
	if "`__badn'" == "1" {
		di "{err}The number of nodes must be a whole number of 1 or more."
		exit 198
	}
	if `"`prob'"' != "" & `"`density'"' != "" {
		di "{err}Specify only one of {bf:prob()} and {bf:density()}."
		exit 198
	}
	// prob() may be a number or a matrix of tie probabilities; density() is a share of the possible ties
	foreach __o in prob density {
		if `"``__o''"' != "" {
			tempname __rng
			mata: `__rng' = (``__o'')
			mata: st_local("__inr", strofreal(missing(`__rng') == 0 & min(`__rng') >= 0 & max(`__rng') <= 1))
			mata: mata drop `__rng'
			if "`__inr'" != "1" {
				di "{err}Option {bf:`__o'()} must lie between 0 and 1."
				exit 198
			}
		}
	}

	// Generate valid network name and valid varlist
	// BUGFIX: an unspecified name() has always been documented/expected
	// to auto-rename on collision ("random", "random_1", ...) rather than
	// require replace() - unlike an explicit, caller-chosen name(), which
	// nwset.ado's own guard (harmonisation unit 116) now correctly holds
	// to the create/replace convention. Since this default "random" is
	// itself passed to nwset as an explicit name() below, nwset can no
	// longer tell it apart from a genuine user-chosen one and started
	// raising an uncaught r(6099) on a second bare `nwrandom N, prob(P)'
	// call in the same session (confirmed via a direct probe; also the
	// root cause of cscripts/test_nwplot_multinet_regression.do's own
	// failure). Resolved the same way as nwuse.ado's/nwqap.ado's own
	// identical cases: only when the caller did NOT supply name()
	// (preserving the strict, correct error for a genuine explicit
	// collision), pre-resolve the actual (possibly auto-incremented)
	// target name via nwvalidate before nwset ever sees it.
	local name_was_given = ("`name'" != "")
	if "`name'" == "" {
		local name "random"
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
			local __stem "random"
		}
		_nwtimesnames, stem(`__stem') times(`ntimes') given(`name_was_given') `__replace'
		// The common case (prob() or density(), plain 0/1 draws of at most 2000 nodes, default node labels, no replace): the draws are
		// made one after the other as below and all networks are registered by ONE compiled function (nwf_create_many() in
		// unw_core.do) instead of one nwrandom call each; every Mata statement of the loop costs time proportional to the number of
		// stored networks. The networks, their names and the random numbers are the same. The function changes nothing and
		// returns a code when anything is unusual (the random-number state is then put back): the loop below runs.
		local __bulk 0
		if `ntimes' > 1 & "`__replace'" == "" & `"`census'`weights'`degree'`outdegree'`indegree'`labs'`nodenamesmata'"' == "" & `nodes' <= 2000 & `nodes' * `nodes' * `ntimes' <= 2e7 & (`"`prob'"' != "") + (`"`density'"' != "") == 1 {
			local __bpar `"`prob'`density'"'
			capture mata: `nw'
			if _rc mata: `nw' = nws_create()
			mata: st_local("__bulk", strofreal(nwrandom_many(tokens("`__ntnames'"), `nodes', `__bpar', `"`density'"' != "", "`undirected'" != "", "`selfloop'" != "", "`cDftNodepref'", "`nw_nodename'") == 0))
		}
		if `__bulk' {
			forvalues i = 1/`ntimes' {
				if mod(`i', 25) == 0 {
					di in smcl as txt "...`i'"
				}
			}
			// what the loop does after each network (nwset's note on the rows, nwload), once, for the last network
			_nwdatasync, silent declare
			if "`xvars'" == "" {
				nwload, xvars
			}
			else {
				nwload, keepuser
			}
		}
		else forvalues i = 1/`ntimes'{
			if mod(`i', 25) == 0 {
				di in smcl as txt "...`i'"
			}
			// BUGFIX: this recursive call never forwarded `weights' -
			// every ntimes()>1 call silently came back as a plain
			// unweighted 0/1 network regardless of weights(), no
			// warning or error.
			nwrandom `nodes', census(`census') name(`: word `i' of `__ntnames'') density(`density') prob(`prob') weights(`weights') `selfloop' `xvars' `undirected' `directed' `replace' labs(`labs') nodenamesmata(`nodenamesmata') degree(`degree') outdegree(`outdegree') indegree(`indegree') swaps(`swaps') `__replace'
		}
		qui nwset
		local newnetlist `r(nets)'
		local netlist "`__ntnames'"
		mata: st_rclear()
		mata: st_global("r(netlist)", "`netlist'")
		exit
	}
	
	// degree(), outdegree() indegree(): a random network with exactly these degrees, no loops and no pair twice. A network
	// with the degrees is built (Havel-Hakimi; directed: Kleitman-Wang) and then rewired by random tie swaps, which keep
	// the degrees (igraph::sample_degseq(method = "edge.switching.simple")); native kernel 55
	if `"`degree'`outdegree'`indegree'"' != "" {
		if `"`prob'`density'`census'`weights'"' != "" {
			di "{err}{p 0 0 2}Options {bf:degree()}, {bf:outdegree()} and {bf:indegree()} cannot be combined with {bf:prob()}, {bf:density()}, {bf:census()} or {bf:weights()}.{p_end}"
			exit 198
		}
		if "`selfloop'" != "" {
			di "{err}{p 0 0 2}A network drawn from degrees has no self-loops; option {bf:selfloop} is not allowed.{p_end}"
			exit 198
		}
		if `"`degree'"' != "" & `"`outdegree'`indegree'"' != "" {
			di "{err}{p 0 0 2}Give either {bf:degree()} (undirected network) or {bf:outdegree()} and {bf:indegree()} (directed network).{p_end}"
			exit 198
		}
		if `"`degree'"' == "" & (`"`outdegree'"' == "" | `"`indegree'"' == "") {
			di "{err}A directed network needs both {bf:outdegree()} and {bf:indegree()}."
			exit 198
		}
		if `"`degree'"' != "" & "`directed'" != "" {
			di "{err}{p 0 0 2}{bf:degree()} draws an undirected network; for a directed one give {bf:outdegree()} and {bf:indegree()}.{p_end}"
			exit 198
		}
		if `swaps' == 0 | `swaps' < -1 {
			di "{err}Option {bf:swaps()} must be at least 1."
			exit 198
		}
		mata: st_local("__ok", strofreal(nwg_comb_version() >= 13))
		if "`__ok'" != "1" {
			di "{err}{p 0 0 2}nwrandom with degrees needs the native plugin of nwcommands 3.17.0 or later; the plugin found for this platform is older or missing.{p_end}"
			di "{err}Update it: {stata nwinstall, all}"
			exit 198
		}
		tempname __dv __din __trip
		local __dir = (`"`degree'"' == "")
		if !`__dir' {
			_nwrandom_degvec, spec(`"`degree'"') nodes(`nodes') mname(`__dv') opt(degree)
			local undirected undirected
		}
		else {
			_nwrandom_degvec, spec(`"`outdegree'"') nodes(`nodes') mname(`__dv') opt(outdegree)
			_nwrandom_degvec, spec(`"`indegree'"') nodes(`nodes') mname(`__din') opt(indegree)
			mata: `__dv' = `__dv' \ `__din'
			local undirected ""
		}
		mata: `__trip' = J(0, 3, .)
		mata: st_local("__st", strofreal(nw_random_degseq(`__dv', `nodes', `__dir', `swaps', `__trip')))
		capture mata: mata drop `__dv'
		capture mata: mata drop `__din'
		if "`__st'" == "3" {
			if `__dir' di "{err}{p 0 0 2}No directed network without loops and repeated ties has these out-degrees and in-degrees (they must have the same sum, and no node can send or receive more than `=`nodes'-1' ties).{p_end}"
			else di "{err}{p 0 0 2}No network without loops and repeated ties has these degrees (their sum must be even, and no degree can exceed `=`nodes'-1'; see the Erdos-Gallai conditions).{p_end}"
			error 198
		}
		if "`__st'" != "0" {
			di "{err}The native draw of the network failed (out of memory?)."
			exit 198
		}
		mata: st_rclear()
		if "`nodenamesmata'" != "" {
			if "`__replace'" != "" {
				_nwdropexact `name'
			}
			_nwsetsparse, triplets(`__trip') nodes(`nodes') name(`name') nodenames(`nodenamesmata') `undirected'
		}
		else {
			if "`__replace'" != "" {
				_nwdropexact `name'
			}
			_nwsetsparse, triplets(`__trip') nodes(`nodes') name(`name') labs(`labs') `undirected'
		}
		capture mata: mata drop `__trip'
		if "`xvars'" == "" {
			nwload, xvars
		}
		else {
			nwload, keepuser
		}
		mata: st_global("r(netlist)", "`name'")
		exit
	}

	// large networks without weights or a dyad census: the ties are drawn as a list (prob(): the same draws as the
	// matrix version, so the same seed gives the same network; density(): the positions of the ties are drawn
	// directly, which is a different stream than the shuffle of all n^2 cells)
	local __sparsegen 0
	if "`weights'" == "" & "`census'" == "" & `nodes' > 2000 {
		if "`prob'" != "" & "`density'" == "" {
			mata: st_local("__pv", strofreal(`prob', "%21.12g"))
			if `__pv' <= .2 {
				local __sparsegen 1
			}
		}
		else if "`density'" != "" & "`prob'" == "" {
			mata: st_local("__dv", strofreal(`density', "%21.12g"))
			if `__dv' <= .2 {
				local __sparsegen 2
			}
		}
	}
	if `__sparsegen' > 0 {
		tempname __nwtrip
		if `__sparsegen' == 1 {
			mata: `__nwtrip' = nw_random_prob_triplets(`nodes', `prob', ("`undirected'" != ""), "`selfloop'" != "")
		}
		else {
			mata: `__nwtrip' = nw_random_density_triplets(`nodes', `density', ("`undirected'" != ""), "`selfloop'" != "")
		}
		mata: st_rclear()
		if "`nodenamesmata'" != "" {
			if "`__replace'" != "" {
				_nwdropexact `name'
			}
			_nwsetsparse, triplets(`__nwtrip') nodes(`nodes') name(`name') nodenames(`nodenamesmata') `undirected' `selfloop'
		}
		else {
			if "`__replace'" != "" {
				_nwdropexact `name'
			}
			_nwsetsparse, triplets(`__nwtrip') nodes(`nodes') name(`name') labs(`labs') `undirected' `selfloop'
		}
		capture mata: mata drop `__nwtrip'
	}
	else {
		tempname __nwnew
	
		if ("`prob'" != "") {
			mata: `__nwnew' = get_random_prob(`nodes', `prob', ("`undirected'" != ""), "`selfloop'" != "")
		}
		if ("`density'" != "") {
			mata: `__nwnew' = get_random_density(`nodes', `density', ("`undirected'" != ""), "`selfloop'" != "")
		}
		if "`census'" != "" {
			local mutual : word 1 of `census'
			local asym : word 2 of `census'
			if "`asym'" == "" {
				local asym = 0	
			}
			if "`undirected'" != "" & `asym' > 0 {
				di "{err}{p 0 0 2}An undirected network has no asymmetric dyads: with {bf:undirected} give {bf:census()} the number of mutual dyads only.{p_end}"
				exit 198
			}
			local total = `mutual' + `asym'	
			if `total' > `=((`nodes' * (`nodes'-1)) / 2)' {
				// BUGFIX: was a bare `exit' (no return code) - the message
				// printed but the command returned rc==0 as if nothing were
				// wrong (same disguised-silent-failure class already fixed
				// elsewhere in this package, see nwevcent.ado's own header
				// comment). Also fixed a typo ("manny" -> "many") while
				// touching this line.
				di "{err}Too many dyads requested,"
				exit 198
			}
			mata: `__nwnew' = dyadcensusGenerator(`nodes', `mutual', `asym')
		}
	
		if "`weights'" != "" {
			tempname w
			capture mata: `w' = (`weights') :/ sum((`weights')) 
			capture mata: `w' = rdiscrete(`nodes', `nodes',(`w')) 
			if _rc != 0 {
				// BUGFIX: this used to print the message and fall straight
				// through - the two `capture mata:' lines just below then
				// ALSO silently failed (operating on `w', left undefined by
				// this same failure), so `__nwnew' never actually got
				// multiplied by any weight at all and the command returned
				// rc==0 with a plain unweighted 0/1 network, silently
				// ignoring weights() entirely instead of erroring. Confirmed
				// directly (nwrandom 5, prob(1) weights(abc,def) printed the
				// message and still returned a "Valued: false" network).
				// Same fix applied identically to nwring.ado/nwsmall.ado/
				// nwpref.ado/nwdyadprob.ado, which all share this exact code.
				di "{err}Could not sample tie weights, check option {bf:weights()}.{txt}"
				exit 198
			}

			if "`undirected'" != "" {
				mata: `w' = lowertriangle(`w',0)
				mata: `w' = `w' + `w''
			}
			capture mata: `__nwnew' = `__nwnew' :* `w'
		}
	
		if ("`prob'"=="" & "`density'"=="" & "`census'" == ""){
			// BUGFIX: was a bare `exit' (no return code) - the message
			// printed but the command returned rc==0 as if nothing were
			// wrong (same disguised-silent-failure class already fixed
			// elsewhere in this package, see nwevcent.ado's own header
			// comment, and nwsmall.ado's own identical "neither prob() nor
			// shortcuts() given" case).
			di "{err}either {it:prob}(), {it:density}() or {it:census()} missing"
			exit 198
		}

		mata: st_rclear()
		// nodenamesmata(): name of a Mata string vector with the node names. Long node name lists must not travel
		// in a Stata option string (labs()): Stata inserts a blank every 5,292 characters of an option value.
		if "`nodenamesmata'" != "" {
			if "`__replace'" != "" {
				_nwdropexact `name'
			}
			nwset, mat(`__nwnew') name(`name') nodenames(`nodenamesmata') `undirected' `selfloop' nwgenerated
		}
		else {
			if "`__replace'" != "" {
				_nwdropexact `name'
			}
			nwset, mat(`__nwnew') name(`name') labs(`labs') `undirected' `selfloop' nwgenerated
		}
	}
	if "`xvars'" == "" {
		nwload, xvars
	}
	else {
		nwload, keepuser
	}

	capture mata: mata drop `__nwnew'

	// r(netlist) is documented (Stored results, above) as always being
	// set to "list of new networks" - true for the ntimes()>1 branch's
	// own early exit above, but this single-network base case never set
	// it at all (found while dealing with xvars consistently project-
	// wide, which happened to route more calls through this exact final
	// stretch of the program).
	mata: st_global("r(netlist)", "`name'")
end


// planted partition and stochastic block models: nodes in blocks() of the given sizes, a tie with the probability of the
// pair of blocks (pin()/pout() or the matrix blockprob())
capture program drop _nwrandom_blocks
program _nwrandom_blocks
	syntax anything(name=nodes), BLOCKs(numlist integer >0) [PIN(real -1) POUT(real -1) BLOCKPRob(name) UNDIRected DIRected ///
		name(string) GENerate(name) replace xvars labs(string) force]
	unw_defs
	capture confirm integer number `nodes'
	if _rc {
		di "{err}The number of nodes must be a whole number of 1 or more."
		exit 198
	}
	if "`directed'" != "" & "`undirected'" != "" {
		di "{err}Options {bf:directed} and {bf:undirected} cannot be combined."
		exit 198
	}
	local K : word count `blocks'
	local sum 0
	foreach b of local blocks {
		local sum = `sum' + `b'
	}
	if `sum' != `nodes' {
		di "{err}{p 0 0 2}The block sizes in {bf:blocks()} add up to `sum', not to the `nodes' nodes.{p_end}"
		exit 198
	}
	tempname P __nw_P __nw_sizes __nw_trip
	if "`blockprob'" != "" {
		if `pin' != -1 | `pout' != -1 {
			di "{err}Give either {bf:blockprob()} or {bf:pin()} and {bf:pout()}."
			exit 198
		}
		confirm matrix `blockprob'
		if rowsof(`blockprob') != `K' | colsof(`blockprob') != `K' {
			di "{err}{bf:blockprob()} must be a `K' x `K' matrix (one row and column per block)."
			exit 198
		}
		mata: `__nw_P' = st_matrix("`blockprob'")
	}
	else {
		if `pin' == -1 | `pout' == -1 {
			di "{err}{p 0 0 2}{bf:blocks()} needs the tie probabilities: {bf:pin()} and {bf:pout()}, or a matrix in {bf:blockprob()}.{p_end}"
			exit 198
		}
		mata: `__nw_P' = J(`K', `K', `pout'); _diag(`__nw_P', J(`K', 1, `pin'))
	}
	mata: st_local("__ok", strofreal(!hasmissing(`__nw_P') & min(`__nw_P') >= 0 & max(`__nw_P') <= 1))
	if !`__ok' {
		mata: mata drop `__nw_P'
		di "{err}Tie probabilities must lie between 0 and 1."
		exit 198
	}
	if "`undirected'" != "" {
		mata: st_local("__ok", strofreal(issymmetric(`__nw_P')))
		if !`__ok' {
			mata: mata drop `__nw_P'
			di "{err}An undirected network needs a symmetric {bf:blockprob()} matrix."
			exit 198
		}
	}
	if "`generate'" != "" {
		_nwreservedvar `generate'
		capture confirm variable `generate', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`generate'} already exists; specify {bf:replace}"
			exit 110
		}
	}
	mata: `__nw_sizes' = strtoreal(tokens("`blocks'"))'
	mata: st_local("__exp", strofreal(sum(`__nw_P' :* (`__nw_sizes' * `__nw_sizes'')) / (`=cond("`undirected'" != "", 2, 1)'), "%21.0g"))
	if `__exp' > 2e7 & "`force'" == "" {
		mata: mata drop `__nw_P' `__nw_sizes'
		di "{err}{p 0 0 2}About " %15.0fc `__exp' " ties are expected; this needs much memory and time. Specify {bf:force} to go on.{p_end}"
		exit 484
	}
	_nwrandom_newname, name(`name') `replace' default(sbm)
	local name "`r(name)'"
	mata: `__nw_trip' = nwr_blocks(`__nw_sizes', `__nw_P', "`undirected'" != "")
	if "`replace'" != "" {
		_nwexists `name'
		if `__nwexists' _nwdropexact `name'
	}
	_nwsetsparse, triplets(`__nw_trip') nodes(`nodes') name(`name') labs(`labs') `undirected'
	mata: mata drop `__nw_trip' `__nw_P'
	if "`xvars'" == "" nwload, xvars
	else nwload, keepuser
	if "`generate'" != "" {
		_nwsyncrows `name'
		capture confirm new variable `generate'
		if _rc capture drop `generate'
		qui gen long `generate' = .
		mata: st_store((1::`nodes'), "`generate'", nwr_blockid(`__nw_sizes'))
		label variable `generate' "Block (`name')"
	}
	mata: mata drop `__nw_sizes'
	mata: st_rclear()
	mata: st_global("r(netlist)", "`name'")
	mata: st_numscalar("r(blocks)", `K')
end

// LFR benchmark networks with planted communities (compiled plugin)
capture program drop _nwrandom_lfr
program _nwrandom_lfr
	syntax anything(name=nodes), lfr [MU(real -1) TAU1(real -1) TAU2(real -1) AVGDEGree(real -1) MINDEGree(integer -1) MAXDEGree(integer -1) ///
		MINCOMmunity(integer -1) MAXCOMmunity(integer -1) UNDIRected name(string) GENerate(name) replace xvars labs(string)]
	unw_defs
	capture confirm integer number `nodes'
	if _rc {
		di "{err}The number of nodes must be a whole number."
		exit 198
	}
	if `nodes' < 4 {
		di "{err}An LFR network needs at least 4 nodes."
		exit 198
	}
	if !(`mu' >= 0 & `mu' <= 1) {
		di "{err}{p 0 0 2}{bf:lfr} needs {bf:mu()}, the share of each node's ties that leave its community (0 to 1).{p_end}"
		exit 198
	}
	if !(`tau1' > 1 & `tau1' < . & `tau2' >= 1 & `tau2' < .) {
		di "{err}{p 0 0 2}{bf:lfr} needs {bf:tau1()} (exponent of the degree distribution, above 1) and {bf:tau2()} (exponent of the community sizes, 1 or more).{p_end}"
		exit 198
	}
	if (`avgdegree' == -1) + (`mindegree' == -1) != 1 {
		di "{err}Give one of {bf:avgdegree()} and {bf:mindegree()}."
		exit 198
	}
	// default: no node has more ties inside its community than the largest community allows
	local __mc = cond(`maxcommunity' == -1, ceil(`nodes' / 4), `maxcommunity')
	if `maxdegree' == -1 local maxdegree = min(`nodes' - 1, floor((`__mc' - 1) / max(1 - `mu', .001)))
	if `maxdegree' == 0 local maxdegree = 1
	if `maxdegree' < 1 | `maxdegree' > `nodes' - 1 {
		di "{err}{bf:maxdegree()} must lie between 1 and `=`nodes' - 1'."
		exit 198
	}
	if `avgdegree' != -1 {
		if !(`avgdegree' >= 1 & `avgdegree' <= `maxdegree') {
			di "{err}{bf:avgdegree()} must lie between 1 and {bf:maxdegree()} (`maxdegree')."
			exit 198
		}
		local avg `avgdegree'
		local kmin = floor(`avgdegree')
		local low 1
	}
	else {
		if `mindegree' < 1 | `mindegree' > `maxdegree' {
			di "{err}{bf:mindegree()} must lie between 1 and {bf:maxdegree()} (`maxdegree')."
			exit 198
		}
		local avg 0
		local kmin `mindegree'
		local low `mindegree'
	}
	if `mincommunity' == -1 {
		local mincommunity = cond(`avg' > 0, max(3, floor(`avg' / 2) + 1), max(3, `kmin' + 1))
		local mincommunity = min(`mincommunity', `nodes')
	}
	// a community that holds most of the nodes leaves too few nodes outside it for the ties that must leave it
	if `maxcommunity' == -1 local maxcommunity = max(`mincommunity', ceil(`nodes' / 4))
	if `mincommunity' < 2 | `maxcommunity' < `mincommunity' | `maxcommunity' > `nodes' {
		di "{err}{p 0 0 2}Community sizes need 2 <= {bf:mincommunity()} (`mincommunity') <= {bf:maxcommunity()} (`maxcommunity') <= number of nodes.{p_end}"
		exit 198
	}
	if "`generate'" != "" {
		_nwreservedvar `generate'
		capture confirm variable `generate', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`generate'} already exists; specify {bf:replace}"
			exit 110
		}
	}
	mata: st_local("__ver", strofreal(nwg_comb_version()))
	if `__ver' < 20 {
		di "{err}{p 0 0 2}{bf:nwrandom, lfr} needs the compiled plugin of this version of nwcommands; the plugin found for this platform is older or missing. Update it with {bf:nwinstall, all}.{p_end}"
		exit 198
	}
	_nwrandom_newname, name(`name') `replace' default(lfr)
	local name "`r(name)'"
	tempname __nw_trip __nw_com __nw_a
	mata: `__nw_com' = J(0, 1, .)
	mata: `__nw_a' = J(1, 4, .)
	mata: `__nw_trip' = nwr_lfr(`nodes', (`mu', `tau1', `tau2', `avg', `=cond(`avg' > 0, 0, `kmin')', `maxdegree', `mincommunity', `maxcommunity', floor(runiform(1, 1) * 2147483646)), `__nw_com', `__nw_a')
	mata: st_local("__st", strofreal(rows(`__nw_com') == `nodes'))
	if !`__st' {
		mata: mata drop `__nw_trip' `__nw_com' `__nw_a'
		di "{err}{p 0 0 2}No communities with sizes between {bf:mincommunity()} (`mincommunity') and {bf:maxcommunity()} (`maxcommunity') add up to `nodes' nodes.{p_end}"
		exit 498
	}
	if "`replace'" != "" {
		_nwexists `name'
		if `__nwexists' _nwdropexact `name'
	}
	_nwsetsparse, triplets(`__nw_trip') nodes(`nodes') name(`name') labs(`labs') undirected
	foreach s in ties ncom lost capped mixing {
		tempname __`s'
	}
	mata: st_numscalar("`__ties'", `__nw_a'[1]); st_numscalar("`__ncom'", `__nw_a'[2]); st_numscalar("`__lost'", `__nw_a'[3]); st_numscalar("`__capped'", `__nw_a'[4])
	mata: st_numscalar("`__mixing'", rows(`__nw_trip') > 0 ? mean(`__nw_com'[`__nw_trip'[., 1]] :!= `__nw_com'[`__nw_trip'[., 2]]) : .)
	if "`xvars'" == "" nwload, xvars
	else nwload, keepuser
	if "`generate'" != "" {
		_nwsyncrows `name'
		capture confirm new variable `generate'
		if _rc capture drop `generate'
		qui gen long `generate' = .
		mata: st_store((1::`nodes'), "`generate'", `__nw_com')
		label variable `generate' "Planted community (`name')"
	}
	mata: mata drop `__nw_trip' `__nw_com' `__nw_a'
	di "{txt}{p 0 0 2}LFR network {res}`name'{txt}: {res}" scalar(`__ties') "{txt} ties, {res}" scalar(`__ncom') "{txt} communities, share of ties between communities {res}" %5.3f scalar(`__mixing') "{p_end}"
	if scalar(`__lost') > 0 di "{txt}{p 2 2 2}(" scalar(`__lost') " ties could not be placed without a repeated tie; some degrees are smaller than drawn){p_end}"
	if abs(scalar(`__mixing') - `mu') > .03 & `mu' < .5 di "{txt}{p 2 2 2}(the share of ties between communities differs from {bf:mu()}; communities of which one holds a large part of the nodes cannot give their members enough ties outside; use a smaller {bf:maxcommunity()}){p_end}"
	if scalar(`__capped') > 0 di "{txt}{p 2 2 2}(" scalar(`__capped') " nodes have more ties within their community than any community allows; the excess ties lead outside it. Use a larger {bf:maxcommunity()} or a smaller {bf:maxdegree()}){p_end}"
	mata: st_rclear()
	mata: st_global("r(netlist)", "`name'")
	mata: st_numscalar("r(ties)", st_numscalar("`__ties'"))
	mata: st_numscalar("r(communities)", st_numscalar("`__ncom'"))
	mata: st_numscalar("r(mixing)", st_numscalar("`__mixing'"))
	mata: st_numscalar("r(dropped)", st_numscalar("`__lost'"))
	mata: st_numscalar("r(capped)", st_numscalar("`__capped'"))
end

// the network name of the block and LFR generators: a name in use is an error if the user gave it (without replace),
// otherwise the default gives way to a free one, as the other networks of nwrandom do
capture program drop _nwrandom_newname
program _nwrandom_newname, rclass
	syntax , default(string) [name(string) replace]
	if "`name'" == "" {
		if "`replace'" == "" {
			capture nwset
			nwvalidate `default'
			return local name "`r(validname)'"
		}
		else return local name "`default'"
		exit
	}
	_nwreservedname `"`name'"'
	_nwexists `name'
	if `__nwexists' & "`replace'" == "" {
		di "{err}{p 0 0 2}Network {bf:`name'} already exists. Specify option {bf:replace} to overwrite it, or choose another name.{p_end}"
		exit 483
	}
	return local name "`name'"
end

capture mata: mata drop nwr_blocks()
capture mata: mata drop nwr_cells()
capture mata: mata drop nwr_blockid()
capture mata: mata drop nwr_lfr()
mata:
real colvector nwr_blockid(real colvector sizes)
{
	real colvector id
	real scalar b, at

	id = J(sum(sizes), 1, 0)
	at = 0
	for (b = 1; b <= rows(sizes); b++) {
		id[|at + 1 \ at + sizes[b]|] = J(sizes[b], 1, b)
		at = at + sizes[b]
	}
	return(id)
}

// the cells 0 .. N-1 that are drawn with probability p each, by geometric steps from one drawn cell to the next
real colvector nwr_cells(real scalar N, real scalar p)
{
	real colvector out, x
	real scalar last, m

	if (N <= 0 | p <= 0) return(J(0, 1, .))
	if (p >= 1) return((0::N - 1))
	out = J(0, 1, .)
	last = -1
	while (last < N - 1) {
		m = min((ceil((N - 1 - last) * p * 1.05) + 16, 2000000))
		x = last :+ runningsum(floor(ln(runiform(m, 1)) / ln(1 - p)) :+ 1)
		last = x[m]
		out = out \ select(x, x :< N)
	}
	return(out)
}

// ties (ego, alter, 1); an undirected network in both directions
real matrix nwr_blocks(real colvector sizes, real matrix P, real scalar undirected)
{
	real matrix T, B
	real colvector x, i, j, first
	real scalar a, b, K, sa, sb

	K = rows(sizes)
	first = runningsum(sizes) - sizes
	T = J(0, 2, .)
	for (a = 1; a <= K; a++) {
		for (b = (undirected ? a : 1); b <= K; b++) {
			sa = sizes[a]
			sb = sizes[b]
			if (a != b) {
				x = nwr_cells(sa * sb, P[a, b])
				if (rows(x) == 0) continue
				i = floor(x / sb)
				j = x - sb * i
			}
			else if (undirected) {
				x = nwr_cells(sa * (sa - 1) / 2, P[a, b])
				if (rows(x) == 0) continue
				i = floor((1 :+ sqrt(1 :+ 8 * x)) / 2)
				j = x - i :* (i :- 1) / 2
			}
			else {
				x = nwr_cells(sa * (sa - 1), P[a, b])
				if (rows(x) == 0) continue
				i = floor(x / (sa - 1))
				j = x - (sa - 1) * i
				j = j + (j :>= i)
			}
			B = (i :+ (first[a] + 1), j :+ (first[b] + 1))
			T = T \ B
		}
	}
	if (undirected & rows(T) > 0) T = T \ T[., (2, 1)]
	return((T, J(rows(T), 1, 1)))
}

real matrix nwr_lfr(real scalar n, real rowvector par, real colvector com, real rowvector info)
{
	real matrix res, E
	real scalar status

	res = nwg_comb(78, n, J(0, 3, .), J(0, 1, .), par, info = ., status = .)
	if (status == 2) _error("nwrandom: not enough memory for the LFR network")
	if (status != 0) {
		com = J(0, 1, .)
		return(J(0, 3, .))
	}
	com = res[|1, 3 \ n, 3|]
	E = J(0, 2, .)
	if (info[1] > 0) E = res[|1, 1 \ info[1], 2|]
	E = E \ E[., (2, 1)]
	return((E, J(rows(E), 1, 1)))
}
end

capture program drop _nwrandom_degvec
program _nwrandom_degvec
	// the degrees of degree(), outdegree() or indegree() as a Mata column vector: a numeric variable (its first
	// `nodes' observations) or a list of numbers
	syntax , spec(string) nodes(integer) mname(string) opt(string)
	local spec = strtrim(`"`spec'"')
	capture confirm numeric variable `spec', exact
	if _rc == 0 & wordcount(`"`spec'"') == 1 {
		if _N < `nodes' {
			di "{err}{p 0 0 2}Variable {bf:`spec'} of {bf:`opt'()} has `=_N' observations; `nodes' degrees are needed.{p_end}"
			exit 198
		}
		mata: `mname' = st_data((1::`nodes'), "`spec'")
		mata: st_local("__bad", strofreal(missing(`mname') > 0))
		if "`__bad'" == "1" {
			di "{err}{p 0 0 2}Variable {bf:`spec'} of {bf:`opt'()} has missing values among its first `nodes' observations.{p_end}"
			exit 198
		}
	}
	else {
		capture numlist `"`spec'"', integer range(>=0)
		if _rc {
			di "{err}{p 0 0 2}{bf:`opt'()} takes a numeric variable or a list of whole numbers 0 or more.{p_end}"
			exit 198
		}
		local L `r(numlist)'
		if wordcount("`L'") != `nodes' {
			di "{err}{bf:`opt'()} lists `=wordcount("`L'")' degrees for `nodes' nodes."
			exit 198
		}
		mata: `mname' = strtoreal(tokens("`L'"))'
	}
end

capture mata: mata drop nw_random_degseq()
capture mata: mata drop tiesGenerator()
capture mata: mata drop correctDiagonal()
capture mata: mata drop dyadcensusGenerator()
capture mata: mata drop nwrandom_many()
capture mata: mata drop get_random_prob()
capture mata: mata drop get_random_density()

mata:
// A network with the degrees dv (undirected: n values; directed: n out-degrees, then n in-degrees), built and rewired
// by kernel 55 of the nwgraph plugin; the ties (both directions for an undirected network) go to trip.  Returns the
// kernel status: 0 = done, 3 = no network with these degrees, 2 = failure.
real scalar nw_random_degseq(real colvector dv, real scalar n, real scalar directed, real scalar nswap, transmorphic trip)
{
	real matrix R
	real rowvector aux
	real scalar st, m

	m = directed ? sum(dv[1::n]) : sum(dv) / 2
	if (nswap < 0) nswap = max((1, 10 * floor(m)))
	R = nwg_comb(55, rows(dv), J(0, 3, .), dv, (directed, floor(uniform(1, 1) * 2147483646) + 1, nswap, 1, n), aux, st)
	if (st != 0) return(st)
	if (rows(R) == 0) R = J(0, 3, .)
	if (directed) trip = R
	else trip = R \ (R[., 2], R[., 1], R[., 3])
	return(0)
}

// nwrandom, ntimes(): draws one network per name (as the loop of nwrandom calls would) and registers them all with nwf_create_many();
// returns 0 when done, else nothing has been changed and the random-number state is as it was
real scalar nwrandom_many(string rowvector names, real scalar nodes, real scalar par, real scalar isdens, real scalar undirected, real scalar selfloop, string scalar prefix, string scalar nodenamevar)
{
	pointer(real matrix) rowvector pm
	real scalar j, rc
	transmorphic state

	state = rngstate()
	pm = J(1, cols(names), NULL)
	for (j = 1; j <= cols(names); j++) {
		// a pointer to a new matrix each time (the value of a function call), never to one variable
		if (isdens) pm[j] = &(get_random_density(nodes, par, undirected, selfloop))
		else pm[j] = &(get_random_prob(nodes, par, undirected, selfloop))
	}
	rc = nwf_create_many(names, pm, prefix, !undirected, selfloop, nodenamevar, 0)
	if (rc != 0) rngstate(state)
	return(rc)
}

real matrix get_random_prob(real scalar nodes, real scalar prob, real scalar undirected, real scalar selfloop){
	real matrix adj 
	
	adj = floor(uniform(nodes,nodes) :+ prob)
	if (undirected == 1) {
		_makesymmetric(adj)
	}
	if (selfloop == 0){
		_diag(adj,0)
	}
	return(adj)
}

real matrix get_random_density(real scalar nodes, real scalar density, real scalar undirected, real scalar selfloop){
	real scalar ties, n2, tiesdiag
	real matrix adj
	
	ties = floor((nodes * (nodes -(1 - selfloop)) * density))
	n2 = nodes * nodes
		
	if (undirected == 0){
		adj=(1::n2)
		_jumble(adj)
		adj=colshape(adj, nodes)
		adj = (adj:<=ties)
		tiesdiag = sum(diagonal(adj))
		if (selfloop == 0){
			adj = correctDiagonal(adj,0, tiesdiag)
		}
	}
	else {
		adj = tiesGenerator(nodes, ties)
		tiesdiag = sum(diagonal(adj))
		if (selfloop == 0){
			adj = correctDiagonal(adj,1, tiesdiag)
		}
	}
	return(adj)
}

real matrix function tiesGenerator(real scalar nodes, real scalar ties)
{
	real matrix X
	real scalar temp
	
	ties = ties / 2
	temp = ((nodes * (nodes-1) / 2) + nodes)
	X = invvech(jumble((1::temp)))
	X = (X:<=ties)
	return(X)
}

real matrix function dyadcensusGenerator( scalar nodes, scalar mutual, scalar asym)
{
	real matrix X
	real scalar temp, ties, M, A, tiesdiag, T, R, Rlower, Rupper, Rboth
	
	ties = ties / 2
	temp = ((nodes * (nodes-1) / 2) + nodes)
	X = invvech(jumble((1::temp)))
	M = (X:<=mutual)
	A = (X:> mutual):*(X:<= (asym + mutual))
	
	tiesdiag = sum(diagonal(M))
	M = correctDiagonal(M,1, tiesdiag )
	_diag(M,0)
	
	T = M :+ A
	T = T :/ T
	_editmissing(T,0)
	_diag(T, 0)

	tiesdiag = (2 * (mutual + asym) - sum(T)) / 2	
	T = correctDiagonal(T,1, tiesdiag)
	T = T :/ T
	_editmissing(T,0)
	_diag(T, 0)

	A = T :- M
	R = round(runiform(nodes, nodes))
	
	Rlower = lowertriangle(R, 0)
	Rupper = uppertriangle(J(nodes, nodes, 1) - Rlower',0)
	Rboth = Rlower + Rupper
	A = A:* Rboth
	return(M :+ A)
}

real matrix function correctDiagonal(real matrix net, scalar undirected, scalar tiesdiag){
	real scalar nodes, i, found, ran, rrow, rcol
	
	nodes = rows(net)
	for (i = 1 ; i <= tiesdiag; i++ ) {
		found = 0
		while (found == 0) {
			ran = (ceil(runiform(1,2):* nodes))
			rrow = ran[1,1]
			rcol = ran[1,2]
			if ((net[rrow, rcol] == 0) & (rrow != rcol))  {
				found = 1
				net[rrow, rcol] = 1
				if (undirected == 1){
					net[rcol, rrow] = 1
				}
			}
		}
	}
	_diag(net, 0)
	return(net)
}
end

