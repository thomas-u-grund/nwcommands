
capture program drop nwrename
program nwrename
	
	local renameCmd `0'
	
	preserve
	drop _all
	_nwsyntax _all, max(9999)
	foreach onenet in `netname' {
		gen `onenet' = .
	}
	// BUGFIX: renaming to an already-existing network name used to
	// surface Stata's own raw built-in rename error (r110, phrased
	// entirely in terms of "variable ... already existing variable"),
	// confusing for a network-level operation - unlike the rest of this
	// group, which phrases collisions in terms of networks. The dummy
	// variables generated just above (one per currently-registered
	// network) are exactly what collides, so a captured rename attempt
	// plus a network-specific message on failure gives a clear error
	// without needing to separately re-parse Stata's own old/new rename
	// syntax (supports both "old new" and "(old1 old2) (new1 new2)"
	// forms) just to pre-check collisions by hand.
	capture noisily rename `renameCmd', r
	if _rc != 0 {
		local renamerc = _rc
		restore
		if `renamerc' == 110 di "{err}{p 0 0 2}Cannot rename: the new name is already the name of a network.{p_end}"
		else if `renamerc' == 111 di "{err}{p 0 0 2}Cannot rename: no network with the old name.{p_end}"
		else di "{err}{p 0 0 2}Cannot rename. Syntax: {bf:nwrename} {it:oldname newname}; a name is a valid Stata name.{p_end}"
		exit `renamerc'
	}
	local oldnames "`r(oldnames)'"
	local newnames "`r(newnames)'"
	restore
	// in two steps through free temporary names: a new name may be the old name of another network of the
	// list (a swap), which cannot be done one network after the other
	// every new name is checked before the first network is renamed
	unw_defs
	foreach newname of local newnames {
		_nwreservedname `"`newname'"'
		mata: nw_assert_netname(st_local("newname"))
	}
	local n : word count `oldnames'
	forvalues i = 1/`n' {
		tempname __nwrn`i'
		_nwname `: word `i' of `oldnames'', newname(`__nwrn`i'')
	}
	forvalues i = 1/`n' {
		_nwname `__nwrn`i'', newname(`: word `i' of `newnames'')
	}
end

