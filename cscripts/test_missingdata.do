* Missing ties and missing node attributes: what the commands compute, against independent calculations
cscript
do unw_core.do

* ----- nwqap, qapspp with missing ties in the dependent and in a predictor network: the observed t statistics
* are those of regress on the dyads that are observed everywhere
nwclear
clear
mata:
rseed(11)
n = 20
X = (runiform(n,n) :< .25); _diag(X, 0)
Y = (runiform(n,n) :< (.15 :+ .4*X)); _diag(Y, 0)
Z = (runiform(n,n) :< .3); _diag(Z, 0)
Y[(3,7,12), .] = J(3, n, .); _diag(Y, 0)
X[5, 9] = .; X[2, 4] = .
st_matrix("Y", Y); st_matrix("X", X); st_matrix("Z", Z)
i = J(n,1,1) # (1::n); j = (1::n) # J(n,1,1)
L = select((vec(Y), vec(X), vec(Z)), i :!= j)
end
nwset, mat(Y) name(ynet) directed
nwset, mat(X) name(xnet) directed
nwset, mat(Z) name(znet) directed
set seed 5
nwqap ynet xnet znet, type(regress) permutations(200) qapspp
matrix t = e(dsp_t)
matrix b = e(b)
local N = e(N)
local nm = e(nmissing)
matrix p = e(pvalues)
assert p[1,1] <= .01 & p[1,2] > .3 & p[1,2] < 1
preserve
drop _all
getmata (y x z) = L, replace
qui regress y x z
assert e(N) == `N'
assert `nm' == 380 - e(N)
assert reldif(t[1,1], _b[x]/_se[x]) < 1e-8
assert reldif(t[1,2], _b[z]/_se[z]) < 1e-8
assert reldif(b[1,1], _b[x]) < 1e-6
restore
* plain QAP says what is left out too
set seed 5
nwqap ynet xnet znet, permutations(20)
assert e(nmissing) == `nm'
* the missing-data routine gives the same numbers as the complete-data routine when nothing is missing
set matastrict off
run nwqap.ado
mata:
D = (vec(Y), vec(X), vec(Z))
_editmissing(D, 0)
for (j = 1; j <= 20; j++) D[(j-1)*20 + j, .] = J(1, 3, .)
rseed(3); a = _nwqap_dsp_pvalue(D, 20, 1, 100)
rseed(3); c = _nwqap_dsp_pvalue_miss(D, 20, 1, 100)
assert(mreldif(a, c) < 1e-8)
end

* ----- nwexpand, mode(same): a pair with a missing value is 0 as before, a missing tie with keepmissing
nwclear
clear
nwset, mat((0,1,1,0,1,0\1,0,0,1,0,0\1,0,0,1,0,0\0,1,1,0,0,1\1,0,0,0,0,1\0,0,0,1,1,0)) undirected name(att)
gen g = cond(_n<=2,1,cond(_n<=4,2,.))
gen str1 s = cond(_n<=2,"a",cond(_n<=4,"b",""))
nwexpand g, network(att) name(same0) mode(same)
assert r(nmissing_nodes) == 2
nwtomata same0, mat(Q0)
mata: _diag(Q0, 0)
mata: assert(missing(Q0) == 0 & Q0[1,2] == 1 & Q0[1,3] == 0 & Q0[5,6] == 0)
nwexpand g, network(att) name(sameg) mode(same) keepmissing
assert r(nmissing_nodes) == 2
nwtomata sameg, mat(Q)
mata: assert(Q[1,2] == 1 & Q[1,3] == 0 & Q[1,5] >= . & Q[5,6] >= . & Q[5,1] >= .)
nwexpand s, network(att) name(sames) mode(same) keepm
nwtomata sames, mat(R)
mata: assert(R == Q)
* nwcorrelate with an attribute leaves the pairs out
nwcorrelate att, attribute(g)
local rc1 = r(corr)
nwtomata att, mat(Y)
mata: y = vec(Y); x = vec(Q); k = selectindex(rowmissing((x, y)) :== 0); st_numscalar("rr", correlation((x[k], y[k]))[2,1])
assert reldif(`rc1', scalar(rr)) < 1e-8
* nwhomophily keeps its rule: a node without a value is in no group
set seed 1
nwhomophily g, density(.3) homophily(2) name(hh)
nwtomata hh, mat(H)
mata: _diag(H, 0)
mata: assert(missing(H) == 0)
* nwqap with an attribute that has missing values: the pairs are left out
set seed 1
nwqap att g, permutations(10)
assert e(nmissing) == 30 - 12
assert e(N) == 12

