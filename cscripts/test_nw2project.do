cscript

do unw_core.do



nwclear
set obs 4
gen ego = "Peter"
gen alter = "LiU"
gen value = 1
replace ego = "Thomas" in 2
replace alter = "LiU" in 2
replace value = 1 in 2
replace ego = "Peter" in 3
replace alter = "Oxford" in 3
replace value = 7 in 3
replace ego = "Thomas" in 4
replace alter = "Oxford" in 4
replace value = 5 in 4
nw2fromedge ego alter value, name(mynet)

// project(1) is persons (ego = ego/alter's first edgelist variable,
// "ego" = Peter/Thomas) - matching nw2fromedge.ado's own documented
// worked example exactly (Peter/Thomas sharing institutions LiU/
// Oxford). Was "project(2)" here, silently passing only because of a
// since-fixed nw2fromedge bug that assigned node modes by *position*
// (nodes numbered by sorting persons' and institutions' labels
// *together*) rather than by which edgelist variable a label actually
// came from - "LiU"/"Oxford" happen to sort alphabetically before
// "Peter"/"Thomas", so the old bug swapped mode1/mode2 for this exact
// dataset and made project(2) silently mean "persons" instead of
// "institutions". Now that nw2fromedge assigns modes by actual label
// origin, project(1) is the one that means persons - reconfirmed
// directly against the doc's own hand-worked values (unchanged).
nw2project mynet, project(1) name(minmax_test)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("minmax_test")]
mata: st_numscalar("r(minmax)", p->edge_weight(1,2))
assert reldif(r(minmax), 5) < 1e-8

nw2project mynet, project(1) name(min_test) stat(min)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("min_test")]
mata: st_numscalar("r(min)", p->edge_weight(1,2))
assert reldif(r(min), 1) < 1e-8

nw2project mynet, project(1) name(max_test) stat(max)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("max_test")]
mata: st_numscalar("r(max)", p->edge_weight(1,2))
assert reldif(r(max), 7) < 1e-8

nw2project mynet, project(1) name(sum_test) stat(sum)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("sum_test")]
mata: st_numscalar("r(sum)", p->edge_weight(1,2))
assert reldif(r(sum), 14) < 1e-8

nw2project mynet, project(1) name(mean_test) stat(mean)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("mean_test")]
mata: st_numscalar("r(mean)", p->edge_weight(1,2))
assert reldif(r(mean), 3.5) < 1e-8

di "=== ALL 5 STAT FORMULAS MATCH THE DOCUMENTED WORKED EXAMPLE EXACTLY ==="

// project(2) is now correctly institutions (LiU/Oxford, 2 of them) -
// swapped from the pre-fix "project(1)" for the same reason as above.
nw2project mynet, project(2) name(inst_test)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("inst_test")]
mata: st_numscalar("r(nodes)", p->get_nodes())
assert r(nodes) == 2

nwclear
set obs 6
gen ego = "A"
gen alter = "X"
replace ego = "B" in 2
replace alter = "X" in 2
replace ego = "A" in 3
replace alter = "Y" in 3
replace ego = "B" in 4
replace alter = "Y" in 4
replace ego = "A" in 5
replace alter = "Z" in 5
replace ego = "C" in 6
replace alter = "Z" in 6
nw2fromedge ego alter, name(unvnet)
nw2project unvnet, project(1) name(unv_test)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("unv_test")]
mata: p->get_nodenames()
mata: st_numscalar("r(AB)", p->has_edge(1,2))
mata: st_numscalar("r(AC)", p->has_edge(1,3))
mata: st_numscalar("r(BC)", p->has_edge(2,3))
mata: st_numscalar("r(AB_val)", p->edge_weight(1,2))
mata: st_numscalar("r(AC_val)", p->edge_weight(1,3))
assert r(AB) == 1
assert r(AC) == 1
assert r(BC) == 0
assert r(AB_val) == 2
assert r(AC_val) == 1
di "=== UNVALUED SHARED-COUNT DEFAULT VERIFIED ==="

