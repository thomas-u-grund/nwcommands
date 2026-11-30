capture program drop nwrecode
program nwrecode
	version 9
	syntax anything(name=arg) [, into(string) generate(string) prefix(string) name(string) replace *]

	if "`arg'" == "" {
		exit
	}
	
	if "`into'" != "" {
		local generate "`into'"
	}
	_nwnameopt, name(`name') generate(`generate') replace(`replace')
	// without name(), the network is changed in place: replace is accepted and has nothing to overwrite
	if !`__byname' & "`prefix'" == "" local replace ""
	
	local ruleStart = strpos("`arg'", "(")
	local netname = substr("`arg'",1, `=`ruleStart'-1')
	local rules = substr("`arg'",`ruleStart',.)

	// was "_nwsyntax_other `netname', max(9999)" - _nwsyntax_other is
	// incompatible with the modern network storage architecture (it
	// references a legacy nw_mata<id> Mata global that no longer
	// exists - the same bug already found and fixed in nwcloseness
	// this session). _nwsyntax's own other() option gives the exact
	// same othernetname/othernodes/otherid/otherdirected naming
	// convention _nwsyntax_other used, so it's a direct drop-in.
	_nwsyntax `netname', max(9999) other(other)
	if `__byname' {
		// a name() may repeat its own source (a change in place, with replace) but no other network of the list
		local __k = 0
		foreach one of local generate {
			local ++__k
			local __at : list posof "`one'" in othernetname
			if `__at' > 0 & `__at' != `__k' {
				di "{err}{p 0 0 2}{bf:name()} cannot give a result the name of another network that is being recoded ({bf:`one'}).{p_end}"
				exit 198
			}
		}
	}

	// the names made with prefix() are checked for the whole list before anything is changed
	if "`prefix'" != "" {
		foreach one of local othernetname {
			local __pt "`prefix'`one'"
			if `: list __pt in othernetname' {
				di "{err}{p 0 0 2}{bf:prefix()} gives a result the name of a network that is being recoded ({bf:`__pt'}).{p_end}"
				exit 198
			}
			if "`replace'" == "" {
				quietly nwvalidate `__pt'
				if "`r(exists)'" == "true" {
					di "{err}{p 0 0 2}Network {bf:`__pt'} already exists. Specify option {bf:replace} to overwrite it, or choose another name.{p_end}"
					exit 483
				}
			}
		}
	}

	preserve
	tokenize `generate'
	local i = 1
	foreach onenet in `othernetname' {
		// was "_nwsyntax `onenet'" - the deprecated _nwsyntax wrapper
		// never re-exports `directed' at all (only netobj/id/netname/
		// networks), so this local was always empty; _nwsyntax
		// exports it directly.
		_nwsyntax `onenet'
		local onedirected `directed'

		// The recode is applied to the DISTINCT tie values (with the number
		// of dyads holding each, zeros included), not to a listing of all
		// N x N dyads: Stata's own recode on a small dataset, so every rule
		// form recode knows works, and then the stored ties take the new
		// values.  O(ties).
		drop _all
		mata: `netobj'->value_counts_to_vars(0, "`onenet'", "__nwrec_fq", 0)
		qui gen double __nwrec_old = `onenet'
		if `"`options'"' == "" {
			qui recode `onenet' `rules'
		}
		else {
			qui recode `onenet' `rules', `options'
		}
		mata: st_local("__fast", strofreal(nw_recode_fastok(st_data(., "__nwrec_old"), st_data(., "`onenet'"))))
		mata: st_local("__nchg", strofreal(sum(st_data(., "__nwrec_fq") :* (st_data(., "`onenet'") :!= st_data(., "__nwrec_old"))), "%18.0g"))
		di "{txt}(" string(`__nchg', "%18.0gc") " changes made to `onenet')"

		// a snapshot or interval network holds a value per time: when the rules change one of these, the times no longer
		// describe the ties, even if no tie of the network itself changes
		_nwsyntax `onenet'
		if `__nchg' == 0 & "`istemporal'" == "true" & inlist("`temporaltype'", "snapshot", "interval") {
			_nwtemporal stash `onenet'
			mata: st_local("__ntv", strofreal(sum(__nwt_v :< .) ? rows(__nwt_v) : 0))
			if `__ntv' > 0 {
				tempfile __nwrec_keep
				qui save "`__nwrec_keep'"
				drop _all
				qui set obs `__ntv'
				qui gen double `onenet' = .
				mata: st_store(., "`onenet'", __nwt_v)
				qui gen double __nwrec_told = `onenet'
				if `"`options'"' == "" {
					qui recode `onenet' `rules'
				}
				else {
					qui recode `onenet' `rules', `options'
				}
				qui count if `onenet' != __nwrec_told
				local __nchgt = r(N)
				qui use "`__nwrec_keep'", clear
			}
			else local __nchgt 0
			_nwtemporal drop
		}
		else local __nchgt 0

		if `__fast' {
			// every target: the network itself, or a copy of it
			local targets ""
			local inplace = ("`generate'" == "" & "`prefix'" == "")
			if "`prefix'" != "" {
				local prefixtarget "`prefix'`onenet'"
				if "`replace'" != "" {
					_nwdropexact `prefixtarget'
				}
				nwduplicate `onenet', name(`prefixtarget')
				local targets "`targets' `prefixtarget'"
			}
			if "`generate'" != "" {
				if "``i''" != "" & !("`replace'" != "" & "``i''" == "`onenet'") {
					if "`replace'" != "" {
						_nwdropexact ``i''
					}
					local gentarget "``i''"
					nwduplicate `onenet', name(`gentarget')
					local targets "`targets' `gentarget'"
				}
				else {
					local inplace 1
				}
			}
			foreach tg in `targets' {
				_nwsyntax `tg'
				mata: st_numscalar("__nwrec_sym", `netobj'->recode_weights(st_data(., "__nwrec_old"), st_data(., "`onenet'")))
				mata: `netobj'->set_directed(1 - st_numscalar("__nwrec_sym"))
			}
			if `inplace' {
				_nwsyntax `onenet'
				mata: st_numscalar("__nwrec_sym", `netobj'->recode_weights(st_data(., "__nwrec_old"), st_data(., "`onenet'")))
				nwname `onenet', newdirected(`onedirected')
				if `__nchg' > 0 | `__nchgt' > 0 _nwdetemporal `onenet'
			}
			if `__nchg' > 0 | `__nchgt' > 0 {
				foreach tg in `targets' {
					_nwdetemporal `tg'
				}
			}
			capture scalar drop __nwrec_sym
		}
		else {
			// a rule that gives the empty dyads a value, or turns ties into
			// missing values: the whole matrix is recoded
			mata: __nwrec_o = st_data(., "__nwrec_old")
			mata: __nwrec_n = st_data(., "`onenet'")
			_nwrecode_dense `onenet', rules(`"`rules'"') generate("`generate'") prefix("`prefix'") gi(`i') onedirected(`onedirected') `replace'
			capture mata: mata drop __nwrec_o __nwrec_n
		}
		local i = `i' + 1
	}
	restore
