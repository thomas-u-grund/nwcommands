* edge round 4: nwsummarize, detail on a two-mode network; results under a name in use; nwplot with an empty selection
clear all
do unw_core.do

nwclear
mata: B = (1,0,1 \ 0,1,1 \ 1,1,0 \ 0,0,1)
nwset, mat(B) name(tm) bipartite
nwsummarize tm, detail

* a name in use: the command stops, and no network is touched or added; replace overwrites
foreach cmd in "nwrecode a (1=5), generate(z)" "nwdichotomize a, threshold(1) generate(z)" {
	nwclear
	set seed 3
	nwrandom 6, prob(.5) name(a) undirected
	nwrandom 6, prob(.9) name(z) undirected
	mata: Z = J(6, 6, 2) - 2 * I(6)
	nwreplace z = Z
	nwsummarize z
	local before "`r(valued)' `r(minval)' `r(maxval)'"
	capture `cmd'
	assert _rc == 483
	nwsummarize z
	assert "`r(valued)' `r(minval)' `r(maxval)'" == "`before'"
	qui nwset
	assert `: word count `r(nets)'' == 2
	`cmd' replace
	qui nwset
	assert `: word count `r(nets)'' == 2
	nwsummarize z
}
assert "`r(valued)'" == "false"
capture noisily nwdichotomize a z, threshold(1) generate(w w)
assert _rc == 198
foreach c in nwsimilar nwdissimilar {
	capture `c' a, name(z)
	assert _rc == 483
	`c' a, name(z) replace
}

* nwplot with a condition that no node meets
nwclear
nwrandom 6, prob(.5) name(a) undirected
gen k = _n
capture noisily nwplot a if k > 100
assert _rc == 198
nwds
assert "`r(netlist)'" == "a" | "`r(nets)'" == "a" | r(networks) == 1

display "PASS test_edge_round4_medium"
