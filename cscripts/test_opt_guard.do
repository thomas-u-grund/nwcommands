capture log close
* test_opt_guard: memory guards of nwgen expressions and nwtabulate; matrix-held one-way tables
set more off
clear all
set seed 42

* one-way table of a matrix-held network: the same counts as listing all cells
clear
set obs 80
gen e = "a" + string(ceil(runiform()*20))
gen f = "b" + string(ceil(runiform()*10))
gen v = ceil(runiform()*4)/10
replace v = . in 3
nw2fromedge e f v, name(tm)
_nwsyntax tm
local n = `nodes'
mata: assert(!`netobj'->edgelist_sparse_ok())
mata: W = `netobj'->get_matrix_copy(); k = 0; for (i = 2; i <= rows(W); i++) k = k + sum(W[|i, 1 \ i, i - 1|] :< .)
mata: st_numscalar("nonmiss", k); st_numscalar("cells", rows(W) * (rows(W) + 1) / 2)
mata: mata drop W k i
qui nwtabulate tm
assert r(N) == nonmiss
qui nwtabulate tm, missing
assert r(N) == cells

* a matrix without a tie, and one where every cell of a column is the same
nwrandom 6, prob(0) undirected name(empty)
qui nwtabulate empty
assert r(N) == 15 & r(r) == 1
mata: A = J(4, 4, 1)
nwset, mat(A) name(full)
qui nwtabulate full
assert r(N) == 12 & r(r) == 1

* two-mode table of one value only (all modes linked)
clear
input str2 e str2 f
a x
a y
b x
b y
end
nw2fromedge e f, name(k22)
qui nwtabulate k22
assert r(N) == 4 & r(r) == 1

* guards: refused at once, nothing created, force accepted
clear
nwclear
nwrandom 20000, density(0.0001) name(big)
nwrandom 20000, density(0.0001) name(big2)
capture nwgen c = 2 * big
assert _rc == 484
capture nwname c
assert _rc != 0
capture nwgen big = big + big2, replace
assert _rc == 484
nwname big
capture nwtabulate big big2
assert _rc == 484

clear
nwclear
set obs 150000
gen e = ceil(runiform()*10000)
gen f = ceil(runiform()*5000)
replace e = _n if _n <= 10000
replace f = _n - 10000 if inrange(_n, 10001, 15000)
nw2fromedge e f, name(tm)
_nwsyntax tm
local n = `nodes'
clear
set obs `n'
gen g = mod(_n, 3)
capture nwtabulate tm, attribute(g)
assert _rc == 484

clear
nwclear
nwrandom 20, prob(.2) name(a)
nwrandom 20, prob(.2) name(b)
nwgen c = a + b, force
nwgen c = a + 2 * b, replace force
nwtabulate a b, permutations(3) force
clear
set obs 20
gen g = mod(_n, 2)
nwtabulate a, attribute(g) permutations(3) force

* nwglobe: the page in the temporary folder is drawn again without replace; saving() needs it
clear
nwclear
nwrandom 10, prob(.3) name(g)
set obs 10
gen lat = runiform()*50
gen lon = runiform()*50
nwglobe g, noopen
nwglobe g, noopen
local p `"`c(tmpdir)'/test_opt_guard_globe.html"'
nwglobe g, noopen saving(`"`p'"') replace
capture nwglobe g, noopen saving(`"`p'"')
assert _rc == 602
erase `"`p'"'

display "PASS test_opt_guard"
