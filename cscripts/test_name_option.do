* name() names a new network, in every command that can make one from a network it is given;
* generate() is the older spelling and must give the same result.
cscript

do unw_core.do

mata:
mata set matastrict off
// everything that identifies a network: ties, node names, directedness, valued
string scalar nt_sig(string scalar net)
{
	st_local("__x", "")
	stata("quietly nwtomata " + net + ", mat(__NT)")
	stata("quietly nwname " + net)
	return(invtokens(strofreal(vec(*findexternal("__NT"))', "%18.0g")) + " | " + st_global("r(labs)") + " | " + st_global("r(directed)") + " " + st_global("r(valued)"))
}
end

capture program drop base
program base
	nwclear
	clear
	nwset, mat((0,2,3,0,0\2,0,1,0,0\1,0,0,5,0\0,0,5,0,1\4,0,0,1,0)) directed name(a) labs(u,v,w,x,y)
	nwset, mat((0,1,0,0,0\0,0,1,0,0\0,0,0,1,0\0,0,0,0,1\1,0,0,0,0)) directed name(other) labs(u,v,w,x,y)
	generate grp = cond(_n < 3, 1, _n)
end

* sig netname -> local $S
capture program drop sig
program sig
	mata: st_global("S", nt_sig("`1'"))
end

capture program drop nlist
program nlist
	quietly nwds
	global L `r(netlist)'
end

* check "command a ..." "options" : the command with <options> and name(b) equals the one with generate(b)
capture program drop same
program same
	args cmd opts
	local c = cond(`"`opts'"' == "", ",", ", `opts'")
	base
	sig a
	local a0 "$S"
	set seed 7
	quietly `cmd' `c' generate(b)
	sig b
	local g "$S"
	nlist
	local gl "$L"
	base
	set seed 7
	quietly `cmd' `c' name(b)
	sig b
	assert "$S" == `"`g'"'
	nlist
	assert "$L" == "`gl'"
	* the original is untouched
	sig a
	assert "$S" == `"`a0'"'

	* both spellings with different names are refused, and nothing changes
	base
	nlist
	local l0 "$L"
	capture `cmd' `c' name(b) generate(c)
	assert _rc == 198
	nlist
	assert "$L" == "`l0'"
	sig a
	assert "$S" == `"`a0'"'

	* an existing network is not overwritten without replace
	base
	sig other
	local o0 "$S"
	capture `cmd' `c' name(other)
	assert _rc == 483
	sig other
	assert "$S" == `"`o0'"'
	sig a
	assert "$S" == `"`a0'"'

	* with replace it is, with the same result as under a new name
	set seed 7
	quietly `cmd' `c' name(other) replace
	sig other
	assert "$S" == `"`g'"'
	sig a
	assert "$S" == `"`a0'"'
	nlist
	assert `: word count $L' == 2

	* name() of the source itself: refused without replace, the change in place with it
	base
	capture `cmd' `c' name(a)
	assert _rc == 483
	sig a
	assert "$S" == `"`a0'"'
	set seed 7
	quietly `cmd' `c' name(a) replace
	sig a
	assert "$S" == `"`g'"'
	nlist
	assert `: word count $L' == 2
	di as res "ok: `cmd' `opts'"
end

same "nwsym a" ""
same "nwsym a" "mode(min)"
same "nwsymmetrize a" "mode(max)"
same "nwtranspose a" ""
same "nwkeepnodes a" "nodes(1/3)"
same "nwdropnodes a" "nodes(4 5)"
same "nwaddnodes a" "nodenames(p, q)"
same "nwdichotomize a" "threshold(2)"
same "nwpermute a" ""
same "nwcollapse (sum) a" "by(grp)"
same "nwbackbone a" "method(global) threshold(2)"

* nwrecode takes its rules before the comma
same "nwrecode a (2=9) (5=7)" ""
* ... and the dense path (a rule that gives pairs without a tie a value)
same "nwrecode a (0=1) (nonmissing=0)" ""

* several networks at once
base
quietly nwrecode a other (1=8), name(b c)
nlist
assert "$L" == "a other b c"
capture nwrecode a other (1=8), name(b d)
assert _rc == 483
capture nwrecode a other (1=8), name(other x) replace
assert _rc == 198
base
capture nwrecode a other (1=8), name(z z)
assert _rc == 198
base
quietly nwdichotomize a other, threshold(2) name(b c)
nlist
assert "$L" == "a other b c"

* nwpath: a stub for the path networks
base
quietly nwpath a, ego(u) alter(y) generate(p)
nlist
local gl "$L"
sig p_1
local g "$S"
base
quietly nwpath a, ego(u) alter(y) name(p)
nlist
assert "$L" == "`gl'"
sig p_1
assert "$S" == `"`g'"'
capture nwpath a, ego(u) alter(y) name(p)
assert _rc != 0
quietly nwpath a, ego(u) alter(y) name(p) replace
nlist
assert "$L" == "`gl'"
capture nwpath a, ego(u) alter(y) name(p) generate(q)
assert _rc == 198

* nwpermute with neither option still stops
base
capture nwpermute a
assert _rc == 198
* neither option: the network itself is changed, as before
base
sig a
local a0 "$S"
quietly nwsym a
sig a
assert "$S" != `"`a0'"'
nlist
assert "$L" == "a other"

* ---------------------------------------------------------------------------------------------
* commands that create a network: an existing name given in name() is overwritten with replace
capture program drop creator
program creator
	args cmd
	base
	sig other
	local o0 "$S"
	set seed 11
	capture noisily `cmd' name(other) replace
	if _rc {
		di as err "replace failed: `cmd'"
		exit 9
	}
	sig other
	local over "$S"
	nlist
	assert `: word count $L' == 2
	* the result is the one the command gives under a new name
	base
	set seed 11
	quietly `cmd' name(fresh)
	sig fresh
	assert "$S" == `"`over'"'
	* without replace the command stops, and the existing network stays as it was
	base
	sig other
	local o0 "$S"
	capture `cmd' name(other)
	assert _rc == 483
	sig other
	assert "$S" == `"`o0'"'
	nlist
	assert "$L" == "a other"
	di as res "ok: `cmd'"
end

creator "nwrandom 5, prob(.5)"
creator "nwrandom 5, density(.4) undirected"
creator "nwlattice 3 3,"
creator "nwring 8, k(2)"
creator "nwsmall 8, k(2) shortcuts(2)"
creator "nwpref 8,"
creator "nwdyadprob, density(.3) mat(J(4,4,.5))"
creator "nwhomophily grp, homophily(1) density(.15) nodes(5)"
creator "nwduplicate a,"
creator "nwreach a,"
creator "nwgeodesic a,"
creator "nwshared a, undirected"
creator "nwsimmelian a,"
creator "nwbridges a,"
creator "nwsimilar a,"
creator "nwdissimilar a,"
creator "nwsimindex a,"
creator "nwlambda a, sym"

* the older spelling nwreplace still works
foreach c in "nwreach a," "nwgeodesic a," "nwshared a, undirected" "nwsimmelian a," "nwbridges a," {
	base
	quietly `c' name(other) nwreplace
}
* noreplace keeps its meaning: also the default network _geodesic stays
base
quietly nwgeodesic a
capture nwgeodesic a, noreplace
assert _rc == 483
capture nwgeodesic a, binary noreplace xvars
assert _rc == 483
quietly nwgeodesic a
quietly nwgeodesic a, replace

* an input network is never overwritten by these
foreach c in "nwreach a," "nwsimilar a," "nwdissimilar a," {
	base
	sig a
	local a0 "$S"
	capture `c' name(a) replace
	assert _rc == 483
	sig a
	assert "$S" == `"`a0'"'
}
* a call that fails its checks does not drop the network it would have replaced
base
sig other
local o0 "$S"
capture nwrandom 5, prob(7) name(other) replace
assert _rc == 198
sig other
assert "$S" == `"`o0'"'
* several networks with ntimes()
base
quietly nwrandom 5, prob(.5) name(m) ntimes(2)
quietly nwrandom 5, prob(.5) name(m) ntimes(2) replace
nlist
assert "$L" == "a other m_1 m_2"
capture nwrandom 5, prob(.5) name(m) ntimes(2) bogus
assert _rc != 0

* ---------------------------------------------------------------------------------------------
* a name the user types is never changed to another one: the command stops
capture program drop refused
program refused
	args cmd
	base
	sig other
	local o0 "$S"
	capture noisily `cmd'
	assert _rc == 483
	nlist
	assert "$L" == "a other"
	sig other
	assert "$S" == `"`o0'"'
	di as res "ok: refused `cmd'"
end
refused "nwrecode a (2=9), generate(other)"
refused "nwrecode a (0=1) (nonmissing=0), generate(other)"
refused "nwrecode a (2=9), into(other)"
refused "nwdichotomize a, threshold(2) generate(other)"
refused "nwsym a, generate(other)"
refused "nwdropnodes a, nodes(5) generate(other)"
refused "nwcollapse (sum) a, by(grp) generate(other)"
refused "nwname a, newname(other)"
capture nwrename a other
assert _rc == 110
* generate() with replace overwrites, as name() does
foreach c in "nwrecode a (2=9)," "nwdichotomize a, threshold(2)" "nwsym a," "nwdropnodes a, nodes(5)" {
	base
	quietly `c' generate(other) replace
	nlist
	assert "$L" == "a other" | "$L" == "other a"
}

* prefix(): all names are checked before any network is changed
base
quietly nwduplicate other, name(r_other)
capture nwrecode a other (1=8), prefix(r_)
assert _rc == 483
nlist
assert "$L" == "a other r_other"
capture nwdichotomize a other, threshold(2) prefix(r_)
assert _rc == 483
nlist
assert "$L" == "a other r_other"
quietly nwrecode a other (1=8), prefix(r_) replace
nlist
assert `: word count $L' == 4
quietly nwdichotomize a other, threshold(2) prefix(r_) replace
nlist
assert `: word count $L' == 4

* nwrename: a refused name leaves every network as it was, also in a list
base
capture nwrename a _all
assert _rc != 0
capture nwrename (a other) (b _nwnode)
assert _rc != 0
nlist
assert "$L" == "a other"

* nwimport: a typed name that is in use stops the command; the name taken from the file gives way to a free one
tempfile nt_pajek
base
quietly nwexport a, type(pajek) fname(`"`nt_pajek'"') replace
capture nwimport `"`nt_pajek'.net"', type(pajek) name(other) nwappend
assert _rc == 483
nlist
assert "$L" == "a other"
quietly nwimport `"`nt_pajek'.net"', type(pajek) nwappend
quietly nwimport `"`nt_pajek'.net"', type(pajek) nwappend
nlist
assert `: word count $L' == 4

* names can be swapped
base
sig a
local a0 "$S"
sig other
local o0 "$S"
nwrename (a other) (other a)
sig a
assert "$S" == `"`o0'"'
sig other
assert "$S" == `"`a0'"'

* a default name (none typed) still gives way to a free one
base
quietly nwsimilar a
quietly nwsimilar a
nlist
assert "$L" == "a other _similar _similar_1"

* nwqap predict() and predict after nwqap
base
set seed 3
capture noisily nwqap a other, permutations(5) predict(other)
assert _rc == 483
quietly nwqap a other, permutations(5) predict(fit)
quietly nwqap a other, permutations(5) predict(fit) replace
capture predict other
assert _rc == 483
quietly predict other, replace
nlist
assert `: word count $L' == 3
capture nwqap a other, permutations(5) predict(a) replace
assert _rc == 483

* ---------------------------------------------------------------------------------------------
* ntimes(): many networks, numbered. With the default name the next free numbers are taken, so the same line works
* again; with a typed name all names are checked before the first network is made.
capture program drop many
program many
	args cmd default
	base
	quietly `cmd' ntimes(3)
	assert "`r(netlist)'" == "`default'_1 `default'_2 `default'_3"
	quietly `cmd' ntimes(3)
	assert "`r(netlist)'" == "`default'_4 `default'_5 `default'_6"
	nlist
	assert `: word count $L' == 8
	* one number in use: it is left out, and nothing is overwritten
	base
	quietly nwduplicate other, name(`default'_2)
	sig `default'_2
	local o0 "$S"
	quietly `cmd' ntimes(3)
	assert "`r(netlist)'" == "`default'_1 `default'_3 `default'_4"
	sig `default'_2
	assert "$S" == `"`o0'"'
	* a typed name: stops before anything is made; replace overwrites
	base
	quietly nwduplicate other, name(m_2)
	capture `cmd' name(m) ntimes(3)
	assert _rc == 483
	nlist
	assert "$L" == "a other m_2"
	quietly `cmd' name(m) ntimes(3) replace
	assert "`r(netlist)'" == "m_1 m_2 m_3"
	nlist
	assert `: word count $L' == 5
	quietly `cmd' name(m) ntimes(3) replace
	assert "`r(netlist)'" == "m_1 m_2 m_3"
	di as res "ok: ntimes `default'"
end
many "nwrandom 5, prob(.5)" random
many "nwlattice 3 3," lattice
many "nwring 8, k(2)" ring
many "nwsmall 8, k(2) shortcuts(2)" small
many "nwpref 8," pref
many "nwdyadprob, density(.3) mat(J(4,4,.5))" dyadprob
many "nwhomophily grp, homophily(1) density(.15) nodes(5)" homophily
* a single network under the default name before, as well
base
quietly nwrandom 5, prob(.5)
quietly nwrandom 5, prob(.5) ntimes(2)
assert "`r(netlist)'" == "random_1 random_2"
quietly nwrandom 10, prob(.1) ntimes(20)
assert `: word count `r(netlist)'' == 20

* ---------------------------------------------------------------------------------------------
* nothing that exists is overwritten without replace, and the commands treat default names alike

* replace alone: the change in place that these commands make anyway
foreach cmd in "nwrecode a (1=2)," "nwdichotomize a, threshold(2)" "nwkeepnodes a, nodes(1/4)" "nwdropnodes a, nodes(5)" "nwaddnodes a, nodenames(z)" "nwcollapse (sum) a, by(grp)" {
	base
	quietly `cmd'
	sig a
	local ref "$S"
	nlist
	local refl "$L"
	base
	quietly `cmd' replace
	sig a
	assert "$S" == `"`ref'"'
	nlist
	assert "$L" == "`refl'"
}
di as res "ok: replace alone"

* a taken default name: the next free one, and the earlier result stays; replace overwrites the default name
foreach pair in "nwreach:_reach" "nwshared:_shared" "nwsimmelian:_simmelian" "nwbridges:_bridges" "nwbackbone:backbone" {
	gettoken cmd def : pair, parse(":")
	local def = substr("`def'", 2, .)
	local opts ""
	if "`cmd'" == "nwshared" local opts ", undirected"
	if "`cmd'" == "nwbackbone" local opts ", method(global) threshold(2)"
	local sep = cond("`opts'" == "", ",", "")
	base
	quietly nwduplicate other, name(`def')
	sig `def'
	local mine "$S"
	quietly `cmd' a `opts'
	nlist
	assert "$L" == "a other `def' `def'_1"
	sig `def'
	assert "$S" == `"`mine'"'
	quietly `cmd' a `opts' `sep' replace
	nlist
	assert "$L" == "a other `def'_1 `def'"
	sig `def'
	assert "$S" != `"`mine'"'
	di as res "ok: default name `cmd'"
}

* nwbalance: a variable named in generate() is only overwritten with replace; the default names are results
base
generate str4 mine = "mine"
capture nwbalance a, generate(mine r2 r3)
assert _rc == 110
assert mine == "mine"
capture confirm variable r2
assert _rc
quietly nwbalance a, generate(mine r2 r3) replace
confirm numeric variable mine
quietly nwbalance a
quietly nwbalance other
di as res "ok: nwbalance"

* nwcorrelate, keepexpand: a network of the generated name stays unless replace is given
base
quietly nwduplicate other, name(same_grp)
sig same_grp
local mine "$S"
quietly nwcorrelate a, attribute(grp) keepexpand
sig same_grp
assert "$S" == `"`mine'"'
confirm name same_grp_1
nlist
assert "$L" == "a other same_grp same_grp_1"
quietly nwcorrelate a, attribute(grp) keepexpand replace
sig same_grp
assert "$S" != `"`mine'"'
di as res "ok: nwcorrelate keepexpand"

* nwneighbor: name() and replace; subnet() and subreplace as before
base
quietly nwneighbor a, ego(u) name(nb)
sig nb
local ref "$S"
base
quietly nwneighbor a, ego(u) subnet(nb)
sig nb
assert "$S" == `"`ref'"'
capture nwneighbor a, ego(u) name(other)
assert _rc == 483
capture nwneighbor a, ego(u) name(nb2) subnet(nb3)
assert _rc == 198
sig other
local o "$S"
quietly nwneighbor a, ego(u) name(other) replace
sig other
assert "$S" != `"`o'"'
quietly nwneighbor a, ego(u) subnet(other) subreplace
di as res "ok: nwneighbor name()"

* nw2clustering, generate(): any number of observations in the data
foreach nobs in 3 7 12 {
	nwclear
	clear
	nwset, mat((1,1,0\0,1,1\1,0,1\0,0,1)) name(two) bipartite
	clear
	set obs `nobs'
	quietly nw2clustering two, generate(cc)
	assert _N >= 7
	quietly summarize cc
	assert r(N) == 3
}
di as res "ok: nw2clustering observations"

* nwhomophily with weights so unequal that a draw of all ties at once does not exist
foreach spec in "5 .3" "30 .5" {
	gettoken n d : spec
	nwclear
	clear
	set obs `n'
	generate grp = _n <= 2
	set seed 1
	quietly nwhomophily grp, homophily(6) density(`d') name(h)
	quietly nwsummarize h
	assert reldif(r(density), floor(`n' * (`n' - 1) * `d' + 1e-9) / (`n' * (`n' - 1))) < .06
	set seed 1
	quietly nwhomophily grp, homophily(6) density(`d') name(h2) undirected
}
di as res "ok: nwhomophily unequal weights"

* ---------------------------------------------------------------------------------------------
* the name of a result is never read as an abbreviation: a network whose name merely begins with it stays
foreach cmd in "nwbridges a, name(friends)" "nwbridges a, name(friends) replace" "nwreach a, name(friends)" "nwreach a, name(friends) replace" "nwgeodesic a, name(friends)" "nwsimmelian a, name(friends) replace" "nwgenerate friends = a" "nwgenerate friends = a, replace" "nwduplicate a, name(friends) replace" "nwrandom 5, prob(.5) name(friends) replace" "nwtranspose a, name(friends)" "nwpermute a, name(friends)" "nwsym a, name(friends)" "nwrecode a (2=9), name(friends)" "nwstack a other, name(friends)" "nwsimilar a, name(friends) replace" "nwlattice 2 2, name(friends) replace" "nwcorrelate a, context(both) name(friends)" "nwbackbone a, method(global) threshold(2) name(friends) replace" "nwneighbor a, ego(u) name(friends)" "nwqap a other, permutations(3) predict(friends) replace" {
	base
	quietly nwduplicate other, name(friends2014)
	sig friends2014
	local mine "$S"
	capture noisily `cmd'
	if _rc {
		di as err "failed: `cmd'"
		exit 9
	}
	_nwexists friends
	assert `__nwexists'
	_nwexists friends2014
	assert `__nwexists'
	sig friends2014
	assert "$S" == `"`mine'"'
}
di as res "ok: result names are not abbreviations"

* the same for default names: a second result of the same command stays when the first name is written again
base
quietly nwduplicate other, name(_reach)
quietly nwreach a
quietly nwreach a, replace
_nwexists _reach_1
assert `__nwexists'
base
quietly nwduplicate other, name(random_1)
quietly nwrandom 4, prob(.5) name(random) replace
_nwexists random_1
assert `__nwexists'
* nwburt keeps a network of the user that has the name of one of its dyad networks
base
quietly nwduplicate other, name(dyadconstraint)
sig dyadconstraint
local mine "$S"
quietly nwburt a, dyadconstraint binary
sig dyadconstraint
assert "$S" == `"`mine'"'
_nwexists dyadconstraint_1
assert `__nwexists'
* a reference to a network that the user types may still be abbreviated
base
quietly nwduplicate other, name(friends2014)
quietly nwsummarize friends
assert "`r(name)'" == "friends2014"
di as res "ok: default names and abbreviations"

* ---------------------------------------------------------------------------------------------
* The rule, for every command of the package: generate() names new Stata variables; a command whose generate()
* names a new network also takes name(). A new command with generate() has to be put in one of the two lists.
local netcmds "nwaddnodes nwbackbone nwcollapse nwdichotomize nwdropnodes nwkeepnodes nwpath nwpermute nwrecode nwsym nwtranspose"
local varcmds "nwmultiplex nwtpath nw2clustering nw2degree nw2motifs nwbalance nwbetween nwbrokerage nwca nwcentral nwclique nwcloseness nwclustering nwcohesion nwcommunity nwcomponents nwconcor nwcontext nwcoreperiphery _nwdatasync nwdegree nwdiffuse nwegocomp nwegoplot nwegorecip nwegosim nwegotie nwevcent nwexport nwfactions nwgeodesic _nwgsample _nwkclique nwhierarchy nwhits nwinduced nwkatz nwkcensus nwkcomponents nwkcore nwkplex nwload nwmatching nwmaxflow nwmds nwmixing nwmotifs _nwnameopt nwnclan nwnclique nwneighbor nwpagerank nwplot nwpncent nwprestige nwrandom nwrandomwalk nwreach nwregular nwspectral _nwtabplot nwtostata nwturnover"

mata:
// 1 if a -syntax- statement of the file declares an option generate() (any abbreviation), 2 if it also declares name()
real scalar nt_genopt(string scalar fn, real scalar wantname)
{
	string colvector L
	string scalar st
	real scalar i, gen, nam
	L = cat(fn)
	gen = nam = 0
	for (i = 1; i <= rows(L); i++) {
		st = L[i]
		while (strpos(st, "///") & i < rows(L)) st = substr(st, 1, strpos(st, "///") - 1) + " " + L[++i]
		st = strlower(strtrim(subinstr(st, char(9), " ")))
		if (!regexm(st, "^syntax[ ,\[]")) continue
		if (regexm(st, "[ ,\[]gen(e|er|era|erat|erate)?\(")) gen = 1
		if (regexm(st, "[ ,\[]name\(")) nam = 1
	}
	return(wantname ? nam : gen)
}
end

quietly findfile nwsym.ado
local core = substr(`"`r(fn)'"', 1, strlen(`"`r(fn)'"') - strlen("nwsym.ado"))
local files : dir `"`core'"' files "*.ado"
local bad 0
foreach f of local files {
	local c = substr("`f'", 1, strlen("`f'") - 4)
	mata: st_local("has", strofreal(nt_genopt(st_local("core") + st_local("f"), 0)))
	if !`has' continue
	local isnet : list c in netcmds
	local isvar : list c in varcmds
	if !`isnet' & !`isvar' {
		di as err "`c' takes generate(): say in test_name_option.do whether it names variables or a network"
		local ++bad
	}
}
foreach c of local netcmds {
	// nwkeepnodes passes name() on to nwdropnodes
	mata: st_local("has", strofreal(nt_genopt(st_local("core") + st_local("c") + ".ado", 1)))
	if !`has' {
		di as err "`c' makes a network with generate() and does not take name()"
		local ++bad
	}
}
assert `bad' == 0

* no command clears the name of a result with -capture nwdrop-: it would drop a network that the name abbreviates
local bad 0
foreach f of local files {
	if inlist("`f'", "_nwdropexact.ado", "nwplot.ado", "nwset.ado", "nw2set.ado") continue
	mata: st_local("hit", strofreal(any(regexm(cat(st_local("core") + st_local("f")), "^[^*/]*(cap|capture) +(qui[a-z]* +)?nwdrop +[^_ ]"))))
	if "`f'" != "nwgenerate.ado" & `hit' {
		di as err "`f' uses capture nwdrop: use _nwdropexact"
		local ++bad
	}
}
assert `bad' == 0

di as res "test_name_option: all checks passed"
