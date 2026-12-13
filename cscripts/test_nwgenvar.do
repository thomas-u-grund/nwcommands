cscript

do unw_core.do

* nwgenvar creates variables only (nwgen creates variables and networks). It
* passes variable functions and the alter.srcvar statistics to nwgen and stops
* for anything that would make a network.

nwclear
nwset, mat((0,1,1,1\1,0,0,0\1,0,0,0\1,0,0,0)) name(starnet) undirected labs(A,B,C,D)
gen srcvar = .
replace srcvar = 10 in 1
replace srcvar = 1 in 2
replace srcvar = 2 in 3

* --- ordinary shortcuts forward correctly to nwgenerate.
nwgenvar deg1 = degree(starnet)
assert _rc == 0
assert deg1[1] == 3
assert deg1[2] == 1

* --- the alter.srcvar statistics work, as with nwgen.
nwgenvar expmean = mean(alter.srcvar)
assert abs(expmean[1] - 1.5) < 1e-6
assert expmean[2] == 10

* --- every variable function is passed on.
foreach f in outdegree indegree isolates components lgc clustering closeness farness nearness between evcent {
	nwgenvar v_`f' = `f'(starnet)
	confirm variable v_`f'
}

* --- anything that makes a network stops with r(198) and creates nothing.
foreach e in "random(10), prob(.3)" "ring(10), k(2)" "duplicate(starnet)" "transpose(starnet)" "starnet * starnet" "sum(starnet)" {
	capture noisily nwgenvar newnet = `e'
	assert _rc == 198
	capture _nwsyntax newnet
	assert _rc != 0
}
capture noisily nwgenvar newnet=random(10), prob(.3)
assert _rc == 198

* --- nwgen itself still makes both.
nwgen g_net = random(10), prob(.3)
nwgen g_var = degree(starnet)
assert g_var[1] == 3

* --- failure path: a name that isn't a loaded network is rejected via
* nwgenerate's own _nwsyntax passthrough (error 482).
capture noisily nwgenvar deg2 = degree(nonexistent)
assert _rc != 0
