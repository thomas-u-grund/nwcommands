cscript

* nwfromego: one network of egocentric survey data (ego, alter and alter-alter tables) in the style of the R package egor.
* The reference numbers (ego density, size, composition, E-I index, diversity, entropy, Burt constraint of each ego) were
* written by cscripts/ref/egor_survey.R with egor; the data of the two sets (egor32 and a small set with the awkward
* cases) are the csv files of cscripts/ref/egor. Run from the package directory.

clear mata
set more off
nwclear

local ref "cscripts/ref/egor"

* ---------------------------------------------------------------------------------------------------------------
* 1  numbers of egor, on the ego nodes of the union network
* ---------------------------------------------------------------------------------------------------------------
foreach tag in egor32 hand {
	tempfile fal faa feg frf
	import delimited using "`ref'/`tag'_alters.csv", clear varnames(1) stringcols(_all) case(preserve)
	foreach v of varlist _all {
		capture destring `v', replace
	}
	save `fal'
	import delimited using "`ref'/`tag'_aaties.csv", clear varnames(1) asdouble
	save `faa'
	import delimited using "`ref'/`tag'_egos.csv", clear varnames(1) stringcols(_all) case(preserve)
	foreach v of varlist _all {
		capture destring `v', replace
	}
	save `feg'
	import delimited using "`ref'/`tag'_ref.csv", clear varnames(1) asdouble
	save `frf'
	local nrefegos = _N

	use `fal', clear
	local nal = _N
	nwfromego egoid alterid, aaties(`faa') aafrom(src) aato(tgt) egos(`feg') includeego nwclear
	assert r(egos) == `nrefegos'
	assert r(alters) == `nal'
	assert r(nodes) == `nal' + `nrefegos'
	local naa = r(aaties)
	quietly count if _isego == 1
	assert r(N) == `nrefegos'

	* alter count and density of the alters (nwego), composition by sex and country (nwegocomp), E-I (nwegosim), constraint
	quietly nwego, sizevar(sz) densvar(dn) silent
	quietly nwegocomp, attribute(sex) generate(cs) type(categorical) replace
	quietly nwegocomp, attribute(country) generate(cc) type(categorical) replace
	quietly nwegosim, attribute(sex) generate(si) type(categorical) replace
	quietly nwburt, silent

	keep if _isego == 1
	merge 1:1 egoid using `frf', assert(match) nogenerate

	* number of alters and density
	assert sz == nalters
	* nwego and nwburt store single-precision variables
	assert (abs(dn - density) < 1e-6) | (missing(dn) & missing(density))
	* composition: the counts of the categories of egor; the categories the data have are in the order of their names
	foreach pair in "sex m 1" "sex w 2" {
		tokenize `pair'
		capture confirm variable n_`1'_`2'
		if !_rc {
			quietly replace n_`1'_`2' = 0 if missing(n_`1'_`2')
			assert abs(cs_f`3' - n_`1'_`2') < 1e-10
		}
	}
	quietly ds n_country_*
	local k 0
	foreach v of varlist n_country_* {
		if lower("`v'") == "n_country_na" continue
		local ++k
		quietly replace `v' = 0 if missing(`v')
		assert abs(cc_f`k' - `v') < 1e-10
	}
	local K = `k'
	* shares, Blau index, IQV from the counts of egor
	tempvar tot sq
	quietly gen double `tot' = 0
	quietly gen double `sq' = 0
	forvalues j = 1/`K' {
		quietly replace `tot' = `tot' + cc_f`j'
	}
	forvalues j = 1/`K' {
		quietly replace `sq' = `sq' + (cc_f`j' / `tot')^2 if `tot' > 0
		assert abs(cc_p`j' - cc_f`j' / `tot') < 1e-10 if `tot' > 0
		assert missing(cc_p`j') if `tot' == 0
	}
	assert abs(cc_blau - (1 - `sq')) < 1e-10 if `tot' > 0
	assert abs(cc_iqv - (1 - `sq') / (1 - 1/`K')) < 1e-10 if `tot' > 0 & `K' > 1
	* diversity (number of categories present) and entropy in bits, as alts_diversity_count and alts_diversity_entropy
	quietly gen double dv = 0
	quietly gen double et = 0
	forvalues j = 1/`K' {
		quietly replace dv = dv + (cc_f`j' > 0)
		quietly replace et = et - (cc_f`j' / `tot') * ln(cc_f`j' / `tot') / ln(2) if cc_f`j' > 0
	}
	assert abs(dv - div_country) < 1e-10
	assert abs(et - ent_country) < 1e-10
	* E-I index, comp_ei
	assert (abs(si_ei - ei_sex) < 1e-10) | (missing(si_ei) & missing(ei_sex))
	* Burt's constraint of the ego
	* (an ego without alters: nwburt gives 0 and igraph, hence egor, gives a missing value)
	assert (abs(_constraint - constraint) < 1e-6) | (missing(_constraint) & missing(constraint)) | sz == 0
	di as res "ok: `tag' agrees with egor (`nrefegos' egos, `nal' alters, `naa' alter-alter ties)"
}

* ---------------------------------------------------------------------------------------------------------------
* 2  structure of the network, small data made here
* ---------------------------------------------------------------------------------------------------------------
tempfile al aa eg
clear
input egoid alterid str6 job byte grp
1 1 "a" 1
1 2 "b" 1
1 3 "a" 2
2 1 "b" 2
2 2 "b" 1
3 1 "a" 1
end
gen age = 20 + _n
save `al'
clear
input egoid a1 a2 double w
1 1 2 0.5
1 2 3 2
1 3 2 9
1 2 2 1
2 1 2 4
end
save `aa'
clear
input egoid sex
1 1
2 0
3 1
4 0
end
save `eg'

* ego nodes: nodes, ties and the node variables
use `al', clear
nwfromego egoid alterid, aaties(`aa') aafrom(a1) aato(a2) egos(`eg') includeego nwclear
assert r(nodes) == 10 & r(egos) == 4 & r(alters) == 6
* the pair 2-3 of ego 1 is given twice (in both directions) and counts once; the tie 2-2 is a loop and is left out
assert r(aaties) == 3
assert "`r(network)'" == "egonet"
quietly nwset
assert "`r(networks)'" == "1"
assert _N == 10
assert _isego[1] == 1 & _isego[2] == 0 & _isego[5] == 1
assert egoid[1] == 1 & egoid[5] == 2 & egoid[8] == 3 & egoid[10] == 4
assert alterid[2] == 1 & missing(alterid[1])
assert sex[1] == 1 & sex[5] == 0 & missing(sex[2])
assert job[2] == "a" & job[3] == "b" & age[2] == 21
quietly nwsummarize
assert r(nodes) == 10
assert r(edges) == 9
quietly nwtomata, mat(M1)
mata: assert(M1 == M1')
mata: assert(M1[1,2] == 1 & M1[1,3] == 1 & M1[1,4] == 1 & M1[1,5] == 0)
mata: assert(M1[2,3] == 1 & M1[3,4] == 1 & M1[2,4] == 0)
mata: assert(M1[6,7] == 1 & M1[5,6] == 1 & M1[8,9] == 1 & sum(M1[10,.]) == 0)
mata: assert(sum(M1) == 18)
* the names of the nodes

* valued alter-alter ties, the value of the ego-alter tie, directed
use `al', clear
nwfromego egoid alterid, aaties(`aa') aafrom(a1) aato(a2) aavalue(w) egos(`eg') includeego egotie(3) directed nwclear name(vd)
assert "`r(network)'" == "vd"
quietly nwtomata vd, mat(M2)
* last row kept for a pair given twice: 2->3 (2), 3->2 (9) are different directed ties
mata: assert(M2[1,2] == 3 & M2[2,1] == 0)
mata: assert(M2[2,3] == 0.5 & M2[3,4] == 2 & M2[4,3] == 9 & M2[6,7] == 4 & M2[7,6] == 0)

* no ego nodes: alters only
use `al', clear
nwfromego egoid alterid, aaties(`aa') aafrom(a1) aato(a2) nwclear name(alt)
assert r(nodes) == 6 & r(egos) == 3
assert !missing(grp) & _N == 6
capture confirm variable _isego
assert _rc != 0
quietly nwsummarize alt
assert r(nodes) == 6 & r(edges) == 3

* no alter-alter ties at all: the egos with their alters only
use `al', clear
nwfromego egoid alterid, includeego nwclear name(star)
assert r(nodes) == 9 & r(aaties) == 0
quietly nwego star, sizevar(s) densvar(d) silent
assert s[1] == 3 & s[5] == 2 & s[8] == 1
assert d[1] == 0 & d[5] == 0 & missing(d[8])

* an ego without alters keeps its node; the ego data can come from a frame
use `al', clear
frame copy default fr_al, replace
frame create fr_eg
frame fr_eg: use `eg'
frame create fr_aa
frame fr_aa: use `aa'
nwfromego egoid alterid, aaties(fr_aa) aafrom(a1) aato(a2) egos(fr_eg) includeego nwclear
assert r(nodes) == 10 & r(aaties) == 3
quietly count if _isego == 1 & egoid == 4
assert r(N) == 1
frame drop fr_eg
frame drop fr_aa
frame drop fr_al

* string ids
clear
input str3 pid str3 aid
"p1" "x"
"p1" "y"
"p2" "x"
end
save `al', replace
clear
input str3 pid str3 f str3 t
"p1" "x" "y"
end
save `aa', replace
use `al', clear
nwfromego pid aid, aaties(`aa') aafrom(f) aato(t) includeego nwclear
assert r(nodes) == 5 & r(aaties) == 1
quietly nwego, sizevar(s) densvar(d) silent
assert s[1] == 2 & d[1] == 1

* the existing networks need nwclear
nwset, mat((0,1\1,0)) name(other)
clear
input egoid alterid
1 1
1 2
end
capture nwfromego egoid alterid, includeego
assert _rc == 999
nwfromego egoid alterid, includeego nwclear
assert r(nodes) == 3

* the example of the help file
clear
input egoid alterid str6 job
  1 1 "nurse"
  1 2 "nurse"
  1 3 "driver"
  2 1 "driver"
  2 2 "nurse"
end
capture frame drop aa
capture frame drop egos
frame create aa
frame aa: input egoid a b
  1 1 2
  1 2 3
  2 1 2
end
frame create egos
frame egos: input egoid sex
  1 1
  2 0
end
nwfromego egoid alterid, aaties(aa) aafrom(a) aato(b) egos(egos) includeego nwclear
nwego, sizevar(size) densvar(dens) silent
nwegocomp, attribute(job) generate(jc) type(categorical)
assert size[1] == 3 & size[5] == 2 & abs(dens[1] - 2/3) < 1e-6 & dens[5] == 1
assert jc_f1[1] == 1 & jc_f2[1] == 2 & jc_f1[5] == 1 & jc_f2[5] == 1
list egoid size dens jc_f1 jc_f2 if _isego == 1
frame drop aa
frame drop egos

* a file with a blank in its name, given with and without the extension
clear
input egoid alterid
1 1
1 2
end
tempfile base
local dir = substr("`base'", 1, strrpos("`base'", "/"))
preserve
clear
input egoid a b
1 1 2
end
save "`dir'my aa.dta", replace
restore
nwfromego egoid alterid, aaties("`dir'my aa.dta") aafrom(a) aato(b) nwclear
assert r(aaties) == 1
nwfromego egoid alterid, aaties("`dir'my aa") aafrom(a) aato(b) nwclear
assert r(aaties) == 1
erase "`dir'my aa.dta"

* ---------------------------------------------------------------------------------------------------------------
* 3  errors
* ---------------------------------------------------------------------------------------------------------------
use `al', clear
capture nwfromego pid aid, aaties(`aa') aafrom(f) nwclear
assert _rc == 198
capture nwfromego pid aid, aafrom(f) nwclear
assert _rc == 198
capture nwfromego pid aid, aaties(`aa') aafrom(f) aato(f) nwclear
assert _rc == 198
capture nwfromego pid aid, egos(`aa') nwclear
assert _rc == 198
capture nwfromego pid aid, egotie(2) nwclear
assert _rc == 198
capture nwfromego pid nosuch, nwclear
assert _rc == 111
* an alter id twice within an ego
clear
input egoid alterid
1 1
1 1
end
capture nwfromego egoid alterid, nwclear
assert _rc == 459
* after an error the data in memory are as they were
use `al', clear
local n0 = _N
capture nwfromego pid aid, aaties(`aa') aafrom(f) aato(nosuch) nwclear
assert _rc == 111 & _N == `n0'
confirm variable pid aid
* missing id
clear
input egoid alterid
1 .
end
capture nwfromego egoid alterid, nwclear
assert _rc == 459
* an alter-alter tie that names an unknown alter
clear
input egoid alterid
1 1
1 2
end
save `al', replace
clear
input egoid a1 a2
1 1 7
end
save `aa', replace
use `al', clear
capture nwfromego egoid alterid, aaties(`aa') aafrom(a1) aato(a2) nwclear
assert _rc == 459
* an ego of the alter data that is not in the ego data
clear
input egoid sex
2 1
end
save `eg', replace
use `al', clear
capture nwfromego egoid alterid, egos(`eg') includeego nwclear
assert _rc == 459
* a source that is neither a frame nor a file
capture nwfromego egoid alterid, egos(nosuchsource) includeego nwclear
assert _rc == 601
* ids of different types
clear
input str3 egoid sex
"1" 1
end
save `eg', replace
use `al', clear
capture nwfromego egoid alterid, egos(`eg') includeego nwclear
assert _rc == 109
* a variable of the ego data that has the type of another variable of the alters
clear
input egoid str3 alterid
1 "a"
end
save `eg', replace
use `al', clear
capture nwfromego egoid alterid, egos(`eg') includeego nwclear
assert _rc == 110

di as res "test_ego_survey: all passed"
