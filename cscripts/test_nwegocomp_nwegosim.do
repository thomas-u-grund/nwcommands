cscript

do unw_core.do

* nwegocomp (composition of the ego networks by an attribute) and nwegosim (similarity of ego and alters on an attribute)
* against the R package xucinet (xaltercomposition, xegoaltersimilarity; xucinet 2.0.0.9000, commit 75cc472).
* The reference values are in cscripts/ref/xucinet_ego_<case>.csv, written by cscripts/ref/xucinet_nwego_attr.R from
* four networks: Lazega's advice network (directed, binary), Zachary's karate club (undirected, valued), a synthetic
* directed valued network (missing ties, negative values, an isolate, missing attribute values, an attribute with one
* category) and a synthetic undirected valued network. Every call listed in xucinet_ego_specs.csv is run and compared
* cell by cell (tolerance 1e-9, absolute below 1 and relative above).
*
* Deliberate difference from xucinet: none in the numbers. A missing tie value is not treated as 0: a pair with a missing
* value is left out for ego (xucinet does the same); the commands print how many ties are missing.

local tol = 1e-9
local ref "cscripts/ref"

* ---- the list of calls
import delimited using "`ref'/xucinet_ego_specs.csv", clear stringcols(_all)
tempfile specs
save `specs'

local ncells = 0
local ncalls = 0
local maxd_comp_cat = 0
local maxd_comp_con = 0
local maxd_sim_cat = 0
local maxd_sim_con = 0

foreach case in lazega zachary synth undir {
	use `specs', clear
	keep if case == "`case'"
	local ns = _N
	forvalues s = 1/`ns' {
		local id`s' = id[`s']
		local cmd`s' = cmd[`s']
		local type`s' = type[`s']
		local attr`s' = lower(attr[`s'])
		local ties`s' = ties[`s']
		local opt`s' = opt[`s']
		local ncol`s' = ncol[`s']
	}

	nwclear
	import delimited using "`ref'/xucinet_ego_`case'.csv", clear asdouble
	local n = _N
	unab vv : v1-v`n'
	nwset `vv', name(g)
	* every reference column must be numeric (a column that is missing for every node is read as text)
	foreach v of varlist r*_* {
		capture confirm numeric variable `v'
		if _rc {
			destring `v', replace force
		}
	}

	forvalues s = 1/`ns' {
		local extra ""
		if "`cmd`s''" == "sim" & "`type`s''" == "continuous" local extra "method(all)"
		local call "nwego`cmd`s'' g, attribute(`attr`s'') generate(tst) ties(`ties`s'') type(`type`s'') `opt`s'' `extra' replace"
		capture drop tst_*
		qui `call'
		local vars "`r(vars)'"
		assert `: word count `vars'' == `ncol`s''
		local ++ncalls
		forvalues k = 1/`ncol`s'' {
			local v : word `k' of `vars'
			local rv "r`id`s''_`k'"
			qui count if (missing(`v') != missing(`rv'))
			if r(N) > 0 {
				di as err "`case' spec `id`s'': `call': `v' differs from `rv' in missingness"
				list node `v' `rv' if (missing(`v') != missing(`rv'))
				exit 9
			}
			tempvar d
			qui gen double `d' = abs(`v' - `rv') / max(1, abs(`rv')) if !missing(`v') & !missing(`rv')
			qui summ `d'
			if r(N) > 0 {
				local md = r(max)
				local ncells = `ncells' + r(N)
				if `md' > `tol' {
					di as err "`case' spec `id`s'': `call': `v' differs from `rv' by `md'"
					exit 9
				}
				if `md' > `maxd_`cmd`s''_`=substr("`type`s''", 1, 3)'' local maxd_`cmd`s''_`=substr("`type`s''", 1, 3)' = `md'
			}
			drop `d'
		}
	}
}
di "compared `ncalls' calls, `ncells' cells with xucinet; largest differences (absolute, relative above 1): comp categorical `maxd_comp_cat', comp continuous `maxd_comp_con', sim categorical `maxd_sim_cat', sim continuous `maxd_sim_con'"

* ---- r() results, labels and options on a small network
nwclear
nwset, mat((0,1,1,0\1,0,1,0\0,0,0,1\0,0,1,0)) name(small) labs(A,B,C,D)
clear
input str5 node str1 grp double score
"A" "x" 1
"B" "y" 2
"C" "x" 3
"D" "y" 5
end
nwegocomp small, attribute(grp) generate(c) ties(out)
assert r(ncat) == 2
assert r(nodes) == 4
assert "`r(type)'" == "categorical"
assert "`r(ties)'" == "out"
matrix F = r(freq)
assert F[1,1] == 2 & F[2,1] == 2
assert reldif(F[1,2], .5) < 1e-12
* node A sends to B (y) and C (x)
assert c_f1[1] == 1 & c_f2[1] == 1 & c_blau[1] == .5 & c_iqv[1] == 1
* node D sends to C only
assert c_f1[4] == 1 & c_f2[4] == 0 & c_blau[4] == 0 & c_iqv[4] == 0
* node C sends to D only; ignoring ego's own category changes nothing here, node A loses its tie to C (x)
nwegocomp small, attribute(grp) generate(c) ties(out) ignoreown replace
assert c_f1[1] == 0 & c_f2[1] == 1
* continuous
nwegocomp small, attribute(score) generate(s) ties(out)
assert "`r(type)'" == "continuous"
assert reldif(s_avg[1], 2.5) < 1e-12 & s_num[1] == 2 & s_sum[1] == 5 & s_min[1] == 2 & s_max[1] == 3
nwegocomp small, attribute(score) generate(s) ties(out) weighting(none) replace
assert s_wnum[1] == 2
* similarity: a tie to B (y) and C (x) for A (x): one tie in the group (C), one out (B), D not tied (y, other)
nwegosim small, attribute(grp) generate(m) ties(out)
assert m_fin[1] == 1 & m_fout[1] == 1
assert reldif(m_h[1], .5) < 1e-12
assert reldif(m_ei[1], 0) < 1e-12
nwegosim small, attribute(score) generate(z) ties(out) method(all)
assert "`r(method)'" == "zegers minovermax absdiff sqdiff product negabsdiff"
* the labels of the new variables
assert "`: variable label m_h'" != ""

* ---- errors
capture nwegocomp small, attribute(grp) generate(c) ties(out)
assert _rc == 110
capture nwegocomp small, attribute(grp) generate(c2) ties(sideways)
assert _rc == 198
capture nwegocomp small, attribute(grp) generate(c2) type(continuous)
assert _rc == 198
capture nwegocomp small, attribute(score) generate(c2) weighting(multiply) type(categorical)
assert _rc == 198
capture nwegocomp small, attribute(grp) generate(c2) weighting(none)
assert _rc == 198
capture nwegosim small, attribute(score) generate(c2) correction(1)
assert _rc == 198
capture nwegosim small, attribute(grp) generate(c2) method(zegers)
assert _rc == 198
capture nwegosim small, attribute(score) generate(c2) method(bogus)
assert _rc == 198
capture nwegosim small, attribute(score) generate(c2) normalize(bogus)
assert _rc == 198
capture nwegocomp small, generate(c2)
assert _rc != 0
* a two-mode network is refused
clear
input str6 person str6 org
"p1" "o1"
"p2" "o1"
"p3" "o2"
end
nwset person org, twomode name(tm)
gen grp = 1
capture nwegocomp tm, attribute(grp) generate(c2)
assert _rc == 6088
capture nwegosim tm, attribute(grp) generate(c2)
assert _rc == 6088

* ---- the data set may be in another order than the nodes: the rows are aligned by node name first
nwwebuse lazega, nwclear
nwegocomp lazega_adv, attribute(office) generate(o1)
nwegosim lazega_adv, attribute(gender) generate(g1) type(categorical)
local chk "o1_f1 o1_f3 o1_blau g1_h g1_ei g1_yuleq"
preserve
keep _nwnode `chk'
foreach v of local chk {
	rename `v' ref_`v'
}
tempfile first
save `first'
restore
nwwebuse lazega, nwclear
gen double __r = runiform()
sort __r
nwegocomp lazega_adv, attribute(office) generate(o1)
nwegosim lazega_adv, attribute(gender) generate(g1) type(categorical)
merge 1:1 _nwnode using `first', nogenerate
foreach v of local chk {
	assert (abs(`v' - ref_`v') < 1e-12) | (missing(`v') & missing(ref_`v'))
}
* current network when no name is given
nwegocomp, attribute(office) generate(cur) replace
assert "`r(vars)'" != ""

display "test_nwegocomp_nwegosim: all assertions passed"
