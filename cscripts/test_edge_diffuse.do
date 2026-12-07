* Edge cases of nwdiffuse simulate (sir, sis): one node, isolated and all seeds, no seeds, errors, seed(), the sparse tie list
* against the matrix route (identical results), exact expectations on tiny graphs (Monte Carlo, 4.5 standard errors), two-mode.
clear all
set more off
nwclear

* ---- 1 node
mata: A1 = (0)
nwset, mat(A1) name(one)
set obs 1
gen s = 1
nwdiffuse simulate one, model(sir) beta(.5) gamma(.5) seedvar(s) generate(g) steps(5) recovery(r) state(st)
assert r(adopters) == 1 & g[1] == 1
nwdiffuse simulate one, model(sis) beta(.5) gamma(1) nseeds(1) generate(g) steps(5) reps(3) replace
assert r(mean_adopters) == 1

* ---- isolated seed, all nodes seeded, no seeds in seedvar
clear
mata: B = (0,1,0,0 \ 1,0,0,0 \ 0,0,0,0 \ 0,0,0,0)
nwset, mat(B) name(b4) undirected
set obs 4
gen s3 = (_n == 3)
gen sa = 1
gen s0 = 0
nwdiffuse simulate b4, model(sir) beta(1) gamma(0) seedvar(s3) generate(g) steps(5)
assert r(adopters) == 1 & g[3] == 1 & g[1] == . & g[2] == .
nwdiffuse simulate b4, model(sir) beta(1) gamma(.3) seedvar(sa) generate(g) steps(5) replace
assert r(adopters) == 4
nwdiffuse simulate b4, model(sir) beta(1) gamma(.3) seedvar(s0) generate(g) steps(5) replace
assert r(adopters) == 0
capture nwdiffuse simulate b4, model(sir) beta(1) gamma(.3) generate(g) steps(5) replace
assert _rc == 198

