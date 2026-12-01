
capture program drop nwreplace
program nwreplace, rclass
	// A selection by node names, net["a","b"], is turned into one by
	// positions, net[#,#], before the command line is parsed. A name has to
	// be in quotes; the other side may also be a position or a "." (all).
	local __arg `"`0'"'
	local __lb = strpos(`"`__arg'"', "[")
	local __eq = strpos(`"`__arg'"', "=")
	if `__lb' > 0 & (`__eq' == 0 | `__lb' < `__eq') {
		gettoken __net __rest : __arg, parse(" [")
		gettoken __open __rest : __rest, parse(" [")
		gettoken __ego __rest : __rest, parse(" ,]") qed(__q1)
		gettoken __comma __rest : __rest, parse(" ,]")
		gettoken __alter __rest : __rest, parse(" ,]") qed(__q2)
		gettoken __close __rest : __rest, parse(" ,]")
		if (`__q1' | `__q2') & `"`__open'"' == "[" & `"`__comma'"' == "," & `"`__close'"' == "]" {
			_nwsyntax `__net', max(1)
			local __side1 `"`__ego'"'
			local __side2 `"`__alter'"'
			forvalues __s = 1/2 {
				if `__q`__s'' {
					mata: st_local("__pos", invtokens(strofreal(select(1..`nodes', `netobj'->get_nodenames() :== st_local("__side`__s'")))))
					if "`__pos'" == "" {
						di as err `"{p 0 0 2}{bf:nwreplace}: node {bf:`__side`__s''} does not exist in network {bf:`netname'}{p_end}"'
						exit 111
					}
					local __side`__s' `__pos'
				}
			}
			local 0 `"`__net'[`__side1',`__side2']`__rest'"'
		}
	}

	local arg =`"`0'"'
	gettoken netname nonet: arg, parse("=")
	local netname = trim("`netname'")

	// specific enrtries are given
	local ego = strpos("`netname'","[") 
	local alter = strpos("`netname'","]") 
	local sep = strpos("`netname'",",")
	local subset = substr("`netname'",`ego',.)
	if (`ego' != 0) {
		local e1 = `ego' + 1
		local e2 = `sep' - `ego' - 1
		local a1 =  `sep' + 1
		local a2 = `alter' - `sep' - 1
		local n1 = `ego' - 1
		local egoid = substr("`netname'", `e1', `e2')
		local alterid = substr("`netname'", `a1', `a2')
		local netname = substr("`netname'", 1, `n1')
	}

	_nwsyntax `netname'
	_nwdenseguard, command(nwreplace) nodes(`nodes') copies(3) alternative(nwreplace evaluates matrix expressions over the whole n x n network. Change tie values with nwrecode or nwdichotomize, add or remove ties with nwfromedge or nwset, work on a part of the network (nwsubset).)
	_nwdatasync `netname'
	
	local newcmd0 "(*`netobj'->get_matrix())"
	local newcmd "(*`netobj'->get_matrix())`subset'"
	
	capture mata: `newcmd'
	if _rc != 0 {
		di as err `"{p 0 0 2}{bf:nwreplace}: the selection {bf:`subset'} is not valid; give two node positions, or node names in quotes, for example [4,5] or ["a","b"]{p_end}"'
		exit 198
	}
	
	if "`netname'" == "=" {
		di "{err}{it:networkname} required before ="
		exit 198
	}
	
	// get rid of first equal sign
	local nonet = substr(trim(`"`nonet'"'),2,.)
	
	// separate conditions
	local inpos = strpos(`"`nonet'"', " in ")
	local ifpos = strpos(`"`nonet'"', " if ")
	local ifegopos = strpos(`"`nonet'"', " ifego ")
	local ifalterpos = strpos(`"`nonet'"'," ifalter ")
	
	if (`inpos' != 0) {
		di "{err}{p 0 0 2}{bf:nwreplace} does not allow {bf:in}; select ties with {bf:if} (for example {bf:if _n <= 2}), {bf:ifego} or {bf:ifalter}.{p_end}"
		exit 101
	}
	if (`inpos' == 0) { 
		local inpos = "" 
	}
	if (`ifpos' == 0) { 
		local ifpos = "" 
	}
	if (`ifegopos' == 0) { 
		local ifegopos = "" 
	}
	if (`ifalterpos' == 0) { 
		local ifalterpos = "" 
	}
	capture numlist "`ifpos' `ifegopos' `ifalterpos' `inpos'", sort
	local condition "`r(numlist)'"
	local condlength = wordcount("`condition'")

	forvalues i = 1 / `condlength' {
		local w = word("`condition'", `i')
		if ("`w'" == "`inpos'"){
			local inend = word("`condition'", `=`i' + 1')
			if "`inend'" == "" {
				local inend = "."
			}
			local incmd = substr(`"`nonet'"', `=`inpos'  + 4', `=`inend' - `inpos' - 4')
		}
		if ("`w'" == "`ifpos'"){
			local ifend = word("`condition'", `=`i' + 1')
			if "`ifend'" == "" {
				local ifend = "."
			}
			local ifcmd = substr(`"`nonet'"', `=`ifpos'  + 4', `=`ifend' - `ifpos' - 4')
		}
		if ("`w'" == "`ifegopos'"){
			local ifegoend = word("`condition'", `=`i' + 1')
			if "`ifegoend'" == "" {
				local ifegoend = "."
			}
			local ifegocmd = substr(`"`nonet'"', `=`ifegopos'  + 7', `=`ifegoend' - `ifegopos' - 7')
		}
		if ("`w'" == "`ifalterpos'"){
			local ifalterend = word("`condition'", `=`i' + 1')
			if "`ifalterend'" == "" {
				local ifalterend = "."
			}
			local ifaltercmd = substr(`"`nonet'"', `=`ifalterpos'  + 9', `=`ifalterend' - `ifalterpos' - 9')
		
		}
	}

	local firstcond = word("`condition'",1) 
	if "`firstcond'"=="" {
		local firstcond = "."
	}
	local netexp = substr(`"`nonet'"',1, `firstcond') 
	local netexp `"(`netexp')"'
	_nwexpnetexp `netexp', nodes(`nodes')
	local newnetexp `netexp'

	local cndcmd "J(`nodes',`nodes',1)"
	if `"`ifcmd'"' != "" {
		local netexp ""
		capture _nwexpnetexp `ifcmd', nodes(`nodes')
		local ifnetexp `"`netexp'"'
		local cndcmd `"`cndcmd' :* `ifnetexp'"'
	}
	
	if `"`ifegocmd'"' != "" {
		local netexp ""
		capture _nwexpnetexp `ifegocmd', nodes(`nodes')
		local ifegonetexp `"`netexp'"'
		local cndcmd `"(`cndcmd') :* (`ifegonetexp')"'
	}
	
	if `"`ifaltercmd'"' != "" {
		local netexp ""
		capture _nwexpnetexp `ifaltercmd', nodes(`nodes')
		local ifalternetexp `"`netexp'"'
		local cndcmd `"(`cndcmd') :* (`ifalternetexp')'"'
	}

	if `"`cndcmd'"' != "" {
		local cmd `"`newcmd' = ((`newnetexp' :* (`cndcmd')) + (`newcmd0' :* ((`cndcmd') :!= 1)))`subset'"'  
	}
	else {
		local cmd `"`newcmd' = (`newnetexp')`subset'"'
	}
	
	capture noisily mata: `cmd'
	if _rc {
		local __nwr_rc = _rc
		if `__nwr_rc' == 3499 di "{err}{p 0 0 2}A name in the expression is neither a network nor something Mata knows (see the message above). {help nwds} lists the networks.{p_end}"
		exit `__nwr_rc'
	}
	mata: `netobj'->invalidate_sparse()

	_nwsyntax `netname'
	mata: st_numscalar("r(symmetric)", `netobj'->check_symmetry())
	mata: st_numscalar("r(valued)", `netobj'->check_valued())
	// BUGFIX: captured into plain locals IMMEDIATELY after the two
	// `mata: st_numscalar("r(...)", ...)' calls above, before either
	// `if' block below can run `_nwname' - a separate ado invocation
	// that, like any command, replaces r() with its own results the
	// moment it runs. The previous ordering read `r(symmetric)'/
	// `r(valued)' AFTER these `if' blocks, so whenever the
	// newdirected(false)/newvalued(true) correction actually fired
	// (network content and RNG-state dependent - confirmed via a live
	// repro: `nwcorrelate ..., permutations(100)' followed by
	// `nwrandom ... undirected' occasionally produces a matrix that
	// isn't perfectly symmetric, triggering the correction), `_nwname'
	// had already wiped r(), leaving `` `r(symmetric)' `` empty and
	// `local __symmetric = `r(symmetric)'' a bare `local x = ' -
	// Stata's own generic "invalid syntax" (r(198)), not a message
	// this package ever wrote. Found while preparing this package's own
	// Stata Journal submission (the article's generate/replace example
	// hit this directly).
	local __symmetric = `r(symmetric)'
	local __valued = `r(valued)'
	// an undirected network whose matrix is no longer symmetric is directed now
	if ("`directed'"=="false" & `__symmetric'==0) {
		_nwname `netname', newdirected(true)
		di "{txt}(the matrix of {res}`netname'{txt} is no longer symmetric; {res}`netname'{txt} is now directed)"
	}
	// valued flag: set it only when the matrix really holds values outside
	// 0/1 (__valued, from check_valued above). It used to test r(valued)
	// AFTER the _nwname call above, which then held the network's own flag
	// "false": every undirected network that went through the symmetry
	// correction was marked valued although it was 0/1.
	if ("`valued'" == "false" & `__valued' == 1){
		_nwname `netname', newvalued(true)
	}
	nwsync `netname'
	_nwdetemporal `netname'
	return scalar symmetric = `__symmetric'
	return scalar valued = `__valued'

end

