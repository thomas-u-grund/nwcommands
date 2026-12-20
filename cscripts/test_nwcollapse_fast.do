cscript
* nwcollapse: the way from the existing ties (sum, mean, max, min, count with by()) gives the same network as the way through the
* list of all dyads (global NW_COLLAPSE_SLOW): same nodes in the same order, same values (zeros, missing, negative values included;
* the old way stored a mean in a float variable, so means agree to 7 digits)
do unw_core.do
set seed 20261220
local nfail 0
local ncase 0
local nodesum 0
forvalues c = 1/70 {
	local n = 4 + floor(runiform()*30)
	local dir = (runiform() < .5)
	local ng = 1 + floor(runiform()*6)
	local strby = (runiform() < .3)
	local stats "sum mean max min count"
	local stat : word `=1+floor(runiform()*5)' of `stats'
	local neg = (runiform() < .4)
	local miss = (runiform() < .3)
	local loops = (runiform() < .3)
	clear
	local m = floor(`n'*(1 + runiform()*3))
	set obs `m'
	gen long a = 1 + floor(runiform()*`n')
	gen long b = 1 + floor(runiform()*`n')
	if !`loops' drop if a == b
	gen double v = cond(`neg', round(rnormal()*3, .5), 1 + floor(runiform()*4))
	replace v = 0.5 if v == 0
	if `miss' replace v = . if runiform() < .08
	capture nwfromedge a b v, name(w) `=cond(`dir', "", "undirected")'
	if _rc continue
	_nwsyntax w
	clear
	set obs `=max(`nodes', 2)'
	gen double gnum = 1 + floor(runiform()*`ng')
	if runiform() < .15 replace gnum = . if runiform() < .3
	gen str6 gstr = "g" + string(gnum)
	if runiform() < .15 replace gstr = "" if gnum == .
	local by = cond(`strby', "gstr", "gnum")
	gen str20 glab = "Group " + string(gnum) + "x" + gstr
	local lab ""
	if runiform() < .3 local lab "label(glab)"
	capture nwcollapse (`stat') w, by(`by') `lab' name(fast)
	local rc1 = _rc
	global NW_COLLAPSE_SLOW 1
	capture nwcollapse (`stat') w, by(`by') `lab' name(slow)
	local rc2 = _rc
	global NW_COLLAPSE_SLOW
	local ++ncase
	local nodesum = `nodesum' + `nodes'
	if `rc1' != `rc2' {
		di as err "case `c': fast rc `rc1' slow rc `rc2' (stat `stat', by `by')"
		local ++nfail
		continue
	}
	if `rc1' continue
	quietly nwtoedge fast, aggregate
	rename fast vf
	rename _ego ef
	rename _alter af
	tempfile ff
	quietly save `ff'
	quietly nwtoedge slow, aggregate
	rename slow vs
	quietly count
	local ns = r(N)
	quietly merge 1:1 _n using `ff'
	quietly {
		count if _merge != 3
		local bad = r(N)
	}
	if `bad' > 0 {
		di as err "case `c': different number of rows (stat `stat', by `by', directed `dir')"
		local ++nfail
		continue
	}
	* same pairs in the same order (the ego and alter of the two tables were merged by row: compare through the second copy)
	quietly {
		count if _ego != ef | _alter != af
		local nn = r(N)
		count if !((vs == vf) | (missing(vs) & missing(vf)) | (abs(vs - vf) < 1e-6*max(1, abs(vs))))
		local nd = r(N)
	}
	if `nn' > 0 {
		di as err "case `c': `nn' pairs differ in names or order (stat `stat', by `by', directed `dir')"
		local ++nfail
	}
	if `nd' > 0 {
		list _ego _alter vs vf if !((vs == vf) | (missing(vs) & missing(vf)) | (abs(vs - vf) < 1e-6*max(1, abs(vs)))), noobs
		di as err "case `c': `nd' values differ (stat `stat', by `by', directed `dir', neg `neg', miss `miss', loops `loops')"
		local ++nfail
	}
	capture nwdrop fast
	capture nwdrop slow
	capture nwdrop w
}
di "cases compared: `ncase', failures: `nfail'"
assert `ncase' > 40
assert `nodesum' > 400
assert `nfail' == 0
