*! test_loader_options: nwclear and nwappend of nwuse, nwwebuse, nwimport and nwnetworkdata (3.40.1)
*! Run from the repository root. The networkdata part needs a connection (or the cache) and is skipped without it.
clear all
set varabbrev off
local root "`c(pwd)'"
adopath ++ "`root'"
quietly do unw_core.do
global nwwebpath "`root'/data"

capture program drop _setup
program _setup
	// glasgow (50 nodes) with a variable of the user
	quietly nwclear
	clear
	quietly nwwebuse glasgow, nwclear
	quietly generate long myvar = _n if _nwnode != ""
end

capture program drop _kept
program _kept
	// the user's variable and networks are all there
	quietly count if !missing(myvar)
	assert r(N) == 50
	quietly summarize myvar
	assert r(sum) == 1275
	capture nwname glasgow1
	assert _rc == 0
end

capture program drop _unchanged
program _unchanged
	_kept
	assert _N == 50
	quietly nwds
	local n : word count `r(netlist)'
	assert `n' == 3
end

* files for nwimport
tempfile pj gml csv mat dl
quietly {
	nwclear
	clear
	nwwebuse florentine, nwclear
	nwexport flomarriage, type(pajek) fname("`pj'.net") replace
	nwexport flomarriage, type(gml) fname("`gml'.gml") replace
}
quietly {
	clear
	input str8 ego str8 alter
	"aa" "bb"
	"bb" "cc"
	end
	export delimited using "`csv'.csv", replace
	clear
	set obs 3
	generate a = _n == 2
	generate b = _n == 3
	generate c = _n == 1
	export delimited using "`mat'.csv", replace
}

* ---- 1. every loader: refused without an option when networks are in memory; data unchanged ----
foreach cmd in `"nwuse `root'/data/florentine"' `"nwwebuse florentine"' ///
	`"nwimport "`pj'.net", type(pajek)"' `"nwimport "`csv'.csv", type(edgelist)"' {
	_setup
	capture `cmd'
	assert _rc == 999
	_unchanged
}

* ---- 2. nwappend keeps data and networks and adds the new ones ----
foreach cmd in `"nwuse `root'/data/florentine, nwappend"' `"nwwebuse florentine, nwappend"' ///
	`"nwimport "`pj'.net", type(pajek) nwappend"' `"nwimport "`gml'.gml", type(gml) nwappend"' ///
	`"nwimport "`csv'.csv", type(edgelist) nwappend"' `"nwimport "`mat'.csv", type(matrix) nwappend"' ///
	`"nwimport "`pj'.net", type(pajek) clear nwappend"' {
	_setup
	capture noisily `cmd'
	if _rc {
		di as err `"FAILED: `cmd'"'
		exit 9
	}
	_kept
	quietly nwds
	local n : word count `r(netlist)'
	assert `n' >= 4
	* the new nodes have their rows, one row per name
	assert _N > 50
	quietly duplicates report _nwnode if _nwnode != ""
	assert r(unique_value) == r(N)
}

* ---- 3. nwclear, and clear as its synonym: old networks and data are gone, also with unsaved changes ----
foreach opt in nwclear clear {
	foreach cmd in `"nwuse `root'/data/florentine,"' `"nwwebuse florentine,"' `"nwimport "`pj'.net", type(pajek)"' {
		_setup
		capture noisily `cmd' `opt'
		assert _rc == 0
		capture confirm variable myvar
		assert _rc != 0
		capture nwname glasgow1
		assert _rc != 0
	}
}

* ---- 4. nwimport nwappend brings the node variables of a matrix file, matched by node name ----
tempfile ma
tempname fh
file open `fh' using "`ma'.csv", write text replace
file write `fh' `",aa,n2,cc,score"' _n `"aa,0,1,0,11"' _n `"n2,0,0,1,22"' _n `"cc,1,0,0,33"' _n
file close `fh'
_setup
quietly nwimport "`ma'.csv", type(matrix) nwappend
_kept
confirm variable score, exact
quietly count if !missing(score)
assert r(N) == 3
assert _N == 52
* n2 is a node of glasgow: its row gets the value and keeps the user's own
assert score == 22 if _nwnode == "n2"
assert !missing(myvar) if _nwnode == "n2"
assert missing(myvar) if inlist(_nwnode, "aa", "cc")
assert score == cond(_nwnode == "aa", 11, 33) if inlist(_nwnode, "aa", "cc")

* ---- 5. failures leave everything as it was ----
foreach cmd in `"nwuse `root'/data/no_such_file, nwappend"' `"nwimport "no_such_file.net", type(pajek) nwappend"' ///
	`"nwuse `root'/data/no_such_file, nwclear"' `"nwimport "no_such_file.net", type(pajek) clear"' {
	_setup
	capture `cmd'
	assert _rc != 0
	_unchanged
}

* ---- 6. the networkdata collection ----
_setup
capture noisily nwnetworkdata karate, nwappend
if _rc == 601 | _rc == 677 | _rc == 631 {
	di as txt "(no connection and no cache: networkdata part skipped)"
	exit
}
assert _rc == 0
assert "`r(net)'" == "karate"
_kept
quietly nwds
assert `: word count `r(netlist)'' == 4
* karate's nodes are n1 ... n34, names that glasgow has too: the same name is the same node, so no row is added
assert _N == 50
quietly nwname karate
assert r(nodes) == 34
* the same network again: refused, nothing changes
capture nwnetworkdata karate, nwappend
assert _rc != 0
_kept
assert _N == 50
quietly nwds
assert `: word count `r(netlist)'' == 4
* through nwwebuse, and a data set with several networks
_setup
quietly nwwebuse networkdata knecht, nwappend
_kept
quietly nwds
assert `: word count `r(netlist)'' == 7
* knecht's nodes are V1 ... V26: 26 new rows, their node variables only in those rows
assert _N == 76
confirm variable gender religion, exact
quietly count if !missing(gender)
assert r(N) == 26
assert missing(myvar) if !missing(gender)
assert substr(_nwnode, 1, 1) == "V" if !missing(gender)
* a failure keeps everything
_setup
capture nwnetworkdata no_such_network_xyz, nwappend
assert _rc != 0
_unchanged
capture nwnetworkdata karate, nwappend element(9)
assert _rc != 0
_unchanged
* without an option: refused
foreach cmd in `"nwnetworkdata karate"' `"nwwebuse networkdata karate"' {
	_setup
	capture `cmd'
	assert _rc == 999
	_unchanged
}
* clear and nwclear drop the old networks too
foreach opt in nwclear clear {
	_setup
	quietly nwnetworkdata karate, `opt'
	quietly nwds
	assert "`r(netlist)'" == "karate"
	capture confirm variable myvar
	assert _rc != 0
}
* nwappend into empty memory, and with data but no network
quietly nwclear
clear
quietly nwnetworkdata karate, nwappend
assert _N == 34
quietly nwclear
clear
quietly set obs 5
quietly generate x = _n
quietly nwnetworkdata karate, nwappend
quietly count if !missing(x)
assert r(N) == 5
assert _N == 39
di as res "test_loader_options: ALL PASSED"
