capture program drop nwtostata
program nwtostata
version 9
	_nwlibcheck
syntax, mat(string) [ gen(namelist min=1) stub(string) ]

	mata: st_numscalar("r(rows)", rows(`mat'))
	local rows = r(rows)
	if `rows' > `=_N' {
		set obs `rows'
	}
	// BUGFIX: referenced the undefined local `sub' (the real option is
	// named `stub') so this was always a no-op regardless of whether
	// both gen()/stub() were actually specified - caused no user-
	// visible defect only because the manual check immediately below
	// already enforces the real mutual exclusivity correctly.
	opts_exclusive "`"`gen'"' `"`stub'"'"
	
	if "`gen'" != "" & "`stub'" != "" {
		dis as error "Either option gen or option stub needs to be specified, but not both."
		exit 184
	}
	
	
	if "`gen'" == "" & "`stub'" == "" {
		dis as error "Either option gen or option stub needs to be specified."
		exit 198
	}

	if "`gen'" != "" {
		foreach x of newlist `gen' {
			quietly gen `x' = .
		}
		mata: st_view(__nwtostata_view=.,(1,rows(`mat')),tokens("`gen'"))
	}
	
	if "`stub'" != "" {
		mata: st_numscalar("r(cols)", cols(`mat'))
		local cols = r(cols)
		// each column becomes a Stata variable: fail early and clearly when the flavour cannot hold them
		if `cols' + c(k) > c(max_k_theory) {
			// c(flavor) is "IC" for BE and for MP; the edition (BE, SE, MP) is what the user knows; in SE and MP the limit is set by maxvar
			local __ed "`c(edition_real)'"
			if "`__ed'" == "" local __ed "`c(flavor)'"
			dis as error "{p 0 0 2}nwtostata would create `cols' variables, but Stata/`__ed' allows at most `c(max_k_theory)' variables (`c(k)' in use).{p_end}"
			if inlist("`__ed'", "SE", "MP") dis as error "Use the Mata matrix directly (nwtomata), or raise the limit with {bf:set maxvar}."
			else dis as error "Use the Mata matrix directly (nwtomata); Stata/BE cannot raise this limit."
			exit 900
		}
		forvalues i = 1/`cols' {
			quietly gen `stub'`i' =.
		}
		unab vars : `stub'*
		mata: st_view(__nwtostata_view=.,(1,rows(`mat')),tokens("`vars'"))
	}
	mata: __nwtostata_view[.,.] = `mat'
	capture quietly compress `gen'
	capture quietly compress `stub'*
	mata: mata drop __nwtostata_view
	capture mata: mata drop __nwtostata_*
	capture confirm number 0
end
*! v1.5.0 __ 17 Sep 2015 __ 13:09:53
*! v1.5.1 __ 17 Sep 2015 __ 14:54:23