nwclear
nwset, mat((0,0,0\0,0,0\0,0,0)) name(disconnected_bip) labs(P1,P2,P3)
mata: p3 = __nw.nws.pdefs[__nw.nws.get_index_of("disconnected_bip")]
mata: p3->set_2mode(1)
mata: p3->set_modes(("1","1","2"))
nw2project disconnected_bip, project(1) name(isolate_test)
mata: p4 = __nw.nws.pdefs[__nw.nws.get_index_of("isolate_test")]
mata: st_numscalar("r(nodes)", p4->get_nodes())
mata: st_numscalar("r(edges)", rows(p4->edgelist()))
assert r(nodes) == 2
assert r(edges) == 0
di "=== ISOLATE/EMPTY-PROJECTION CASE VERIFIED ==="

nwclear
nwset, mat((0,1\1,0)) name(onemode)
capture nw2project onemode, project(1)
assert _rc == 198
di "=== NON-TWO-MODE ERROR HANDLING VERIFIED ==="

capture nw2project mynet, project(3)
assert _rc == 198
di "=== INVALID project() ERROR HANDLING VERIFIED ==="


* --- replace semantics: reuse the exact requested name, not an
* auto-incremented one (regression test for a real bug found while
* building nwsimindex - see docs/CERTIFICATION.md)
nwclear
set obs 4
gen ego2 = "Peter"
gen alter2 = "LiU"
gen value2 = 1
replace ego2 = "Thomas" in 2
replace alter2 = "LiU" in 2
replace ego2 = "Peter" in 3
replace alter2 = "Oxford" in 3
replace ego2 = "Thomas" in 4
replace alter2 = "Oxford" in 4
nw2fromedge ego2 alter2 value2, name(mynet2)

nw2project mynet2, project(2) name(collideproj)
capture nw2project mynet2, project(2) name(collideproj)
assert _rc == 483
capture _nwsyntax collideproj_1, other(_check)
assert _rc != 0
di "=== NAME IN USE IS REFUSED VERIFIED ==="

