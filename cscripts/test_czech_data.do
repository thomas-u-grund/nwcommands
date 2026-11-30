cscript

* Example data set czech (12 Czech classrooms, two waves; Lintner et al. 2023, CC BY 4.0) with czech_pupils, and
* nwstack on it. Loaded from the local data folder with nwuse, which is the code path of nwwebuse. The counts are
* those of the source files. Run from the repository root.

do unw_core.do

nwuse data/czech, nwclear
local sizes 24 26 23 24 26 22 22 22 20 22 23 22
local ties1 = 0
local ties2 = 0
local miss1 = 0
local miss2 = 0
forvalues k = 1/12 {
    local n : word `k' of `sizes'
    forvalues w = 1/2 {
        nwsummarize class`k'_w`w'
        assert r(nodes) == `n'
        assert "`r(directed)'" == "true"
        assert "`r(mode2)'" == "false"
        nwtomata class`k'_w`w', mat(M)
        mata: _diag(M, 0); st_numscalar("t", sum(M :== 1)); st_numscalar("m", sum(M :>= .))
        local ties`w' = `ties`w'' + scalar(t)
        local miss`w' = `miss`w'' + scalar(m)
    }
}
assert `ties1' == 1940 & `ties2' == 2189
assert `miss1' == 556 & `miss2' == 454

* node names are unique over the classrooms and follow the pupils' numbers
nwload class2_w1, labelonly
quietly merge 1:1 _nwnode using data/czech_pupils, keep(master match) nogenerate
assert _N == 276
isid _nwnode

* stacking keeps the order of the classrooms; the missing pairs stay missing
clear
nwstack class*_w1, name(w1) group(class)
assert r(k) == 12
assert r(N) == 276
nwstack class*_w2, name(w2)
bysort class: generate pupil = _n
merge 1:1 class pupil using data/czech_pupils, assert(match) nogenerate
assert _N == 276
assert studentid == string(class, "%02.0f") + string(pupil, "%02.0f")
quietly count if female
assert r(N) == 134
quietly count if missing(lit1)
assert r(N) == 55
quietly count if missing(lit2)
assert r(N) == 39
quietly count if missing(hisei)
assert r(N) == 31
nwtomata w1, mat(W)
mata: _diag(W, 0); st_numscalar("t", sum(W :== 1)); st_numscalar("m", sum(W :>= .))
assert scalar(t) == 1940 & scalar(m) == 556

display "test_czech_data passed"
