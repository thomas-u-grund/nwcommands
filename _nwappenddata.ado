*! version 1.0.0  30nov2026 author: Thomas Grund
*! the one rule of option nwappend for the data in memory, used by nwuse, nwimport and nwnetworkdata
// _nwappenddata, existing(file): the data in memory are those of the networks just loaded; file existing() holds
// the data that were in memory before. The result, in memory, holds both.
// Adds the data just loaded from a file (in memory) to the data that were in
// memory before (file existing()). No observation and no variable of either
// is lost: observations are matched by node name, those without a match are
// added, and where both have a value the one that was in memory stays.
capture program drop _nwappenddata
program _nwappenddata
	syntax , existing(string asis)
	unw_defs
	local existing `existing'
	tempfile incoming keyed extra

	// the variables of the data from the file
	capture drop `nw_included'
	unab __nwu_inc : _all
	local __nwu_instr ""
	foreach v of local __nwu_inc {
		capture confirm string variable `v', exact
		if _rc == 0 local __nwu_instr "`__nwu_instr' `v'"
	}
	qui save `"`incoming'"', replace

	qui use `"`existing'"', clear
	capture confirm variable `nw_nodename', exact
	if _rc qui gen str1 `nw_nodename' = ""
	capture confirm string variable `nw_nodename', exact
	if _rc {
		di "{err}variable {bf:`nw_nodename'} in memory is not a string variable; nothing was appended"
		exit 106
	}
	// variables in both: a copy of a network made by nwload gives way to the
	// variable from the file; a string and a numeric variable cannot be one
	// column, so the one from the file gets another name
	local __nwu_common ""
	local __nwu_renames ""
	foreach v of local __nwu_inc {
		if "`v'" == "`nw_nodename'" continue
		capture confirm variable `v', exact
		if _rc continue
		local __nwu_mark : char `v'[nwload]
		if "`__nwu_mark'" != "" {
			drop `v'
			continue
		}
		capture confirm string variable `v', exact
		local s1 = (_rc == 0)
		local s2 : list v in __nwu_instr
		if `s1' == `s2' local __nwu_common "`__nwu_common' `v'"
		else local __nwu_renames "`__nwu_renames' `v'"
	}
	unab __nwu_mem : _all
	tempvar order iorder first
	qui gen long `order' = _n
	qui save `"`existing'"', replace

	qui use `"`incoming'"', clear
	local __nwu_taken : list __nwu_mem | __nwu_inc
	foreach v of local __nwu_renames {
		local j = 2
		local nv = substr("`v'", 1, 29) + "_`j'"
		while `: list nv in __nwu_taken' {
			local ++j
			local nv = substr("`v'", 1, 29) + "_`j'"
		}
		rename `v' `nv'
		local __nwu_taken "`__nwu_taken' `nv'"
		di "{txt}{p 0 0 2}(note: variable {res:`v'} is a string variable in one of the two datasets and numeric in the other; the one from the file is called {res:`nv'}){p_end}"
	}
	qui gen long `iorder' = _n
	// one observation per node name is matched with the data in memory; any
	// other observation is added as it is
	qui bysort `nw_nodename' (`iorder'): gen byte `first' = (_n == 1 & `nw_nodename' != "")
	preserve
	qui keep if !`first'
	drop `first'
	sort `iorder'
	local __nwu_nextra = _N
	qui save `"`extra'"', replace emptyok
	restore
	qui keep if `first'
	drop `first'
	local __nwu_i = 0
	foreach v of local __nwu_common {
		local ++__nwu_i
		tempvar t`__nwu_i'
		rename `v' `t`__nwu_i''
	}
	qui save `"`keyed'"', replace emptyok

	qui use `"`existing'"', clear
	tempvar match
	qui merge m:1 `nw_nodename' using `"`keyed'"', generate(`match')
	local __nwu_i = 0
	local __nwu_conflict ""
	foreach v of local __nwu_common {
		local ++__nwu_i
		local t `t`__nwu_i''
		if "`v'" != "`nw_mode'" {
			capture confirm string variable `v', exact
			if _rc == 0 qui count if `match' == 3 & !missing(`v') & !missing(`t') & `v' != `t'
			else qui count if `match' == 3 & !missing(`v') & !missing(`t') & float(`v') != float(`t')
			if r(N) > 0 local __nwu_conflict "`__nwu_conflict' `v'"
		}
		qui replace `v' = `t' if missing(`v')
		drop `t'
	}
	drop `match'
	sort `order' `iorder'
	if `__nwu_nextra' > 0 qui append using `"`extra'"'
	drop `order' `iorder'
	if "`__nwu_conflict'" != "" {
		di "{txt}{p 0 0 2}(note: for some nodes the file has other values than the data in memory; the values in memory were kept, in:{res:`__nwu_conflict'}){p_end}"
	}
end
