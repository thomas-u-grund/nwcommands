* nwimport: node labels beyond the length of a Stata macro; nwuse: every network of a file is built from its own columns
clear all
discard
do unw_core.do

local dir "`c(tmpdir)'nw_opt_io"
capture mkdir "`dir'"

* 8,000 nodes with long names: the list of labels is about 500,000 characters
local n = 8000
set obs `n'
gen str80 a = "Zoë O'Brien, the node with a rather long name number " + string(_n)
replace a = subinstr(a, ",", "", .)
gen str80 b = a[mod(_n, `n') + 1]
gen v = 1 + mod(_n, 3)
nwfromedge a b v, name(big) directed
_nwsyntax big, other(x)
mata: N0 = `xnetobj'->get_nodenames(); E0 = sort(`xnetobj'->get_edgelist_sparse(0), (1, 2))
foreach t in pajek ucinet gml graphml gexf vna {
	nwexport big, type(`t') fname("`dir'/x_`t'") replace
}
foreach f in pajek.net ucinet.dl gml.gml graphml.graphml gexf.gexf vna.vna {
	local t = substr("`f'", 1, strpos("`f'", ".") - 1)
	local e = substr("`f'", strpos("`f'", ".") + 1, .)
	nwimport "`dir'/x_`t'.`e'", type(`t') nwclear
	_nwsyntax, other(x)
	mata: assert(`xnetobj'->get_nodenames() == N0)
	mata: assert(sort(`xnetobj'->get_edgelist_sparse(0), (1, 2)) == E0)
}

* two-mode files: the modes of the nodes come from the file
nwclear
clear
input str8 a str8 b
"p 1" "g1"
"p2" "g1"
"p2" "g 2"
end
tempfile edges
save "`edges'"
nwfromedge a b, name(tm) twomode
_nwsyntax tm, other(x)
mata: M0 = `xnetobj'->get_modes_labeled_string()
foreach t in pajek gml graphml gexf vna {
	local e = cond("`t'" == "pajek", "net", "`t'")
	nwexport tm, type(`t') fname("`dir'/tm_`t'") replace
	nwimport "`dir'/tm_`t'.`e'", type(`t') nwclear
	_nwsyntax, other(x)
	mata: assert(`xnetobj'->get_modes_labeled_string() == M0)
	nwclear
	use "`edges'", clear
	nwfromedge a b, name(tm) twomode
}

* several networks with shared and own node names: each comes back as saved
nwclear
forvalues i = 1/12 {
	nwrandom `= 3 + mod(`i', 5)', prob(0.4) name(r`i')
}
clear
input str8 a str8 b v
"x" "y" -2
"y" "z" 3
end
nwfromedge a b v, name(und) undirected
nwrandom 4, prob(0) name(empty)
nwrandom 1, prob(0) name(one)
mata: nets = __nw.nws.get_names()
mata: O = asarray_create()
foreach net in r1 r2 r3 r4 r5 r6 r7 r8 r9 r10 r11 r12 und empty one {
	_nwsyntax `net', other(x)
	mata: asarray(O, "`net'", (*`xnetobj'->get_matrix()))
	mata: asarray(O, "`net' names", `xnetobj'->get_nodenames())
}
nwsave "`dir'/many", replace
nwuse "`dir'/many", nwclear
mata: assert(__nw.nws.get_names() == nets)
foreach net in r1 r2 r3 r4 r5 r6 r7 r8 r9 r10 r11 r12 und empty one {
	_nwsyntax `net', other(x)
	mata: assert(*`xnetobj'->get_matrix() == asarray(O, "`net'"))
	mata: assert(`xnetobj'->get_nodenames() == asarray(O, "`net' names"))
}
assert "`c(frame)'" == "default"

* a file that fails while a network is built leaves networks, data and frames as they were
use "`dir'/many.nwdta", clear
replace _nw_netname = "_all" in 2
capture confirm variable r2
assert _rc == 0
rename (r2 _nw_match_r2_nw_ego) (_all_x _nw_match__all_nw_ego)
rename _all_x _all
save "`dir'/bad.nwdta", replace
clear
set obs 2
gen mine = _n
qui frames dir
local frames "`r(frames)'"
capture nwuse "`dir'/bad", nwclear
assert _rc != 0
assert "`c(frame)'" == "default"
assert mine[2] == 2
mata: assert(__nw.nws.get_names() == nets)
qui frames dir
assert "`r(frames)'" == "`frames'"

* a single network of one node
nwclear
nwrandom 1, prob(0) name(alone)
nwsave "`dir'/alone", replace
nwuse "`dir'/alone", nwclear
_nwsyntax alone, other(x)
mata: assert(*`xnetobj'->get_matrix() == 0 | *`xnetobj'->get_matrix() == .)
mata: assert(cols(`xnetobj'->get_nodenames()) == 1)

di "test_opt_io: PASS"
