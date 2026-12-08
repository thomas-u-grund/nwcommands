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

* ---------------------------------------------------------------------------------------------
* node level: one row per node and window (options nodes and nstats()). Reference values from R:
* networkDynamic::network.extract(onset, terminus, rule = "any"), then sna per window
* (cscripts/ref/tseries_nodes.R, networkDynamic 0.12.0, sna 2.8)
* ---------------------------------------------------------------------------------------------
nwclear
clear
input str4 ego str4 alter start end
"u07" "u08" 17 19
"u02" "u05" 17 19
"u07" "u10" 6 11
"u02" "u06" 0 2
"u05" "u08" 7 12
"u02" "u07" 4 5
"u04" "u07" 13 17
"u06" "u09" 2 6
"u05" "u06" 18 20
"u04" "u10" 14 16
"u01" "u06" 11 15
"u03" "u04" 1 3
"u03" "u08" 3 8
"u02" "u10" 10 11
"u06" "u08" 5 6
"u09" "u10" 10 11
"u02" "u03" 3 4
"u02" "u09" 13 17
end
nwset ego alter, interval(start end) name(nu) undirected
tempfile refu refd
clear
input double tfrom str4 label double(r_degree r_indegree r_outdegree r_harmonic r_closeness r_betweenness r_comp r_compsize)
0 "u01"                0 . .                0 .                0 1 1
0 "u02"                3 . .              4.5 0.666666666666667                7 2 7
0 "u03"                3 . . 4.33333333333333              0.6                6 2 7
0 "u04"                1 . . 2.91666666666667              0.4                0 2 7
0 "u05"                0 . .                0 .                0 3 1
0 "u06"                3 . . 4.33333333333333              0.6                6 2 7
0 "u07"                1 . .                3 0.428571428571429                0 2 7
0 "u08"                2 . . 3.83333333333333 0.545454545454545                2 2 7
0 "u09"                1 . . 2.91666666666667              0.4                0 2 7
0 "u10"                0 . .                0 .                0 4 1
4 "u01"                0 . .                0 .                0 1 1
4 "u02"                1 . .              1.5 0.666666666666667                0 2 3
4 "u03"                1 . . 2.33333333333333              0.5                0 3 5
4 "u04"                0 . .                0 .                0 4 1
4 "u05"                1 . . 2.33333333333333              0.5                0 3 5
4 "u06"                2 . .                3 0.666666666666667                3 3 5
4 "u07"                2 . .                2                1                1 2 3
4 "u08"                3 . .              3.5              0.8                5 3 5
4 "u09"                1 . . 2.16666666666667 0.444444444444444                0 3 5
4 "u10"                1 . .              1.5 0.666666666666667                0 2 3
8 "u01"                1 . .                1                1                0 1 2
8 "u02"                2 . . 2.83333333333333 0.571428571428571                0 2 5
8 "u03"                0 . .                0 .                0 3 1
8 "u04"                1 . . 2.16666666666667 0.444444444444444                0 2 5
8 "u05"                1 . .                1                1                0 4 2
8 "u06"                1 . .                1                1                0 1 2
8 "u07"                2 . .                3 0.666666666666667                3 2 5
8 "u08"                1 . .                1                1                0 4 2
8 "u09"                2 . . 2.83333333333333 0.571428571428571                0 2 5
8 "u10"                3 . .              3.5              0.8                4 2 5
12 "u01"                1 . .                1                1                0 1 2
12 "u02"                2 . .                2                1                1 2 3
12 "u03"                0 . .                0 .                0 3 1
12 "u04"                2 . .              2.5             0.75                2 4 4
12 "u05"                1 . .              1.5 0.666666666666667                0 2 3
12 "u06"                1 . .                1                1                0 1 2
12 "u07"                2 . .              2.5             0.75                2 4 4
12 "u08"                1 . . 1.83333333333333              0.5                0 4 4
12 "u09"                1 . .              1.5 0.666666666666667                0 2 3
12 "u10"                1 . . 1.83333333333333              0.5                0 4 4
16 "u01"                0 . .                0 .                0 1 1
16 "u02"                2 . .              2.5             0.75                2 2 4
16 "u03"                0 . .                0 .                0 3 1
16 "u04"                1 . .              1.5 0.666666666666667                0 4 3
16 "u05"                2 . .              2.5             0.75                2 2 4
16 "u06"                1 . . 1.83333333333333              0.5                0 2 4
16 "u07"                2 . .                2                1                1 4 3
16 "u08"                1 . .              1.5 0.666666666666667                0 4 3
16 "u09"                1 . . 1.83333333333333              0.5                0 2 4
16 "u10"                0 . .                0 .                0 5 1
20 "u01"                0 . .                0 .                0 1 1
20 "u02"                0 . .                0 .                0 2 1
20 "u03"                0 . .                0 .                0 3 1
20 "u04"                0 . .                0 .                0 4 1
20 "u05"                0 . .                0 .                0 5 1
20 "u06"                0 . .                0 .                0 6 1
20 "u07"                0 . .                0 .                0 7 1
20 "u08"                0 . .                0 .                0 8 1
20 "u09"                0 . .                0 .                0 9 1
20 "u10"                0 . .                0 .                0 10 1
end
save `refu'

nwtseries nu, width(6) step(4) from(0) to(24) nstats(degree harmonic closeness betweenness component compsize) clear
assert r(windows) == 6 & r(step) == 4 & r(width) == 6
local nn = r(nodes)
assert `nn' == 10 & _N == 6 * `nn'
assert "`r(nstats)'" == "degree harmonic closeness betweenness component compsize"
unab vars : *
assert "`vars'" == "tfrom tto node label degree harmonic closeness betweenness component compsize"
assert node == mod(_n - 1, `nn') + 1
assert tto == min(tfrom + 6, 24)
assert tfrom == 4 * floor((_n - 1) / `nn')
* the label is the name of the node in the network
_nwsyntax nu
local labs = subinstr("`labs'", ",", " ", .)
forvalues i = 1/`nn' {
	assert label[`i'] == "`: word `i' of `labs''"
}
* nodes without a tie in a window stay in the series: degree 0, harmonic 0, betweenness 0, a component of their own
count if degree == 0
assert r(N) > 0
assert harmonic == 0 & compsize == 1 & betweenness == 0 if degree == 0
tabulate closeness if degree == 0, missing
merge 1:1 tfrom label using `refu', assert(match) nogenerate
assert degree == r_degree
assert reldif(harmonic, r_harmonic) < 1e-9
assert reldif(betweenness, r_betweenness) < 1e-9
assert compsize == r_compsize
* closeness is reach / farness (as igraph); R has none for a node that reaches nobody
assert reldif(closeness, r_closeness) < 1e-9 if r_closeness < .
* the numbering of the components differs from R's, the partition is the same
egen __g1 = group(tfrom component)
egen __g2 = group(tfrom r_comp)
egen __g3 = group(tfrom component r_comp)
quietly summarize __g1
local m1 = r(max)
quietly summarize __g2
assert r(max) == `m1'
quietly summarize __g3
assert r(max) == `m1'

* nodes alone or nstats() alone start the node level; the default statistic is the degree
nwtseries nu, width(6) step(4) from(0) to(24) nodes clear
unab vars : *
assert "`vars'" == "tfrom tto node label degree"
assert _N == 60
nwtseries nu, width(6) step(4) from(0) to(24) nstats(compsize) clear
assert _N == 60 & compsize >= 1
* the window range from the data, as at the network level
nwtseries nu, width(10) nodes clear
assert _N == 20 & tfrom[1] == 0 & tfrom[_N] == 10
* a window without any tie: every node is an isolate
nwtseries nu, width(1) from(-5) to(-4) nstats(degree compsize betweenness harmonic) clear
assert _N == 10 & degree == 0 & compsize == 1 & betweenness == 0 & harmonic == 0
* the view of a window is removed and the network level still works
nwtseries nu, width(6) step(4) from(0) to(24) stats(ties) clear
assert _N == 6 & ties[1] == 7

* directed network: in, out and total degree, harmonic centrality and betweenness follow the direction of the ties, strong components
nwclear
clear
input str4 ego str4 alter start end
"d01" "d05" 10 13
"d03" "d06" 11 13
"d09" "d07" 17 20
"d08" "d07" 14 16
"d05" "d02" 9 12
"d07" "d01" 15 20
"d06" "d05" 4 5
"d06" "d01" 14 19
"d05" "d04" 11 15
"d05" "d06" 2 3
"d09" "d05" 16 18
"d04" "d08" 11 15
"d09" "d02" 15 19
"d07" "d03" 12 16
"d06" "d02" 8 12
"d09" "d04" 4 9
"d08" "d06" 8 13
"d05" "d07" 18 23
"d08" "d03" 4 8
"d02" "d06" 5 10
end
nwset ego alter, interval(start end) name(nd) directed
clear
input double tfrom str4 label double(r_degree r_indegree r_outdegree r_harmonic r_closeness r_betweenness r_comp r_compsize)
0 "d01"                0                0                0                0 .                0 1 1
0 "d02"                1                0                1              1.5 0.666666666666667                0 2 1
0 "d03"                1                1                0                0 .                0 3 1
0 "d04"                1                1                0                0 .                0 4 1
0 "d05"                2                1                1                1                1                0 5 2
0 "d06"                3                2                1                1                1                1 5 2
0 "d07"                0                0                0                0 .                0 6 1
0 "d08"                1                0                1                1                1                0 7 1
0 "d09"                1                0                1                1                1                0 8 1
4 "d01"                0                0                0                0 .                0 1 1
4 "d02"                3                2                1              1.5 0.666666666666667                1 2 3
4 "d03"                1                1                0                0 .                0 3 1
4 "d04"                1                1                0                0 .                0 4 1
4 "d05"                2                1                1              1.5 0.666666666666667                0 2 3
4 "d06"                4                2                2                2                1                3 2 3
4 "d07"                0                0                0                0 .                0 5 1
4 "d08"                2                0                2                3 0.666666666666667                0 6 1
4 "d09"                1                0                1                1                1                0 7 1
8 "d01"                1                0                1 2.66666666666667 0.454545454545455                0 1 1
8 "d02"                3                2                1                1                1                2 2 2
8 "d03"                2                1                1              1.5 0.666666666666667                2 3 1
8 "d04"                3                2                1 1.83333333333333              0.5                5 4 1
8 "d05"                3                1                2                3 0.666666666666667                4 5 1
8 "d06"                4                3                1                1                1                5 2 2
8 "d07"                1                0                1 1.83333333333333              0.5                0 6 1
8 "d08"                2                1                1              1.5 0.666666666666667                4 7 1
8 "d09"                1                0                1 2.08333333333333              0.4                0 8 1
12 "d01"                3                2                1 2.53333333333333 0.315789473684211               15 1 7
12 "d02"                1                1                0                0 .                0 2 1
12 "d03"                2                1                1             2.45 0.285714285714286                2 1 7
12 "d04"                2                1                1 2.91666666666667              0.4               16 1 7
12 "d05"                3                2                1 2.66666666666667 0.352941176470588               17 1 7
12 "d06"                3                2                1             2.45 0.285714285714286                8 1 7
12 "d07"                4                2                2 3.58333333333333 0.461538461538462               11 1 7
12 "d08"                3                1                2 3.58333333333333 0.461538461538462               15 1 7
12 "d09"                3                0                3 5.16666666666667 0.533333333333333                0 3 1
16 "d01"                2                2                0                0 .                0 1 1
16 "d02"                1                1                0                0 .                0 2 1
16 "d03"                0                0                0                0 .                0 3 1
16 "d04"                0                0                0                0 .                0 4 1
16 "d05"                2                1                1              1.5 0.666666666666667                0 5 1
16 "d06"                1                0                1                1                1                0 6 1
16 "d07"                3                2                1                1                1                2 7 1
16 "d08"                0                0                0                0 .                0 8 1
16 "d09"                3                0                3              3.5              0.8                0 9 1
20 "d01"                0                0                0                0 .                0 1 1
20 "d02"                0                0                0                0 .                0 2 1
20 "d03"                0                0                0                0 .                0 3 1
20 "d04"                0                0                0                0 .                0 4 1
20 "d05"                1                0                1                1                1                0 5 1
20 "d06"                0                0                0                0 .                0 6 1
20 "d07"                1                1                0                0 .                0 7 1
20 "d08"                0                0                0                0 .                0 8 1
20 "d09"                0                0                0                0 .                0 9 1
end
save `refd'

nwtseries nd, width(6) step(4) from(0) to(24) nstats(degree indegree outdegree harmonic closeness betweenness component compsize) clear
local nn = r(nodes)
assert _N == 6 * `nn'
assert degree == indegree + outdegree
merge 1:1 tfrom label using `refd', assert(match) nogenerate
assert degree == r_degree
assert reldif(harmonic, r_harmonic) < 1e-9
assert reldif(betweenness, r_betweenness) < 1e-9
assert compsize == r_compsize
* closeness is reach / farness (as igraph); R has none for a node that reaches nobody
assert reldif(closeness, r_closeness) < 1e-9 if r_closeness < .
assert indegree == r_indegree & outdegree == r_outdegree
* the numbering of the components differs from R's, the partition is the same
egen __g1 = group(tfrom component)
egen __g2 = group(tfrom r_comp)
egen __g3 = group(tfrom component r_comp)
quietly summarize __g1
local m1 = r(max)
quietly summarize __g2
assert r(max) == `m1'
quietly summarize __g3
assert r(max) == `m1'
count if indegree == 0 & outdegree == 0
assert r(N) > 0

* errors
capture nwtseries nd, width(6) nodes
assert _rc == 4
capture nwtseries nd, width(6) nodes stats(ties) clear
assert _rc == 198
capture nwtseries nd, width(6) nstats(bogus) clear
assert _rc == 198
capture nwtseries nd, width(6) nstats(degree) stats(ties) clear
assert _rc == 198
nwclear
clear
input str1 ego str1 alter start end
"a" "b" 0 2
"b" "c" 1 4
end
nwset ego alter, interval(start end) name(ug) undirected
capture nwtseries ug, width(2) nstats(indegree) clear
assert _rc == 198
capture nwtseries ug, width(2) nstats(outdegree) clear
assert _rc == 198
capture nwtseries ug, width(2) nstats(degree) from(5) to(3) clear
assert _rc == 198
nwclear
clear
input str1 ego str1 alter
"a" "b"
end
nwset ego alter, name(st) edgelist
capture nwtseries st, width(1) nodes clear
assert _rc == 198
* empty leading windows on an event network: nodes that never appear in a window have degree 0 (not missing), directed and undirected
clear
input str2 ego str2 alter t
"a" "b" 3
"b" "c" 4
"c" "d" 6
end
tempfile evdat
save `evdat'
foreach dd in directed undirected {
	nwclear
	use `evdat', clear
	nwset ego alter, `dd' eventtime(t) name(evw)
	nwtseries evw, from(0) width(1) to(8) nodes nstats(degree betweenness closeness harmonic component compsize) clear
	assert _N == 8 * 4
	assert !missing(degree)
	assert degree == 0 if tfrom <= 2 | tfrom == 5 | tfrom == 7
	assert harmonic == 0 & betweenness == 0 if tfrom <= 2
	assert compsize == 1 if tfrom <= 2
	assert degree == 1 if tfrom == 3 & inlist(label, "a", "b")
	assert degree == 0 if tfrom == 3 & inlist(label, "c", "d")
	if "`dd'" == "directed" {
		nwtseries evw, from(0) width(1) to(8) nodes nstats(outdegree indegree) clear
		assert !missing(outdegree, indegree)
		assert outdegree == 0 & indegree == 0 if tfrom <= 2
		assert outdegree == 1 if tfrom == 3 & label == "a"
		assert indegree == 1 if tfrom == 3 & label == "b"
	}
	nwtseries evw, from(0) width(1) to(8) stats(ties density meandegree maxdegree centralization components lcc) clear
	assert ties == 0 & density == 0 & meandegree == 0 & maxdegree == 0 & centralization == 0 if tfrom <= 2
	assert components == 4 & lcc == 1 if tfrom <= 2
	assert ties == 1 if tfrom == 3
	assert maxdegree == 1 if tfrom == 3
	assert !missing(maxdegree, centralization, components, lcc)
}
display "test_nwtseries: PASS"
