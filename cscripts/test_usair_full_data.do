cscript

* US airport networks from BTS T-100 2025 (usair_full_bts, usair_bts): counts, components, attributes. Loaded from the local data folder. Run from the repository root.

do unw_core.do

nwuse data/usair_full_bts, nwclear
nwds
assert wordcount("`r(netlist)'") == 3
* the binary network is the current one
nwsummarize
assert "`r(name)'" == "usair_full" | r(arcs) == 7702
nwsummarize usair_full
assert r(nodes) == 648
assert r(arcs) == 7702
assert "`r(directed)'" == "true"
assert "`r(mode2)'" == "false"
nwsummarize usair_full_passengers
assert r(arcs) == 7702

foreach v in iata name city state lat lon {
	confirm variable `v'
}
assert iata == _nwnode
assert name != "" & city != "" & state != "" & !missing(lat, lon)
assert strpos(name, "Atlanta") if _nwnode == "ATL"

nwcomponents usair_full, generate(comp) weak
bysort comp: generate size = _N
qui levelsof comp
assert r(r) == 6
qui count if size == 627
assert r(N) == 627
sort _nwnode

* the stored degrees agree with the network
nwdegree usair_full, generate(od id)
assert od == _outdegree & id == _indegree
assert _degree == _outdegree + _indegree

* every route has at least 52 departures, and the valued networks have the same ties
nwtomata usair_full, mat(A)
nwtomata usair_full_departures, mat(D)
nwtomata usair_full_passengers, mat(P)
mata: _diag(A, 0); _diag(D, 0); _diag(P, 0)
mata: assert(A == (D :> 0)); assert(A == (P :> 0)); assert(min(select(vec(D), vec(D) :> 0)) >= 52)

nwuse data/usair_bts, nwclear
nwsummarize usair
assert r(nodes) == 50
assert r(arcs) == 1886
foreach v in Name City Lat Lon degree {
	confirm variable `v'
}
assert degree <= 191

display "test_usair_full_data: PASS"
