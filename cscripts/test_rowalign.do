cscript

* Sorted data must not change any result: every command that reads or writes a node
* variable by row position has to restore the node order of the network first.
* Each case runs on the data in node order and on shuffled data, and the results are
* compared node by node (by _nwnode) or as stored results.

do unw_core.do

capture program drop _t_shuffle
program _t_shuffle
	set seed 5
	tempvar u
	generate double `u' = runiform()
	sort `u'
	assert _nwnode[1] != "n1" | _nwnode[2] != "n10"
end

capture program drop _t_start
program _t_start
	args shuffled
	nwwebuse lazega, nwclear
	if `shuffled' {
		_nwsyntax lazega_adv
		mata: st_local("order", invtokens(`netobj'->get_nodenames()))
		set seed 5
		tempvar u
		generate double `u' = runiform()
		sort `u'
		* the rows really are out of order
		quietly count if _nwnode != word("`order'", _n)
		assert r(N) > 50
	}
end

* keeps the listed node variables, keyed by node name, in the file `2'
capture program drop _t_save
program _t_save
	syntax varlist using/
	preserve
	keep _nwnode `varlist'
	keep if _nwnode != ""
	sort _nwnode
	quietly save `"`using'"', replace
	restore
end

* nwassortativity, attribute()
forvalues s = 0/1 {
	_t_start `s'
	nwassortativity lazega_adv, attribute(seniority)
	scalar a`s' = r(assortativity)
}
display "assortativity " a0 " " a1
assert !missing(a0) & reldif(a0, a1) < 1e-12

