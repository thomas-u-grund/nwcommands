* nwbackbone: polya, gloss, ecm, hbackbone
* reference values: cscripts/nwbackbone2_fixture (make_fixture2.R, independent R code from the papers)
clear all
set more off
nwclear
run nwbackbone.ado
local fx "cscripts/nwbackbone2_fixture"
global nfail = 0

mata:
mata set matastrict off
real matrix t_csv(string scalar f)
{
	real scalar fh
	string scalar line
	real matrix X
	fh = fopen(f, "r")
	X = J(0, 0, .)
	while ((line = fget(fh)) != J(0, 0, "")) {
		line = subinstr(subinstr(line, ",", " "), "NA", ".")
		if (rows(X) == 0) X = strtoreal(tokens(line))
		else X = X \ strtoreal(tokens(line))
	}
	fclose(fh)
	return(X)
}
// number of cells with a tie whose value differs from the reference
void t_diff(real matrix P, string scalar ref, real matrix A, real scalar tol)
{
	real matrix R, D
	R = t_csv(ref)
	D = (A :> 0) :& ((abs(P :- R) :> tol) :| (P :>= .) :| (R :>= .))
	_diag(D, 0)
	st_local("d", strofreal(sum(D)))
}
end

capture program drop t_check
program t_check
	args label d
	if `d' != 0 {
		di as err "FAIL `label': `d' cells"
		global nfail = $nfail + 1
	}
end

