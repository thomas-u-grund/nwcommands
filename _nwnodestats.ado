*! Adds r(varnames) and r(nodestats) for the numeric variables a node command created; all other r() results stay.
capture program drop _nwnodestats
program _nwnodestats
	// nostats: r(varnames) only (commands whose variables are group labels)
	args rc top nostats
	if "`top'" != "" {
		global NW_NODERUN
		mata: _nwnodestats(`rc' == 0, "`nostats'" == "")
		if `"$NW_ROWNOTE"' != "" {
			_nwrownote $NW_ROWNOTE
			global NW_ROWNOTE
		}
	}
	if `rc' exit `rc'
	// leave _rc clean: loading the helper files runs captures that fail harmlessly
	capture confirm number 0
end

capture mata: mata drop _nwnodestats()
mata:
// a variable is new when it has no mark: created, or dropped and created again (option replace). Variables of the
// package (_nwnode, _nwinclude, ...) and string variables are not results.
void _nwnodestats(real scalar report, real scalar stats)
{
	real scalar    i, n, m
	string scalar  v
	string colvector names
	real colvector x
	real matrix    S

	names = J(0, 1, "")
	S = J(0, 5, .)
	for (i = 1; i <= st_nvar(); i++) {
		v = st_varname(i)
		if (st_global(v + "[nwnodeold]") != "") {
			st_global(v + "[nwnodeold]", "")
			continue
		}
		if (!report | substr(v, 1, 3) == "_nw" | !st_isnumvar(i)) continue
		x = st_data(., i)
		x = select(x, x :< .)
		n = rows(x)
		if (n) {
			m = mean(x)
			S = S \ (n, m, (n > 1 ? sqrt(quadsum((x :- m) :^ 2) / (n - 1)) : .), min(x), max(x))
		}
		else S = S \ (0, ., ., ., .)
		names = names \ v
	}
	if (!report | !rows(names)) return
	st_global("r(varnames)", invtokens(names'))
	if (!stats) return
	st_matrix("r(nodestats)", S)
	st_matrixrowstripe("r(nodestats)", (J(rows(names), 1, ""), names))
	st_matrixcolstripe("r(nodestats)", (J(5, 1, ""), ("N" \ "mean" \ "sd" \ "min" \ "max")))
}
end
