cscript

* nwcommunity, compare(var1 var2): adjusted Rand index, Rand index, normalized mutual information, variation of information and
* split-join distance equal igraph compare() on ten pairs of partitions of 60 nodes (cscripts/ref/batch1_ref.R), 1e-9; rows with a
* missing value are left out; string-valued groups work. Run from the repository root.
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

mata: P = tb1_csv("cscripts/batch1_fixture/cmp_partitions.csv"); R = tb1_csv("cscripts/batch1_fixture/ref_compare.csv")
clear
qui set obs 60
forvalues p = 1/10 {
	qui gen double x`p' = .
	qui gen double y`p' = .
	mata: st_store((1::60), ("x`p'", "y`p'"), P[., (2 * `p' - 1, 2 * `p')])
	nwcommunity, compare(x`p' y`p') silent
	mata: st_numscalar("__d", max(abs((st_numscalar("r(ari)"), st_numscalar("r(rand)"), st_numscalar("r(nmi)"), st_numscalar("r(vi)"), st_numscalar("r(splitjoin)")) :- R[`p', .])))
	if scalar(__d) > 1e-9 {
		di as err "FAIL: pair `p' differs from igraph by " scalar(__d)
		exit 9
	}
	assert r(N) == 60
}
di as txt "PASS: nwcommunity, compare() = igraph compare() on ten pairs"

* missing values and string groups
qui replace x1 = . in 1/5
nwcommunity, compare(x1 y1) silent
assert r(N) == 55
qui gen str3 sx = "g" + string(x2)
qui gen str3 sy = "h" + string(y2)
nwcommunity, compare(sx sy) silent
local a = r(ari)
nwcommunity, compare(x2 y2) silent
assert abs(`a' - r(ari)) < 1e-12
di as txt "PASS: missing values left out, string groups"
nwcommunity, compare(x2 y2)
