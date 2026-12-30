*! comparisons of the second batch of network-analysis features with NetworkX values (cscripts/sna2_fixture)
capture program drop sna2_load
program sna2_load
	// network name from an edge list file; directed or undirected, nodes 1..n
	syntax , file(string) n(integer) name(string) [directed]
	preserve
	quietly import delimited using "`file'", clear asdouble
	mata: __E = (st_nobs() ? st_data(., ("i", "j", "w")) : J(0, 3, .))
	restore
	mata: __A = J(`n', `n', 0)
	mata: for (k = 1; k <= rows(__E); k++) __A[__E[k, 1], __E[k, 2]] = __E[k, 3]
	if "`directed'" == "" mata: __A = __A + __A'
	nwset, mat(__A) name(`name') `=cond("`directed'" == "", "undirected", "directed")'
end

capture program drop sna2_expect
program sna2_expect
	// expected values of a fixture as Mata matrix __X
	syntax , file(string) vars(string)
	preserve
	quietly import delimited using "`file'", clear asdouble
	mata: __X = st_data(., tokens("`vars'"))
	restore
end

capture mata: mata drop sna2_cmp()
capture mata: mata drop sna2_reset()
capture mata: mata drop sna2_report()
mata:
void sna2_reset()
{
	external real scalar sna2_checks, sna2_bad
	sna2_checks = 0
	sna2_bad = 0
}
void sna2_report()
{
	external real scalar sna2_checks, sna2_bad
	printf("sna2 comparisons: %g values, %g mismatches\n", sna2_checks, sna2_bad)
	st_local("bad", strofreal(sna2_bad))
}
void sna2_cmp(string scalar what, real matrix got, real matrix want, real scalar tol)
{
	external real scalar sna2_checks, sna2_bad
	real scalar bad, i, j
	if (rows(got) != rows(want) | cols(got) != cols(want)) {
		errprintf("FAIL %s: size\n", what)
		sna2_bad++
		return
	}
	bad = 0
	for (i = 1; i <= rows(got); i++) {
		for (j = 1; j <= cols(got); j++) {
			sna2_checks++
			if (got[i, j] >= . & want[i, j] >= .) continue
			if (got[i, j] >= . | want[i, j] >= . | abs(got[i, j] - want[i, j]) > tol * (1 + abs(want[i, j]))) bad++
		}
	}
	if (bad) errprintf("FAIL %s: %g mismatches\n", what, bad)
	sna2_bad = sna2_bad + bad
}
end

capture program drop sna2_run
program sna2_run
	// all comparisons for the fixtures 1..nf of directory dir
	args dir nf
	mata: sna2_reset()
	forvalues s = 1/`nf' {
		quietly {
		// ---- connected valued undirected network
		nwclear
		sna2_expect, file("`dir'/g`s'_node.csv") vars(id cf cfw onion vote res1 res1w)
		mata: __N = __X
		mata: st_local("n", strofreal(rows(__N)))
		sna2_load, file("`dir'/g`s'_edges.csv") n(`n') name(g)
		nwcentral g, measure(currentflow) binary generate(cf)
		nwcentral g, measure(currentflow) generate(cfw)
		nwcentral g, measure(voterank) generate(vote)
		nwkcore g, onion(onion)
		mata: sna2_cmp("currentflow g`s'", st_data((1::`n'), "cf"), __N[., 2], 1e-8)
		mata: sna2_cmp("currentflow valued g`s'", st_data((1::`n'), "cfw"), __N[., 3], 1e-8)
		mata: sna2_cmp("onion g`s'", st_data((1::`n'), "onion"), __N[., 4], 0)
		mata: sna2_cmp("voterank g`s'", st_data((1::`n'), "vote"), __N[., 5], 0)
		nwgeodesic g, resistance binary name(r1)
		scalar kirch = r(kirchhoff)
		nwtomata r1, mat(__R)
		mata: _diag(__R, 0)
		mata: sna2_cmp("resistance g`s'", __R[1, .]', __N[., 6], 1e-8)
		nwgeodesic g, resistance name(rw)
		nwtomata rw, mat(__R)
		mata: _diag(__R, 0)
		mata: sna2_cmp("resistance valued g`s'", __R[1, .]', __N[., 7], 1e-8)
		sna2_expect, file("`dir'/g`s'_scalar.csv") vars(wiener kirchhoff kemeny kemenyw)
		mata: sna2_cmp("kirchhoff g`s'", st_numscalar("kirch"), __X[1, 2], 1e-8)
		nwgeodesic g, binary
		mata: sna2_cmp("wiener g`s'", st_numscalar("r(wiener)"), __X[1, 1], 1e-10)
		nwrandomwalk g, kemeny binary
		mata: sna2_cmp("kemeny g`s'", st_numscalar("r(kemeny)"), __X[1, 3], 1e-8)
		nwrandomwalk g, kemeny
		mata: sna2_cmp("kemeny valued g`s'", st_numscalar("r(kemeny)"), __X[1, 4], 1e-8)
		// truss numbers
		nwkcore g, truss(tr)
		nwtomata tr, mat(__T)
		mata: _diag(__T, 0)
		sna2_expect, file("`dir'/g`s'_truss.csv") vars(i j truss)
		mata: __v = J(rows(__X), 1, .); for (k = 1; k <= rows(__X); k++) __v[k] = __T[__X[k, 1], __X[k, 2]]
		mata: sna2_cmp("truss g`s'", __v, __X[., 3], 0)
		mata: sna2_cmp("truss ties g`s'", sum(__T :!= 0) / 2, rows(__X), 0)
		// resource allocation, preferential attachment
		sna2_expect, file("`dir'/g`s'_pairs.csv") vars(i j ra pa)
		nwsimindex g, measure(resourcealloc) name(ra)
		nwsimindex g, measure(prefattach) name(pa)
		foreach m in ra pa {
			nwtomata `m', mat(__T)
			mata: __v = J(rows(__X), 1, .); for (k = 1; k <= rows(__X); k++) __v[k] = __T[__X[k, 1], __X[k, 2]]
			mata: sna2_cmp("`m' g`s'", __v, __X[., `=cond("`m'" == "ra", 3, 4)'], 1e-10)
		}
		// evaluation against a later network
		sna2_load, file("`dir'/g`s'_later_edges.csv") n(`n') name(later)
		sna2_expect, file("`dir'/g`s'_auc.csv") vars(auc_ra p7_ra auc_pa p7_pa)
		nwsimindex g, measure(resourcealloc) test(later) atk(7) name(e1)
		mata: sna2_cmp("auc/precision ra g`s'", (st_numscalar("r(auc)"), st_numscalar("r(precision)")), __X[1, (1, 2)], 1e-9)
		nwsimindex g, measure(prefattach) test(later) atk(7) name(e2)
		mata: sna2_cmp("auc/precision pa g`s'", (st_numscalar("r(auc)"), st_numscalar("r(precision)")), __X[1, (3, 4)], 1e-9)
		// ---- disconnected network with isolates
		nwclear
		sna2_expect, file("`dir'/d`s'_node.csv") vars(id onion vote)
		mata: __N = __X
		mata: st_local("n", strofreal(rows(__N)))
		sna2_load, file("`dir'/d`s'_edges.csv") n(`n') name(d)
		nwkcore d, onion(onion)
		nwcentral d, measure(voterank) generate(vote)
		mata: sna2_cmp("onion d`s'", st_data((1::`n'), "onion"), __N[., 2], 0)
		mata: sna2_cmp("voterank d`s'", st_data((1::`n'), "vote"), __N[., 3], 0)
		// ---- directed network
		nwclear
		sna2_expect, file("`dir'/t`s'_node.csv") vars(id tl tlw vote)
		mata: __N = __X
		mata: st_local("n", strofreal(rows(__N)))
		sna2_load, file("`dir'/t`s'_edges.csv") n(`n') name(t) directed
		sna2_expect, file("`dir'/t`s'_scalar.csv") vars(inc incw)
		nwcentral t, measure(trophic) binary generate(tl)
		mata: sna2_cmp("incoherence t`s'", st_numscalar("r(incoherence)"), __X[1, 1], 1e-8)
		nwcentral t, measure(trophic) generate(tlw)
		mata: sna2_cmp("incoherence valued t`s'", st_numscalar("r(incoherence)"), __X[1, 2], 1e-8)
		nwcentral t, measure(voterank) generate(vote)
		mata: sna2_cmp("trophic t`s'", st_data((1::`n'), "tl"), __N[., 2], 1e-8)
		mata: sna2_cmp("trophic valued t`s'", st_data((1::`n'), "tlw"), __N[., 3], 1e-8)
		mata: sna2_cmp("voterank directed t`s'", st_data((1::`n'), "vote"), __N[., 4], 0)
		// ---- strongly connected directed network
		nwclear
		sna2_load, file("`dir'/s`s'_edges.csv") n(`n') name(s) directed
		sna2_expect, file("`dir'/s`s'_scalar.csv") vars(kemenyw)
		nwrandomwalk s, kemeny
		mata: sna2_cmp("kemeny directed s`s'", st_numscalar("r(kemeny)"), __X[1, 1], 1e-8)
		}
	}
	mata: sna2_report()
	assert `bad' == 0
end
