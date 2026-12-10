cscript

* nwbetween, edge(): the betweenness of the ties equals igraph edge_betweenness() (also with cutoff(3)) on an undirected network, one with
* isolates and a directed one (cscripts/ref/batch1_ref.R), 1e-9; a network held as stored ties (more than 2,000 nodes) gets the same values
* as the Mata-free check by summing: the sum over the ties of an undirected network equals the sum of the distances over all pairs.
* Run from the repository root.
qui do unw_core.do

capture mata: mata drop tb1_csv()
mata:
real matrix tb1_csv(string scalar f)
{
	string colvector L
	real matrix M
	real scalar i
	L = cat(f)
	M = J(rows(L), cols(strtoreal(tokens(subinstr(L[1], ",", " ")))), .)
	for (i = 1; i <= rows(L); i++) M[i, .] = strtoreal(tokens(subinstr(L[i], ",", " ")))
	return(M)
}
end

nwclear
foreach m in AC AU AD {
	mata: M_`m' = tb1_csv("cscripts/batch1_fixture/`m'.csv")
	local dir = cond("`m'" == "AD", "directed", "undirected")
	nwset, mat(M_`m') `dir' name(`m') nooutput
}
foreach m in AC AU AD {
	foreach c in "" "_c3" {
		local co = cond("`c'" == "", 0, 3)
		nwbetween `m', edge(e_`m'`c') cutoff(`co') silent replace
		tempname T
		nwtomata e_`m'`c', mat(`T')
		mata: st_numscalar("__d", max(abs(editmissing(`T', 0) :- tb1_csv("cscripts/batch1_fixture/ref_edgebtw_`m'`c'.csv"))))
		if scalar(__d) > 1e-9 {
			di as err "FAIL: nwbetween `m', edge() `c' differs from igraph by " scalar(__d)
			exit 9
		}
		di as txt "PASS: nwbetween `m', edge() cutoff(`co') = igraph edge_betweenness"
	}
}

* a network held as stored ties: the total over the ties of an undirected network is the sum of the distances over the pairs (each tie
* counted for both of its directions by the network, so half of the total of both entries)
qui nwrandom 2200, prob(0.003) undirected name(big)
nwbetween big, edge(ebig) silent replace
nwgeodesic big, name(gbig)
tempname G E
nwtomata gbig, mat(`G')
nwtomata ebig, mat(`E')
mata: st_numscalar("__s1", sum(editmissing(`E', 0)) / 2)
mata: st_numscalar("__s2", sum(select(vec(editmissing(`G', 0)), vec(editmissing(`G', 0)) :> 0)) / 2)
assert reldif(scalar(__s1), scalar(__s2)) < 1e-9
di as txt "PASS: edge betweenness of a 2,200-node network sums to the sum of the distances"

* errors
capture nwbetween AC, edge(x) generate(y)
assert _rc == 198
capture nwbetween AC, edge(AC)
assert _rc == 483
