* Hand-checked cases, edge cases and error paths of: group() of nwdegree, nwcloseness, nwbetween; efficiency and smallworld of
* nwsummarize; richclub of nwassortativity; algorithm(girvannewman) and algorithm(kclique) of nwcommunity
clear all
set more off
global sna1_bad 0
capture program drop near
program near
	args value expected label
	if !(reldif(`value', `expected') < 1e-9 | (`value' >= . & `expected' >= .)) {
		global sna1_bad = $sna1_bad + 1
		di "FAIL `label': got " `value' " expected " `expected'
	}
end
capture program drop rcis
program rcis
	gettoken rc 0 : 0
	gettoken colon 0 : 0, parse(":")
	capture `0'
	if _rc != `rc' {
		global sna1_bad = $sna1_bad + 1
		di "FAIL error code " _rc " instead of `rc': `0'"
	}
end
capture program drop mknet
program mknet
	// net name "1 2, 2 3" nodes [directed]
	args name ties n directed
	nwclear
	clear
	mata: A = J(`n', `n', 0)
	local rest "`ties'"
	while "`rest'" != "" {
		gettoken tie rest : rest, parse(",")
		if "`tie'" == "," continue
		tokenize `tie'
		mata: A[`1', `2'] = 1
		if "`directed'" == "" mata: A[`2', `1'] = 1
	}
	if "`directed'" == "" nwset, mat(A) name(`name') undirected
	else nwset, mat(A) name(`name') directed
	qui set obs `n'
end

* ---- group centrality: path 1-2-3-4-5, the set {3} --------------------------
mknet p "1 2, 2 3, 3 4, 4 5" 5
gen byte g = 1 if _n == 3
nwdegree p, group(g)
matrix T = r(table)
near T[1,1] 1 "size"
near T[1,2] 2 "degree"
near T[1,3] .5 "normalized degree"
nwcloseness p, group(g)
matrix T = r(table)
near T[1,2] 6 "farness"
near T[1,4] 4/6 "closeness"
nwbetween p, group(g)
matrix T = r(table)
near T[1,2] 4 "betweenness"
near T[1,3] 2/3 "normalized betweenness"
* a string variable, two sets
gen str5 s = cond(_n <= 2, "low", cond(_n == 5, "high", ""))
nwdegree p, group(s)
near r(groups) 2 "groups"
matrix T = r(table)
assert "`: rowfullnames T'" == "g_high g_low"
near T[1,2] 1 "degree of high"
near T[2,2] 1 "degree of low"
* every node in the set: no outsiders
gen byte all = 1
nwdegree p, group(all)
matrix T = r(table)
near T[1,2] 0 "all: degree"
near T[1,3] . "all: normalized"
nwbetween p, group(all)
matrix T = r(table)
near T[1,2] 0 "all: betweenness"
near T[1,3] . "all: normalized betweenness"
* errors
gen byte none = .
rcis 2000 : nwdegree p, group(none)
rcis 198 : nwdegree p, group(g) generate(x)
rcis 198 : nwcloseness p, group(g) generate(a b c)
rcis 198 : nwbetween p, group(g) standardize
rcis 111 : nwdegree p, group(nosuchvariable)

* ---- directed 1 -> 2 -> 3 ---------------------------------------------------
mknet d "1 2, 2 3" 3 directed
gen byte a = 1 if _n == 1
gen byte b = 1 if _n == 2
nwdegree d, group(a)
matrix T = r(table)
near T[1,2] 1 "out degree"
near T[1,4] 0 "in degree"
nwcloseness d, group(a)
matrix T = r(table)
near T[1,2] 3 "out farness"
near T[1,4] 2/3 "out closeness"
nwcloseness d, group(a) reverse
matrix T = r(table)
near T[1,3] 0 "reverse reached"
near T[1,4] . "reverse closeness"
nwbetween d, group(b)
matrix T = r(table)
near T[1,2] 1 "directed betweenness"
near T[1,3] .5 "directed normalized betweenness"
nwbetween d, group(b) symmetrize
assert r(directed) == "symmetrized"

* ---- efficiency ------------------------------------------------------------
mknet s "1 2, 1 3, 1 4" 4
nwsummarize s, efficiency
near r(global_efficiency) .75 "star global"
near r(local_efficiency) 0 "star local"
mknet k "1 2, 1 3, 1 4, 2 3, 2 4, 3 4" 4
nwsummarize k, efficiency
near r(global_efficiency) 1 "K4 global"
near r(local_efficiency) 1 "K4 local"
mknet e "" 4
nwsummarize e, efficiency smallworld
near r(global_efficiency) 0 "empty global"
near r(sigma) . "empty sigma"
near r(omega) . "empty omega"

* ---- small world -----------------------------------------------------------
mknet k5 "1 2, 1 3, 1 4, 1 5, 2 3, 2 4, 2 5, 3 4, 3 5, 4 5" 5
nwsummarize k5, smallworld
near r(sigma) 1 "K5 sigma"
near r(omega) 0 "K5 omega"
near r(sw_nodes) 5 "K5 nodes"
nwclear
nwsmall 60, k(3) prob(.05) undirected name(sw)
nwsummarize sw, smallworld seed(5) reps(4)
local s1 = r(sigma)
local o1 = r(omega)
assert `s1' > 1.5
nwsummarize sw, smallworld seed(5) reps(4)
near r(sigma) `s1' "seed sigma"
near r(omega) `o1' "seed omega"
rcis 198 : nwsummarize sw, smallworld reps(0)
rcis 198 : nwsummarize sw, reps(3)
* a list of networks and save()
nwclear
nwrandom 30, prob(.15) undirected name(r1)
nwrandom 30, prob(.15) undirected name(r2)
tempfile res
nwsummarize r1 r2, efficiency smallworld reps(2) save(`res')
preserve
use `res', clear
assert _N == 2
confirm variable global_efficiency local_efficiency sigma omega sw_pathlength
assert !missing(sigma, omega, global_efficiency)
restore
* directed: symmetrized for small world, followed for efficiency
mknet d3 "1 2, 2 3, 3 1" 3 directed
nwsummarize d3, efficiency smallworld reps(2)
near r(global_efficiency) .75 "directed cycle"

* ---- rich club: K4 with a pendant node ------------------------------------------
mknet rc "1 2, 1 3, 1 4, 2 3, 2 4, 3 4, 1 5" 5
nwassortativity rc, richclub
matrix T = r(table)
near rowsof(T) 3 "rows"
near T[1,4] .7 "phi 0"
near T[2,4] 1 "phi 1"
near T[3,4] 1 "phi 2"
nwassortativity rc, richclub normalized reps(3) seed(2)
matrix T = r(table)
near colsof(T) 6 "columns"
near T[1,6] 1 "phi norm at k = 0"
rcis 198 : nwassortativity rc, normalized
rcis 198 : nwassortativity rc, richclub weighted
mknet dd "1 2, 2 3" 3 directed
rcis 198 : nwassortativity dd, richclub
nwassortativity dd, richclub symmetrize
mknet e2 "" 3
nwassortativity e2, richclub
near r(levels) 0 "empty rich club"

* ---- Girvan-Newman: two triangles and a bridge ---------------------------------------
mknet br "1 2, 1 3, 2 3, 4 5, 4 6, 5 6, 3 4" 6
nwcommunity br, algorithm(girvannewman) generate(c)
near r(communities) 2 "communities"
near r(modularity) 2*(3/7-.25) "modularity"
assert c[1] == c[2] & c[2] == c[3] & c[4] == c[5] & c[5] == c[6] & c[1] != c[4]
nwcommunity br, algorithm(girvannewman) groups(6) generate(c) replace
near r(communities) 6 "all singletons"
nwcommunity br, algorithm(girvannewman) groups(1) generate(c) replace
near r(communities) 1 "one"
rcis 198 : nwcommunity br, groups(2) generate(c2)
rcis 198 : nwcommunity br, k(3) generate(c2)
rcis 198 : nwcommunity br, algorithm(kclique) k(1) generate(c2)
mknet e3 "" 4
nwcommunity e3, algorithm(girvannewman) generate(c)
near r(communities) 4 "empty GN"
nwcommunity e3, algorithm(kclique) generate(kc) replace
near r(communities) 0 "empty kclique"
assert missing(kc) & kc_n == 0

* ---- k-clique communities ------------------------------------------------------
mknet t "1 2, 1 3, 2 3, 2 4, 3 4" 4
nwcommunity t, algorithm(kclique) generate(kc)
near r(communities) 1 "shared edge"
assert kc == 1 & kc_n == 1
mknet t2 "1 2, 1 3, 2 3, 3 4, 3 5, 4 5" 5
nwcommunity t2, algorithm(kclique) generate(kc) overlap
near r(communities) 2 "shared node"
near r(overlapping) 1 "overlapping"
assert kc_n[3] == 2 & kc_1[3] == 1 & kc_2[3] == 1
rcis 110 : nwcommunity t2, algorithm(kclique) generate(kc)
nwcommunity t2, algorithm(kclique) k(2) generate(kc) replace
near r(communities) 1 "k = 2: components"
mknet dd2 "1 2, 2 3, 3 1" 3 directed
rcis 198 : nwcommunity dd2, algorithm(kclique) generate(kc)
nwcommunity dd2, algorithm(kclique) generate(kc) symmetrize
near r(communities) 1 "symmetrized"

* ---- self-loops and tie values are not used ------------------------------------
nwclear
clear
mata: A = (7,3,0,0 \ 3,0,9,0 \ 0,9,5,2 \ 0,0,2,0)
nwset, mat(A) name(v) undirected selfloop
qui set obs 4
gen byte g = 1 if _n == 2
nwdegree v, group(g)
matrix T = r(table)
near T[1,2] 2 "valued with loops: degree"
nwsummarize v, efficiency
near r(global_efficiency) (6+4*.5+2/3)/12 "valued path of 4"

* ---- two-mode ------------------------------------------------------------------
nwclear
clear
mata: B = (1,1,0 \ 0,1,1)
nw2set, mat(B) name(tm)
qui set obs 5
gen byte g = 1 if _n == 1
rcis 6088 : nwdegree tm, group(g)
rcis 6088 : nwsummarize tm, efficiency
rcis 6088 : nwassortativity tm, richclub
rcis 198 : nwcommunity tm, algorithm(kclique) generate(kc)
rcis 198 : nwcommunity tm, algorithm(girvannewman) generate(c)
nwcommunity tm, algorithm(girvannewman) onemode generate(c)

if $sna1_bad == 0 di "PASS test_sna1_cases"
else {
	di "FAIL test_sna1_cases: $sna1_bad failures"
	exit 9
}
