cscript

do unw_core.do

* nwwebuse NAME: the package's own data sets first, the networkdata collection for the other names of its catalogue.

* the list of own names in nwwebuse.ado holds every .nwdta and .dta file of data/
mata: L = cat("nwwebuse.ado"); L = select(L, strpos(L, "local __own ") :> 0); st_local("line", L[1])
local own = substr(`"`line'"', strpos(`"`line'"', char(34)) + 1, .)
local own : subinstr local own `"""' "", all
foreach ext in nwdta dta {
	local files : dir "data" files "*.`ext'"
	foreach f of local files {
		local b = subinstr("`f'", ".`ext'", "", 1)
		local in : list b in own
		assert `in'
	}
}

nwnetworkdata known karate
assert r(known) == 1
nwnetworkdata known no_such_data_set
assert r(known) == 0

* a bare name of the collection
nwwebuse karate, nwclear
nwsummarize karate
assert r(nodes) == 34 & r(edges) == 78

* the rule of all loaders: data in memory are protected, nwappend adds
capture nwwebuse karate
assert _rc == 999
nwwebuse southern_women, nwappend
nwds
assert wordcount("`r(netlist)'") == 2

* names in both places load the package's own file: same networks and same variables as data/NAME.nwdta
foreach n in macaque s50 sampson {
	nwuse data/`n'.nwdta, nwclear
	nwds
	local nets0 "`r(netlist)'"
	qui ds
	local vars0 "`r(varlist)'"
	nwwebuse `n', nwclear
	nwds
	assert "`r(netlist)'" == "`nets0'"
	qui ds
	local vars1 "`r(varlist)'"
	* (nwwebuse adds its helper variable _nwinclude)
	local diff : list vars1 - vars0
	local gone : list vars0 - vars1
	assert inlist("`diff'", "", "_nwinclude") & "`gone'" == ""
}

* own data are loaded as before, and an unknown name still fails
nwwebuse lazega, nwclear
nwsummarize lazega_adv
assert r(nodes) == 71
capture nwwebuse no_such_data_set, nwclear
assert _rc == 601

display "ALL OK"