nw2project mynet2, project(2) name(collideproj) replace
* r(nodes)/r(ties) display line bugfix regression, checked immediately
* (_nwsyntax below is itself r-class and would otherwise clobber these):
* the display line used to silently show blank via a bare `r(nodes)'
* macro-lookup (no such local exists), r(nodes)/r(ties) were correct
* all along - only the *display* line was ever affected.
assert r(nodes) == 2
assert r(ties) == 1

capture _nwsyntax collideproj, other(_check)
assert _rc == 0
capture _nwsyntax collideproj_2, other(_check)
assert _rc != 0
di "=== REPLACE REUSES EXACT NAME VERIFIED ==="

* --- new shared-neighbor-structure stat() options (count/binary/
* jaccard/cosine) - Part 4 of the two-mode/temporal architecture
* initiative's projection extension. Same Peter/Thomas/LiU/Oxford
* dataset as the documented worked example above: both share both
* institutions, so degree(Peter)=degree(Thomas)=2, shared=2.
nwclear
set obs 4
gen ego = "Peter"
gen alter = "LiU"
gen value = 1
replace ego = "Thomas" in 2
replace alter = "LiU" in 2
replace value = 1 in 2
replace ego = "Peter" in 3
replace alter = "Oxford" in 3
replace value = 7 in 3
replace ego = "Thomas" in 4
replace alter = "Oxford" in 4
replace value = 5 in 4
nw2fromedge ego alter value, name(structnet)

nw2project structnet, project(1) name(count_test) stat(count)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("count_test")]
mata: st_numscalar("r(count)", p->edge_weight(1,2))
assert reldif(r(count), 2) < 1e-8

nw2project structnet, project(1) name(binary_test) stat(binary)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("binary_test")]
mata: st_numscalar("r(binary)", p->edge_weight(1,2))
assert reldif(r(binary), 1) < 1e-8

nw2project structnet, project(1) name(jaccard_test) stat(jaccard)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("jaccard_test")]
mata: st_numscalar("r(jaccard)", p->edge_weight(1,2))
assert reldif(r(jaccard), 1) < 1e-8

nw2project structnet, project(1) name(cosine_test) stat(cosine)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("cosine_test")]
mata: st_numscalar("r(cosine)", p->edge_weight(1,2))
assert reldif(r(cosine), 1) < 1e-8
di "=== COUNT/BINARY/JACCARD/COSINE ON FULLY-OVERLAPPING NEIGHBORS (=1) VERIFIED ==="

* a partial-overlap case where jaccard/cosine are not trivially 1:
* A: Oxford, LiU, ETH (degree 3); B: Oxford, LiU (degree 2); shared=2.
* jaccard = 2/(3+2-2) = 2/3; cosine = 2/sqrt(3*2) = .8164966
nwclear
set obs 5
gen ego = "A"
gen alter = "Oxford"
replace ego = "A" in 2
replace alter = "LiU" in 2
replace ego = "A" in 3
replace alter = "ETH" in 3
replace ego = "B" in 4
replace alter = "Oxford" in 4
replace ego = "B" in 5
replace alter = "LiU" in 5
nw2fromedge ego alter, name(partialnet)

nw2project partialnet, project(1) name(jaccard_partial) stat(jaccard)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("jaccard_partial")]
mata: st_numscalar("r(jaccardp)", p->edge_weight(1,2))
assert reldif(r(jaccardp), 2/3) < 1e-6

nw2project partialnet, project(1) name(cosine_partial) stat(cosine)
mata: p = __nw.nws.pdefs[__nw.nws.get_index_of("cosine_partial")]
mata: st_numscalar("r(cosinep)", p->edge_weight(1,2))
assert reldif(r(cosinep), 2/sqrt(6)) < 1e-6
di "=== JACCARD/COSINE ON PARTIAL-OVERLAP NEIGHBORS VERIFIED ==="

* --- provenance metadata: a projected network records where it came
* from, on the network object itself (not merely printed and lost) -
* Part 4/roadmap provenance gap. Checked both immediately and across a
* real nwsave/nwuse round-trip, since the two are backed by genuinely
* different code paths (nw2project.ado's own set_provenance() call vs.
* nwsave.ado/nwuse.ado/_nwname.ado's newprovenance() persistence
* wiring) - either could work while the other doesn't.
* structnet is rebuilt fresh here rather than reused from earlier -
* nwclear (in the partial-overlap block above) drops every previously
* declared network, structnet included.
nwclear
set obs 4
gen ego = "Peter"
gen alter = "LiU"
gen value = 1
replace ego = "Thomas" in 2
replace alter = "LiU" in 2
replace value = 1 in 2
replace ego = "Peter" in 3
replace alter = "Oxford" in 3
replace value = 7 in 3
replace ego = "Thomas" in 4
replace alter = "Oxford" in 4
replace value = 5 in 4
nw2fromedge ego alter value, name(structnet)

nw2project structnet, project(1) name(provnet) stat(minmax)
nwname provnet
assert `"`r(provenance)'"' == "projected from network structnet, mode 1 (ego), stat=minmax"

nwdrop structnet
tempfile provfile
nwsave `provfile'.nwdta
nwclear
nwuse `provfile'.nwdta, clear
nwname provnet
assert `"`r(provenance)'"' == "projected from network structnet, mode 1 (ego), stat=minmax"
di "=== PROVENANCE SET + SAVE/RELOAD ROUND-TRIP VERIFIED ==="

* --- regression guard: an ordinary (non-projected) network's own
* provenance stays blank, and nwsave/nwuse of such a network is
* unaffected by any of the above (also exercises the nwuse.ado
* `_nw_netname'-vs-`n' local-macro bugfix found alongside this, on a
* plain one-mode network rather than a projected one).
nwclear
nwset, mat((0,1,1\1,0,1\1,1,0)) name(onemode) undirected labs(A,B,C)
nwname onemode
assert `"`r(provenance)'"' == ""
tempfile plainfile
nwsave `plainfile'.nwdta
nwclear
nwuse `plainfile'.nwdta, clear
nwname onemode
assert `"`r(provenance)'"' == ""
di "=== PLAIN ONE-MODE NETWORK PROVENANCE/SAVE-RELOAD UNAFFECTED ==="