end


// The general case of nwrecode: the matrix itself is recoded cell by cell
// (the distinct-value map __nwrec_o -> __nwrec_n is in Mata).
capture program drop _nwrecode_dense
program _nwrecode_dense
	syntax anything(name=onenet), rules(string) [generate(string) prefix(string) gi(integer 1) onedirected(string) replace]

	tokenize `generate'
	_nwsyntax `onenet'
	mata: __nwrec_M = nw_recode_matrix(`netobj'->get_matrix_copy(), __nwrec_o, __nwrec_n)
	if "`generate'" == "" & "`prefix'" == "" {
		nwreplacemat `onenet', newmat(__nwrec_M)
	}
	else {
		if "`prefix'" != "" {
			local prefixtarget "`prefix'`onenet'"
			if "`replace'" != "" {
				_nwdropexact `prefixtarget'
			}
			nwduplicate `onenet', name(`prefixtarget')
			nwreplacemat `prefixtarget', newmat(__nwrec_M)
		}
		if "`generate'" != "" {
			if "``gi''" != "" & !("`replace'" != "" & "``gi''" == "`onenet'") {
				if "`replace'" != "" {
					_nwdropexact ``gi''
				}
				local gentarget "``gi''"
				nwduplicate `onenet', name(`gentarget')
				nwreplacemat `gentarget', newmat(__nwrec_M)
			}
			else {
				nwreplacemat `onenet', newmat(__nwrec_M)
			}
		}
	}
	mata: mata drop __nwrec_M
	nwname `onenet', newdirected(`onedirected')
end

*! v1.5.0 __ 17 Sep 2015 __ 13:09:53
*! v1.5.1 __ 17 Sep 2015 __ 14:54:23
