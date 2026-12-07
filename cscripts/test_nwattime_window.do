cscript

* nwattime with a window: from() to() aggregate() rule(). Reference results for the R comparison come from
* networkDynamic::network.extract(onset=, terminus=, rule="any"/"all") on the same spells (R 4.6, networkDynamic).
* at() alone is checked here again to be unchanged.

set more off
clear all
do unw_core.do

mata:
string scalar nwtest_tiestr(pointer(class nw_def scalar) scalar p)
{
	real matrix el
	string rowvector nm
	string scalar s
	real scalar k, dir
	el = p->edgelist()
	nm = p->get_nodenames()
	dir = p->is_directed_boolean()
	s = ""
	for (k = 1; k <= rows(el); k++) {
		if (dir | el[k,1] < el[k,2]) {
			s = s + nm[el[k,1]] + "-" + nm[el[k,2]]
			if (el[k,3] != 1) s = s + "(" + strofreal(el[k,3]) + ")"
			s = s + " "
		}
	}
	return(strtrim(s))
}
end

capture program drop _tiestr
program _tiestr, rclass
	args name
	_nwsyntax `name'
	mata: st_local("res", nwtest_tiestr(`netobj'))
	return local ties "`res'"
end

* ---- interval network, 7 spells (the same as in the R script)
nwclear
clear
input str2 ego str2 alter start end
"1" "2" 0 3
"1" "2" 4 7
"2" "3" 1 2
"2" "3" 3 6
"3" "4" 5 9
"4" "5" 2 5
"4" "1" 6 8
end
nwset ego alter, interval(start end) name(iv)

* R results (any / all): from, to, any-ties, all-ties
local c1 "0 1|1-2|1-2"
local c2 "1 3|1-2 2-3 4-5|1-2"
local c3 "2 4|1-2 2-3 4-5|4-5"
local c4 "3 6|1-2 2-3 3-4 4-5|2-3"
local c5 "0 10|1-2 2-3 3-4 4-1 4-5|"
local c6 "5 8|1-2 2-3 3-4 4-1|3-4"
forvalues k = 1/6 {
	gettoken ft rest : c`k', parse("|")
	gettoken sep rest : rest, parse("|")
	gettoken any rest : rest, parse("|")
	gettoken sep all : rest, parse("|")
	local all = subinstr("`all'", "|", "", 1)
	local f : word 1 of `ft'
	local t : word 2 of `ft'
	foreach r in any all {
		nwattime iv, from(`f') to(`t') rule(`r') name(w) replace
		assert r(from) == `f' & r(to) == `t'
		_tiestr w
		local got `r(ties)'
		if "`r'" == "any" local exp `"`any'"'
		else local exp `"`all'"'
		local g : list sort got
		local e : list sort exp
		assert `"`g'"' == `"`e'"'
	}
}
* default rule is any
nwattime iv, from(1) to(3) name(w) replace
assert r(nobs) == 3
nwattime iv, from(1) to(3) rule(all) name(w) replace
assert r(nobs) == 1 & r(ties) == 1
* count and first/last for interval: pair 1-2 has two spells in [0,10)
nwattime iv, from(0) to(10) aggregate(count) name(w) replace
assert r(nobs) == 7
_tiestr w
assert `"`r(ties)'"' == "1-2(2) 2-3(2) 3-4 4-1 4-5"

* open-ended windows
nwattime iv, to(2) name(w) replace
_tiestr w
local g `r(ties)'
assert "`g'" == "1-2 2-3"
nwattime iv, from(7) name(w) replace
_tiestr w
assert "`r(ties)'" == "3-4 4-1"

