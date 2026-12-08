cscript

do unw_core.do

* Registry cost work: the slimmed nw_def (rarely used members behind one pointer), nwf_create_many(), the one-call nwset, mat() route
* (also with replace), nwf_unab_miss() (a name that is certainly not a network stops nwdrop, nwunab and _nwsyntax at once) and get_names().
* Every result must be what the general routes gave.

* 1. get_names(): " name1 name2 ..." with the leading blank, empty for an empty registry
nwclear
nwset, mat((0,1\1,0)) name(a1)
nwset, mat((0,1\1,0)) name(a2) undirected
nwset, mat((0,1\1,0)) name(a3)
mata: st_local("nm", __nw.nws.get_names())
assert `"`nm'"' == " a1 a2 a3"
nwdrop a1 a2 a3
nwclear
capture mata: st_local("nm", __nw.nws.get_names())
assert _rc != 0 | `"`nm'"' == ""
nwset, mat((0,1\1,0)) name(only)
nwdrop only
nwset
assert r(networks) == 0

* 2. the rarely used members: defaults of a fresh network, then set and read back
nwclear
nwset, mat((0,1,0\1,0,1\0,1,0)) name(p)
nwname p
assert `"`r(title)'"' == ""
assert `"`r(caption)'"' == ""
assert `"`r(provenance)'"' == ""
assert `"`r(mode1desc)'"' == ""
assert "`r(temporal)'" == "false"
assert `"`r(timevar)'"' == ""
mata: __nw.nws.pdefs[1]->set_label("my label")
mata: __nw.nws.pdefs[1]->set_caption("my caption")
mata: __nw.nws.pdefs[1]->set_provenance("made by hand")
mata: __nw.nws.pdefs[1]->set_description_mode1("people")
nwduplicate p, name(pcopy)
nwname pcopy
assert `"`r(title)'"' == "my label"
assert `"`r(caption)'"' == "my caption"
assert `"`r(mode1desc)'"' == "people"
mata: __nw.nws.pdefs[1]->set_temporal_type("snapshot")
mata: __nw.nws.pdefs[1]->set_timevar("t")
mata: __nw.nws.pdefs[1]->set_temporal(1)
nwname p
assert `"`r(title)'"' == "my label"
assert `"`r(caption)'"' == "my caption"
assert `"`r(provenance)'"' == "made by hand"
assert `"`r(mode1desc)'"' == "people"
assert "`r(temporal)'" == "true"
assert "`r(temporaltype)'" == "snapshot"
assert "`r(timevar)'" == "t"
* the second network is not touched by the first one's members
nwset, mat((0,1\1,0)) name(q)
nwname q
assert `"`r(title)'"' == ""
assert "`r(temporal)'" == "false"

