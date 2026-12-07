cscript

* Edge cases of nwbetween (load), nwmds, nwmixing, nwprestige, nwsummarize (krackhardt) and the generate() names of the
* measure commands. Every check stops with an error when it fails. Reference values: R sna 2.8 (loadcent, connectedness,
* hierarchy, efficiency, lubness).

clear mata
set more off
nwclear

capture program drop nwx_e_assert_close
program nwx_e_assert_close
	args got want tol
	if abs(`got' - `want') > `tol' {
		di as error "got `got', wanted `want'"
		exit 9
	}
end

* ---- nwbetween, type(load): a directed network with several shortest paths. The packet of a node is divided among the next
*      nodes on the shortest paths to its destination (sna::loadcent(m, gmode = "digraph")): 10.75 10.25 10.25 10.25 10.75 10.75
nwset, mat((0,0,0,0,0,1\0,0,1,0,1,0\1,0,0,1,0,0\0,1,0,0,0,1\1,0,0,0,0,0\0,0,0,0,1,0)) name(ld) directed
nwbetween ld, type(load) generate(ld_load) silent
mata: ref = (10.75\10.25\10.25\10.25\10.75\10.75)
mata: st_numscalar("__d", max(abs(st_data((1::6), "ld_load") - ref)))
assert scalar(__d) < 1e-12

* ---- nwmds does not change the network (the argument is passed by reference in Mata)
nwclear
nwset, mat((0,0,1,0\1,0,0,2\0,1,0,0\1,0,0,0)) name(g) directed
nwtomata g, mat(before)
nwmds g, type(dissimilarities) generate(m) silent
nwmds g, type(similarities) generate(ms) silent
nwtomata g, mat(after)
mata: st_numscalar("__ch", max(abs(editmissing(before, 99) - editmissing(after, 99))))
assert scalar(__ch) == 0
* no positive eigenvalue (all dissimilarities 0): a warning, no error
nwset, mat((0,1,1\1,0,1\1,1,0)) name(k3) undirected
nwmds k3, type(similarities) generate(mk) silent
assert r(dimensions) == 0

* ---- nwmixing: a network without ties stops with a clear error; generate() cannot be the attribute
nwclear
nwset, mat((0,0,0,0\0,0,0,0\0,0,0,0\0,0,0,0)) name(e4) undirected
mata: st_store((1::4), st_addvar("double", "grp"), (1\1\2\2))
capture nwmixing e4, attribute(grp) permutations(1) index(gamix)
assert _rc == 2000
nwset, mat((0,1,1,0\1,0,0,1\1,0,0,1\0,1,1,0)) name(c4) undirected
capture nwmixing c4, attribute(grp) permutations(1) generate(grp) replace
assert _rc == 198
capture confirm variable grp
assert _rc == 0

* ---- the variables that hold the node names cannot receive results
foreach cmd in "nwcentral c4, measure(subgraph) generate(_nwnode) replace" ///
	"nwprestige c4, generate(_nwnode) replace" ///
	"nwpncent c4, generate(_nwnode) replace" ///
	"nwcloseness c4, harmonic generate(_nwinclude) replace" ///
	"nwbetween c4, type(stress) generate(_nwnode) replace" ///
	"nwkatz c4, bonpow generate(_nwnode) replace" ///
	"nwmixing c4, attribute(grp) generate(_nwnode) replace" {
	capture `cmd'
	assert _rc == 198
}
capture confirm variable _nwnode
assert _rc == 0

* ---- one node: the breadth-first searches of nwprestige and nwsummarize, krackhardt run on a single node
nwclear
nwset, mat((0)) name(one) undirected
nwprestige one, type(domain) generate(p1) silent
assert p1[1] == 0
nwprestige one, type(proximity) generate(p2) silent
assert p2[1] == 0
nwsummarize one, krackhardt silent
assert r(connectedness) == 1

* ---- krackhardt on a network with strong components (several nodes that reach each other): sna 2.8
nwclear
nwset, mat((0,1,0,1,0,0,0,0,0\0,0,1,0,0,1,0,0,0\0,1,0,0,0,0,0,0,0\0,0,0,0,1,0,0,0,0\0,0,0,1,0,1,0,0,0\0,0,0,0,0,0,1,0,0\0,0,0,0,0,1,0,0,0\0,0,1,0,0,0,0,0,1\0,0,0,0,0,0,0,1,0)) name(kr) directed
nwsummarize kr, krackhardt silent
nwx_e_assert_close `=r(connectedness)' 1 1e-12
nwx_e_assert_close `=r(hierarchy)' 0.846153846153846 1e-12
nwx_e_assert_close `=r(hierarchy_recip)' 0.138888888888889 1e-12
nwx_e_assert_close `=r(efficiency)' 0.921875 1e-12
nwx_e_assert_close `=r(lubness)' 0.571428571428571 1e-12

* ---- nwca: the self-loops of a one-mode network are cells of the table (R ca::ca, inertia 0.6111111)
nwclear
nwset, mat((1,1,0,0\1,1,1,0\0,1,1,1\0,0,1,1)) name(sl) undirected selfloop
nwca sl, generate(cas) silent
nwx_e_assert_close `=r(inertia)' 0.611111111111111 1e-9

* ---- nwprestige, type(eigrow): the time guard refuses 5,000 nodes (a dense eigenproblem); the other types run
nwclear
nwrandom 5000, density(0.002) undirected name(bigp)
capture nwprestige bigp, type(eigrow) generate(zz) silent
assert _rc == 484
* nwkatz with walks / bonpow solves a dense system (190 seconds at 5,000 nodes): refused at once
capture nwkatz bigp, bonpow generate(zz) alpha(0.01)
assert _rc == 484
capture nwkatz bigp, walks generate(zz) alpha(0.01)
assert _rc == 484

* ---- nwkcensus: a long maxlen on a dense network is refused at once (estimated from the number of walks); force and short lengths run
nwclear
matrix K14 = J(14, 14, 1) - I(14)
nwset, mat(K14) name(k14) undirected
capture nwkcensus k14, generate(kk) maxlen(13) silent
assert _rc == 484
nwkcensus k14, generate(kk) maxlen(4) silent replace
* complete graph on 14 nodes: 14 * 13 * 12 / 6 = 364 triangles
nwkcensus k14, generate(kk) maxlen(3) type(cycle) silent replace
matrix KC = r(count)
nwx_e_assert_close `=KC[2,1]' 364 1e-9

* ---- nwsummarize, krackhardt: a sparse directed network of 2,000 nodes has many groups of nodes that reach each other; the search
*      for least upper bounds would take about 20 minutes and is refused at once
nwclear
nwrandom 2000, density(0.001) directed name(sparsed)
capture nwsummarize sparsed, krackhardt silent
assert _rc == 484
nwset, mat((0,1,0\0,0,1\0,0,0)) name(tiny) directed
nwsummarize tiny, krackhardt silent force
nwx_e_assert_close `=r(hierarchy)' 1 1e-12

di "test_edge_measures: all checks passed"