* ---- event network, directed: R extract rule any on instantaneous spells
nwclear
clear
input str2 s str2 r t
"1" "2" 1
"1" "2" 2
"2" "3" 2
"3" "4" 3
"1" "2" 5
"2" "3" 6
"4" "1" 6
end
nwset s r, eventtime(t) name(ev)
local c1 "1 3|1-2 2-3"
local c2 "2 6|1-2 2-3 3-4"
local c3 "0 10|1-2 2-3 3-4 4-1"
local c4 "3 4|3-4"
forvalues k = 1/4 {
	gettoken ft rest : c`k', parse("|")
	gettoken sep exp : rest, parse("|")
	local f : word 1 of `ft'
	local t : word 2 of `ft'
	nwattime ev, from(`f') to(`t') name(w) replace
	_tiestr w
	local g `r(ties)'
	local g : list sort g
	local e : list sort exp
	assert `"`g'"' == `"`e'"'
}
* event counts: [0,10) has 7 events; pair 1-2 three times, 2-3 twice
nwattime ev, from(0) to(10) aggregate(count) name(wc) replace
assert r(nobs) == 7
_tiestr wc
assert `"`r(ties)'"' == "1-2(3) 2-3(2) 3-4 4-1" | `"`r(ties)'"' == "1-2(3) 2-3(2) 4-1 3-4"
* upper bound excluded, lower bound included
nwattime ev, from(2) to(3) name(w) replace
assert r(nobs) == 2
nwattime ev, from(6) to(6.5) name(w) replace
assert r(nobs) == 2
* empty window is not an error
nwattime ev, from(7) to(9) name(w) replace
assert r(ties) == 0 & r(nobs) == 0

* ---- event network with values, undirected: first / last / count / binary
nwclear
clear
input str2 s str2 r v t
"1" "2" 5 1
"2" "1" 7 2
"2" "3" 2 2
"1" "2" 9 4
end
nwset s r v, eventtime(t) name(evv) undirected
nwattime evv, from(1) to(4) aggregate(first) name(w) replace
_tiestr w
assert `"`r(ties)'"' == "1-2(5) 2-3(2)"
nwattime evv, from(1) to(5) aggregate(last) name(w) replace
_tiestr w
assert `"`r(ties)'"' == "1-2(9) 2-3(2)"
nwattime evv, from(1) to(5) aggregate(count) name(w) replace
_tiestr w
assert `"`r(ties)'"' == "1-2(3) 2-3"
nwattime evv, from(1) to(5) name(w) replace
_tiestr w
assert `"`r(ties)'"' == "1-2 2-3"
nwattime evv, from(1) to(5) name(w) replace
assert r(nobs) == 4

* ---- snapshot network
nwclear
clear
input str2 ego str2 alter wave
"A" "B" 1
"B" "C" 2
"A" "C" 3
"A" "B" 3
end
nwset ego alter, time(wave) name(sn) undirected
nwattime sn, from(2) to(4) name(w) replace
_tiestr w
assert `"`r(ties)'"' == "A-B A-C B-C"
nwattime sn, from(1) to(3) aggregate(count) name(w) replace
_tiestr w
assert `"`r(ties)'"' == "A-B B-C" 
nwattime sn, from(1) to(4) aggregate(count) name(w) replace
assert r(nobs) == 4
_tiestr w
assert `"`r(ties)'"' == "A-B(2) A-C B-C"
nwattime sn, from(2) to(3) name(w) replace
assert r(nobs) == 1

* ---- at() unchanged, errors
nwattime sn, at(3) name(w) replace
assert r(at) == 3 & r(ties) == 4
_tiestr w
assert `"`r(ties)'"' == "A-B A-C"
capture nwattime sn, at(1) from(1) to(2)
assert _rc == 198
capture nwattime sn, name(w) replace
assert _rc == 100
capture nwattime sn, from(3) to(3) name(w) replace
assert _rc == 198
capture nwattime sn, from(1) to(3) aggregate(mean) name(w) replace
assert _rc == 198
capture nwattime sn, from(1) to(3) rule(all) name(w) replace
assert _rc == 198
capture nwattime sn, at(1) aggregate(count) name(w) replace
assert _rc == 198

di "test_nwattime_window: all passed"
