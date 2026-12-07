*! nwfromego: one network of egocentric survey data (ego, alter and alter-alter tables)
capture program drop nwfromego
program nwfromego, rclass
	version 16
	syntax varlist(min=2 max=2) [, AAties(string asis) AAFrom(string) AATo(string) AAValue(string) ///
		EGos(string asis) INCludeego EGOTie(real 1) DIRected NAme(string) NWclear]
	set more off

	// the data in memory are the alters: one row per named alter, with the id of the ego and the id of the alter
	// (within the ego); aaties() and egos() are a frame or a .dta file
	gettoken egoid alterid : varlist
	local alterid = trim("`alterid'")
	if "`name'" == "" local name "egonet"
	if `"`aaties'"' != "" & ("`aafrom'" == "" | "`aato'" == "") {
		di "{err}option {bf:aaties()} needs the options {bf:aafrom()} and {bf:aato()}: the variables of the alter-alter data that hold the ids of the two alters."
		exit 198
	}
	if `"`aaties'"' == "" & ("`aafrom'" != "" | "`aato'" != "" | "`aavalue'" != "") {
		di "{err}options {bf:aafrom()}, {bf:aato()} and {bf:aavalue()} need the option {bf:aaties()}."
		exit 198
	}
	if "`aafrom'" != "" & "`aafrom'" == "`aato'" {
		di "{err}options {bf:aafrom()} and {bf:aato()} name the same variable."
		exit 198
	}
	if `"`egos'"' != "" & "`includeego'" == "" {
		di "{err}option {bf:egos()} needs the option {bf:includeego}: the ego data are the data of the ego nodes."
		exit 198
	}
	if "`includeego'" == "" & `egotie' != 1 {
		di "{err}option {bf:egotie()} needs the option {bf:includeego}."
		exit 198
	}
	if `egotie' <= 0 | `egotie' >= . {
		di "{err}option {bf:egotie()} must be a number above 0."
		exit 198
	}
	capture confirm new variable _isego
	if _rc & "`includeego'" != "" {
		di "{err}variable {bf:_isego} already exists; {cmd:nwfromego} creates it."
		exit 110
	}
	capture confirm variable `egoid'
	if _rc {
		di "{err}variable {bf:`egoid'} not found."
		exit 111
	}
	capture confirm variable `alterid'
	if _rc {
		di "{err}variable {bf:`alterid'} not found."
		exit 111
	}
	if _N == 0 {
		di "{err}no observations: the alter data are the data in memory."
		exit 2000
	}

	// existing networks are only replaced with nwclear (the data in memory are replaced in every case)
	qui nwset
	if "`nwclear'" == "" & ("`r(networks)'" == "" | real("`r(networks)'") > 0) {
		di "{err}No; data in memory would be lost. Specify option {bf:nwclear}."
		exit 999
	}
	_nwreservedname `"`name'"'

	// the data in memory come back when the command stops with an error
	preserve

	// the three sources as files
	tempfile fAlt fEgo fAa fNodes fMap
	local nmiss 0
	if `"`aaties'"' != "" _nwfromego_src `"`aaties'"' `"`fAa'"'
	if `"`egos'"' != "" _nwfromego_src `"`egos'"' `"`fEgo'"'

	// ---- the alters
	capture confirm string variable `egoid'
	local egostr = (_rc == 0)
	capture confirm string variable `alterid'
	local altstr = (_rc == 0)
	qui count if missing(`egoid') | missing(`alterid')
	if r(N) > 0 {
		di "{err}`r(N)' alters have a missing value of {bf:`egoid'} or {bf:`alterid'}."
		exit 459
	}
	capture isid `egoid' `alterid'
	if _rc {
		di "{err}{bf:`egoid'} and {bf:`alterid'} do not identify the alters: an alter id occurs twice within an ego."
		exit 459
	}
	local nalters = _N
	qui save `"`fAlt'"', replace

	// ---- the nodes: ego rows (with the ego data) first within each ego, then the alters
	if "`includeego'" != "" {
		if `"`egos'"' != "" {
			qui use `"`fEgo'"', clear
			capture confirm variable `egoid'
			if _rc {
				di "{err}variable {bf:`egoid'} not found in the ego data."
				exit 111
			}
			capture confirm string variable `egoid'
			if (_rc == 0) != `egostr' {
				di "{err}{bf:`egoid'} is a string in one of the ego and alter data and a number in the other."
				exit 109
			}
			qui count if missing(`egoid')
			if r(N) > 0 {
				di "{err}`r(N)' egos have a missing value of {bf:`egoid'}."
				exit 459
			}
			capture isid `egoid'
			if _rc {
				di "{err}{bf:`egoid'} does not identify the egos: an ego occurs twice in the ego data."
				exit 459
			}
			capture confirm variable `alterid'
			if !_rc {
				di "{err}the ego data have a variable {bf:`alterid'}, the name of the alter id; rename it."
				exit 110
			}
		}
		else {
			qui use `"`fAlt'"', clear
			keep `egoid'
			qui duplicates drop
		}
		qui gen byte _isego = 1
		qui save `"`fEgo'"', replace
		qui use `"`fAlt'"', clear
		qui gen byte _isego = 0
		capture append using `"`fEgo'"'
		if _rc {
			di "{err}a variable of the ego data has another type than the variable of the same name in the alter data (a string and a number); rename or drop it in one of them."
			exit 109
		}
		qui bysort `egoid' (_isego): gen byte __hasego = (_isego[_N] == 1)
		qui count if !__hasego
		if r(N) > 0 {
			di "{err}`r(N)' alters belong to egos that are not in the ego data."
			exit 459
		}
		drop __hasego
		qui gsort `egoid' -_isego `alterid'
	}
	else {
		qui use `"`fAlt'"', clear
		qui gen byte _isego = 0
		sort `egoid' `alterid'
	}
	qui gen long __node = _n
	qui count
	local nodes = r(N)
	qui keep __node `egoid' `alterid' _isego
	// node number of the ego of each node
	qui bysort `egoid' (__node): gen long __egonode = __node[1]
	qui save `"`fMap'"', replace

	mata: __nwfg_ea = .
	if "`includeego'" != "" {
		mata: __nwfg_ea = select(st_data(., ("__egonode", "__node", "_isego")), st_data(., "_isego") :== 0)[., (1, 2)]
		mata: __nwfg_ea = __nwfg_ea, J(rows(__nwfg_ea), 1, `egotie')
	}
	else {
		mata: __nwfg_ea = J(0, 3, .)
	}
	local naa = 0
	local nsame = 0
	mata: __nwfg_aa = J(0, 3, .)

	// ---- the alter-alter ties
	if `"`aaties'"' != "" {
		qui use `"`fAa'"', clear
		foreach v in `egoid' `aafrom' `aato' {
			capture confirm variable `v'
			if _rc {
				di "{err}variable {bf:`v'} not found in the alter-alter data."
				exit 111
			}
		}
		if "`aavalue'" != "" {
			capture confirm numeric variable `aavalue'
			if _rc {
				di "{err}variable {bf:`aavalue'} of the alter-alter data not found or not numeric."
				exit 111
			}
		}
		capture confirm string variable `egoid'
		if (_rc == 0) != `egostr' {
			di "{err}{bf:`egoid'} is a string in one of the alter and alter-alter data and a number in the other."
			exit 109
		}
		foreach v in `aafrom' `aato' {
			capture confirm string variable `v'
			if (_rc == 0) != `altstr' {
				di "{err}{bf:`v'} of the alter-alter data and {bf:`alterid'} of the alter data are not both strings or both numbers."
				exit 109
			}
		}
		if "`aavalue'" != "" {
			qui gen double __val = `aavalue'
		}
		else {
			qui gen double __val = 1
		}
		qui keep `egoid' `aafrom' `aato' __val
		qui gen long __row = _n
		qui count if missing(`egoid') | missing(`aafrom') | missing(`aato')
		if r(N) > 0 {
			di "{err}`r(N)' alter-alter ties have a missing ego id or alter id."
			exit 459
		}
		qui count if missing(__val)
		local nmiss = r(N)
		qui drop if missing(__val)
		qui rename `aafrom' __k1
		qui rename `aato' __k2
		qui gen `alterid' = __k1
		tempvar m1
		qui merge m:1 `egoid' `alterid' using `"`fMap'"', keepusing(__node) generate(`m1')
		qui count if `m1' == 1
		if r(N) > 0 {
			di "{err}`r(N)' alter-alter ties name an alter that is not in the alter data of the ego."
			exit 459
		}
		qui keep if `m1' == 3
		qui rename __node __n1
		drop `m1' `alterid'
		qui gen `alterid' = __k2
		qui merge m:1 `egoid' `alterid' using `"`fMap'"', keepusing(__node) generate(`m1')
		qui count if `m1' == 1
		if r(N) > 0 {
			di "{err}`r(N)' alter-alter ties name an alter that is not in the alter data of the ego."
			exit 459
		}
		qui keep if `m1' == 3
		qui rename __node __n2
		qui drop if __n1 == __n2
		if "`directed'" == "" {
			qui gen long __lo = min(__n1, __n2)
			qui gen long __hi = max(__n1, __n2)
			qui bysort __lo __hi (__row): keep if _n == _N
			qui replace __n1 = __lo
			qui replace __n2 = __hi
		}
		else {
			qui bysort __n1 __n2 (__row): keep if _n == _N
		}
		// a tie with the value 0 is no tie (the last row of a pair counted first: a later 0 removes an earlier value)
		qui drop if __val == 0
		local naa = _N
		mata: __nwfg_aa = st_data(., ("__n1", "__n2", "__val"))
	}

	// ---- the data: one row per node
	qui use `"`fAlt'"', clear
	qui gen byte _isego = 0
	if "`includeego'" != "" {
		capture append using `"`fEgo'"'
		if _rc {
			di "{err}a variable of the ego data has another type than the variable of the same name in the alter data (a string and a number); rename or drop it in one of them."
			exit 109
		}
		qui gsort `egoid' -_isego `alterid'
	}
	else {
		qui drop _isego
		sort `egoid' `alterid'
	}
	qui gen str244 __nm = ""
	capture confirm string variable `egoid'
	if _rc {
		qui tostring `egoid', gen(__eid) format(%18.0g) force
	}
	else {
		qui gen strL __eid = `egoid'
	}
	capture confirm string variable `alterid'
	if _rc {
		qui tostring `alterid', gen(__aid) format(%18.0g) force
	}
	else {
		qui gen strL __aid = `alterid'
	}
	qui replace __eid = ustrregexra(__eid, "[^A-Za-z0-9_.]", "_")
	qui replace __aid = ustrregexra(__aid, "[^A-Za-z0-9_.]", "_")
	if "`includeego'" != "" {
		qui replace __nm = "ego" + __eid if _isego == 1
		qui replace __nm = "e" + __eid + "_a" + __aid if _isego == 0
	}
	else {
		qui replace __nm = "e" + __eid + "_a" + __aid
	}
	qui drop __eid __aid
	// nodes of different egos with the same name are told apart by their number
	// (the nodes of such a name get the number of the row in the group after the name; if that does not make them different, every node is named n#)
	capture isid __nm
	if _rc {
		qui gen long __ord = _n
		qui bysort __nm (__ord): replace __nm = __nm + "_" + string(_n) if _N > 1
		qui sort __ord
		qui drop __ord
		capture isid __nm
		if _rc qui replace __nm = "n" + string(_n)
	}
	mata: __nwfg_names = st_sdata(., "__nm")'
	qui drop __nm
	qui count
	if r(N) != `nodes' {
		di "{err}internal error: the number of nodes differs."
		exit 498
	}
	qui save `"`fNodes'"', replace

	// ---- replace the data and the networks
	restore, not
	if "`nwclear'" != "" {
		nwclear
	}
	else {
		qui clear
	}
	qui use `"`fNodes'"', clear
	mata: __nwfg_T = __nwfg_ea \ __nwfg_aa
	if "`directed'" == "" {
		mata: __nwfg_T = __nwfg_T \ __nwfg_T[., (2, 1, 3)]
	}
	qui _nwsetsparse, triplets(__nwfg_T) nodes(`nodes') name(`name') nodenames(__nwfg_names) `=cond("`directed'" == "", "undirected", "")'
	capture mata: mata drop __nwfg_ea __nwfg_aa __nwfg_T __nwfg_names
	qui nwcurrent `name'

	if "`includeego'" != "" {
		qui count if _isego == 1
		local negos = r(N)
	}
	else {
		qui egen long __ng = group(`egoid')
		qui summ __ng, meanonly
		local negos = r(max)
		drop __ng
	}
	local nties = `naa' + cond("`includeego'" != "", `nalters', 0)
	di as txt "{p 0 0 2}Network {bf:`name'}: `nodes' nodes (`negos' egos, `nalters' alters" ///
		cond("`includeego'" != "", ", the ego nodes included", "") ///
		"), `nties' " cond("`directed'" == "", "undirected", "directed") " ties, `naa' of them between alters.{p_end}"
	if "`includeego'" != "" {
		di as txt "{p 0 0 2}Variable {bf:_isego} is 1 on the rows of the egos; the results for the egos are on these rows.{p_end}"
	}
	if `nmiss' > 0 {
		di as txt "{p 0 0 2}(note: `nmiss' alter-alter ties without a value were left out)"
	}
	return scalar nodes = `nodes'
	return scalar egos = `negos'
	return scalar alters = `nalters'
	return scalar aaties = `naa'
	return local network "`name'"
end

capture program drop _nwfromego_src
program _nwfromego_src
	// the data of a frame or of a .dta file saved to a temporary file
	args src save
	gettoken src : src
	mata: st_local("__isframe", strofreal(st_frameexists(st_local("src"))))
	if "`__isframe'" == "1" {
		frame `src': qui save `"`save'"', replace
		exit
	}
	local f `"`src'"'
	capture confirm file `"`f'"'
	if _rc & !regexm(`"`f'"', "\.dta$") local f `"`f'.dta"'
	capture confirm file `"`f'"'
	if _rc {
		di "{err}{p 0 0 2}`src' is neither a frame nor a file of Stata data.{p_end}"
		exit 601
	}
	qui copy `"`f'"' `"`save'"', replace
end
