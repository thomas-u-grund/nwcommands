* --------------------------------------------------------------------------
* Network Analysis with Stata (Stata Press)
* Chapter 26: Advanced stochastic actor-oriented models
*
* All commands of the chapter, in the order in which the book prints them.
* Requires Stata 17 or later and nwcommands (see Getting started:
*     net install nwcommands, from(https://nwcommands.org/net/)
*     nwinstall, everything
* ). The data sets are loaded from the internet with nwwebuse.
* The do-file runs from top to bottom. It was checked against nwcommands 3.43.0,
* nwergm 1.17.0, nwsaom 1.10.1, nwrem 1.7.2, nwdynam 1.11.2, nwalaam 1.4.1,
* nwlsm 1.0.7 and nwsbm 1.1.1, the versions the book was printed with.
* Lines marked "setup" are not printed in the book but are needed to run it; lines marked "run" are fits that the text summarizes.
* Commands that the book shows failing on purpose are run with capture noisily.
* Do-files for all chapters: https://nwcommands.org/book/dofiles/
* --------------------------------------------------------------------------

clear all
set more off

* ============================================================
* Is the specified process adequate?
* ============================================================
nwwebuse glasgow, nwclear
quietly nwsaom, waves(glasgow1 glasgow2 glasgow3) outdegree reciprocity ///
    transtrip seed(12345)
quietly nwsaom refit, seed(12346)
matrix b = e(b)
quietly nwsaom, waves(glasgow1 glasgow2 glasgow3) outdegree reciprocity ///
    transtrip indegpopularity outactivity cycle3 theta0(`=b[1,1]' ///
    `=b[1,2]' 0 0 `=b[1,3]' 0) fix(indegpopularity outactivity cycle3) ///
    seed(1)
display "Overall max. convergence ratio, restricted fit: " %5.3f e(tconv_max)
estat score

quietly nwsaom, waves(glasgow1 glasgow2 glasgow3) outdegree reciprocity ///
    transtrip seed(12345)
quietly nwsaom refit, seed(12346)
estat timetest, fixrates

estat importance

* ============================================================
* What does the fitted model imply?
* ============================================================
quietly nwsaom, waves(glasgow1 glasgow2) outdegree reciprocity transtrip ///
    seed(4)
estat simulate, nsim(100) seed(5)

nwsaom simulate, wave1(glasgow1) wave2(glasgow2) outdegree reciprocity ///
    transtrip theta(-2.3 2 0.5) rates(5) nsim(100) seed(7)
nwsaom simulate, wave1(glasgow1) wave2(glasgow2) outdegree reciprocity ///
    transtrip theta(-2.3 0 0.5) rates(5) nsim(100) seed(7)

capture program drop mutualties
program mutualties, rclass
    args netname
    nwtomata `netname', mat(MM)
    mata: st_numscalar("__mut", sum(MM :* MM') / 2)
    return scalar stat = scalar(__mut)
end
quietly nwsaom, waves(glasgow1 glasgow2) outdegree reciprocity transtrip ///
    seed(4)
estat mems, effect(reciprocity) macro(mutualties) nsim(100) seed(1)

* ============================================================
* Which estimator?
* ============================================================
nwsaom, waves(glasgow1 glasgow2 glasgow3) outdegree reciprocity transtrip ///
    ml seed(12345) mloptions(n3(3000))

quietly nwsaom, waves(glasgow1 glasgow2 glasgow3) outdegree reciprocity ///
    transtrip seed(12345)
quietly nwsaom refit, seed(12346)
nwsaom bayes, nmain(250) seed(1)

* ============================================================
* Pool the groups or not?
* ============================================================
nwwebuse czech, nwclear
clear
nwstack class*_w1, name(w1) group(class)
nwstack class*_w2, name(w2)
generate row = _n
bysort class (row): generate pupil = _n
merge 1:1 class pupil using "$nwwebpath/czech_pupils.dta", nogenerate
nwsaom describe, waves(w1 w2)

quietly nwsaom, waves(w1 w2) groups(class) outdegree reciprocity transtrip ///
    seed(1)
nwsaom refit, seed(2)
estimates store joint
matrix C = J(12, 3, .)
local fits ""
forvalues c = 1/12 {
    quietly nwsaom, waves(class`c'_w1 class`c'_w2) outdegree reciprocity ///
        transtrip seed(1)
    quietly nwsaom refit, maxruns(3) seed(2)
    assert e(refit_converged) == 1
    estimates store class`c'
    matrix b = e(b)
    matrix C[`c', 1] = b[1, 1], b[1, 2], b[1, 3]
    local fits `fits' class`c'
}
matrix colnames C = outdegree reciprocity transtrip
matrix list C, format(%7.3f)

nwsaom meta `fits'
quietly nwsaom meta `fits', notable
matrix MM = r(meta)
matrix SEm = MM[1..3, colnumb(MM, "iwls_se")]'
quietly estimates restore joint
matrix V = e(V)
matrix SEj = (sqrt(V[1,1]), sqrt(V[2,2]), sqrt(V[3,3]))
matrix cmp = (SEj', SEm')'
matrix rownames cmp = joint meta
matrix colnames cmp = outdegree reciprocity transtrip
matrix list cmp, format(%7.3f)
* run, not printed in the book:
* co-evolution of friendship and reading literacy (three categories)
_pctile lit1, percentiles(33.333333 66.666667)
local c1 = r(r1)
local c2 = r(r2)
forvalues w = 1/2 {
    generate byte read`w' = 1 + (lit`w' > `c1') + (lit`w' > `c2') if ///
        !missing(lit`w')
}
nwsaom, waves(w1 w2) groups(class) behavior(read1 read2) ///
    outdegree reciprocity transtrip samex(female) ///
    linear quadratic avalt behfrom(female) ///
    seed(1)
nwsaom refit, maxruns(3) k3(3000) seed(2)
* the same model without the eighth classroom, same cut points
nwwebuse czech, nwclear
clear
local w1list
local w2list
foreach c of numlist 1/7 9/12 {
    local w1list `w1list' class`c'_w1
    local w2list `w2list' class`c'_w2
}
nwstack `w1list', name(w1) group(class)
nwstack `w2list', name(w2)
generate row = _n
bysort class (row): generate pupil = _n
* nwstack numbers the groups 1 to 11: give them back the classroom numbers
replace class = class + 1 if class >= 8
merge 1:1 class pupil using "$nwwebpath/czech_pupils.dta", ///
    assert(match using) keep(match) nogenerate
sort row
forvalues w = 1/2 {
    generate byte read`w' = 1 + (lit`w' > `c1') + (lit`w' > `c2') if ///
        !missing(lit`w')
}
nwsaom, waves(w1 w2) groups(class) behavior(read1 read2) ///
    outdegree reciprocity transtrip samex(female) ///
    linear quadratic avalt behfrom(female) ///
    seed(1)
nwsaom refit, maxruns(3) k3(3000) seed(2)
