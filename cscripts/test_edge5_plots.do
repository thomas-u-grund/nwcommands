* edge round 5: nwglobe, nwdraw, nwplot and nwplotmatrix
cscript
do unw_core.do
set seed 5

* does a text file contain a string
capture mata: mata drop has()
mata:
real scalar has(string scalar fn, string scalar s)
{
	string colvector L
	L = cat(fn)
	return(any(strpos(L, s) :> 0))
}
end
tempfile base
local d "`c(tmpdir)'/nwedge5_plots"
capture mkdir "`d'"

* ---- nwglobe: sorted rows keep ties on the right nodes
nwclear
mata: M = J(4, 4, 0); M[1,2] = M[2,1] = 1
mata: L = ("AA", "BB", "CC", "DD")
nwset, mat(M) name(g) undirected nodenames(L)
clear
set obs 4
nwload g
gen lat = 10 * _n
gen lon = _n
gsort -lat
local before = _nwnode[1]
nwglobe g, noopen saving("`d'/globe.html") replace
assert _nwnode[1] == "`before'" & _N == 4
* the first tie is between node 1 (AA, lat 10) and node 2 (BB, lat 20)
mata: assert(has("`d'/globe.html", `"["AA","AA (1 ties)",10.0000,"'))
mata: assert(has("`d'/globe.html", `"["BB","BB (1 ties)",20.0000,"'))
mata: assert(has("`d'/globe.html", "const EDGES=[[0,1,1],];"))

