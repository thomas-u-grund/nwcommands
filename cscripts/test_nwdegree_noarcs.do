* nwdegree of a directed network without any arc: every degree is 0 (it stopped with r(3301))
clear all
set more off
clear
input str2 ego str2 alter t
"a" "b" 3
"b" "c" 4
end
nwset ego alter, directed eventtime(t) name(ev)
nwattime ev, at(0) name(w0)
nwdegree w0, generate(o i)
assert _N == 3
assert o == 0 & i == 0
nwattime ev, at(3) name(w3)
nwdegree w3, generate(o3 i3)
assert o3 == 1 if _n == 1
assert i3 == 1 if _n == 2
assert o3 == 0 & i3 == 0 if _n == 3
di "PASS nwdegree directed without arcs"
