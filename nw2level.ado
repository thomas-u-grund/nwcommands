capture program drop nw2level
program nw2level, rclass
	version 12
	// Network-level and level-specific indices of a two-mode network, after R's bipartite::networklevel() (Dormann et al. 2009).
	//   nw2level [netname] [, index(list) higher(1|2) binary nonormalise extinct(random|degree) reps(#) seed(#) silent]
	// Mode 1 nodes are the rows and mode 2 nodes the columns of the tie matrix; R's "higher level" (HL) are the columns (higher(2),
	// the default), its "lower level" (LL) the rows.  Empty rows and columns are dropped first (networklevel(empty.web = TRUE)).
	syntax [anything(name=netname)] [, INDex(string) HIGHer(integer 2) BINary NONORMalise EXTinct(string) REPs(integer 100) SEED(string) silent]

	_nwsyntax `netname', max(1)
	_nwmissnote `netname'
	if "`is2mode'" != "true" {
		di "{err}{p 0 0 2}nw2level requires a two-mode network; {bf:`netname'} is one-mode (see {help nw2set}).{p_end}"
		exit 198
	}
	if !inlist(`higher', 1, 2) {
		di "{err}higher() must be 1 or 2"
		exit 198
	}
	if `reps' < 1 {
		di "{err}reps() must be at least 1"
		exit 198
	}
	local extinct = lower("`extinct'")
	if "`extinct'" == "" local extinct "random"
	_opts_oneof "random degree" "extinct" "`extinct'" 6556
	local meth = cond("`extinct'" == "degree", 2, 1)

	local keys_net "connectance webasym linksper ncompart compdiv clustcoef nodf wnodf specrad isa sa linkdens wconn fisher shannon interevenness alatalo h2"
	local keys_grp "nspecies shared clustcoef wclustcoef nicheoverlap togetherness cscore vratio discrepancy extslope robustness fc partnerdiv generality meanlinks"
	local allkeys "`keys_net' `keys_grp'"
	local default "`allkeys'"
	local default : list default - meanlinks
	if "`index'" == "" local index "`default'"
	local index = lower("`index'")
	if "`index'" == "all" local index "`allkeys'"
	foreach k of local index {
		if !`: list k in allkeys' {
			di "{err}{p 0 0 2}index(): {bf:`k'} is not an index of nw2level; choose from: `allkeys'{p_end}"
			exit 198
		}
	}
	if "`seed'" != "" {
		capture confirm number `seed'
		if _rc {
			di "{err}seed() must be a number"
			exit 198
		}
		set seed `seed'
	}

	// the Mata functions of this command live in _nw2level_mata.ado, not in the library
	capture mata: mata which nw2l_all()
	if _rc {
		capture mata: mata drop nw2l_*()
		qui findfile _nw2level_mata.ado
		qui run "`r(fn)'"
	}

	tempname __nw_B
	mata: `__nw_B' = editmissing((*`netobj'->get_matrix())[selectindex(strtoreal(`netobj'->get_modes()) :== 1), selectindex(strtoreal(`netobj'->get_modes()) :== 2)], 0)
	mata: st_numscalar("__nw2l_neg", any(`__nw_B' :< 0))
	if scalar(__nw2l_neg) {
		scalar drop __nw2l_neg
		mata: mata drop `__nw_B'
		di "{err}{p 0 0 2}nw2level needs non-negative tie values (the network has a negative tie).{p_end}"
		exit 198
	}
	scalar drop __nw2l_neg
	local w = cond("`binary'" != "", 0, 1)
	local nm = cond("`nonormalise'" != "", 0, 1)
	capture noisily mata: nw2l_all(`__nw_B', `higher', `w', `nm', `meth', `reps', "`index'")
	local rc = _rc
	mata: mata drop `__nw_B'
	if `rc' exit `rc'
	if scalar(__nw2l_empty) {
		scalar drop __nw2l_empty __nw2l_nrows __nw2l_ncols
		di "{err}{p 0 0 2}{bf:`netname'} has no ties; there is nothing to measure.{p_end}"
		exit 2000
	}

	// R's names, in the order of networklevel()
	local nm_connectance "connectance"
	local nm_webasym "web asymmetry"
	local nm_linksper "links per species"
	local nm_ncompart "number of compartments"
	local nm_compdiv "compartment diversity"
	local nm_clustcoef "cluster coefficient"
	local nm_nodf "NODF"
	local nm_wnodf "weighted NODF"
	local nm_specrad "spectral radius"
	local nm_isa "interaction strength asymmetry"
	local nm_sa "specialisation asymmetry"
	local nm_linkdens "linkage density"
	local nm_wconn "weighted connectance"
	local nm_fisher "Fisher alpha"
	local nm_shannon "Shannon diversity"
	local nm_interevenness "interaction evenness"
	local nm_alatalo "Alatalo interaction evenness"
	local nm_h2 "H2"
	local nm_nspecies "number of species"
	local nm_meanlinks "mean number of links"
	local nm_shared "mean number of shared partners"
	local nm_wclustcoef "weighted cluster coefficient"
	local nm_nicheoverlap "niche overlap"
	local nm_togetherness "togetherness"
	local nm_cscore "C score"
	local nm_vratio "V ratio"
	local nm_discrepancy "discrepancy"
	local nm_extslope "extinction slope"
	local nm_robustness "robustness"
	local nm_fc "functional complementarity"
	local nm_partnerdiv "partner diversity"
	local nm_generality "generality / vulnerability"

	return scalar n_lower = scalar(__nw2l_nrows)
	return scalar n_higher = scalar(__nw2l_ncols)
	return scalar higher = `higher'
	return local netname "`netname'"

	if "`silent'" == "" {
		di "{hline 70}"
		di "{txt}  Network name: {res}`netname'"
		di "{txt}  Higher level (columns): mode {res}`higher'" "{txt} (`=scalar(__nw2l_ncols)' nodes);  lower level (rows): mode {res}`=3-`higher''" "{txt} (`=scalar(__nw2l_nrows)' nodes)"
		di "{hline 70}"
	}
	foreach k of local keys_net {
		if `: list k in index' {
			return scalar `k' = scalar(__nw2l_`k')
			if "`silent'" == "" di "{txt}  {lalign 38:`nm_`k''}{res}" %12.6f scalar(__nw2l_`k')
			scalar drop __nw2l_`k'
		}
	}
	local first 1
	foreach k of local keys_grp {
		if `: list k in index' {
			if `first' & "`silent'" == "" {
				di "{hline 70}"
				di "{txt}  {lalign 38:level-specific index}{ralign 12:higher level}{ralign 12:lower level}"
				local first 0
			}
			return scalar `k'_hl = scalar(__nw2l_`k'_hl)
			return scalar `k'_ll = scalar(__nw2l_`k'_ll)
			if "`silent'" == "" di "{txt}  {lalign 38:`nm_`k''}{res}" %12.6f scalar(__nw2l_`k'_hl) %12.6f scalar(__nw2l_`k'_ll)
			scalar drop __nw2l_`k'_hl __nw2l_`k'_ll
		}
	}
	scalar drop __nw2l_nrows __nw2l_ncols __nw2l_empty
	capture scalar drop __nw2l_nspecies_hl __nw2l_nspecies_ll
	if "`silent'" == "" di "{hline 70}"
end