* ---- nwglobe: missing size() and missing tie values give a readable page
sort _nwnode
gen sz = _n
replace sz = . in 2
nwglobe g, size(sz) noopen saving("`d'/globe2.html") replace
mata: assert(!has("`d'/globe2.html", ",.,"))
mata: assert(!has("`d'/globe2.html", `",.,"#"'))
mata: M[1,3] = M[3,1] = .
nwset, mat(M) name(m) undirected nodenames(L)
nwglobe m, noopen saving("`d'/globe3.html") replace
assert r(edges) == 1
mata: assert(!has("`d'/globe3.html", ",.]"))
gen allm = .
capture nwglobe g, size(allm) noopen saving("`d'/globe4.html") replace
assert _rc == 2000

* ---- nwdraw using: a bad file must not clear anything
local T = char(9)
file open f using "`d'/bad.nwdraw", write text replace
file write f "garbage" _n
file close f
file open f using "`d'/dup.nwdraw", write text replace
file write f "nwdraw`T'1`T'0`T'0" _n "A" _n "K" _n "R" _n
file write f "N`T'Anna`T'1`T'10`T'20`T'`T'`T'1`T'" _n
file write f "N`T'Anna`T'1`T'30`T'40`T'`T'`T'1`T'" _n
file write f "T`T'1`T'2`T'1`T'0" _n
file close f
nwclear
nwrandom 5, prob(.3) name(keepme)
sysuse auto, clear
foreach f in bad dup {
	log using "`d'/msg.log", text replace name(msg)
	capture noisily nwdraw using "`d'/`f'.nwdraw", nwclear
	local rc = _rc
	log close msg
	assert `rc' == cond("`f'" == "bad", 610, 198)
	assert _N == 74 & price[1] == 4099
	nwname keepme
}
mata: assert(has("`d'/msg.log", "two nodes of the drawing have the name Anna"))

* ---- every layout on 1, 2, 3 and 8 nodes without any tie
foreach n in 1 2 3 8 {
	foreach dir in "" undirected {
		nwclear
		clear
		mata: M = J(`n', `n', 0)
		nwset, mat(M) name(z) `dir'
		foreach l in circle grid kk mds mdsclassical frucht stress hierarchy arc chord {
			nwplot z, layout(`l')
		}
		gen ax = mod(_n, 2)
		nwplot z, layout(hive, axes(ax))
	}
}

* ---- nwplot: negative factors, missing coordinates, legend keys
nwclear
clear
mata: M = J(4, 4, 0); M[1,2] = M[2,3] = M[3,4] = 1
nwset, mat(M) name(o)
mata: C = J(4, 4, 0); C[1,2] = C[2,3] = 1; C[3,4] = 2
nwset, mat(C) name(c)
foreach opt in nodefactor edgefactor arrowfactor {
	log using "`d'/msg.log", text replace name(msg)
	capture noisily nwplot o, `opt'(-1)
	local rc = _rc
	log close msg
	assert `rc' == 198
	mata: assert(has("`d'/msg.log", "must not be negative"))
}
nwplot o, edgecolor(c) export("`d'/leg.svg") replace
mata: assert(has("`d'/leg.svg", ">c = 1<") & has("`d'/leg.svg", ">c = 2<"))
mata: assert(!has("`d'/leg.svg", ">c = 0<"))
* a tie without a value of the color network keeps its key
mata: C[3,4] = 0
nwdrop c
nwset, mat(C) name(c)
nwplot o, edgecolor(c) export("`d'/leg.svg") replace
mata: assert(has("`d'/leg.svg", ">c = 0<"))
clear
set obs 4
gen px = mod(_n, 2)
gen py = _n
replace px = . in 3
log using "`d'/msg.log", text replace name(msg)
nwplot o, nodexy(px py)
log close msg
mata: assert(has("`d'/msg.log", "1 of 4 nodes have a missing coordinate"))
* the interactive page marks the node and its two ties as not drawn, and keeps their rows
log using "`d'/msg.log", text replace name(msg)
nwplot o, nodexy(px py) interactive noopen fname("`d'/int.html")
log close msg
mata: assert(has("`d'/msg.log", "1 of 4 nodes have a missing coordinate"))
mata: s = invtokens(cat("`d'/int.html")', char(10))
mata: k = `"{"missing":true,"id":"'
mata: assert(strpos(s, k + `""n3""') & !strpos(s, k + `""n1""'))
mata: assert(strpos(s, k + `""e2""') & strpos(s, k + `""e3""') & !strpos(s, k + `""e1""'))
mata: assert(has("`d'/int.html", "allRows("))

* ---- nwplotmatrix: one group, a group variable without values
nwclear
clear
mata: M = J(4, 4, 0); M[1,2] = M[2,3] = M[3,4] = M[4,1] = 1
nwset, mat(M) name(n)
gen one = 1
gen allm = .
nwplotmatrix n, group(one)
capture nwplotmatrix n, blockcolor(allm)
assert _rc == 2000
gen part = cond(_n < 3, 1, .)
nwplotmatrix n, blockcolor(part)
gen str5 s = cond(_n < 3, "a", "")
foreach o in label group blockcolor {
	local more = cond("`o'" == "blockcolor", "lab", "")
	nwplotmatrix n, `o'(s) `more' export("`d'/pm_`o'.svg", replace)
}
* empty names are not replaced by the position of the node
mata: assert(!has("`d'/pm_label.svg", ">3</text>") & !has("`d'/pm_label.svg", ">4</text>"))
mata: assert(!has("`d'/pm_group.svg", ">3.5</text>"))

* ---- nwplotmatrix: sortby() is used inside group()
gen g = cond(_n < 3, 1, 2)
gen back = -_n
nwplotmatrix n, group(g) lab export("`d'/s1.svg", replace)
nwplotmatrix n, group(g) sortby(back) lab export("`d'/s2.svg", replace)
mata: assert(cat("`d'/s1.svg") != cat("`d'/s2.svg"))

* ---- nwplotmatrix: the smallest tie value does not share the colour of 0
qui run nwplotmatrix.ado
foreach low in 1 -1 {
	clear
	matrix A = J(20, 20, 0)
	matrix A[1,2] = `low'
	forvalues i = 3/10 {
		matrix A[`i', 1] = 50 * sign(`low')
	}
	_mkdata, mat(A)
	qui su cb if col1 == 0, meanonly
	local zero = r(mean)
	assert r(min) == r(max)
	qui su cb if col1 == `low', meanonly
	assert r(min) != `zero'
}

di as txt "PASS test_edge5_plots"
