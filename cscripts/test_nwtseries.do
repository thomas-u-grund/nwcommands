* nwtseries: statistics of a temporal network per window. Reference values from R (4.6): networkDynamic::network.extract(onset=,
* terminus=, rule="any") on the same 12-node interval network, then sna (gden, degree, centralization(degree), component.dist);
* ties, density, mean degree, maximum degree, Freeman degree centralization, number and size of components.
* The community statistics have no R twin with the same algorithm: they are checked against nwcommunity on the same window.

set more off
clear all
do unw_core.do

nwclear
clear
input str3 ego str3 alter start end
"10" "5" 0 4
"3" "6" 16 21
"12" "8" 0 4
"7" "9" 11 13
"10" "12" 10 13
"6" "5" 15 19
"8" "10" 1 3
"3" "8" 8 9
"8" "10" 16 19
"8" "10" 7 9
"6" "8" 8 12
"8" "11" 8 10
"11" "2" 13 18
"10" "7" 10 12
"12" "5" 7 10
"3" "6" 17 18
"4" "3" 2 3
"8" "5" 17 20
"2" "9" 12 14
"6" "7" 17 19
"6" "8" 10 14
"11" "12" 1 4
"5" "2" 1 6
"4" "2" 17 19
"11" "8" 7 11
"7" "8" 4 6
"2" "7" 16 17
"4" "9" 15 18
"6" "9" 8 10
"11" "6" 14 19
"8" "12" 10 11
"12" "6" 7 11
"1" "4" 10 12
"11" "1" 12 16
"4" "11" 11 14
"9" "12" 1 5
"3" "7" 0 5
"5" "12" 12 16
"8" "7" 3 4
"9" "2" 9 12
end
nwset ego alter, interval(start end) name(iv) undirected

* R: from to ties density meandegree maxdegree centralization components lcc
matrix R = (0, 6, 9, 0.136363636364, 1.5, 3, 0.163636363636, 3, 10)
matrix R = R \ (3, 9, 14, 0.212121212121, 2.33333333333, 6, 0.4, 3, 10)
matrix R = R \ (6, 12, 14, 0.212121212121, 2.33333333333, 5, 0.290909090909, 1, 12)
matrix R = R \ (9, 15, 15, 0.227272727273, 2.5, 5, 0.272727272727, 2, 11)
matrix R = R \ (12, 18, 17, 0.257575757576, 2.83333333333, 5, 0.236363636364, 1, 12)
matrix R = R \ (15, 21, 12, 0.181818181818, 2, 4, 0.218181818182, 1, 12)
matrix R = R \ (18, 24, 7, 0.106060606061, 1.16666666667, 4, 0.309090909091, 5, 7)

nwtseries iv, width(6) step(3) from(0) to(24) stats(ties density meandegree maxdegree centralization components lcc) clear
assert r(windows) == 8
assert r(step) == 3 & r(width) == 6
matrix S = r(series)
assert _N == 8
forvalues k = 1/7 {
	assert tfrom[`k'] == R[`k', 1] & tto[`k'] == R[`k', 2]
	assert ties[`k'] == R[`k', 3]
	assert reldif(density[`k'], R[`k', 4]) < 1e-9
	assert reldif(meandegree[`k'], R[`k', 5]) < 1e-9
	assert maxdegree[`k'] == R[`k', 6]
	assert reldif(centralization[`k'], R[`k', 7]) < 1e-9
	assert components[`k'] == R[`k', 8]
	assert lcc[`k'] == R[`k', 9]
}
* the 8th window [21, 24) holds what is still active at 21; the matrix r(series) is the series
assert rowsof(S) == 8 & colsof(S) == 9
assert S[8, 1] == 21 & S[8, 2] == 24 & S[8, 3] == ties[8]

* the default statistics, step() defaults to width() (windows that do not overlap), the window range defaults to the data
nwtseries iv, width(10) clear
assert r(step) == 10 & r(stats) == "ties density meandegree components"
assert _N == 3
assert tfrom[1] == 0 & tto[1] == 10 & tfrom[3] == 20 & tto[3] == 30
describe, short

* communities and modularity equal nwcommunity on the same window view
nwtseries iv, width(6) step(3) from(0) to(24) stats(communities modularity) clear
matrix S = r(series)
forvalues k = 1/8 {
	local f = S[`k', 1]
	local t = S[`k', 2]
	local c = S[`k', 3]
	local q = S[`k', 4]
	nwattime iv, from(`f') to(`t') name(chk) replace
	clear
	capture nwcommunity chk, generate(cm) replace silent
	if _rc == 0 {
		assert r(communities) == `c'
		assert reldif(r(modularity), `q') < 1e-9
	}
	else assert `c' == .
}
nwdrop chk

* a window without any tie: zero ties, density 0, every node its own component
clear
nwtseries iv, width(1) from(-5) to(-4) stats(ties density meandegree components lcc maxdegree) clear
assert ties == 0 & density == 0 & meandegree == 0 & components == 12 & lcc == 1

* a directed network
nwclear
clear
input str1 ego str1 alter t
"a" "b" 1
"b" "c" 1
"c" "a" 2
"a" "c" 3
"d" "a" 3
end
nwset ego alter, time(t) name(tv)
nwtseries tv, width(2) from(1) to(5) stats(ties density meandegree maxdegree components) clear
* [1,3): a>b, b>c, c>a ; [3,5): a>c, d>a
assert ties[1] == 3 & ties[2] == 2
assert reldif(density[1], 3/12) < 1e-12 & reldif(density[2], 2/12) < 1e-12
assert maxdegree[1] == 1 & maxdegree[2] == 1
* nwcomponents counts strong components in a directed network: {a b c} and {d}; then four singletons
assert components[1] == 2 & components[2] == 4

* errors
nwclear
clear
input str1 ego str1 alter
"a" "b"
end
nwset ego alter, name(st) edgelist
capture nwtseries st, width(1)
assert _rc == 198
nwclear
clear
input str1 ego str1 alter start end
"a" "b" 0 2
end
nwset ego alter, interval(start end) name(it)
capture nwtseries it, width(1)
assert _rc == 4
capture nwtseries it, width(0) clear
assert _rc == 198
capture nwtseries it, width(1) stats(bogus) clear
assert _rc == 198
capture nwtseries it, width(1) from(5) to(3) clear
assert _rc == 198
display "test_nwtseries: PASS"
