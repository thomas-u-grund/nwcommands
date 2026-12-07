*! version 3.47.0  06dec2026  nwupdate: what has been released since the installed version, one short line per release
capture program drop nwupdate
program define nwupdate, rclass
	version 14
	syntax [, Package(string) ALL FROM(string) INSTall]
	local pkgs "nwcommands nwsaom nwergm nwdynam nwrem nwalaam nwsbm nwlsm"
	local url "https://nwcommands.org/releases.txt"
	if `"`from'"' != "" local url `"`from'"'
	local sel "`pkgs'"
	if "`package'" != "" {
		local sel ""
		foreach p of local package {
			local p = lower("`p'")
			if "`p'" == "core" local p "nwcommands"
			local ok : list p in pkgs
			if !`ok' {
				di as error "{p 0 0 2}package {bf:`p'} is not one of: `pkgs'{p_end}"
				exit 198
			}
			local sel "`sel' `p'"
		}
		local sel : list uniq sel
	}

	// ---- 1. read the list of releases (a small text file on nwcommands.org)
	tempfile tf
	local t1 = c(timeout1)
	local t2 = c(timeout2)
	quietly set timeout1 10
	quietly set timeout2 20
	capture copy `"`url'"' `"`tf'"', replace
	local rc = _rc
	quietly set timeout1 `t1'
	quietly set timeout2 `t2'
	if `rc' {
		di as error "{p 0 0 2}could not read the list of releases from {bf:`url'} (r(`rc')). Check the internet connection; nothing was changed. The release notes are also on https://nwcommands.org/releases/ .{p_end}"
		exit `rc'
	}
	local n 0
	tempname fh
	file open `fh' using `"`tf'"', read text
	file read `fh' line
	local bom = ustrunescape("\ufeff")
	local first 1
	while r(eof) == 0 {
		// the line is cut at the first three bars with string functions: tokenize would split the summary at quotes
		local L `"`macval(line)'"'
		if `first' & substr(`"`macval(L)'"', 1, 3) == "`bom'" local L = substr(`"`macval(L)'"', 4, .)
		local first 0
		local L = strtrim(`"`macval(L)'"')
		if `"`macval(L)'"' != "" & substr(`"`macval(L)'"', 1, 1) != "#" {
			// package|version|date|summary: the first three fields are cut off at the bars; the summary is the rest of the line
			local ok 1
			local f1 ""
			local f2 ""
			local f3 ""
			forvalues j = 1/3 {
				if `ok' {
					local pb = strpos(`"`macval(L)'"', "|")
					if `pb' == 0 & `j' < 3 local ok 0
					if `pb' == 0 & `j' == 3 {
						local f3 = strtrim(`"`macval(L)'"')
						local L ""
					}
					else if `ok' {
						local f`j' = strtrim(substr(`"`macval(L)'"', 1, `pb' - 1))
						local L = substr(`"`macval(L)'"', `pb' + 1, .)
					}
				}
			}
			if `ok' & "`f1'" != "" & "`f2'" != "" & "`f3'" != "" {
				local ++n
				local r_pkg`n' "`f1'"
				local r_ver`n' "`f2'"
				local r_date`n' "`f3'"
				local r_sum`n' `"`macval(L)'"'
				_nwupdate_key "`f2'"
				local r_key`n' = r(key)
			}
		}
		file read `fh' line
	}
	file close `fh'
	if `n' == 0 {
		di as error "{p 0 0 2}the list of releases at {bf:`url'} has no entries{p_end}"
		exit 198
	}

	// ---- 2. installed versions
	quietly nwversion
	local inst_nwcommands "`r(version)'"
	foreach p in nwsaom nwergm nwdynam nwrem nwalaam nwsbm nwlsm {
		local inst_`p' ""
		capture findfile `p'.ado
		if _rc continue
		local fn "`r(fn)'"
		tempname fh2
		file open `fh2' using `"`fn'"', read text
		forvalues k = 1/6 {
			file read `fh2' l2
			if r(eof) continue, break
			if "`inst_`p''" == "" & strpos(`"`macval(l2)'"', "*! version") == 1 {
				local inst_`p' : word 3 of `macval(l2)'
			}
		}
		file close `fh2'
		if "`inst_`p''" == "" local inst_`p' "unknown"
	}

	// ---- 3. report
	local nbehind 0
	local behind ""
	local notinst ""
	local models_behind ""
	local core_behind 0
	di as text _n "{bf:nwupdate}: releases newer than the installed version" _c
	if "`all'" != "" di as text " (all releases with {bf:all})" _c
	di as text ""
	foreach p of local sel {
		// the latest release is the highest version of the package in the list
		local latest ""
		local latestdate ""
		local lkey = -1
		forvalues i = 1/`n' {
			if "`r_pkg`i''" == "`p'" & `r_key`i'' > `lkey' {
				local lkey = `r_key`i''
				local latest "`r_ver`i''"
				local latestdate "`r_date`i''"
			}
		}
		if "`latest'" == "" continue
		if "`inst_`p''" == "" {
			if "`package'" == "" local notinst "`notinst' `p'"
			else di as text _n "{bf:`p'}: not installed (latest {res:`latest'}, `latestdate'); install with {stata nwinstall, modelpkg(`p'):nwinstall, modelpkg(`p')}"
			continue
		}
		_nwupdate_key "`inst_`p''"
		local ikey = r(key)
		local lines ""
		forvalues i = 1/`n' {
			if "`r_pkg`i''" != "`p'" continue
			if `r_key`i'' > `ikey' | "`all'" != "" local lines "`lines' `i'"
		}
		// newest first, whatever the order in the file
		local sorted ""
		while "`lines'" != "" {
			local best ""
			local bkey = -1
			foreach i of local lines {
				if `r_key`i'' > `bkey' {
					local bkey = `r_key`i''
					local best "`i'"
				}
			}
			local sorted "`sorted' `best'"
			local lines : list lines - best
		}
		local lines "`sorted'"
		local behindp = (`lkey' > `ikey')
		if `behindp' {
			local ++nbehind
			local behind "`behind' `p'"
			if "`p'" == "nwcommands" local core_behind 1
			else local models_behind "`models_behind' `p'"
			di as text _n "{bf:`p'}: installed {res:`inst_`p''}, latest {res:`latest'} (`latestdate')"
		}
		else {
			di as text _n "{bf:`p'}: installed {res:`inst_`p''}, up to date"
		}
		foreach i of local lines {
			local s `"`macval(r_sum`i')'"'
			local s : subinstr local s "{" "(", all
			local s : subinstr local s "}" ")", all
			di as text `"{p 4 18 2}`r_ver`i''  `r_date`i''  `macval(s)'{p_end}"'
		}
	}
	if "`notinst'" != "" {
		di as text _n "Model packages not installed:" as res "`notinst'" as text "  (install with {stata nwinstall, models:nwinstall, models})"
	}
	if `nbehind' == 0 {
		di as text _n "All selected packages are up to date."
	}

	// ---- 4. install
	local cmds ""
	if `core_behind' local cmds "nwinstall, all"
	if "`models_behind'" != "" {
		local ml : list retokenize models_behind
		local cmds `"`cmds'`=cond("`cmds'" != "", " ; ", "")'nwinstall, modelpkg(`ml')"'
	}
	if `nbehind' > 0 & "`install'" == "" {
		di as text _n "To install: " as res `"`cmds'"' as text "  (or type {bf:nwupdate, install})"
	}
	return scalar nreleases = `n'
	return scalar nbehind = `nbehind'
	return local behind : list retokenize behind
	return local installcmd `"`cmds'"'
	local lk = -1
	local lv ""
	forvalues i = 1/`n' {
		if "`r_pkg`i''" == "nwcommands" & `r_key`i'' > `lk' {
			local lk = `r_key`i''
			local lv "`r_ver`i''"
		}
	}
	return local latest_nwcommands "`lv'"
	if "`install'" != "" & `nbehind' > 0 {
		if `core_behind' {
			di as text _n "Running: nwinstall, all"
			nwinstall, all
		}
		if "`models_behind'" != "" {
			local ml : list retokenize models_behind
			di as text _n "Running: nwinstall, modelpkg(`ml')"
			nwinstall, modelpkg(`ml')
		}
	}
end

// a.b.c -> number for comparison (each part below 1000)
capture program drop _nwupdate_key
program define _nwupdate_key, rclass
	args v
	tokenize "`v'", parse(".")
	local a = real("`1'")
	local b = real("`3'")
	local c = real("`5'")
	if missing(`a') local a 0
	if missing(`b') local b 0
	if missing(`c') local c 0
	return scalar key = `a'*1000000 + `b'*1000 + `c'
end