* ---- parameter errors
foreach b in 0 1.1 -.2 {
	capture nwdiffuse simulate b4, model(sir) beta(`b') gamma(.3) nseeds(1) generate(g) replace
	assert _rc == 198
}
foreach gm in -.2 1.2 {
	capture nwdiffuse simulate b4, model(sis) beta(.3) gamma(`gm') nseeds(1) generate(g) replace
	assert _rc == 198
}
foreach o in "steps(0)" "reps(0)" "nseeds(5)" "nseeds(-1)" "seed(abc)" "spont(1.5)" {
	capture nwdiffuse simulate b4, model(sir) beta(.3) gamma(.2) nseeds(1) generate(g) replace `o'
	assert _rc == 198
}

* ---- seed(): same seed same path, other seed other path
nwdiffuse simulate b4, model(sis) beta(.3) gamma(.2) nseeds(1) generate(g) replace steps(30) seed(5) reps(7)
matrix C1 = r(curve)
nwdiffuse simulate b4, model(sis) beta(.3) gamma(.2) nseeds(1) generate(g) replace steps(30) seed(5) reps(7)
assert mreldif(C1, r(curve)) == 0
nwdiffuse simulate b4, model(sis) beta(.3) gamma(.2) nseeds(1) generate(g) replace steps(30) seed(6) reps(7)
assert mreldif(C1, r(curve)) > 0
* seed(0) is a seed
nwdiffuse simulate b4, model(sis) beta(.3) gamma(.2) nseeds(1) generate(g) replace steps(30) seed(0) reps(7)
matrix C1 = r(curve)
nwdiffuse simulate b4, model(sis) beta(.3) gamma(.2) nseeds(1) generate(g) replace steps(30) seed(0) reps(7)
assert mreldif(C1, r(curve)) == 0

* ---- a tie value is negative: error; a valued network is read as 0/1 (valued has no effect on sir and sis)
mata: V = (0,.5,0,0 \ 0,0,2,0 \ 0,0,0,0 \ 0,0,0,0)
nwset, mat(V) name(vd) directed
nwdiffuse simulate vd, model(sir) beta(1) gamma(0) seedvar(sa) generate(g) replace steps(5)
nwdiffuse simulate vd, model(sir) beta(1) gamma(0) seedvar(s3) generate(g) replace steps(5) valued
assert r(adopters) == 3
matrix Cv = r(curve)
nwdiffuse simulate vd, model(sir) beta(1) gamma(0) seedvar(s3) generate(g) replace steps(5)
assert mreldif(Cv, r(curve)) == 0
mata: Vn = (0,-1,0,0 \ 0,0,2,0 \ 0,0,0,0 \ 0,0,0,0)
nwset, mat(Vn) name(vneg) directed
capture nwdiffuse simulate vneg, model(sir) beta(1) gamma(0) seedvar(s3) generate(g) replace
assert _rc == 198

* ---- the tie list route (one network) gives exactly the matrix route (one network per step), same seed
clear
local n 150
set seed 11
mata: A = rbinomial(`n', `n', 1, .04); A = A :* (runiform(`n',`n') :+ .5)
mata: A = A + diag(rbinomial(`n',1,1,.1))
mata: A[3,5] = .
mata: U = A + A'; U = (U :!= 0)
nwset, mat(A) name(dg) directed selfloop
nwset, mat(U) name(un) selfloop
set obs `n'
gen s = _n <= 3
foreach net in dg un {
	foreach mod in sir sis {
		foreach opt in "" "incoming" "self" "incoming self" "spont(.01)" {
			nwdiffuse simulate `net', model(`mod') beta(.2) gamma(.3) seedvar(s) steps(12) reps(4) seed(5) generate(g1) recovery(r1) state(s1) replace `opt'
			matrix C1 = r(curve)
			matrix L1 = r(curve_lo)
			scalar a1 = r(mean_adopters)
			nwdiffuse simulate `net' `net' `net' `net' `net' `net' `net' `net' `net' `net' `net' `net', model(`mod') beta(.2) gamma(.3) seedvar(s) steps(12) reps(4) seed(5) generate(g2) recovery(r2) state(s2) replace `opt'
			assert mreldif(C1, r(curve)) == 0
			assert mreldif(L1, r(curve_lo)) == 0
			assert a1 == r(mean_adopters)
			foreach v in g r s {
				assert `v'1 == `v'2 | (missing(`v'1) & missing(`v'2))
			}
		}
	}
}

* ---- exact expectations. SIS on a triangle, seed 1, beta .3, gamma .2: E[I] after one step is 1 - .2 + 2*.3 = 1.4, after two steps
* worked out below; SIR with gamma 0 on a star: leaves infected with probability beta per infectious hub
clear
mata: TR = (0,1,1 \ 1,0,1 \ 1,1,0)
nwset, mat(TR) name(tri) undirected
set obs 3
gen sd = _n == 1
nwdiffuse simulate tri, model(sis) beta(.3) gamma(.2) seedvar(sd) steps(3) reps(20000) seed(2) generate(g) replace
matrix C = r(curve)
* exact: step 1 -> I=1, S=2; step 2 -> E[I]=1.4 (variance .58); step 3 from the exact chain: 1.58614 (variance .9202679)
assert abs(C[2, 3] - 1.4) < 4.5 * sqrt(.58 / 20000)
assert abs(C[3, 3] - 1.58614) < 4.5 * sqrt(.9202679 / 20000)
assert C[1, 3] == 1 & C[1, 2] == 2
* spontaneous infection only (no seeds), SIR on an empty network: every node is infected in step 2 with spont(1)
mata: E0 = J(3, 3, 0)
nwset, mat(E0) name(empty) undirected
nwdiffuse simulate empty, model(sir) beta(.5) gamma(.5) spont(1) steps(3) generate(g) replace
assert g[1] == 2 & g[2] == 2 & g[3] == 2

* ---- two-mode networks are refused
nwset, mat((1,0,1\0,1,1)) name(tm) bipartite
set obs 5
capture nwdiffuse simulate tm, model(sir) beta(.3) gamma(.2) nseeds(1) generate(g) replace
assert _rc == 6088
capture nwdiffuse simulate tm, model(sis) beta(.3) gamma(.2) nseeds(1) generate(g) reps(3) replace
assert _rc == 6088

di as text "PASS test_edge_diffuse"
