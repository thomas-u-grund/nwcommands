cscript

do unw_core.do

* nwmultiplex: layer overlap, correlation, multiplex degree, neighbours and flattening.
* Part 1: numbers cross-checked against R igraph and sna (the matrices and expected values below were produced
*         by R; multinet, multiplex and manynet were not installed, so their functions are not what is compared:
*         the definitions of multinet/Battiston et al. written out on igraph objects; part 1b: multinet 4.3.4 itself,
*         cscripts/ref/multiplex_multinet.R; manynet 2.5.0 to_aggregated, cscripts/ref/multiplex_manynet.R).
* Part 2: hand-computed examples (valued, two-mode, flattening rules) and error paths.

nwclear
set seed 1
matrix Lu1 = (0,0,0,0,0,0,0,0,1,0,0,1\0,0,0,0,0,0,1,1,0,0,0,0\0,0,0,0,1,0,0,0,0,1,0,1\0,0,0,0,0,1,1,1,0,0,0,0\0,0,1,0,0,0,0,0,0,0,0,1\0,0,0,1,0,0,0,0,1,0,1,0\0,1,0,1,0,0,0,0,0,0,0,0\0,1,0,1,0,0,0,0,0,1,0,0\1,0,0,0,0,1,0,0,0,0,0,0\0,0,1,0,0,0,0,1,0,0,0,0\0,0,0,0,0,1,0,0,0,0,0,0\1,0,1,0,1,0,0,0,0,0,0,0)
matrix Lu2 = (0,0,1,0,0,0,0,0,1,0,0,0\0,0,0,0,0,1,1,1,0,0,0,0\1,0,0,0,1,0,0,0,1,0,0,1\0,0,0,0,0,1,1,0,0,0,0,0\0,0,1,0,0,1,0,0,0,0,0,0\0,1,0,1,1,0,0,0,0,1,1,0\0,1,0,1,0,0,0,0,0,0,0,0\0,1,0,0,0,0,0,0,0,1,0,0\1,0,1,0,0,0,0,0,0,0,0,0\0,0,0,0,0,1,0,1,0,0,0,0\0,0,0,0,0,1,0,0,0,0,0,0\0,0,1,0,0,0,0,0,0,0,0,0)
matrix Lu3 = (0,0,1,0,0,0,0,0,0,0,0,0\0,0,1,0,0,0,0,0,0,0,0,1\1,1,0,0,1,0,0,0,0,0,0,0\0,0,0,0,0,0,0,0,0,0,0,0\0,0,1,0,0,0,0,0,0,0,0,0\0,0,0,0,0,0,0,0,0,0,0,1\0,0,0,0,0,0,0,0,0,0,0,0\0,0,0,0,0,0,0,0,0,0,1,0\0,0,0,0,0,0,0,0,0,0,0,0\0,0,0,0,0,0,0,0,0,0,1,0\0,0,0,0,0,0,0,1,0,1,0,1\0,1,0,0,0,1,0,0,0,0,1,0)
matrix Ld1 = (0,0,0,1,1,1,1,0,1,1,0,0\0,0,0,0,0,0,1,1,0,1,0,0\0,0,0,0,0,1,0,0,0,0,0,0\0,1,0,0,0,0,0,0,1,1,0,0\0,0,1,0,0,1,0,0,1,0,0,1\0,0,0,0,0,0,0,0,1,0,0,0\0,0,0,0,0,0,0,0,0,0,0,1\0,0,0,0,0,0,1,0,0,0,0,0\0,1,0,0,0,0,0,0,0,0,0,0\0,0,1,0,0,0,1,1,0,0,0,0\0,0,0,0,1,0,1,0,0,0,0,0\0,0,0,0,0,0,0,0,0,0,0,0)
matrix Ld2 = (0,0,1,1,1,1,0,1,1,1,0,0\0,0,0,0,0,0,1,0,0,1,0,0\0,0,0,1,0,1,0,0,0,0,0,0\0,0,0,0,0,0,0,1,1,1,0,0\0,0,1,0,0,1,0,0,0,1,0,1\0,1,0,0,0,0,0,0,0,0,0,0\0,0,0,0,0,1,0,0,0,0,0,1\0,0,0,1,0,0,1,0,0,0,0,0\0,0,0,1,1,1,0,0,0,0,1,0\0,0,1,0,0,0,1,0,0,0,0,0\0,0,0,0,1,0,1,0,0,1,0,0\0,0,0,0,1,1,0,0,0,0,0,0)
matrix Ld3 = (0,0,0,0,0,0,0,0,0,0,0,0\0,0,1,1,0,0,0,0,0,0,0,0\0,0,0,0,0,0,0,0,1,0,0,0\0,0,0,0,0,0,0,0,0,0,0,0\0,0,1,0,0,0,0,0,0,0,0,0\0,0,0,0,0,0,0,0,0,0,0,0\0,0,0,0,1,0,0,0,0,0,0,0\0,1,0,0,0,0,1,0,0,0,0,0\0,0,0,0,0,0,0,1,0,1,0,0\0,0,0,1,0,0,0,0,0,0,0,0\0,0,0,0,0,1,0,0,0,0,0,1\0,0,0,0,0,0,0,0,0,0,0,0)
matrix u_deg = (2,2,1\2,3,2\3,4,3\3,2,0\2,2,1\3,5,1\2,2,0\3,2,1\2,2,0\2,2,1\1,1,3\3,1,3)
matrix u_xn = (1,0,0\0,1,2\1,1,1\1,0,0\1,1,0\1,3,1\0,0,0\1,0,1\1,1,0\1,1,1\0,0,3\2,0,3)
matrix u_nb = (3\5\6\3\3\7\2\4\3\4\4\6)
matrix u_part = (0.96\0.979591836734694\0.99\0.72\0.96\0.851851851851852\0.75\0.916666666666667\0.75\0.96\0.84\0.918367346938776)
matrix u_rel = (0.666666666666667,0.666666666666667,0.333333333333333\0.4,0.6,0.4\0.5,0.666666666666667,0.5\1,0.666666666666667,0\0.666666666666667,0.666666666666667,0.333333333333333\0.428571428571429,0.714285714285714,0.142857142857143\1,1,0\0.75,0.5,0.25\0.666666666666667,0.666666666666667,0\0.5,0.5,0.25\0.25,0.25,0.75\0.5,0.166666666666667,0.5)
matrix d_deg = (6,7,0\5,3,3\3,5,3\4,7,2\6,8,2\4,7,1\6,6,2\3,4,3\5,6,3\6,7,2\2,4,2\2,4,1)
matrix d_xn = (1,2,0\1,1,1\0,2,2\0,2,0\0,1,1\0,3,1\1,1,1\1,2,1\1,1,3\1,2,1\0,2,2\0,1,1)
matrix d_nb = (8\7\7\6\8\8\8\6\9\9\6\4)
matrix d_part = (0.745562130177515\0.966942148760331\0.966942148760331\0.887573964497042\0.890625\0.8125\0.918367346938776\0.99\0.964285714285714\0.906666666666667\0.9375\0.857142857142857)
matrix d_rel = (0.75,0.875,0\0.714285714285714,0.428571428571429,0.428571428571429\0.428571428571429,0.714285714285714,0.428571428571429\0.666666666666667,0.833333333333333,0.333333333333333\0.75,0.875,0.25\0.5,0.875,0.125\0.75,0.75,0.25\0.5,0.5,0.5\0.555555555555556,0.555555555555556,0.333333333333333\0.666666666666667,0.777777777777778,0.222222222222222\0.333333333333333,0.666666666666667,0.333333333333333\0.5,0.75,0.25)

