* Builds data/czech.nwdta and data/czech_pupils.dta from the files of
*   Lintner, T. et al. (2023). Relational and interactional dynamic network data from Czech lower-secondary school
*   students. Mendeley Data, version 2, doi:10.17632/9c3dth6cwp.2, licence CC BY 4.0.
* Download "relational data.xlsx" and "student attributes.xlsx" from https://data.mendeley.com/datasets/9c3dth6cwp/2
* into a folder and run, from the repository root with Stata 17 and this copy of nwcommands first on the adopath:
*   do tools/build_czech.do "path/to/that/folder"
* Changes made to the source (also in NOTICE.md):
*   - the friendship matrices of the 12 classes at the start and the end of the school year are the directed networks
*     class1_w1, class1_w2, ..., class12_w2 of one file; NA stays a missing tie value; the diagonal is 0;
*   - a node is named s + the source's student ID (s0101), so that names differ between the classes;
*   - of the student attributes: gender as female (0/1), classroom_type as experimental (0/1), ESeC with value
*     labels, HISEI, seconds of whole-classroom talk, the literacy scores and the two motivation scores; variables
*     class, pupil (number within the class, in the order of the ID) and nact (log of the class size) are added;
*   - the interaction events of the source are not included.
version 17
args src
if `"`src'"' == "" {
    display as error "give the folder with the two source files: do tools/build_czech.do folder"
    exit 198
}
clear all
nwclear

* ---- pupils ----
import excel using `"`src'/student attributes.xlsx"', cellrange(A2) firstrow allstring clear
drop if studentID == ""
isid studentID
generate class = real(classroomID)
generate _nwnode = "s" + studentID
assert inlist(gender, "female", "male")
generate byte female = gender == "female"
assert inlist(classroom_type, "experimental", "control")
generate byte experimental = classroom_type == "experimental"
generate byte esec = cond(ESeC == "salariat", 1, cond(ESeC == "intermediate", 2, cond(ESeC == "working_class", 3, .)))
assert !missing(esec) | inlist(ESeC, "", "NA")
local from HISEI whole_classroom_talk_start whole_classroom_talk_end literacy_start literacy_end need_of_success avoidance_of_failure
local to   hisei talk1 talk2 lit1 lit2 need_success avoid_failure
forvalues i = 1/7 {
    local a : word `i' of `from'
    local b : word `i' of `to'
    generate double `b' = real(`a')
    assert !missing(`b') | inlist(`a', "", "NA")
}
bysort class (studentID): generate int pupil = _n
by class: generate double nact = ln(_N)
rename studentID studentid
keep _nwnode class pupil studentid female experimental esec hisei talk1 talk2 lit1 lit2 need_success avoid_failure nact
order _nwnode class pupil studentid female experimental esec hisei talk1 talk2 lit1 lit2 need_success avoid_failure nact
label define female 0 "male" 1 "female"
label define yesno 0 "control" 1 "experimental"
label define esec 1 "salariat" 2 "intermediate" 3 "working class"
label values female female
label values experimental yesno
label values esec esec
label variable class "classroom (1-12)"
label variable pupil "pupil's number within the classroom"
label variable studentid "student ID of the source"
label variable female "gender: female"
label variable experimental "classroom of the intervention group"
label variable esec "parents' occupational class (ESeC)"
label variable hisei "parents' occupational status (HISEI)"
label variable talk1 "whole-classroom talk, start of year (seconds per lesson)"
label variable talk2 "whole-classroom talk, end of year (seconds per lesson)"
label variable lit1 "reading literacy score, start of year"
label variable lit2 "reading literacy score, end of year"
label variable need_success "need of success (1-5), start of year"
label variable avoid_failure "avoidance of failure (1-5), start of year"
label variable nact "log of the number of pupils in the classroom"
label data "Czech Grade 6 classes, 2021/22 (Lintner et al. 2023), CC BY 4.0"
sort class pupil
compress
save "data/czech_pupils.dta", replace

* ---- networks ----
mata:
void _czech_net()
{
    string matrix S
    string colvector ids
    real matrix A
    real scalar n, i, j
    S = st_sdata(., .)
    // the matrix is square; some sheets have empty rows below it
    n = cols(S) - 1
    if (rows(S) > n + 1) if (any(S[|n + 2, 1 \ rows(S), n + 1|] :!= "")) _error("text below the matrix")
    ids = S[|2, 1 \ n + 1, 1|]
    if (any(S[|1, 2 \ 1, n + 1|]' :!= ids)) _error("rows and columns are not the same pupils")
    A = J(n, n, .)
    for (i = 1; i <= n; i++) for (j = 1; j <= n; j++) {
        if (S[i + 1, j + 1] == "0") A[i, j] = 0
        else if (S[i + 1, j + 1] == "1") A[i, j] = 1
        else if (!anyof(("", "NA"), S[i + 1, j + 1])) _error("unexpected cell: " + S[i + 1, j + 1])
    }
    _diag(A, 0)
    st_matrix("CZ", A)
    external string rowvector cz_names
    cz_names = ("s" :+ ids)'
}
end

forvalues c = 1/12 {
    local cc = string(`c', "%02.0f")
    local w = 0
    foreach when in start end {
        local ++w
        import excel using `"`src'/relational data.xlsx"', sheet("`cc'`when'") allstring clear
        mata: _czech_net()
        clear
        mata: A = st_matrix("CZ")
            quietly nwset, mat(A) nodenames(cz_names) directed name(class`c'_w`w') nooutput
    }
}

clear
nwsave "data/czech", replace

* checks against the counts of the source files
nwuse "data/czech.nwdta", nwclear
local ties1 = 0
local ties2 = 0
local miss1 = 0
local miss2 = 0
forvalues c = 1/12 {
    forvalues w = 1/2 {
        nwtomata class`c'_w`w', mat(M)
        mata: _diag(M, 0); st_numscalar("t", sum(M :== 1)); st_numscalar("m", sum(M :>= .))
        local ties`w' = `ties`w'' + scalar(t)
        local miss`w' = `miss`w'' + scalar(m)
    }
}
display "ties: " `ties1' " and " `ties2' "; missing pairs: " `miss1' " and " `miss2'
assert `ties1' == 1940 & `ties2' == 2189 & `miss1' == 556 & `miss2' == 454
use "data/czech_pupils.dta", clear
assert _N == 276
quietly count if female
assert r(N) == 134
display "czech build: ok"
