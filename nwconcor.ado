
capture program drop nwconcor
program nwconcor
	// r(varnames) describe the variables this call created
	_nwnodemark __nwtop
	capture noisily _nwconcor_main `0'
	_nwnodestats `=_rc' "`__nwtop'" nostats
end

capture program drop _nwconcor_main
program _nwconcor_main, rclass
	version 12
	syntax [anything(name=netname)][, GENerate(string) replace SPLITs(int 1) measure(string) maxiter(int 25) silent force]
	set more off

	if `splits' < 1 {
		di "{err}splits() must be a positive integer."
		exit 198
	}
	if `maxiter' < 1 {
		di "{err}maxiter() must be a positive integer."
		exit 198
	}

	_nwsyntax `netname', max(9999)

	if `networks' > 1 {
		local k = 1
	}

	local __mnq = cond(c(noisily) == 0 | "`silent'" != "", "quiet", "")
	qui foreach netname_temp in `netname' {
		_nwsyntax `netname_temp'
		noisily _nwmissnote `netname_temp', `__mnq' other
		noi _nw2guard `netname_temp', cmd(nwconcor)

		local netmeasure "`measure'"
		if "`netmeasure'" == "" {
			if "`valued'" == "true" {
				local netmeasure "valued"
			}
			else {
				local netmeasure "binary"
			}
		}
		_opts_oneof "binary valued" "measure" "`netmeasure'" 6556

		if "`generate'" == "" {
			noi di "{err}option {bf:generate()} required."
			exit 198
		}
		local netgenerate "`generate'"

		// Checks the exact suffixed name this iteration is about to
		// create, not the bare stem - Stata's own variable-name
		// abbreviation would otherwise let `confirm variable _concor'
		// match an already-existing `_concor1' on a later netlist
		// iteration (there being no other variable starting "_concor"
		// to make it ambiguous), falsely blocking that iteration even
		// though its own target name is still free.
		capture confirm variable `netgenerate'`k', exact
		if _rc == 0 & "`replace'" == "" {
			noi di "{err}Variable {bf:`netgenerate'`k'} already exists; specify {bf:replace}"
			exit 110
		}

		local val = ("`netmeasure'" == "valued")

		// BUGFIX: `gen netgenerate = .' used to run here, BEFORE the
		// calculate_concor() call below that can fail (e.g. the isolates
		// check inside it) - so a failure left a stale, all-missing
		// output variable behind, which then falsely tripped the
		// "already exists; specify replace" collision guard above on any
		// retry, masking the real, original error entirely (exactly what
		// the alpha audit's own repro hit: the doc's own second example
		// line reported a misleading "already exists" error instead of
		// the real isolates problem the first line had already failed
		// on). `capture drop' (clearing out only a genuinely stale
		// variable from an unrelated earlier call) is still safe to run
		// here unconditionally - it does not itself create anything -
		// but the actual `gen' is deferred until after calculate_concor()
		// has succeeded, so a failed call never leaves anything behind to
		// block a retry. (`capture drop' is deliberately kept in its
		// original position, before the calculate_concor() call below,
		// rather than after it: _rc is not reset by ordinary successful
		// commands in Stata, only by another capture or a genuine error -
		// so moving it after would leave the harmless "variable not
		// found" 111 from this drop as the last thing to touch _rc even
		// on a fully successful call, corrupting _rc for any caller.)
		capture confirm new variable `netgenerate'`k'
		if _rc capture drop `netgenerate'`k'

		// every iteration correlates the dense n x n matrix with itself (O(n^3)): 3,000 nodes take about a
		// minute, 5,000 nodes more than 4 minutes, 10,000 nodes more than 30 minutes and 4 GB
		if `nodes' > 6000 & "`force'" == "" {
			noi di "{err}{p 0 0 2}nwconcor correlates the dense `nodes' x `nodes' matrix in every iteration: about `=round(57*(`nodes'/3000)^3/60)' minutes and `=round(`nodes'^2*8*5/1e9, .1)' GB. It is refused above 6,000 nodes; option {bf:force} runs it anyway.{p_end}"
			exit 484
		}

		mata: st_rclear()
		qui if _N < `nodes' {
			set obs `nodes'
		}
		// align row i of the data set with node i of this network before the
		// positional st_store() below (a data set that was sorted or reordered, or
		// synced to another network such as a two-mode projection, would otherwise
		// receive the values on the wrong rows)
		_nwsyncrows `netname_temp'
		mata: st_rclear()
		_nwsyntax `netname_temp'

		tempname __nw_concor
		// CONCOR correlates the full node-by-node matrix in every iteration: O(n^3) per iteration
		// (measured in Stata/BE: 1,000 nodes 4 s, 5,000 nodes more than 3 minutes)
		if "`silent'" == "" & `nodes' > 2000 {
			di "{txt}{p 0 0 2}(note: nwconcor works on the dense `nodes' x `nodes' matrix and takes minutes above about 3,000 nodes){p_end}"
		}
		capture noisily mata: `__nw_concor' = `netobj'->calculate_concor(`splits', `val', `maxiter')
		if _rc != 0 {
			exit _rc
		}
		gen `netgenerate'`k' = .
		mata: st_store((1::`nodes'),"`netgenerate'`k'", `__nw_concor')
		mata: mata drop `__nw_concor'

		tempname __t1 __t2 __t3 __t4
		qui tab `netgenerate'`k', matrow(`__t1') matcell(`__t2')

		mata: __nwconcor_block_id = st_matrix("`__t1'")
		mata: __nwconcor_block_number = rows(__nwconcor_block_id)
		mata: __nwconcor_block_size = st_matrix("`__t2'")
		mata: __nwconcor_block_share = __nwconcor_block_size :/ (sum(__nwconcor_block_size))
		mata: __nwconcor_block_sizeid = J(__nwconcor_block_number, 3, 0)
		mata: __nwconcor_block_sizeid[.,1] = __nwconcor_block_size
		mata: __nwconcor_block_sizeid[.,2] = __nwconcor_block_id
		mata: __nwconcor_block_sizeid[.,3] = __nwconcor_block_share
		// ties in size: ascending id (a sort on the size alone orders equal sizes by the state of the random-number generator)
		mata: __nwconcor_block_sizeid = sort(__nwconcor_block_sizeid, (-1, 2))
		mata: st_numscalar("`__t3'", __nwconcor_block_number)
		mata: st_matrix("`__t4'", __nwconcor_block_sizeid)

		matrix colnames `__t4' = size blockid share

		return scalar blocks = `__t3'
		local lblocks = `__t3'

		local rowlabs ""
		forvalues i = 1/`=scalar(`__t3')'{
			local rowlabs "`rowlabs' block`i'"
		}
		matrix rownames `__t4' = `rowlabs'
		return matrix block_sizeid = `__t4'
		mata: mata drop __nwconcor_block_number __nwconcor_block_share __nwconcor_block_id __nwconcor_block_size __nwconcor_block_sizeid

		if "`silent'" == "" {
			noi di "{hline 40}"
			noi di "{txt}  Network name: {res}`netname_temp'"
			noi di "{txt}  Splits: {res}`splits'{txt}   Blocks found: {res}`lblocks'"
			noi tab `netgenerate'`k'
			noi di " "
		}
		local k = `=`k' + 1'
	}
	capture mata: mata drop __nwconcor_*
	capture confirm number 0
end