* 3. one-call nwset, mat() (and with replace) equals the general route: compare with a call that cannot take the quick route
nwclear
set seed 4711
mata: M = (runiform(7, 7) :< .3)
mata: M = M - diag(diagonal(M))
nwset, mat(M) name(quick1)
nwset, mat(M) name(quick2) undirected
nwset, mat(M) name(quick3) selfloop valued
* nodenames() sends the call through the general route; with the same default labels it gives the same network
mata: NN = ("n1","n2","n3","n4","n5","n6","n7")
nwset, mat(M) name(gen1) nodenames(NN)
nwset, mat(M) name(gen2) nodenames(NN) undirected
nwset, mat(M) name(gen3) nodenames(NN) selfloop valued
foreach k in 1 2 3 {
	nwname quick`k'
	local d1 "`r(directed)'"
	local v1 "`r(valued)'"
	local s1 "`r(selfloop)'"
	local l1 `"`r(labs)'"'
	nwname gen`k'
	assert "`r(directed)'" == "`d1'"
	assert "`r(valued)'" == "`v1'"
	assert "`r(selfloop)'" == "`s1'"
	assert `"`r(labs)'"' == `"`l1'"'
	mata: st_local("same", strofreal(all(*__nw.nws.pdefs[`k']->get_matrix() :== *__nw.nws.pdefs[`k' + 3]->get_matrix())))
	assert `same' == 1
}
* replace: the network is dropped and registered last, with the same matrix; the other networks keep their order
mata: MT = M'
nwset, mat(MT) name(quick2) undirected replace
nwname quick2
assert r(id) == 6
assert "`r(directed)'" == "false"
nwset
assert r(networks) == 6
nwname quick1
assert r(id) == 1
* replace of a name that does not exist is a plain create
nwset, mat(M) name(fresh) replace
nwname fresh
assert r(id) == 7
* a name in use without replace is refused, as before
capture nwset, mat(M) name(quick1)
assert _rc == 483
* replace of the only stored network
nwclear
nwset, mat(M) name(solo)
mata: MT = M'
nwset, mat(MT) name(solo) replace
nwset
assert r(networks) == 1
nwname solo
assert r(id) == 1
* an invalid name stops with 198 on both routes
capture nwset, mat(M) name(_all)
assert _rc == 198
capture nwset, mat(M) name(1abc)
assert _rc == 198
capture nwset, mat(M) name(1abc) replace
assert _rc == 198
* a matrix that is not square
capture nwset, mat(J(2,3,0)) name(bad)
assert _rc == 198

* 4. a name that is no network: stops at once with 482 (and the same message), also with other networks around
nwclear
forvalues k = 1/30 {
	quietly nwset, mat((0,1\1,0)) name(g`k')
}
capture nwdrop nosuchnet
assert _rc == 482
capture nwname nosuchnet
assert _rc == 482
capture nwunab got : nosuchnet
assert _rc == 482
capture nwunab got : g1 nosuchnet g2
assert _rc == 482
capture nwunab got : g1 g2 nosuch*
assert _rc == 482
* abbreviations, wildcards and ranges still go the long way
nwunab got : g1*, max(30)
assert `r(networks)' == 11
capture nwdrop g
assert _rc == 482
nwunab got : g1 g2
assert "`r(netlist)'" == "g1 g2"
mata: st_local("miss", nwf_unab_miss("g1 g2 zz"))
assert "`miss'" == "zz"
mata: st_local("miss", nwf_unab_miss("g1 g2"))
assert "`miss'" == ""
mata: st_local("miss", nwf_unab_miss("g1 g* zz"))
assert "`miss'" == ""
mata: st_local("miss", nwf_unab_miss("g1 zz g*"))
assert "`miss'" == "zz"
mata: st_local("miss", nwf_unab_miss("_all"))
assert "`miss'" == ""
mata: st_local("miss", nwf_unab_miss("g"))
assert "`miss'" == ""
nwdrop g1 g2
nwset
assert r(networks) == 28

* 5. nwf_create_many(): the networks are the ones nwset, mat() makes one by one
nwclear
set seed 99
mata:
real matrix tb_one(real scalar n, real scalar pr)
{
	real matrix X

	X = (runiform(n, n) :< pr)
	return(X - diag(diagonal(X)))
}
pointer(real matrix) rowvector tb_draws(real scalar k, real scalar n, real scalar pr)
{
	pointer(real matrix) rowvector pm
	real scalar j

	pm = J(1, k, NULL)
	for (j = 1; j <= k; j++) pm[j] = &(tb_one(n, pr))
	return(pm)
}
end
mata: P = tb_draws(12, 6, .4)
* no registry yet: refused, nothing changed
mata: st_local("rc", strofreal(nwf_create_many(("b1"), P[1], "n", 1, 0, "_nwnode", 0)))
assert `rc' == 9
mata: __nw = nws_create()
mata: nm = "b" :+ strofreal(1..12)
mata: st_local("rc", strofreal(nwf_create_many(nm, P, "n", 1, 0, "_nwnode", 0)))
assert `rc' == 0
nwset
assert r(networks) == 12
nwcurrent
assert "`r(current)'" == "b12"
* the same ties through nwset, mat(), one by one
forvalues j = 1/12 {
	mata: CJ = *P[`j']
	quietly nwset, mat(CJ) name(c`j')
}
nwset
assert r(networks) == 24
forvalues j = 1/12 {
	nwname b`j'
	assert r(id) == `j'
	assert r(nodes) == 6
	assert "`r(directed)'" == "true"
	assert "`r(valued)'" == "false"
	nwname c`j'
	assert r(id) == `=12 + `j''
	mata: st_local("same", strofreal(all(*__nw.nws.pdefs[`j']->get_matrix() :== *__nw.nws.pdefs[12 + `j']->get_matrix())))
	assert `same' == 1
	mata: st_local("same", strofreal(all(__nw.nws.pdefs[`j']->get_nodenames() :== __nw.nws.pdefs[12 + `j']->get_nodenames())))
	assert `same' == 1
}
* undirected: symmetrised as nwset ... undirected does
mata: nm = "u" :+ strofreal(1..3)
mata: Q = P[1..3]
mata: st_local("rc", strofreal(nwf_create_many(nm, Q, "n", 0, 0, "_nwnode", 0)))
assert `rc' == 0
mata: st_local("sym", strofreal(all(*__nw.nws.pdefs[25]->get_matrix() :== (*__nw.nws.pdefs[25]->get_matrix())')))
assert `sym' == 1
nwname u1
assert "`r(directed)'" == "false"
* refusals leave the registry unchanged: name in use, repeated name, not square, empty
nwset
local before = r(networks)
mata: st_local("rc", strofreal(nwf_create_many(("zz1", "b1"), P[1..2], "n", 1, 0, "_nwnode", 0)))
assert `rc' == 2
mata: st_local("rc", strofreal(nwf_create_many(("zz1", "zz1"), P[1..2], "n", 1, 0, "_nwnode", 0)))
assert `rc' == 2
mata: Y = J(2, 3, 0); R2 = (P[1], &(Y))
mata: st_local("rc", strofreal(nwf_create_many(("zz1", "zz2"), R2, "n", 1, 0, "_nwnode", 0)))
assert `rc' == 1
mata: st_local("rc", strofreal(nwf_create_many(J(1, 0, ""), J(1, 0, NULL), "n", 1, 0, "_nwnode", 0)))
assert `rc' == 1
nwset
assert r(networks) == `before'
capture nwname zz1
assert _rc == 482
* stacked form
mata: S = (*P[1] \ *P[2] \ *P[3])
mata: st_local("rc", strofreal(nwf_create_many_stacked(("s1", "s2", "s3"), S, "n", 1, 0, "_nwnode", 0)))
assert `rc' == 0
mata: A = *__nw.nws.pdefs[`=`before' + 3']->get_matrix(); _diag(A, 0)
mata: st_local("same", strofreal(all(A :== *P[3])))
assert `same' == 1
mata: st_local("rc", strofreal(nwf_create_many_stacked(("t1", "t2"), S, "n", 1, 0, "_nwnode", 0)))
assert `rc' == 1

* 6. nwrandom with ntimes(): the same networks and the same random numbers as the calls one by one
foreach opt in "prob(.3) undirected" "prob(.25)" "density(.2) selfloop" "density(.4) undirected selfloop" {
	nwclear
	set seed 2468
	quietly nwrandom 9, `opt' ntimes(7) name(bulk)
	assert "`r(netlist)'" == "bulk_1 bulk_2 bulk_3 bulk_4 bulk_5 bulk_6 bulk_7"
	set seed 2468
	forvalues j = 1/7 {
		quietly nwrandom 9, `opt' name(one_`j')
	}
	nwset
	assert r(networks) == 14
	forvalues j = 1/7 {
		nwname bulk_`j'
		local d1 "`r(directed)'"
		local s1 "`r(selfloop)'"
		assert r(id) == `j'
		nwname one_`j'
		assert "`r(directed)'" == "`d1'"
		assert "`r(selfloop)'" == "`s1'"
		mata: st_local("same", strofreal(all(*__nw.nws.pdefs[`j']->get_matrix() :== *__nw.nws.pdefs[7 + `j']->get_matrix())))
		assert `same' == 1
	}
	* the random numbers continue in the same way
	scalar u1 = runiform()
	nwclear
	set seed 2468
	quietly nwrandom 9, `opt' ntimes(7) name(bulk)
	assert runiform() == u1
}
* a second call with the same stem takes the next free numbers, as before
nwclear
quietly nwrandom 5, prob(.3) ntimes(3)
quietly nwrandom 5, prob(.3) ntimes(2)
assert "`r(netlist)'" == "random_4 random_5"
nwset
assert r(networks) == 5
* replace takes the loop
quietly nwrandom 5, prob(.3) ntimes(3) name(rr)
nwset
assert r(networks) == 8
quietly nwrandom 5, prob(.3) ntimes(3) name(rr) replace
assert "`r(netlist)'" == "rr_1 rr_2 rr_3"
nwset
assert r(networks) == 8
capture nwrandom 5, prob(.3) ntimes(3) name(rr)
assert _rc == 483

di "PASS test_registry_bulk"
