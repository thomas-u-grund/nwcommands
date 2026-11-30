*! version 3.42.0  30nov2026  author: Thomas U. Grund
* Is there a network with exactly this name?  _nwsyntax and nwdrop also take abbreviations, as Stata does for variables:
* right for a network the user refers to, wrong for the name of a result that may not exist yet.
* Called as    _nwexists name    Sets in the caller: __nwexists (1 or 0). Leaves r() and the current network alone.
capture program drop _nwexists
program _nwexists
	version 9
	args name
	unw_defs
	local found 0
	capture mata: st_local("found", strofreal(anyof(tokens(`nws'.get_names()), st_local("name"))))
	c_local __nwexists `found'
end