local u_flat_ties 25
local u_flat2_ties 1
local u_atl2_ties 10
local u_sum_total 36
local d_flat_ties 51
local d_flat2_ties 2
local d_atl2_ties 19
local d_sum_total 72
foreach tag in u d {
	local dopt = cond("`tag'" == "u", "undirected", "directed")
	forvalues k = 1/3 {
		nwset, mat(L`tag'`k') name(l`tag'`k') `dopt' nooutput
	}
	nwmultiplex overlap l`tag'1 l`tag'2 l`tag'3
	matrix r_`tag'_common = r(common)
	matrix r_`tag'_jac = r(jaccard)
	matrix r_`tag'_sm = r(matching)
	scalar sc_`tag'_union = r(union)
	scalar sc_`tag'_inter = r(intersection)
	local r_`tag'_union = r(union)
	local r_`tag'_inter = r(intersection)
	nwmultiplex correlate l`tag'1 l`tag'2 l`tag'3
	matrix r_`tag'_cor = r(corr)
	* the pairwise correlation is the one of nwcorrelate
	nwcorrelate l`tag'1 l`tag'2, permutations(1)
	assert reldif(r(corr), r_`tag'_cor[1,2]) < 1e-9
	nwcorrelate l`tag'1 l`tag'3, permutations(1)
	assert reldif(r(corr), r_`tag'_cor[1,3]) < 1e-9
}
scalar r_u_union = sc_u_union
scalar r_u_inter = sc_u_inter
scalar r_d_union = sc_d_union
scalar r_d_inter = sc_d_inter

assert r_u_common[1,2] == 9
assert reldif(r_u_jac[1,2], 0.473684210526316) < 1e-12
assert reldif(r_u_sm[1,2], 0.848484848484849) < 1e-12
assert reldif(r_u_cor[1,2], 0.546703296703297) < 1e-9
assert r_u_common[1,3] == 1
assert reldif(r_u_jac[1,3], 0.0476190476190476) < 1e-12
assert reldif(r_u_sm[1,3], 0.696969696969697) < 1e-12
assert reldif(r_u_cor[1,3], -0.0791467619552628) < 1e-9
assert r_u_common[2,3] == 2
assert reldif(r_u_jac[2,3], 0.1) < 1e-12
assert reldif(r_u_sm[2,3], 0.727272727272727) < 1e-12
assert reldif(r_u_cor[2,3], 0.0344116356327228) < 1e-9
assert sc_u_union == 25
assert sc_u_inter == 1
assert r_d_common[1,2] == 19
assert reldif(r_d_jac[1,2], 0.463414634146341) < 1e-12
assert reldif(r_d_sm[1,2], 0.833333333333333) < 1e-12
assert reldif(r_d_cor[1,2], 0.535912543150388) < 1e-9
assert r_d_common[1,3] == 2
assert reldif(r_d_jac[1,3], 0.0555555555555556) < 1e-12
assert reldif(r_d_sm[1,3], 0.742424242424242) < 1e-12
assert reldif(r_d_cor[1,3], -0.0240946368295467) < 1e-9
assert r_d_common[2,3] == 2
assert reldif(r_d_jac[2,3], 0.0454545454545455) < 1e-12
assert reldif(r_d_sm[2,3], 0.681818181818182) < 1e-12
assert reldif(r_d_cor[2,3], -0.0657398561869176) < 1e-9
assert sc_d_union == 51
assert sc_d_inter == 2

* a layer compared with itself: Jaccard and matching index are 1
assert r_u_jac[1,1] == 1 & r_d_jac[2,2] == 1 & r_u_sm[3,3] == 1
assert r_u_jac[1,2] == r_u_jac[2,1]

* ---- node measures
foreach tag in u d {
	clear
	nwmultiplex degree l`tag'1 l`tag'2 l`tag'3, generate(dg`tag')
	nwmultiplex neighbors l`tag'1 l`tag'2 l`tag'3, generate(nb`tag')
	forvalues v = 1/12 {
		forvalues k = 1/3 {
			assert dg`tag'_deg`k'[`v'] == `tag'_deg[`v', `k']
			assert nb`tag'_x`k'[`v'] == `tag'_xn[`v', `k']
			assert reldif(nb`tag'_rel`k'[`v'], `tag'_rel[`v', `k']) < 1e-12
			assert reldif(nb`tag'_xrel`k'[`v'], `tag'_xn[`v', `k'] / `tag'_nb[`v', 1]) < 1e-12
		}
		assert nb`tag'_nbrs[`v'] == `tag'_nb[`v', 1]
		local tot = `tag'_deg[`v', 1] + `tag'_deg[`v', 2] + `tag'_deg[`v', 3]
		assert dg`tag'_degall[`v'] == `tot'
		assert reldif(nb`tag'_redund[`v'], 1 - `tag'_nb[`v', 1] / `tot') < 1e-12
		if `tag'_part[`v', 1] == -9 assert missing(dg`tag'_part[`v'])
		else assert reldif(dg`tag'_part[`v'], `tag'_part[`v', 1]) < 1e-12
	}
}

* ---- Part 1b: the same layers in the R package multinet 4.3.4 (layer_comparison_ml jaccard.edges and sm.edges,
*      degree_ml, neighborhood_ml, xneighborhood_ml, relevance_ml, xrelevance_ml, connective_redundancy_ml, flatten_ml)
matrix mn_u_jac = (1,0.473684210526316,0.0476190476190476\0.473684210526316,1,0.1\0.0476190476190476,0.1,1)
matrix mn_u_sm = (1,0.848484848484849,0.696969696969697\0.848484848484849,1,0.727272727272727\0.696969696969697,0.727272727272727,1)
matrix mn_u_deg = (2,2,1\2,3,2\3,4,3\3,2,0\2,2,1\3,5,1\2,2,0\3,2,1\2,2,0\2,2,1\1,1,3\3,1,3)
matrix mn_u_degall = (5\7\10\5\5\9\4\6\4\5\5\7)
matrix mn_u_nb = (3\5\6\3\3\7\2\4\3\4\4\6)
matrix mn_u_red = (0.4\0.285714285714286\0.4\0.4\0.4\0.222222222222222\0.5\0.333333333333333\0.25\0.2\0.2\0.142857142857143)
matrix mn_u_xn = (1,0,0\0,1,2\1,1,1\1,0,0\1,1,0\1,3,1\0,0,0\1,0,1\1,1,0\1,1,1\0,0,3\2,0,3)
matrix mn_u_rel = (0.666666666666667,0.666666666666667,0.333333333333333\0.4,0.6,0.4\0.5,0.666666666666667,0.5\1,0.666666666666667,0\0.666666666666667,0.666666666666667,0.333333333333333\0.428571428571429,0.714285714285714,0.142857142857143\1,1,0\0.75,0.5,0.25\0.666666666666667,0.666666666666667,0\0.5,0.5,0.25\0.25,0.25,0.75\0.5,0.166666666666667,0.5)
matrix mn_u_xrel = (0.333333333333333,0,0\0,0.2,0.4\0.166666666666667,0.166666666666667,0.166666666666667\0.333333333333333,0,0\0.333333333333333,0.333333333333333,0\0.142857142857143,0.428571428571429,0.142857142857143\0,0,0\0.25,0,0.25\0.333333333333333,0.333333333333333,0\0.25,0.25,0.25\0,0,0.75\0.333333333333333,0,0.5)
local mn_u_flat_ties 25
local mn_u_flat_wsum 36
matrix mn_d_jac = (1,0.463414634146341,0.0555555555555556\0.463414634146341,1,0.0454545454545455\0.0555555555555556,0.0454545454545455,1)
matrix mn_d_sm = (1,0.833333333333333,0.742424242424242\0.833333333333333,1,0.681818181818182\0.742424242424242,0.681818181818182,1)
matrix mn_d_deg = (6,7,0\5,3,3\3,5,3\4,7,2\6,8,2\4,7,1\6,6,2\3,4,3\5,6,3\6,7,2\2,4,2\2,4,1)
matrix mn_d_degall = (13\11\11\13\16\12\14\10\14\15\8\7)
matrix mn_d_nb = (8\7\7\6\8\8\8\6\9\9\6\4)
matrix mn_d_red = (0.384615384615385\0.363636363636364\0.363636363636364\0.538461538461538\0.5\0.333333333333333\0.428571428571429\0.4\0.357142857142857\0.4\0.25\0.428571428571429)
matrix mn_d_xn = (1,2,0\1,1,1\0,2,2\0,2,0\0,1,1\0,3,1\1,1,1\1,2,1\1,1,3\1,2,1\0,2,2\0,1,1)
matrix mn_d_rel = (0.75,0.875,0\0.714285714285714,0.428571428571429,0.428571428571429\0.428571428571429,0.714285714285714,0.428571428571429\0.666666666666667,0.833333333333333,0.333333333333333\0.75,0.875,0.25\0.5,0.875,0.125\0.75,0.75,0.25\0.5,0.5,0.5\0.555555555555556,0.555555555555556,0.333333333333333\0.666666666666667,0.777777777777778,0.222222222222222\0.333333333333333,0.666666666666667,0.333333333333333\0.5,0.75,0.25)
matrix mn_d_xrel = (0.125,0.25,0\0.142857142857143,0.142857142857143,0.142857142857143\0,0.285714285714286,0.285714285714286\0,0.333333333333333,0\0,0.125,0.125\0,0.375,0.125\0.125,0.125,0.125\0.166666666666667,0.333333333333333,0.166666666666667\0.111111111111111,0.111111111111111,0.333333333333333\0.111111111111111,0.222222222222222,0.111111111111111\0,0.333333333333333,0.333333333333333\0,0.25,0.25)
local mn_d_flat_ties 51
local mn_d_flat_wsum 72
foreach tag in u d {
	assert mreldif(r_`tag'_jac, mn_`tag'_jac) < 1e-12
	assert mreldif(r_`tag'_sm, mn_`tag'_sm) < 1e-12
	clear
	nwmultiplex degree l`tag'1 l`tag'2 l`tag'3, generate(mg)
	nwmultiplex neighbors l`tag'1 l`tag'2 l`tag'3, generate(mh)
	forvalues v = 1/12 {
		forvalues k = 1/3 {
			assert mg_deg`k'[`v'] == mn_`tag'_deg[`v', `k']
			assert mh_x`k'[`v'] == mn_`tag'_xn[`v', `k']
			assert reldif(mh_rel`k'[`v'], mn_`tag'_rel[`v', `k']) < 1e-12
			assert reldif(mh_xrel`k'[`v'], mn_`tag'_xrel[`v', `k']) < 1e-12
		}
		assert mg_degall[`v'] == mn_`tag'_degall[`v', 1]
		assert mh_nbrs[`v'] == mn_`tag'_nb[`v', 1]
		assert reldif(mh_redund[`v'], mn_`tag'_red[`v', 1]) < 1e-12
	}
	nwmultiplex flatten l`tag'1 l`tag'2 l`tag'3, name(mf`tag')
	assert r(ties) == `mn_`tag'_flat_ties'
}

* ---- flattening (counts from igraph union / intersection; manynet to_aggregated gives 25 ties for rule max, 1 for min and weights summing to 36 for sum on the undirected layers)
foreach tag in u d {
	nwmultiplex flatten l`tag'1 l`tag'2 l`tag'3, name(fu`tag')
	local want : copy local `tag'_flat_ties
	assert r(ties) == `want'
	nwmultiplex flatten l`tag'1 l`tag'2 l`tag'3, name(fi`tag') rule(intersection)
	local want : copy local `tag'_flat2_ties
	assert r(ties) == `want'
	nwmultiplex flatten l`tag'1 l`tag'2 l`tag'3, name(f2`tag') atleast(2)
	local want : copy local `tag'_atl2_ties
	assert r(ties) == `want'
	nwmultiplex flatten l`tag'1 l`tag'2 l`tag'3, name(fs`tag') rule(sum)
	nwtomata fs`tag', mat(FS)
	mata: st_numscalar("sumtot", sum(editmissing(FS, 0)))
	* undirected networks are stored symmetric: every tie twice
	local want : copy local `tag'_sum_total
	assert scalar(sumtot) == `want' * cond("`tag'" == "u", 2, 1)
	nwsummarize fs`tag'
	assert inlist("`r(valued)'", "true", "1")
	nwmultiplex flatten l`tag'1 l`tag'2 l`tag'3, name(fc`tag') rule(count)
	nwtomata fc`tag', mat(FC)
	nwtomata fs`tag', mat(FS)
	mata: st_numscalar("dd", sum(abs(editmissing(FC, 0) - editmissing(FS, 0))))
	assert scalar(dd) == 0
}

* ---- Part 2: hand examples, 5 nodes, three undirected layers
nwclear
matrix A = (0,1,1,0,0\1,0,1,0,0\1,1,0,1,0\0,0,1,0,0\0,0,0,0,0)
matrix B = (0,1,0,0,1\1,0,1,0,0\0,1,0,1,0\0,0,1,0,0\1,0,0,0,0)
matrix C = (0,0,1,0,0\0,0,0,0,0\1,0,0,0,0\0,0,0,0,1\0,0,0,1,0)
nwset, mat(A) name(la) undirected nooutput
nwset, mat(B) name(lb) undirected nooutput
nwset, mat(C) name(lc) undirected nooutput
nwmultiplex overlap la lb lc
* ties: la 4 (12 13 23 34), lb 4 (12 15 23 34), lc 2 (13 45); la&lb 3, la&lc 1, lb&lc 0
assert r(union) == 6 & r(intersection) == 0 & r(dyads) == 10
matrix T = r(common)
assert T[1,1] == 4 & T[2,2] == 4 & T[3,3] == 2 & T[1,2] == 3 & T[1,3] == 1 & T[2,3] == 0
matrix J = r(jaccard)
assert reldif(J[1,2], 3/5) < 1e-14 & reldif(J[1,3], 1/5) < 1e-14 & J[2,3] == 0
matrix M = r(matching)
assert reldif(M[1,2], (10 - 5 + 3)/10) < 1e-14 & reldif(M[2,3], (10 - 6)/10) < 1e-14
assert "`r(layers)'" == "la lb lc" & r(nlayers) == 3
clear
nwmultiplex degree la lb lc, generate(h)
* node 1: layer degrees 2 2 1; node 5: 0 1 1
assert h_deg1[1] == 2 & h_deg2[1] == 2 & h_deg3[1] == 1 & h_degall[1] == 5
assert reldif(h_part[1], 1.5 * (1 - (4 + 4 + 1) / 25)) < 1e-14
assert h_deg1[5] == 0 & h_degall[5] == 2 & reldif(h_part[5], 0.75) < 1e-14
nwmultiplex neighbors la lb lc, generate(g)
* node 1 reaches 2,3 (la), 2,5 (lb), 3 (lc): 3 neighbours, exclusive to lb: 5
assert g_nbrs[1] == 3 & g_x1[1] == 0 & g_x2[1] == 1 & g_x3[1] == 0
assert reldif(g_redund[1], 1 - 3/5) < 1e-14 & reldif(g_rel2[1], 2/3) < 1e-14 & reldif(g_xrel2[1], 1/3) < 1e-14
* replace and existing variables
capture noisily nwmultiplex neighbors la lb lc, generate(g)
assert _rc == 110
nwmultiplex neighbors la lb lc, generate(g) replace
* flatten rules and the resulting network
nwmultiplex flatten la lb lc, name(fl)
assert r(ties) == 6 & "`r(netname)'" == "fl"
nwsummarize fl
assert "`r(directed)'" == "false"
capture noisily nwmultiplex flatten la lb lc, name(fl)
assert _rc == 483
nwmultiplex flatten la lb lc, name(fl) replace rule(intersection)
assert r(ties) == 0
capture noisily nwmultiplex flatten la lb lc, name(la) replace
assert _rc == 483
nwmultiplex flatten la lb lc, name(fa3) atleast(3)
assert r(ties) == 0
capture noisily nwmultiplex flatten la lb lc, name(fa4) atleast(4)
assert _rc == 198
capture noisily nwmultiplex flatten la lb lc, name(fa5) rule(sum) atleast(2)
assert _rc == 198

* ---- valued layers: the values count in correlate and flatten rule(sum), not in the binary measures
matrix VA = (0,2,0\2,0,3\0,3,0)
matrix VB = (0,1,4\1,0,0\4,0,0)
nwset, mat(VA) name(va) undirected nooutput
nwset, mat(VB) name(vb) undirected nooutput
nwsummarize va
assert inlist("`r(valued)'", "true", "1")
nwmultiplex overlap va vb
assert r(union) == 3 & r(intersection) == 1
assert reldif(r(jaccard)[1,2], 1/3) < 1e-14
nwmultiplex correlate va vb
* pairs 12 13 23: va = (2,0,3), vb = (1,4,0)
matrix RV = r(corr)
* mean 5/3 and 5/3; deviations (1/3,-5/3,4/3) and (-2/3,7/3,-5/3)
local num = (1/3)*(-2/3) + (-5/3)*(7/3) + (4/3)*(-5/3)
local den = sqrt((1/9 + 25/9 + 16/9) * (4/9 + 49/9 + 25/9))
assert reldif(RV[1,2], `num' / `den') < 1e-12
nwmultiplex correlate va vb, binary
matrix RB = r(corr)
* indicators (1,0,1) and (1,1,0): correlation -.5
assert reldif(RB[1,2], -.5) < 1e-14
nwmultiplex flatten va vb, name(vsum) rule(sum)
nwtomata vsum, mat(VS)
mata: assert(VS[1,2] == 3 & VS[1,3] == 4 & VS[2,3] == 3)
nwmultiplex flatten va vb, name(vbin) rule(sum) binary
nwtomata vbin, mat(VS)
mata: assert(VS[1,2] == 2 & VS[1,3] == 1 & VS[2,3] == 1)

* ---- two-mode layers: 3 persons, 2 organisations, same modes in the same order
nwclear
clear
input p o
1 1
1 2
2 2
3 1
end
nwset p o, twomode name(t1) nooutput
clear
input p o
1 1
2 1
2 2
3 2
end
nwset p o, twomode name(t2) nooutput
nwmultiplex overlap t1 t2
* t1 = {p1o1, p1o2, p2o2, p3o1}, t2 = {p1o1, p2o1, p2o2, p3o2}: 2 in common, 6 in the union, 6 cells
assert r(dyads) == 6 & r(union) == 6 & r(intersection) == 2
matrix TT = r(common)
assert TT[1,1] == 4 & TT[2,2] == 4 & TT[1,2] == 2
assert reldif(r(jaccard)[1,2], 1/3) < 1e-14
assert reldif(r(matching)[1,2], (6 - 6 + 2)/6) < 1e-14
nwmultiplex correlate t1 t2, binary
* indicator vectors over the 6 cells (p1o1 p1o2 p2o1 p2o2 p3o1 p3o2): (1,1,0,1,1,0) and (1,0,1,1,0,1): r = -1/2 (cov -2/3, variance 4/3)
assert reldif(r(corr)[1,2], -1/2) < 1e-12
nwmultiplex flatten t1 t2, name(t12)
assert r(ties) == 6
nwsummarize t12
assert inlist("`r(mode2)'", "true", "1")
nwmultiplex flatten t1 t2, name(t12i) rule(intersection)
assert r(ties) == 2
* a one-mode layer with a two-mode one is refused
matrix O5 = (0,1,0,0,0\1,0,0,0,0\0,0,0,0,0\0,0,0,0,0\0,0,0,0,0)
nwset, mat(O5) name(o5) undirected nooutput
capture noisily nwmultiplex overlap t1 o5
assert _rc == 198
capture noisily nwmultiplex degree t1 t2, generate(q)
assert _rc == 6088

* ---- error paths
nwclear
nwset, mat(A) name(la) undirected nooutput
nwset, mat(B) name(lb) undirected nooutput
matrix D3 = (0,1,0\0,0,1\1,0,0)
nwset, mat(D3) name(d3) directed nooutput
matrix U3 = (0,1,0\1,0,1\0,1,0)
nwset, mat(U3) name(u3) undirected nooutput
capture noisily nwmultiplex overlap la
assert _rc != 0
capture noisily nwmultiplex overlap la d3
assert _rc == 198
capture noisily nwmultiplex overlap la u3
assert _rc == 198
capture noisily nwmultiplex overlap la nonet
assert _rc != 0
capture noisily nwmultiplex frobnicate la lb
assert _rc != 0
capture noisily nwmultiplex degree la lb
assert _rc == 198
capture noisily nwmultiplex overlap la lb, generate(x)
assert _rc == 198
capture noisily nwmultiplex degree la lb, generate(y) mode(sideways)
assert _rc != 0
* the same network twice: complete overlap
nwmultiplex overlap la la
assert r(jaccard)[1,2] == 1

* ---- directed modes: in, out, all on a small example, 3 nodes, 2 layers
nwclear
matrix E1 = (0,1,0\0,0,1\1,0,0)
matrix E2 = (0,1,0\1,0,0\0,0,0)
nwset, mat(E1) name(e1) directed nooutput
nwset, mat(E2) name(e2) directed nooutput
clear
nwmultiplex degree e1 e2, generate(o) mode(out)
nwmultiplex degree e1 e2, generate(i) mode(in)
nwmultiplex degree e1 e2, generate(a) mode(all)
* node 1: out 1 1, in 1 1 (e1: 3->1, e2: 2->1)
assert o_deg1[1] == 1 & o_deg2[1] == 1 & i_deg1[1] == 1 & i_deg2[1] == 1 & a_deg1[1] == 2 & a_degall[1] == 4
* node 2: out e1 1, e2 1; in e1 1, e2 1
assert o_degall[3] == 1 & i_degall[3] == 1 & a_degall[3] == 2
nwmultiplex neighbors e1 e2, generate(n) mode(out)
* node 1 sends to 2 in both layers: one neighbour, nothing exclusive, redundancy 1/2
assert n_nbrs[1] == 1 & n_x1[1] == 0 & n_x2[1] == 0 & reldif(n_redund[1], .5) < 1e-14
display "nwmultiplex tests passed"
