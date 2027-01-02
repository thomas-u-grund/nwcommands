* network lists for the centrality commands, r(varnames) and r(nodestats), and the note on rows added to user data
cscript
do unw_core.do

capture program drop _setup
program _setup
	capture nwclear
	clear
	set seed 12
	quietly nwrandom 12, prob(.3) undirected name(h)
	quietly nwrandom 12, prob(.3) undirected name(g)
end

* a list of networks gives the values of one call per network
foreach c in nwevcent nwkatz nwpagerank nwprestige nwpncent {
	_setup
	quietly `c' g, generate(s)
	quietly `c' h, generate(t)
	quietly `c' g h, generate(v)
	assert "`r(varnames)'" == "v_g v_h"
	assert rowsof(r(nodestats)) == 2
	assert reldif(v_g, s) < 1e-12 & reldif(v_h, t) < 1e-12
	quietly `c' g h, generate(v) replace
	assert "`r(varnames)'" == "v_g v_h"
}
_setup
quietly nwhits g h, generate(v)
assert "`r(varnames)'" == "v_g_hub v_g_aut v_h_hub v_h_aut"

* a taken name stops the command before anything is written
_setup
generate v_h = 1
capture nwevcent g h, generate(v)
assert _rc == 110
capture confirm variable v_g
assert _rc == 111
capture nwevcent g h
assert _rc == 198
capture nwevcent g h, generate(a b)
assert _rc == 198
assert "$NW_NODERUN" == ""

* r(nodestats) agrees with summarize, and the other results stay
_setup
quietly nwevcent g, generate(v)
assert "`r(varnames)'" == "v"
assert r(ev_central) < . & r(N) == 12
matrix S = r(nodestats)
quietly summarize v
assert S[1,1] == r(N) & reldif(S[1,2], r(mean)) < 1e-10 & reldif(S[1,3], r(sd)) < 1e-10
assert S[1,4] == r(min) & S[1,5] == r(max)
quietly nwcloseness g, generate(a b c)
assert "`r(varnames)'" == "a b c"
quietly nwburt g
assert "`r(varnames)'" == "_effsize _efficiency _constraint _hierarchy"
quietly nwburt g, replace
assert "`r(varnames)'" == "_effsize _efficiency _constraint _hierarchy"
foreach v of varlist * {
	assert "`: char `v'[nwnodeold]'" == ""
}

* the note: rows added to data of the user that had no node names
capture program drop _notelog
program _notelog, rclass
	args file
	tempname fh
	local found 0
	file open `fh' using `"`file'"', read text
	file read `fh' line
	while r(eof) == 0 {
		if strpos(`"`macval(line)'"', "rows for the nodes of network") local found 1
		file read `fh' line
	}
	file close `fh'
	return scalar found = `found'
end

_setup
sysuse auto, clear
tempfile l1 l2
log using `"`l1'"', text name(note1)
nwdegree g, generate(deg)
log close note1
assert _N == 86
_notelog `"`l1'"'
assert r(found) == 1
* not again, and not for data that hold nothing of the user
_setup
log using `"`l2'"', text name(note2)
nwdegree g, generate(deg)
nwrandom 12, prob(.3) undirected name(k)
nwdegree k, generate(deg2)
log close note2
_notelog `"`l2'"'
assert r(found) == 0
* nwreach, generate(): ancestors and descendants
capture nwclear
clear
nwset, mat((0,1,0,0\0,0,1,0\0,0,0,0\0,0,1,0)) name(p) directed
nwreach p, generate(r)
assert _rc == 0
assert r_ancestors[1]==0 & r_ancestors[2]==1 & r_ancestors[3]==3 & r_ancestors[4]==0
assert r_descendants[1]==2 & r_descendants[2]==1 & r_descendants[3]==0 & r_descendants[4]==1
capture nwreach p, generate(r)
assert _rc == 110

* the layouts give every node a position; center() is for star only
capture nwclear
clear
set seed 4
nwrandom 15, prob(.15) undirected name(g)
foreach l in star shell spiral random spectral {
	nwplot g, layout(`l') generate(x y) name(l, replace)
	assert _rc == 0
	count if x < . & y < .
	assert r(N) == 15
	drop x y
}
nwplot g, layout(star, center(n3)) generate(x y) name(l, replace)
capture nwplot g, layout(circle, center(2))
assert _rc == 198
* tie values need straight ties
nwplot g, tievalue name(l, replace)
capture nwplot g, tievalue arcstyle(curved)
assert _rc == 198

display "PASS test_stata_integration"
