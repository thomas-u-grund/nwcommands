cscript

* Edge testing round 5, analysis: nwhits on undirected bipartite networks, nwbetween/nwcloseness cutoff() on valued
* networks, harmonic cutoff() leaving the variable alone, netlist notes, r(cl_central). Run from the repository root.
qui do unw_core.do

* ---- nwhits: undirected bipartite networks give hub = authority = eigenvector of the largest eigenvalue
capture mata: mata drop te5_check()
mata:
// largest difference between both hits variables and the leading eigenvector of A from a dense eigendecomposition
void te5_check(real matrix A, string scalar hub, string scalar aut)
{
	real matrix X
	real rowvector L
	real colvector v, h
	real scalar k, s
	symeigensystem(A, X, L)
	k = 1
	for (s = 2; s <= cols(L); s++) if (L[s] > L[k]) k = s
	v = abs(X[., k])
	h = st_data((1::rows(A)), hub)
	st_numscalar("__d", max(abs(h - v)) + max(abs(st_data((1::rows(A)), aut) - v)))
}
end

mata: S = J(5, 5, 0); S[1, (2..5)] = J(1, 4, 1); S[(2::5), 1] = J(4, 1, 1)
mata: P = J(6, 6, 0); for (i = 1; i <= 5; i++) P[i, i+1] = P[i+1, i] = i
mata: B = J(7, 7, 0); B[(1::3), (4..7)] = (1,1,0,0 \ 0,1,1,1 \ 1,0,0,1); B = B + B'
* two components of different strength, one bipartite
mata: D = J(7, 7, 0); D[(1::3), (1..3)] = J(3, 3, 1) - I(3); D[4, (5..7)] = J(1, 3, 1); D[(5::7), 4] = J(3, 1, 1)
foreach m in S P B D {
	nwclear
	clear
	nwset, mat(`m') undirected name(g) nooutput
	nwhits g, generate(h) silent
	assert r(degenerate) == 0
	mata: te5_check(`m', "h_hub", "h_aut")
	assert scalar(__d) < 1e-7
	* the dense reference gives the same
	global NW_HITSDENSE 1
	nwhits g, generate(d) silent
	global NW_HITSDENSE
	assert r(degenerate) == 0
	mata: te5_check(`m', "d_hub", "d_aut")
	assert scalar(__d) < 1e-7
}
* two equal stars: not determined
nwclear
clear
mata: E = J(8, 8, 0); E[1, (2..4)] = E[5, (6..8)] = J(1, 3, 1); E = E + E'
nwset, mat(E) undirected name(g) nooutput
nwhits g, generate(h) silent
assert r(degenerate) == 1
assert reldif(h_hub[1], h_hub[5]) < 1e-9
* a variable that merely starts with the name is not dropped
gen h2_hub_old = 1
nwhits g, generate(h2) silent
confirm variable h2_hub_old, exact

* ---- nwbetween cutoff() on a valued network is refused without binary and leaves the variable
nwclear
clear
mata: W = (0,2,0,0 \ 2,0,2,0 \ 0,2,0,2 \ 0,0,2,0)
nwset, mat(W) undirected name(w) nooutput
nwset, mat((W :> 0)) undirected name(u) nooutput
gen keep = 10 * _n
capture nwbetween w, generate(keep) replace cutoff(1)
assert _rc == 198
assert keep == 10 * _n
capture nwbetween u w, generate(bn) cutoff(2)
assert _rc == 198
capture confirm variable bn_u
assert _rc
nwbetween w, generate(c) cutoff(2) binary silent
* path of 4 nodes, shortest paths of at most 2 steps: the two inner nodes lie on one each
assert c[1] == 0 & c[2] == 1 & c[3] == 1 & c[4] == 0

* ---- nwcloseness harmonic cutoff(): the variable is not destroyed by the error
capture nwcloseness w, generate(keep) harmonic replace cutoff(2)
assert _rc == 198
assert keep == 10 * _n
capture nwcloseness u w, generate(hn) harmonic cutoff(2)
assert _rc == 198
capture confirm variable hn1
assert _rc
capture nwcloseness u w, generate(c1 f1 n1) reverse
assert _rc == 198
capture confirm variable c11
assert _rc
nwcloseness w, generate(keep) harmonic replace cutoff(2) binary silent
assert reldif(keep[1], 1.5) < 1e-12
gen hh_old = 1
nwcloseness u, generate(hh) harmonic silent
confirm variable hh_old, exact

* ---- netlist notes name their network
nwclear
clear
nwset, mat((0,1,0 \ 0,0,1 \ 0,0,0)) directed name(first) nooutput
nwset, mat((0,1,0 \ 1,0,1 \ 0,1,0)) undirected name(second) nooutput
log using __te5.log, text replace name(te5)
nwcloseness first second, generate(c f n)
log close te5
mata: L = cat("__te5.log")
mata: st_numscalar("__a", any(strpos(L, "(first: directed network") :> 0))
mata: st_numscalar("__b", any(strpos(L, "(second: undirected network") :> 0))
mata: st_numscalar("__c", any(strpos(L, "Network name: first second") :> 0))
erase __te5.log
assert scalar(__a) == 1 & scalar(__b) == 1 & scalar(__c) == 1

* ---- r(cl_central) on a network that is not connected: igraph centr_clo (not bounded by 1)
* two cliques of 2 and a path of 12: value from igraph 2.3.2
nwclear
clear
mata: N = J(14, 14, 0); N[1, 2] = 1; for (i = 3; i <= 13; i++) N[i, i+1] = 1; N = N + N'
nwset, mat(N) undirected name(g) nooutput
nwcloseness g, generate(c f n) silent
di %20.15f r(cl_central)
assert reldif(r(cl_central), 1.458591055630529) < 1e-8

di as txt "PASS: test_edge5_analysis"
