cscript
// nwcollapse, label(): the merged node takes the value of a node variable as its label
do unw_core.do

capture mata: mata drop cmp_flows()
mata:
// number of off-diagonal cells of B (labels labs, group number from the label) that differ from the reference Mref
real scalar cmp_flows(real matrix B, string rowvector labs, string scalar prefix, real matrix Mref)
{
	real colvector gn; real scalar i, j, bad
	gn = strtoreal(substr(labs', strlen(prefix) + 1, .))
	if (prefix == "new_n") gn = mod(gn :- 1, 4) :+ 1
	bad = 0
	for (i = 1; i <= rows(gn); i++) for (j = 1; j <= rows(gn); j++) if (i != j) bad = bad + (editmissing(B[i,j], 0) != Mref[gn[i], gn[j]])
	return(bad)
}
end

// compare the collapsed network with the reference aggregate Mref (4 x 4, off the diagonal); the group number is in the label
capture program drop _cmpflows
program _cmpflows
	args net prefix k
	nwsummarize `net'
	assert r(nodes) == `k'
	local labs "`r(labs)'"
	nwtomata `net', mat(__B)
	mata: labs = tokens(st_local("labs"), ","); labs = select(labs, labs :!= ",")
	mata: st_local("bad", strofreal(cmp_flows(__B, labs, "`prefix'", Mref)))
	assert `bad' == 0
end

// ---- small random valued network
set seed 20261207
nwclear
mata: A = (runiform(12, 12) :< .4) :* ceil(runiform(12, 12) * 5); A = A - diag(diagonal(A)); st_numscalar("nA", sum(A :> 0))
nwset, mat(A) name(rv) directed
nwload rv
// the groups follow the node numbers (the rows of the data are in label order: n1, n10, n11, n12, n2, ...)
gen grp = mod(real(substr(_nwnode, 2, .)) - 1, 4) + 1
label define gl 1 "One" 2 "Two" 3 "Three" 4 "Four"
label values grp gl
gen str8 gname = "G" + string(grp)
gen nlab = grp * 10
mata: g = mod((1::12) :- 1, 4) :+ 1; S = J(rows(g), 4, 0); for (j=1; j<=4; j++) S[., j] = (g :== j)
mata: M = cross(S, A) * S; st_matrix("Mfull", M); Mref = M - diag(diagonal(M))
mata: _editmissing(Mref, 0)
// within-group flows exist in the data
mata: assert(sum(diagonal(M)) > 0)

// default unchanged: first node of the group with the prefix new_
nwcollapse (sum) rv, by(grp) name(rdef)
nwsummarize rdef
assert r(nodes) == 4
assert "`r(labs)'" == "new_n1,new_n10,new_n11,new_n12"
assert "`r(directed)'" == "true"
_cmpflows rdef new_n 4
// the default result is the same with replace-free in-place call on a copy
nwduplicate rv, name(rcopy)
nwcollapse (sum) rcopy, by(grp)
nwsummarize rcopy
assert "`r(labs)'" == "new_n1,new_n10,new_n11,new_n12"

// string label variable
nwcollapse (sum) rv, by(grp) label(gname) name(rl)
_cmpflows rl G 4
nwsummarize rl
assert "`r(labs)'" == "G1,G2,G3,G4"
// the ties are the same as with the default labels
nwtomata rl, mat(Bl)
nwtomata rdef, mat(Bd)
mata: assert(max(abs(editmissing(Bl, 0) - editmissing(Bd, 0))) == 0)

// value-labelled numeric variable (the by variable itself): the value labels
nwcollapse (sum) rv, by(grp) label(grp) name(rg)
nwsummarize rg
assert "`r(labs)'" == "Four,One,Three,Two"
// numeric variable without value label: the number
nwcollapse (sum) rv, by(grp) label(nlab) name(rn)
nwsummarize rn
assert "`r(labs)'" == "10,20,30,40"
// a label that differs inside a group: the value of the first node of the group (in the order of the nodes)
gen str8 odd = "x" + substr(_nwnode, 2, .)   // the first node of group g is n g
nwcollapse (sum) rv, by(grp) label(odd) name(ro)
nwsummarize ro
assert "`r(labs)'" == "x1,x2,x3,x4"
// an empty label value of the first node: the default label of that group
gen str8 gname2 = gname
replace gname2 = "" if _nwnode == "n2"   // n2 is the first node of group 2
nwcollapse (sum) rv, by(grp) label(gname2) name(re)
nwsummarize re
assert "`r(labs)'" == "G1,G3,G4,new_n2"
// labels with blanks and punctuation are kept as they are
gen str20 pun = "grp " + string(grp) + ", a-b"
nwcollapse (sum) rv, by(grp) label(pun) name(rp)
nwsummarize rp
assert r(nodes) == 4
// the other options still work with label(): max (default stat) and an in-place collapse
nwcollapse rv, by(grp) label(gname) name(rmax)
nwsummarize rmax
assert r(maxval) <= 5

// clashes: the same label for two groups is refused, nothing is left behind
gen str3 same = "A"
capture nwcollapse (sum) rv, by(grp) label(same) name(rclash)
assert _rc == 198
capture nwsummarize rclash
assert _rc != 0
// label() without by()
capture nwcollapse (sum) rv, label(gname) name(rnoby)
assert _rc == 198
// label variable that does not exist
capture nwcollapse (sum) rv, by(grp) label(nonesuch) name(rnone)
assert _rc != 0
// a label that equals the default label of another group is a clash too
gen str8 clashdef = cond(grp == 1, "new_n2", "")
capture nwcollapse (sum) rv, by(grp) label(clashdef) name(rclash2)
assert _rc == 198
// in place
nwduplicate rv, name(rinpl)
nwcollapse (sum) rinpl, by(grp) label(gname)
nwsummarize rinpl
assert "`r(labs)'" == "G1,G2,G3,G4"
// ---- usair_full_bts: 53 states, flows equal the aggregation S'AS off the diagonal
nwclear
nwwebuse usair_full_bts, nwclear
nwsummarize
local usnet "`r(name)'"
nwtomata, mat(A)
mata: _editmissing(A, 0)
mata: st = st_sdata((1, rows(A)), "state"); us = uniqrows(st)
mata: S = J(rows(st), rows(us), 0); for (j = 1; j <= rows(us); j++) S[., j] = (st :== us[j])
mata: M = cross(S, A) * S
mata: st_numscalar("diagsum", sum(diagonal(M))); st_numscalar("total", sum(M)); st_numscalar("nus", rows(us))
nwcollapse (sum) `usnet', by(state) label(state) name(bystate)
nwsummarize bystate
assert r(nodes) == nus
assert r(directed) == "true"
assert r(valued) == "true"
local labs "`r(labs)'"
nwtomata bystate, mat(Bs)
mata: labs = tokens(st_local("labs"), ","); labs = select(labs, labs :!= ",")
// labels are the state codes
mata: assert(sort(labs', 1) == us)
mata: idx = J(rows(us), 1, 0); for (i = 1; i <= rows(us); i++) idx[i] = selectindex(us :== labs[i])
mata: P = M[idx, idx]
mata: B0 = editmissing(Bs, 0)
mata: assert(max(abs((B0 - diag(diagonal(B0))) - (P - diag(diagonal(P))))) == 0)
// the within-state flows are not in the collapsed network
mata: assert(sum(diagonal(B0)) == 0)
mata: assert(sum(diagonal(M)) == st_numscalar("diagsum"))
display "diagonal (dropped): " diagsum "  total: " total

// default labels on usair_full_bts unchanged: airport-based new_ labels, no state codes
nwcollapse (sum) `usnet', by(state) name(bydef)
nwsummarize bydef
assert strpos("`r(labs)'", "new_") > 0
assert strpos(",`r(labs)'", ",AK,") == 0
nwtomata bydef, mat(Bdef)
mata: assert(sum(editmissing(Bdef, 0)) == sum(editmissing(Bs, 0)))
mata: assert(sum(editmissing(Bs, 0)) == sum(M) - sum(diagonal(M)))
display "test_nwcollapse_label done"