* nwmodularity, group() with a numeric and a string variable
foreach g in officenum office {
	forvalues s = 0/1 {
		_t_start `s'
		nwmodularity lazega_adv, group(`g') symmetrize
		scalar q`s' = r(modularity)
	}
	assert !missing(q0) & reldif(q0, q1) < 1e-12
}

* nwexpand with network(), without network(), and a string variable: node by node
foreach opt in "network(lazega_adv)" "" {
	tempfile r0 r1
	forvalues s = 0/1 {
		_t_start `s'
		nwexpand office, name(so) `opt'
		nwdegree so, generate(d)
		* every node of the new network has as many ties as colleagues in its own office
		bysort office: generate long expected = _N - 1
		assert d == expected
		drop expected
		_t_save d office using `r`s''
	}
	use `r1', clear
	merge 1:1 _nwnode using `r0', assert(match) nogenerate keepusing()
	use `r0', clear
	cf _all using `r1'
}

* nwdiffuse: statistics, exposure and simulation
tempfile e0 e1
forvalues s = 0/1 {
	_t_start `s'
	nwdiffuse exposure lazega_adv, toa(seniority) generate(ex)
	_t_save ex* using `e`s''
}
use `e0', clear
cf _all using `e1'

tempfile s0 s1
forvalues s = 0/1 {
	_t_start `s'
	generate byte sd = inlist(_nwnode, "n1", "n2", "n3")
	generate double th = cond(office == "Boston", .2, .5)
	nwdiffuse simulate lazega_adv, model(threshold) thresholdvar(th) seedvar(sd) steps(4) seed(1) generate(toa)
	_t_save toa using `s`s''
}
use `s0', clear
cf _all using `s1'

* several networks, one per period: a second network declared with the same names in another order takes the order
* of the first (test_nodeorder.do), so nwdiffuse combines the right nodes
nwclear
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(w1) labs(a, b, c)
clear
nwset, mat((0,0,1\1,0,0\0,1,0)) directed name(w2) labs(c, b, a)
clear
set obs 3
generate toa = min(_n, 2)
nwdiffuse exposure w1 w2, toa(toa) t0(1) generate(ex)
* different node sets of the same size are still refused
nwclear
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(w1) labs(a, b, c)
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(w4) labs(a, b, d)
clear
set obs 3
generate toa = min(_n, 2)
capture noisily nwdiffuse exposure w1 w4, toa(toa) t0(1) generate(ex)
assert _rc == 198

* ---- rows that cannot be matched
nwclear
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(d) labs(anna, ben, carl)
generate x = _n
sort x
* two rows for one node: an error, and the data are left as they are
quietly expand 2 in 2
capture noisily nwsync d, label
assert _rc == 459
assert _N == 4
quietly duplicates drop
nwsync d, label
assert _N == 3 & _nwnode[2] == "ben" & x[2] == 2
* two rows with a name that is no node are not an error
quietly set obs 5
quietly replace _nwnode = "zed" in 4/5
quietly replace x = 9 in 4/5
nwsync d, label
assert _N == 5 & x[1] == 1 & x[2] == 2 & x[3] == 3
* a misspelled name: the node gets a row of its own, with a note
quietly keep in 1/3
quietly replace _nwnode = "Ben" in 2
log using rowalign_note.log, replace text name(n)
nwsync d, label
log close n
assert _N == 4 & missing(x[2]) & _nwnode[2] == "ben" & _nwnode[4] == "Ben" & x[4] == 2
mata: assert(any(strpos(cat("rowalign_note.log"), "had no row in the data")))
* attribute data without node names: the names are attached by position, with a note
nwclear
clear
input str6 person age
"carl" 50
"anna" 20
"ben" 30
end
log using rowalign_note.log, replace text name(n)
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(d) labs(anna, ben, carl)
log close n
mata: assert(any(strpos(cat("rowalign_note.log"), "row i is taken to be node i")))
* no variable of the user: no note
nwclear
clear
quietly set obs 3
log using rowalign_note.log, replace text name(n)
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(d) labs(anna, ben, carl)
log close n
mata: assert(!any(strpos(cat("rowalign_note.log"), "(note:")))
erase rowalign_note.log

* ---- a Stata variable in a nwgenerate expression, nwname newlabsfromvar() and nwspmatrix idvar() read by row
nwwebuse lazega, nwclear
quietly nwgenerate g0 = lazega_fr * seniority
quietly nwtomata g0, mat(G0)
nwwebuse lazega, nwclear
_t_shuffle
quietly nwgenerate g1 = lazega_fr * seniority
quietly nwtomata g1, mat(G1)
mata: _editmissing(G0, 0); _editmissing(G1, 0); assert(G0 == G1)

nwwebuse lazega, nwclear
quietly generate str60 newlab = "a_rather_long_new_name_of_node_" + _nwnode
_t_shuffle
_nwsyntax lazega_adv, max(1) other(q)
mata: before = `qnetobj'->get_nodenames()
nwname lazega_adv, newlabsfromvar(newlab)
_nwsyntax lazega_adv, max(1) other(q)
mata: assert(`qnetobj'->get_nodenames() == "a_rather_long_new_name_of_node_" :+ before)
* the rows carry the new names, in node order, and nothing is added at the next sync
assert _N == 71
assert _nwnode == newlab
nwsync lazega_adv, label
assert _N == 71

nwwebuse lazega, nwclear
quietly generate id = real(substr(_nwnode, 2, .))
_t_shuffle
capture spmatrix drop Wm
nwspmatrix lazega_fr, idvar(id) name(Wm) normalize(none)
spmatrix matafromsp M ids = Wm
quietly nwtomata lazega_fr, mat(A)
_nwsyntax lazega_fr, max(1) other(q)
mata: nid = strtoreal(substr(`qnetobj'->get_nodenames(), 2, .))'
mata: _editmissing(A, 0); o1 = order(ids, 1); o2 = order(nid, 1); assert((M[o1, o1] :!= 0) == (A[o2, o2] :!= 0))
spmatrix drop Wm

* ---- no note where there is nothing to say: generators, several networks, temporary networks
nwclear
clear
quietly set obs 6
generate x = _n
log using rowalign_note.log, replace text name(n)
nwrandom 6, prob(.5) name(r6)
nwset, mat(J(6,6,0)) name(z6)
nwset, mat((0,1\1,0)) name(two) labs(q, r)
nwsync r6, label
nwsync two, label
log close n
mata: assert(!any(strpos(cat("rowalign_note.log"), "(note: the data had no")))
mata: assert(!any(strpos(cat("rowalign_note.log"), "had no row in the data")))
erase rowalign_note.log

display "test_rowalign: all assertions passed"
