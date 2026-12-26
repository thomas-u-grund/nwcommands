cscript

do unw_core.do

* nwqap on degenerate input (empty dependent network, one tie with missing
* predictor values, predictor without ties, one permutation) and the
* nwcomponents countonly note. Reference numbers: nwqap of nwcommands 3.62.0,
* which fits the model to all dyads in every permutation.

nwclear
mata: rseed(1); X = (runiform(20,20) :< .3); _diag(X, 0)
mata: Y = J(20,20,0); Y[2,13] = 1
mata: H = X; H[|1,1 \ 20,10|] = J(20,10,.); _diag(H, 0)
nwset, mat(X) name(x) directed
nwset, mat(Y) name(y) directed
nwset, mat(H) name(h) directed
nwset, mat(J(20,20,0)) name(e) directed

* empty dependent network
set seed 7
nwqap e x, type(regress) permutations(20)
assert _b[x] == 0 & _b[_cons] == 0
assert missing(el(e(pvalues),1,1))
set seed 7
capture nwqap e x, permutations(20)
assert _rc == 2000

* one tie, half of the predictor missing
set seed 7
nwqap y h, type(regress) permutations(60)
assert reldif(_b[h], -1/141) < 1e-6
assert reldif(_b[_cons], 1/141) < 1e-6
assert reldif(el(e(pvalues),1,1), 26/61) < 1e-7
assert reldif(el(e(pvalues),1,2), 14/61) < 1e-7
assert e(N) == 190 & e(nmissing) == 190
set seed 7
nwqap y h, type(regress) permutations(60) qapspp
assert el(e(pvalues),1,1) == 1

* a predictor without ties, double semi-partialling
foreach t in logit regress {
	set seed 7
	nwqap y x e, type(`t') permutations(20) qapspp
	assert el(e(pvalues),1,1) == 1
	assert missing(el(e(pvalues),1,2))
	assert reldif(el(e(pvalues),1,3), 10/21) < 1e-7
}
assert reldif(_b[_cons], 0.00361011) < 1e-5

* a single permutation: no variance, p = (outer + 1) / 2
set seed 7
nwqap x y, permutations(1)
assert el(e(V),1,1) == 0 & el(e(V),2,2) == 0
assert inlist(el(e(pvalues),1,1), .5, 1)
set seed 7
nwqap x y, permutations(1) type(regress) qapspp
assert inlist(el(e(pvalues),1,1), .5, 1)

* qapspp without independent variables: the plain test of the constant
set seed 7
nwqap x, permutations(6)
matrix p0 = e(pvalues)
matrix b0 = e(b)
set seed 7
nwqap x, permutations(6) qapspp
assert mreldif(e(b), b0) == 0
assert el(e(pvalues),1,1) == el(p0,1,1)

* a model without a constant gives a clear error
capture nwqap x y, permutations(5) typeoptions(noconstant)
assert _rc == 198

* nwcomponents: the note must not point to a result that countonly omits
nwclear
nwrandom 1100, prob(0) name(iso)
tempfile lg
quietly log using "`lg'", text replace name(edge5)
nwcomponents iso, generate(comp) countonly
local nc = r(components)
local nl = r(largest)
quietly log close edge5
assert `nc' == 1100 & `nl' == 1
mata: st_local("msg", stritrim(invtokens(cat(st_local("lg"))')))
assert strpos(`"`msg'"', "without countonly") > 0

di "PASS"