* ----- nwassortativity: ties with a missing value are left out, also in the weighted coefficient
nwclear
clear
nwset, mat((0,3,1,0,2\3,0,0,2,0\1,0,0,4,0\0,2,4,0,1\2,0,0,1,0)) name(v) undirected
gen age = cond(_n<5, 10*_n, .)
nwassortativity v, attribute(age) weighted
assert r(ties) == 6 & r(ties_omitted) == 2
local rw = r(assortativity)
nwassortativity v, attribute(age)
assert abs(r(assortativity)) < 1e-12
preserve
drop _all
input x y w
10 20 3
20 10 3
10 30 1
30 10 1
20 40 2
40 20 2
30 40 4
40 30 4
end
qui corr x y [aw=w]
assert reldif(`rw', r(rho)) < 1e-6
restore
replace age = .
nwassortativity v, attribute(age) silent
assert r(assortativity) == . & r(ties_omitted) == 6

* ----- nwmixing and nwtabulate: the permutations leave out the same ties as the observed E-I index
nwclear
clear
set seed 4
nwrandom 30, prob(.15) undirected name(r)
gen grp = cond(_n <= 10, 1, cond(_n <= 20, 2, .))
nwtomata r, mat(A)
* reference: E-I over the ties with both values, for the observed labels and 4000 permutations of the labels
mata:
v = st_data((1::30), "grp")
real scalar ei(real matrix A, real colvector v)
{
	real scalar i, j, in, ex
	in = ex = 0
	for (i = 1; i <= rows(A); i++) for (j = 1; j <= rows(A); j++) {
		if (i == j) continue
		if (A[i,j] != 1 | v[i] >= . | v[j] >= .) continue
		if (v[i] == v[j]) in++
		else ex++
	}
	return((ex - in) / (ex + in))
}
rseed(99)
reps = J(2000, 1, .)
for (k = 1; k <= 2000; k++) reps[k] = ei(A, v[unorder(30)])
st_numscalar("obs", ei(A, v))
st_numscalar("mn", mean(reps))
end
run nwmixing.ado
run nwtabulate.ado
set seed 8
nwmixing r, attribute(grp) permutations(2000)
assert reldif(r(EI_index), scalar(obs)) < 1e-8
mata: rseed(8); S = rep_EIvar_net(2000, __nw.nws.pdefs[1], st_data((1::30), "grp"))
mata: assert(abs(mean(S) - st_numscalar("mn")) < .03)
* the dense and the tie-wise routines agree draw by draw
mata: rseed(8); T = rep_EIvar(200, A, st_data((1::30), "grp"))
mata: rseed(8); U = rep_EIvar_net(200, __nw.nws.pdefs[1], st_data((1::30), "grp"))
mata: assert(mreldif(T, U) < 1e-10)
set seed 8
nwtabulate r, attribute(grp) permutations(500)
assert reldif(r(EI_index), scalar(obs)) < 1e-6
mata: rseed(8); W = rep_EIattr_net(2000, __nw.nws.pdefs[1], st_data((1::30), "grp"))
mata: assert(abs(mean(W) - st_numscalar("mn")) < .03)

* ----- nwcontext: the most common value, text or numbers; text for other statistics stops
nwclear
clear
nwset, mat((0,1,1,1,0\1,0,0,0,0\1,0,0,1,0\1,0,1,0,0\0,0,0,0,0)) name(c) undirected
gen str5 o = ""
replace o = "north" in 2
replace o = "south" in 3
replace o = "south" in 4
replace o = "west" in 1
nwcontext c, attribute(o) stat(mode) generate(m)
confirm string variable m
assert m[1] == "south" & m[2] == "west" & m[5] == ""
* node 3 is tied to 1 (west) and 4 (south): two equally common values
assert m[3] == "" & m[4] == ""
nwcontext c, attribute(o) stat(modeego) generate(me)
* modeego counts the node itself: node 2 (north, tied to west) has two equally common values
assert me[2] == "" & me[1] == "south" & me[3] == "south" & me[5] == ""
encode o, generate(code)
nwcontext c, attribute(code) stat(mode) generate(mc)
assert mc[1] == code[3] & "`: value label mc'" == "code"
nwcontext c, attribute(o) stat(mode) mat(MM)
mata: assert(MM[1] == "south")
capture nwcontext c, attribute(o) stat(mean) generate(bad)
assert _rc == 109
replace o = "" in 3
nwcontext c, attribute(o) stat(mode) generate(m2)
assert m2[1] == ""
nwcontext c, attribute(code) stat(mean) generate(avg) replace

* ----- a second row of a node after the node rows stops
nwclear
clear
input str6 ego str6 alter
"Anna" "Ben"
"Ben" "Anna"
"Carl" "Dora"
"Anna" "Carl"
end
nwset ego alter, edgelist directed name(a)
gen byte site = cond(inlist(_nwnode,"Anna","Dora"),1,2)
expand 2 if _nwnode == "Ben", generate(dupl)
replace site = 1 if dupl
capture noisily nwassortativity a, attribute(site)
assert _rc == 459

* ----- nwset says when it lists a network in the order of the rows
nwclear
clear
input str6 ego str6 alter
"Anna" "Ben"
"Ben" "Anna"
"Carl" "Dora"
"Anna" "Carl"
end
nwset ego alter, edgelist directed name(a)
log using reorder_note, replace text name(rn)
nwset, mat((0,1,0,0\1,0,0,0\0,0,0,1\0,0,1,0)) labs(Dora, Carl, Ben, Anna) name(b)
log close rn
mata: assert(any(strpos(cat("reorder_note.log"), "same node names as network")))
erase reorder_note.log
nwname b
assert "`r(labs)'" == "Anna,Ben,Carl,Dora"
di "=== missing data and 3.40.1 fixes REGRESSION VERIFIED ==="
