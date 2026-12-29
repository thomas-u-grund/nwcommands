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

di "PASS test_sna_edge"
