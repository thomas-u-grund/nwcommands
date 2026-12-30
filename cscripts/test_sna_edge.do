* edge cases of group centrality, rich club, k-clique, Girvan-Newman, LFR and the example of nwcentral
cscript
do unw_core.do

* group(): values that give the same row name get rows of their own name
nwclear
nwset, mat((0,1,0,0,0,0\1,0,1,0,0,0\0,1,0,1,0,0\0,0,1,0,1,0\0,0,0,1,0,1\0,0,0,0,1,0)) name(p6) undirected
nwload p6, xvars
generate s = cond(_n <= 2, "a b", cond(_n <= 4, "a_b", "c"))
nwdegree p6, group(s)
matrix T = r(table)
local rn : rownames T
assert `"`rn'"' == "g_a_b g_a_b_2 g_c"
generate double big = cond(_n <= 3, 123456789, 123456790)
nwcloseness p6, group(big)
matrix T = r(table)
local rn : rownames T
assert `"`rn'"' == "g_123456789 g_123456790"
generate str50 lname = "a_very_long_name_of_a_group_of_nodes_" + cond(_n <= 3, "1", "2")
nwbetween p6, group(lname)
matrix T = r(table)
local rn : rownames T
assert "`: word 1 of `rn''" != "`: word 2 of `rn''"
assert rowsof(T) == 2

* richclub: reps(), niter() and seed() need normalized
foreach o in reps(3) niter(3) seed(1) {
	capture nwassortativity p6, richclub `o'
	assert _rc == 198
}
nwassortativity p6, richclub normalized reps(3) niter(3) seed(1)

* lfr: tau1() and tau2() must be given (a missing value is refused)
foreach o in "tau1(.) tau2(1)" "tau1(2) tau2(.)" {
	capture nwrandom 50, lfr mu(.1) `o' mindegree(2)
	assert _rc == 198
}

* nwcommunity: the node names are not overwritten
foreach a in louvain girvannewman kclique {
	capture nwcommunity p6, algorithm(`a') generate(_nwnode) replace
	assert _rc == 198
	assert _nwnode[1] != ""
}
* names too long for the second variable of kclique: refused before anything is made
capture nwcommunity p6, algorithm(kclique) generate(abcdefghijklmnopqrstuvwxyz12345)
assert _rc == 198
capture confirm variable abcdefghijklmnopqrstuvwxyz12345, exact
assert _rc != 0

* girvannewman refused by the time guard leaves the variable of replace as it was
nwrandom 2000, prob(.05) undirected name(big)
nwload big, xvars
generate keepme = 7
capture nwcommunity big, algorithm(girvannewman) generate(keepme) replace
assert _rc == 484
assert keepme[1] == 7

* the example of nwcentral: current flow on a connected network
nwwebuse florentine, nwclear
nwdropnodes flomarriage, nodes(pucci)
nwcentral flomarriage, measure(currentflow) generate(_cf)
assert _cf[1] < .

* group betweenness where networkx 3.7 gives 10.5 (exact count of the shortest paths: 10)
nwclear
clear
input from to
0 5
0 9
0 11
1 2
2 5
2 6
3 6
3 9
3 11
4 8
4 9
4 12
5 9
6 7
6 10
6 11
7 10
8 9
9 10
10 13
end
replace from = from + 1
replace to = to + 1
nwfromedge from to, name(gb) undirected
clear
set obs 14
generate grp = (_n == 6 | _n == 14)
nwbetween gb, group(grp)
matrix T = r(table)
assert T[2, 2] == 10

* lfr: an odd sum of the degrees stays within maxdegree()
nwrandom 101, lfr mu(.2) tau1(2) tau2(1.5) mindegree(5) maxdegree(5) mincommunity(10) maxcommunity(30) name(odd)
assert r(dropped) == 1
nwdegree odd, generate(_dodd)
quietly summarize _dodd
assert r(max) == 5 & r(min) == 4 & r(sum) == 504

* lfr: community sizes are drawn so that they hold the degrees, when such sizes exist
forvalues s = 1/10 {
	set seed `s'
	nwrandom 200, lfr mu(.1) tau1(2.5) tau2(1.5) avgdegree(10) mincommunity(20) maxcommunity(50) name(fit) replace
	assert r(capped) == 0
}

* small world: omega does not depend on how the nodes are numbered
nwclear
nwwebuse florentine, nwclear
set seed 1
nwsummarize flomarriage, smallworld reps(200)
scalar om1 = r(omega)
nwpermute flomarriage, generate(perm)
nwsummarize perm, smallworld reps(200)
assert abs(r(omega) - om1) < .05

di "PASS test_sna_edge"