foreach nm in u d two br {
	mata: A = t_csv("`fx'/`nm'.csv")
	mata: st_matrix("Am", A)
	nwclear
	if "`nm'" == "d" nwset, mat(Am) name(net) directed
	else nwset, mat(Am) name(net) undirected

	* Polya urn filter: p-values, then the command at two levels
	foreach a in 0 .2 1 {
		local tag = 10 * `a'
		mata: t_diff(nw_bb_polya(A, `a'), "`fx'/p_`nm'_polya`tag'.csv", A, 1e-8)
		t_check "`nm' polya p a=`a'" `d'
		foreach al in .05 .4 {
			qui nwbackbone net, method(polya) a(`a') alpha(`al') name(bb) replace
			nwtomatafast bb
			mata: B = editmissing(`r(mata)', 0)
			mata: st_local("d", strofreal(sum(B :!= ((A :> 0) :& (t_csv("`fx'/p_`nm'_polya`tag'.csv") :< `al')))))
			if "`nm'" != "d" t_check "`nm' polya ties a=`a' alpha=`al'" `d'
		}
	}

	* h-backbone
	qui nwbackbone net, method(hbackbone) name(bb) replace
	mata: h = t_csv("`fx'/h_`nm'.csv")
	mata: st_local("d", strofreal((`r(h_strength)' != h[1]) + (`r(h_bridge)' != h[2])))
	t_check "`nm' h indices" `d'
	nwtomatafast bb
	mata: B = editmissing(`r(mata)', 0)
	mata: st_local("d", strofreal(sum(B :!= t_csv("`fx'/b_`nm'_h.csv"))))
	t_check "`nm' hbackbone" `d'

	if "`nm'" == "d" continue

	* GloSS: the same p-values when all values are multiplied by a constant
	mata: t_diff(nw_bb_gloss(A), "`fx'/p_`nm'_gloss.csv", A, 1e-8)
	t_check "`nm' gloss p" `d'
	mata: t_diff(nw_bb_gloss(3 :* A), "`fx'/p_`nm'_gloss.csv", A, 1e-8)
	t_check "`nm' gloss p, values times 3" `d'
	qui nwbackbone net, method(gloss) alpha(.3) name(bb) replace
	nwtomatafast bb
	mata: B = editmissing(`r(mata)', 0)
	mata: st_local("d", strofreal(sum(B :!= ((A :> 0) :& (t_csv("`fx'/p_`nm'_gloss.csv") :< .3)))))
	t_check "`nm' gloss ties" `d'

	* enhanced configuration model
	mata: U = L = .
	mata: nw_bb_ecm(A, U, L)
	mata: t_diff(U, "`fx'/p_`nm'_ecm.csv", A, 1e-5)
	t_check "`nm' ecm upper" `d'
	mata: R = t_csv("`fx'/l_`nm'_ecm.csv")
	mata: _diag(R, 0); _diag(L, 0)
	mata: st_local("d", strofreal(sum(abs(L :- R) :> 1e-5)))
	t_check "`nm' ecm lower" `d'
	qui nwbackbone net, method(ecm) alpha(.3) name(bb) replace
	nwtomatafast bb
	mata: B = editmissing(`r(mata)', 0)
	mata: st_local("d", strofreal(sum(B :!= ((A :> 0) :& (t_csv("`fx'/p_`nm'_ecm.csv") :< .3)))))
	t_check "`nm' ecm ties" `d'
	* signed with absent ties: +1 upper tail, -1 lower tail, each at alpha/2
	qui nwbackbone net, method(ecm) signed missingaszero alpha(.4) name(bb) replace
	nwtomatafast bb
	mata: B = editmissing(`r(mata)', 0)
	mata: Up = t_csv("`fx'/p_`nm'_ecm.csv"); Lo = t_csv("`fx'/l_`nm'_ecm.csv")
	mata: E = (Up :< .2) :* (Up :< Lo) - (Lo :< .2) :* (Lo :<= Up)
	mata: _diag(E, 0)
	mata: st_local("d", strofreal(sum(B :!= E)))
	t_check "`nm' ecm signed" `d'
}

* ---- the fitted model reproduces degrees and strengths, also at the boundaries ----
* a hub tied to every node, a node with only values of 1, an isolate
mata:
A = J(9, 9, 0)
A[1, 2..8] = (5,4,3,1,2,6,7)
A[2, 3] = 4; A[3, 4] = 2; A[4, 5] = 1; A[6, 7] = 3; A[7, 8] = 2
A = A + A'
k = rowsum(A :> 0); s = rowsum(A); ix = selectindex(k :> 0)
p = q = .
err = nw_bb_ecmfit(k[ix], s[ix], p, q)
st_local("d", strofreal((err > 1e-6) + (max(abs(rowsum(p) :- k[ix]) :/ k[ix]) > 1e-6) + (max(abs(rowsum(p :/ (1 :- q)) :- s[ix]) :/ s[ix]) > 1e-6)))
end
t_check "ecm constraints" `d'

* ---- stored results and errors ----
nwclear
nwset, mat((0,9,1,0\9,0,1,0\1,1,0,8\0,0,8,0)) name(w) undirected
nwbackbone w, method(polya) name(bb)
assert r(a) == 1 & r(ties_in) == 4
nwbackbone w, method(hbackbone) name(bh)
assert r(h_strength) == 2
foreach bad in "method(polya) signed" "method(gloss) signed" "method(hbackbone) signed" "method(hbackbone) mtc(holm)" ///
	"method(hbackbone) missingaszero" "method(hbackbone) threshold(1)" "method(ecm) threshold(1)" "method(ecm) a(1)" "method(gloss) top(2)" "method(polya) scores" {
	capture nwbackbone w, `bad' name(x) replace
	if _rc != 198 {
		di as err "FAIL no error 198: `bad' (rc `=_rc')"
		global nfail = $nfail + 1
	}
}
capture nwbackbone w, method(polya) a(-1) name(x) replace
assert _rc != 0
foreach m in polya gloss {
	qui nwbackbone w, method(`m') mtc(BH) missingaszero name(x) replace
}
* degrees and strengths of w cannot be reproduced by any parameter values: the fit stops with an error
capture nwbackbone w, method(ecm) name(x) replace
assert _rc == 430
nwclear
nwset, mat((0,9,1\0,0,1\1,1,0)) name(dw) directed
foreach m in gloss ecm {
	capture nwbackbone dw, method(`m')
	assert _rc == 198
}
nwclear
nwset, mat((0,1.5,2\1.5,0,1\2,1,0)) name(fr) undirected
foreach m in polya gloss ecm {
	capture nwbackbone fr, method(`m')
	assert _rc != 0
}
qui nwbackbone fr, method(hbackbone) name(x)

di "nwbackbone3: $nfail failures"
assert $nfail == 0
di "PASS test_nwbackbone3"
