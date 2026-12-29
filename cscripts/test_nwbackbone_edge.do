* nwbackbone: edge cases (small and degenerate networks, option combinations, numerical extremes)
clear all
set more off
nwclear
run nwbackbone.ado
global nfail = 0

capture program drop t_rc
program t_rc
	* t_rc expected_rc network options
	args exp g o
	capture nwbackbone `g', `o' name(zz) replace silent
	if _rc != `exp' {
		di as err "FAIL rc " _rc " (expected `exp'): `g', `o'"
		global nfail = $nfail + 1
	}
end
capture program drop t_eq
program t_eq
	args label a b
	if `a' != `b' {
		di as err "FAIL `label': `a' instead of `b'"
		global nfail = $nfail + 1
	}
end

local weighted noisecorrected mst strongest metric ultrametric salience doublystochastic polya gloss ecm hbackbone disparity lans mlf

matrix H = (0,5,3,2,0\5,0,4,0,1\3,4,0,6,2\2,0,6,0,3\0,1,2,3,0)
matrix B = (1,1,0,0\1,1,1,0\0,1,1,1\0,0,1,1\1,0,0,1\0,1,0,1)
nwset, mat(H) name(w) undirected
nwset, mat(B) name(bp) bipartite
matrix E = J(5,5,0)
nwset, mat(E) name(empty) undirected
matrix O = (0,5\5,0)
nwset, mat(O) name(two) undirected
matrix N = (0,-5,3,2\-5,0,1,4\3,1,0,2\2,4,2,0)
nwset, mat(N) name(neg) undirected
matrix T = (0,5,0\5,0,0\0,0,0)
nwset, mat(T) name(onetie) undirected

* empty, two-node and negative networks give a clear error; one tie works
foreach m of local weighted {
	t_rc 198 empty "method(`m')"
	t_rc 198 two "method(`m')"
	t_rc 198 neg "method(`m')"
	t_rc 0 onetie "method(`m')"
}
t_rc 198 empty "method(global) threshold(1)"
t_rc 0 neg "method(global) threshold(1)"

* options that do not belong to the method, and the wrong kind of network
foreach m in mst strongest metric ultrametric salience doublystochastic hbackbone {
	t_rc 198 w "method(`m') signed"
	t_rc 198 w "method(`m') mtc(BH)"
	t_rc 198 w "method(`m') missingaszero"
	t_rc 198 bp "method(`m')"
	t_rc 198 w "method(`m') a(1)"
	t_rc 198 w "method(`m') trials(10)"
	t_rc 198 w "method(`m') project(2)"
}
foreach m in sdsm fdsm fixedrow fixedcol fixedfill {
	t_rc 198 w "method(`m')"
}
t_rc 198 w "method(mst) scores"
t_rc 198 w "method(mst) top(2)"
t_rc 198 w "method(mst) threshold(1)"
t_rc 198 w "method(salience) threshold(1 2)"
t_rc 198 w "method(strongest) top(0)"
t_rc 198 w "method(polya) signed"
t_rc 198 w "method(gloss) signed"
capture nwbackbone w, method(mst) name(w)
t_eq "name() of an existing network" _rc 483

* self-loops are not ties of the backbone and do not change the result
matrix L = H + 100*I(5)
nwset, mat(L) name(loop) undirected selfloop
foreach m of local weighted {
	qui nwbackbone w, method(`m') alpha(.3) name(a) replace
	local n1 = r(ties)
	capture nwbackbone loop, method(`m') alpha(.3) name(b) replace
	if _rc {
		t_eq "self-loops `m' rc" _rc 0
		continue
	}
	t_eq "self-loops `m' ties" r(ties) `n1'
}

* polya with a very large a() tends to p = 1/(number of ties of the node): node 3 has 4 ties
qui nwbackbone w, method(polya) a(1e300) alpha(.3) name(p) replace
t_eq "polya a(1e300) ties" r(ties) 4
qui nwbackbone w, method(polya) a(1e300) alpha(.2) name(p) replace
t_eq "polya a(1e300) ties at .2" r(ties) 0

* tie values too large for the count models
matrix Hx = H*1e300
nwset, mat(Hx) name(hx) undirected
foreach m in mlf noisecorrected polya {
	t_rc 198 hx "method(`m')"
}
t_rc 430 hx "method(ecm)"
foreach m in mst metric salience doublystochastic hbackbone disparity lans gloss {
	t_rc 0 hx "method(`m')"
}

* kept ties with the value 0 cannot be stored: r(ties) counts the ties of the new network
qui nwbackbone w, method(global) threshold(-1) missingaszero keepvalues name(g) replace
t_eq "keepvalues zero ties" r(ties) 8
qui nwbackbone w, method(global) threshold(-1) missingaszero name(g) replace
t_eq "all pairs" r(ties) 10
qui nwbackbone w, method(disparity) signed missingaszero keepvalues alpha(1) name(g) replace
t_eq "signed keepvalues zero ties" r(ties) 8

* star: rescaling has no solution
mata: A = J(7,7,0); A[1,2..7] = (2..7); st_matrix("S", A+A')
nwset, mat(S) name(star) undirected
t_rc 430 star "method(doublystochastic)"

* the input network can be overwritten only with replace; names survive
nwset, mat(H) name(v) undirected
nwbackbone v, method(mst) name(v) replace
t_eq "self replace" r(ties) 4

* a two-mode network with full rows and columns, also with one row left (fitted by sdsm)
run nwbackbone.ado
mata:
rseed(3)
nbad = 0
for (t = 1; t <= 500; t++) {
	M = runiform(ceil(runiform(1,1)*6) + 1, ceil(runiform(1,1)*6) + 1) :< runiform(1,1)
	P = nw_bb_bicm(M)
	if (hasmissing(P) | max(abs(rowsum(P) :- rowsum(M))) > 1e-4 | max(abs(colsum(P) :- colsum(M))) > 1e-4) nbad++
}
st_local("d", strofreal(nbad))
end
t_eq "bicm margins" `d' 0
matrix B2 = (1,1,0\0,1,1)
nwset, mat(B2) name(small) bipartite
t_rc 0 small "method(sdsm)"

* the options the dialog always sends
t_rc 0 w "method(disparity) mtc(none) project(1)"
t_rc 0 w "method(mst) project(1)"

* a new session
clear all
matrix H = (0,5,3,2,0\5,0,4,0,1\3,4,0,6,2\2,0,6,0,3\0,1,2,3,0)
nwset, mat(H) name(w) undirected
nwbackbone w, method(salience) name(s)
if r(ties) != 4 global nfail = 1

di "nwbackbone_edge: $nfail failures"
assert $nfail == 0
di "PASS test_nwbackbone_edge"
