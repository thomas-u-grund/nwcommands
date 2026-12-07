* Edge cases of nwfromego: ties with the value 0, ids that give the same node name, errors with the data kept, empty alter-alter data,
* ids that are strings with spaces, an ego without alters, one alter only.
clear all
set more off
nwclear
capture program drop _tef_names
program _tef_names
	args net
	_nwsyntax `net', max(1)
	mata: __nn = `netobj'->get_nodenames()
	mata: st_local("nm", invtokens(rowshape(__nn, 1)))
	c_local nm `"`nm'"'
end

clear
input egoid alterid str6 job
1 1 "a"
1 2 "b"
1 3 "a"
2 1 "b"
2 2 "b"
3 1 "a"
end
tempfile al aa
save `al'
clear
input egoid a1 a2 double w
1 1 2 1
1 2 3 0
2 1 2 -2
1 1 3 2
1 1 3 0
end
save `aa'

* ---- a tie with the value 0 is no tie (also when it comes after a tie of the same pair); negative values stay
use `al', clear
nwfromego egoid alterid, aaties(`aa') aafrom(a1) aato(a2) aavalue(w) nwclear
assert r(aaties) == 2 & r(nodes) == 6
quietly nwtomata, mat(M)
mata: assert(M[1,2] == 1 & M[2,3] == 0 & M[1,3] == 0 & M[5,6] == 0 & M[4,5] == -2)
quietly nwsummarize
assert r(edges) == 2

* ---- empty alter-alter data
clear
set obs 0
gen egoid = .
gen a1 = .
gen a2 = .
tempfile aa0
save `aa0'
use `al', clear
nwfromego egoid alterid, aaties(`aa0') aafrom(a1) aato(a2) includeego nwclear
assert r(aaties) == 0 & r(nodes) == 9

* ---- ids that give the same node name
clear
input str10 egoid str10 alterid
"a b" "x"
"a_b" "x"
"a b" "y"
end
nwfromego egoid alterid, includeego nwclear
assert r(nodes) == 5
_tef_names egonet
assert wordcount("`nm'") == 5
local u : list uniq nm
assert wordcount("`u'") == 5
assert strpos("`nm'", "ego") > 0
* the order of the rows is the order of the nodes
assert egoid[1] == "a b" & _isego[1] == 1 & alterid[2] == "x"

* ---- errors leave the data in memory
use `al', clear
replace alterid = 1 in 2
capture nwfromego egoid alterid, nwclear
assert _rc == 459
assert _N == 6
clear
input egoid a1 a2
2 1 3
end
tempfile aab
save `aab'
use `al', clear
capture nwfromego egoid alterid, aaties(`aab') aafrom(a1) aato(a2) nwclear
assert _rc == 459
assert _N == 6
clear
input egoid a1 a2
1 1 4
end
save `aab', replace
use `al', clear
capture nwfromego egoid alterid, aaties(`aab') aafrom(a1) aato(a2) nwclear
assert _rc == 459
assert _N == 6

* ---- an ego without alters in the ego data, and one ego with one alter
clear
input egoid sex
1 1
2 1
3 0
4 0
end
tempfile egd
save `egd'
use `al', clear
nwfromego egoid alterid, egos(`egd') includeego nwclear
assert r(nodes) == 10 & r(egos) == 4
clear
input egoid alterid
1 1
end
nwfromego egoid alterid, includeego nwclear
assert r(nodes) == 2
quietly nwego, sizevar(sz) densvar(dn) silent
assert sz[1] == 1 & missing(dn[1])
quietly nwburt, silent
assert _constraint[1] == 1

di as text "PASS test_edge_fromego"
