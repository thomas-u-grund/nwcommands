cscript

* nwhits by power iteration on the stored ties: hub and authority scores equal igraph hits_scores (scale = TRUE, maximum 1) on five
* 40-node networks (binary, valued, directed, with isolates; reference file cscripts/ref/batch1_ref.R), equal the dense
* eigendecomposition (global NW_HITSDENSE) on a random network of 600 nodes, and flag a leading eigenvalue that is not unique.
* A network of 10,000 nodes runs. Run from the repository root.
qui do unw_core.do

capture mata: mata drop tb1_csv()
mata:
real matrix tb1_csv(string scalar f)
{
	string colvector L
	real matrix M
	real scalar i
	L = cat(f)
	M = J(rows(L), cols(strtoreal(tokens(subinstr(L[1], ",", " ")))), .)
	for (i = 1; i <= rows(L); i++) M[i, .] = strtoreal(tokens(subinstr(L[i], ",", " ")))
	return(M)
}
end

nwclear
foreach m in AC AU AD W WD {
	mata: M_`m' = tb1_csv("cscripts/batch1_fixture/`m'.csv")
	local dir = cond(inlist("`m'", "AD", "WD"), "directed", "undirected")
	nwset, mat(M_`m') `dir' name(`m') nooutput
}

foreach m in AC AU AD W WD {
	mata: R = tb1_csv("cscripts/batch1_fixture/ref_hits_`m'.csv")
	* valued: tie values (R: weights); binary option = R without weights
	nwhits `m', generate(h_`m') maxone silent replace
	mata: st_numscalar("__d", max(abs(st_data((1, 40), ("h_`m'_hub", "h_`m'_aut")) :- R[., (1, 2)])))
	if scalar(__d) > 1e-9 {
		di as err "FAIL: nwhits `m' differs from igraph by " scalar(__d)
		exit 9
	}
	nwhits `m', generate(b_`m') maxone binary silent replace
	mata: st_numscalar("__d", max(abs(st_data((1, 40), ("b_`m'_hub", "b_`m'_aut")) :- R[., (3, 4)])))
	if scalar(__d) > 1e-9 {
		di as err "FAIL: nwhits `m', binary differs from igraph by " scalar(__d)
		exit 9
	}
	di as txt "PASS: nwhits `m' = igraph hits_scores (valued and binary)"
}

* sparse power iteration = dense eigendecomposition on a random network (directed and undirected)
foreach d in undirected directed {
	qui nwrandom 600, prob(0.02) `d' name(r_`d')
	nwhits r_`d', generate(sp_`d') silent
	global NW_HITSDENSE 1
	nwhits r_`d', generate(de_`d') silent
	global NW_HITSDENSE
	qui gen double __dd = max(abs(sp_`d'_hub - de_`d'_hub), abs(sp_`d'_aut - de_`d'_aut))
	qui sum __dd
	if r(max) > 1e-9 {
		di as err "FAIL: nwhits `d' differs from the dense computation by " r(max)
		exit 9
	}
	drop __dd
	di as txt "PASS: nwhits `d', 600 nodes = dense eigendecomposition"
}

* a leading eigenvalue that is not unique: two triangles
nwclear
nwset, mat((0,1,1,0,0,0\1,0,1,0,0,0\1,1,0,0,0,0\0,0,0,0,1,1\0,0,0,1,0,1\0,0,0,1,1,0)) undirected name(twotri) nooutput
nwhits twotri, generate(tt) silent
assert r(degenerate) == 1
nwset, mat((0,1,1,0,0,0\1,0,1,0,0,0\1,1,0,0,0,0\0,0,0,0,1,0\0,0,0,1,0,1\0,0,0,0,1,0)) undirected name(tri_path) nooutput
nwhits tri_path, generate(tp) silent
assert r(degenerate) == 0
di as txt "PASS: degenerate flag"

* no ties: not defined
nwset, mat((0,0\0,0)) undirected name(empty) nooutput
capture nwhits empty, generate(e) silent
assert _rc == 459

* 10,000 nodes
nwclear
qui nwrandom 10000, prob(10/9999) directed name(big)
timer clear 1
timer on 1
nwhits big, generate(bg) silent
timer off 1
qui timer list 1
di as txt "nwhits, 10,000 nodes: " r(t1) " s"
assert r(t1) < 30
sum bg_hub bg_aut
assert r(N) == 10000
