*! Date        : 15oct2015
*! Version     : 2.0
*! Author      : Thomas Grund, RWTH Aachen University
*! Email	   : thomas.u.grund@gmail.com

capture program drop nwunab
program nwunab, rclass
	syntax anything, [ min(passthru) max(passthru)]
	gettoken macro_name _temp : anything, parse(":")
	local _temp : subinstr local _temp ":" ""
	local _tempcount : word count `_temp'
	local netlist `_temp'
	
	unw_defs
	// with no network in memory the code below stopped with a Mata error (type mismatch)
	local __nwu_all ""
	capture mata: st_local("__nwu_all", `nws'.get_names())
	if _rc | `"`__nwu_all'"' == "" {
		di as err "{p 0 0 2}No network found. Declare or load one first (see {help nwset}, {help nwuse}).{p_end}"
		exit `errNWsNotFound'
	}
	// Fast path: when every word is the exact name of a registered
	// network (no wildcard, range or abbreviation), unab would return
	// the words unchanged; the dataset round trip below costs O(number
	// of stored networks) per call, which made creating k networks
	// quadratic. Anything else (and any max()/min() violation) takes
	// the unab route, which also produces the error messages.
	if `_tempcount' > 0 {
		capture mata: st_local("__nwu_all", `nws'.get_names())
		if _rc == 0 & `"`__nwu_all'"' != "" {
			local __nwu_fast 1
			foreach w of local _temp {
				if strpos("`w'", "*") | strpos("`w'", "?") | strpos("`w'", "~") | strpos("`w'", "-") | strpos("`w'", "$") {
					local __nwu_fast 0
				}
			}
			if `__nwu_fast' {
				local __nwu_fast : list _temp in __nwu_all
			}
			if `__nwu_fast' {
				local __nwu_mx = 1e9
				local __nwu_mn = 1
				if "`max'" != "" & "`max'" != "max(.)" {
					local __nwu_mx = real(subinstr(subinstr("`max'", "max(", "", 1), ")", "", 1))
				}
				if "`min'" != "" {
					local __nwu_mn = real(subinstr(subinstr("`min'", "min(", "", 1), ")", "", 1))
				}
				if `_tempcount' <= `__nwu_mx' & `_tempcount' >= `__nwu_mn' {
					local __nwu_out : list clean _temp
					return local networks `_tempcount'
					return local netlist "`__nwu_out'"
					c_local `macro_name' "`__nwu_out'"
					exit
				}
			}
		}
	}

	// a word that no stored network name equals or begins with is not found: say so without the dataset of names
	// (nwf_unab_miss() in unw_core.do names the first such word when every word before it is an exact network name)
	capture mata: st_local("__nwu_miss", nwf_unab_miss(st_local("_temp")))
	if _rc == 0 & `"`__nwu_miss'"' != "" {
		di as err "Network {bf:`__nwu_miss'} not found"
		exit `errNWsNotFound'
	}

	preserve
	drop _all
	mata: st_global("r(names)", `nws'.get_names())
	foreach n in `r(names)' {
		noi gen `n' = .
	}
	// BUGFIX: `passthru' defaults an unspecified max() to the literal
	// text "max(.)" rather than leaving it empty, which `unab' itself
	// would reject/misinterpret as a real max() value of "." - normalize
	// back to "no max given" before forwarding to `unab' (ported from
	// nw_unab.ado, which already had this fix - see LEGACY_FILES.md).
	if "`max'" == "max(.)" {
		local max ""
	}
	// unab speaks of variables: say which network is not there, and count networks
	foreach w of local netlist {
		capture unab __nwu_one : `w'
		if _rc == 111 {
			di as err "Network {bf:`w'} not found"
			exit `errNWsNotFound'
		}
	}
	capture unab unabnets : `netlist', `max' `min'
	if _rc == 102 | _rc == 103 {
		local __nwu_rc = _rc
		di as err "too " cond(`__nwu_rc' == 102, "few", "many") " networks specified"
		exit `__nwu_rc'
	}
	if _rc unab unabnets : `netlist', `max' `min'
	// BUGFIX: was `word count "`unablist'"' - `unablist' is never
	// populated by anything in this program (a typo for `unabnets',
	// the local `unab' actually fills), so the quoted expression always
	// expanded to the two-character literal string `""' regardless of
	// how many networks matched - which `word count' itself counts as
	// exactly one word, making r(networks) always 1 no matter how many
	// networks were actually found (confirmed directly).
	local numnets : word count `unabnets'
	return local networks `numnets'
	return local netlist "`unabnets'" 
	c_local `macro_name' "`unabnets'"
	restore
end
