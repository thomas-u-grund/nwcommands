* Tests of nwdraw that run without a window: reading a drawing (nwdraw using), writing the page (html()), errors.
* The drawing in the window itself is checked by hand. Run after setting the ado path to the nwcommands core
* (lib, lib/plugins/<platform>, root). Ends with the line "nwdraw: ALL TESTS PASSED".
version 17
set more off
clear all
nwclear

tempfile d1 d2 d3 d4 d5 pg
local T = char(9)

* ------------------------------------------------------------------ 1 undirected, one attribute, values
file open f using "`d1'", write text replace
file write f "nwdraw`T'1`T'0`T'0" _n
file write f "A`T'age" _n
file write f "K" _n
file write f "R" _n
file write f "N`T'Anna`T'1`T'10.0`T'20.0`T'`T'`T'1`T'`T'34" _n
file write f "N`T'Ben`T'2`T'30.5`T'40.0`T'`T'`T'2`T'`T'51" _n
file write f "N`T'Cleo`T'1`T'50.0`T'60.0`T'`T'`T'3`T'`T'" _n
file write f "N`T'Dev`T'3`T'70.0`T'80.0`T'`T'`T'4`T'`T'29" _n
file write f "T`T'1`T'2`T'1`T'0" _n
file write f "T`T'2`T'3`T'2`T'0" _n
* the same pair the other way round: one tie, the larger value
file write f "T`T'3`T'2`T'5`T'0" _n
* not valid: self tie, node out of range, no value; all skipped
file write f "T`T'1`T'1`T'1`T'0" _n
file write f "T`T'1`T'9`T'1`T'0" _n
file write f "T`T'1`T'4`T'`T'0" _n
file close f

nwdraw using "`d1'", name(u1)
assert r(nodes) == 4 & r(ties) == 2
assert "`r(netname)'" == "u1"
nwname u1
assert "`r(directed)'" == "false"
nwtomata u1, mat(U)
* the diagonal of a network is missing (.)
mata: _diag(U, 0)
mata: assert(U == (0, 1, 0, 0 \ 1, 0, 5, 0 \ 0, 5, 0, 0 \ 0, 0, 0, 0))
mata: mata drop U
assert _nwnode[1] == "Anna" & _nwnode[4] == "Dev"
assert nwd_group[2] == 2 & nwd_x[2] == 30.5 & nwd_y[4] == 80
assert nwd_shape[3] == 3 & "`: label (nwd_shape) 4'" == "diamond"
confirm numeric variable age
assert age[1] == 34 & age[2] == 51 & missing(age[3])

* the name exists: error 110 without replace, the network kept
capture nwdraw using "`d1'", name(u1)
assert _rc == 110
nwname u1
nwdraw using "`d1'", name(u1) replace
assert r(nodes) == 4

* no name: drawn, then drawn2
nwdraw using "`d1'"
assert "`r(netname)'" == "drawn"
nwdraw using "`d1'"
assert "`r(netname)'" == "drawn2"
nwdrop drawn drawn2

* ------------------------------------------------------------------ 2 directed map, rings, kinds, string attribute
file open f using "`d2'", write text replace
file write f "nwdraw`T'1`T'1`T'1" _n
file write f "A`T'job" _n
file write f "K`T'advice`T'money" _n
file write f "R`T'very close`T'close`T'known" _n
file write f "N`T'you`T'1`T'0.0`T'0.0`T'1`T'`T'1`T'0`T'" _n
file write f "N`T'Mum`T'1`T'-20.0`T'10.0`T'1`T'family`T'1`T'1`T'retired" _n
file write f "N`T'Tom`T'2`T'40.0`T'-5.0`T'2`T'work`T'2`T'1`T'nurse" _n
file write f "N`T'Kim`T'2`T'90.0`T'90.0`T'4`T'others`T'1`T'0`T'" _n
file write f "T`T'1`T'2`T'1`T'1" _n
file write f "T`T'1`T'2`T'1`T'2" _n
file write f "T`T'3`T'1`T'1`T'2" _n
file write f "T`T'2`T'3`T'1`T'0" _n
file close f

nwdraw using "`d2'", name(m) nwclear
assert r(nodes) == 4 & r(ties) == 3
assert "`r(kindnets)'" == "m_advice m_money"
nwname m
assert "`r(directed)'" == "true"
nwtomata m, mat(M)
mata: _diag(M, 0)
mata: assert(M == (0, 1, 0, 0 \ 0, 0, 1, 0 \ 1, 0, 0, 0 \ 0, 0, 0, 0))
nwtomata m_advice, mat(MA)
mata: _diag(MA, 0)
mata: assert(MA == (0, 1, 0, 0 \ 0, 0, 0, 0 \ 0, 0, 0, 0 \ 0, 0, 0, 0))
nwtomata m_money, mat(MM)
mata: _diag(MM, 0)
mata: assert(MM == (0, 1, 0, 0 \ 0, 0, 0, 0 \ 1, 0, 0, 0 \ 0, 0, 0, 0))
mata: mata drop M MA MM
confirm string variable job
assert job[3] == "nurse"
assert nwd_ring[2] == 1 & nwd_ring[4] == 4
assert "`: label (nwd_ring) 2'" == "close" & "`: label (nwd_ring) 4'" == "outside"
assert nwd_ego[2] == 1 & nwd_ego[4] == 0
assert nwd_sector[3] == "work"
assert `"`: char _dta[nwdraw_m]'"' == "advice money"

* one kind of tie: the network itself, no network of its own for the kind
file open f using "`d2'", write text replace
file write f "nwdraw`T'1`T'0`T'0" _n
file write f "A" _n
file write f "K`T'support" _n
file write f "R" _n
file write f "N`T'a`T'1`T'0.0`T'0.0`T'`T'`T'1`T'`T'" _n
file write f "N`T'b`T'1`T'10.0`T'10.0`T'`T'`T'2`T'`T'" _n
file write f "T`T'1`T'2`T'1`T'1" _n
file close f
nwdraw using "`d2'", name(one) nwclear
assert r(ties) == 1 & "`r(kindnets)'" == ""
capture nwname one_support
assert _rc != 0
assert `"`: char _dta[nwdraw_one]'"' == "support"

* ------------------------------------------------------------------ 3 html(): the page for an existing network, no window
nwclear
nwrandom 12, prob(.3) name(r12)
generate str5 lab = "n" + string(_n) in 1/12
nwdraw r12, attributes(lab) html("`pg'.html")
confirm file "`pg'.html"
file open f using "`pg'.html", read text
local hasdata 0
local hassend 0
file read f line
while r(eof) == 0 {
	if strpos(`"`macval(line)'"', "Send to Stata") local hassend 1
	if strpos(`"`macval(line)'"', `""n12""') local hasdata 1
	file read f line
}
file close f
assert `hassend' & `hasdata'
* a map page, rings and sectors named
nwdraw, map rings(inner outer) sectors(home work) html("`pg'_map.html")
confirm file "`pg'_map.html"
* the user's network and data are unchanged by html()
nwname r12
assert r(nodes) == 12

* ------------------------------------------------------------------ 4 errors
capture nwdraw using "`d1'", attributes(lab)
assert _rc == 198
capture nwdraw, rings(7) html("`pg'_x.html")
assert _rc == 198
capture nwdraw, kinds(a b c d e f g) html("`pg'_x.html")
assert _rc == 198
capture nwdraw, attributes(lab) html("`pg'_x.html")
assert _rc == 198
capture nwdraw r12, nwclear html("`pg'_x.html")
assert _rc == 198
nwrandom 301, prob(.01) name(big)
capture nwdraw big, html("`pg'_x.html")
assert _rc == 198
nwdrop big
* not a drawing, and a drawing without nodes
file open f using "`d3'", write text replace
file write f "hello" _n
file close f
capture nwdraw using "`d3'", name(bad)
assert _rc == 610
file open f using "`d4'", write text replace
file write f "nwdraw`T'1`T'0`T'0" _n "A" _n "K" _n "R" _n
file close f
capture nwdraw using "`d4'", name(bad)
assert _rc == 610
capture nwname bad
assert _rc
capture nwdraw using "`d5'_none", name(bad)
assert _rc == 601
* r12 survives the failed calls
nwname r12
assert r(nodes) == 12

di as result "nwdraw: ALL TESTS PASSED"
