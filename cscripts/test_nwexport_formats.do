cscript

* nwexport, type(graphml), type(gexf), type(dot), type(vna): export, then import again with nwimport and compare node names,
* node variables (option attributes()), every tie with its value, direction and the valued flag; the files themselves are
* checked for the entity escapes, the declared direction and the two-mode attribute. The files written here are read by
* igraph, rgexf and xucinet in cscripts/ref/xchg_check.R (run by hand: the test needs no R).

clear mata
set more off
nwclear
local tmp `"`c(tmpdir)'"'

capture program drop xties
program xties
	// ties of a network as (from, to, w); an undirected tie with the smaller name first
	args net isdir saveto
	unw_defs
	preserve
	qui nwtoedge `net', compress aggregate
	qui keep if `net' != 0 & `net' != .
	rename `nw_ego' from
	rename `nw_alter' to
	rename `net' w
	keep from to w
	if !`isdir' {
		qui gen str244 __a = cond(from <= to, from, to)
		qui gen str244 __b = cond(from <= to, to, from)
		qui replace from = __a
		qui replace to = __b
		drop __a __b
	}
	qui duplicates drop from to, force
	qui save `"`saveto'"', replace
	restore
end

capture program drop rtrip
program rtrip
	// rtrip net type [, attrs(varlist) tmp(dir)]: export net, import the file again, compare with the network
	syntax anything(name=args), tmp(string) [attrs(string) vnasym]
	gettoken net type : args
	local type = strtrim("`type'")
	unw_defs
	_nwsyntax `net'
	local isdir = ("`directed'" == "true")
	local isval = ("`valued'" == "true")
	local n0 = `nodes'
	local two = ("`is2mode'" == "true")
	local ext = cond("`type'" == "vna", "vna", "`type'")
	tempfile orig t1 t2
	qui save `orig'
	xties `net' `=cond("`vnasym'" != "" & "`type'" == "vna", 0, `isdir')' `t1'
	nwexport `net', type(`type') fname("`tmp'/rt_`net'") replace `=cond("`attrs'" != "", "attributes(`attrs')", "")'
	confirm file "`tmp'/rt_`net'.`ext'"
	nwimport "`tmp'/rt_`net'.`ext'", type(`type') nwclear name(back)
	_nwsyntax back
	assert `nodes' == `n0'
	* a VNA file does not say whether the ties are directed: all ties reciprocated gives an undirected network
	if "`vnasym'" != "" & "`type'" == "vna" local isdir 0
	assert ("`directed'" == "true") == `isdir'
	assert ("`valued'" == "true") == `isval'
	assert ("`is2mode'" == "true") == `two'
	xties back `isdir' `t2'
	preserve
	qui use `t1', clear
	rename w w1
	qui merge 1:1 from to using `t2', assert(match) nogenerate
	assert abs(w1 - w) < 1e-12
	restore
	* node variables
	if "`attrs'" != "" {
		unw_defs
		qui keep if _n <= `n0'
		rename `nw_nodename' name
		keep name `attrs'
		foreach v of local attrs {
			rename `v' b_`v'
		}
		qui save `t2', replace
		qui use `orig', clear
		unw_defs
		qui keep if _n <= `n0'
		rename `nw_nodename' name
		qui merge 1:1 name using `t2', assert(match) nogenerate
		foreach v of local attrs {
			capture confirm string variable `v'
			if _rc == 0 assert `v' == b_`v'
			else assert abs(`v' - b_`v') < 1e-12 | (`v' >= . & b_`v' >= .)
		}
	}
	di "{txt}round trip `net' / `type': ok"
	qui use `orig', clear
end

capture program drop fcontains
program fcontains
	args file text
	local all = fileread(`"`file'"')
	assert strpos(`"`all'"', `"`text'"') > 0
end

* ---- undirected, valued: labels that need escapes (& < > ' a blank, a non-ASCII letter), an isolate, a self-loop, node variables
capture program drop mk_und
program mk_und
nwclear
nwset, mat((0,2,0,0,1.5,0,0\2,0,3,0,0,0,0\0,3,0,.25,0,0,0\0,0,.25,0,0,0,0\1.5,0,0,0,4,0,0\0,0,0,0,0,0,0\0,0,0,0,0,0,0)) name(und) undirected selfloop labs(A&B,x<y>,O'Neil,Ann Lee,Zoë,Isolde,Dee)
gen age = 20 + 5 * _n in 1/7
replace age = . in 3
gen str12 grp = "g" + string(mod(_n, 3)) in 1/7
replace grp = "a&b <c> 'q'" in 2
end
foreach t in graphml gexf vna {
	mk_und
	rtrip und `t', tmp("`tmp'") attrs(age grp)
}
mk_und
nwexport und, type(graphml) fname("`tmp'/escapes") replace attributes(age grp)
fcontains "`tmp'/escapes.graphml" `"edgedefault="undirected""'
fcontains "`tmp'/escapes.graphml" "A&amp;B"
fcontains "`tmp'/escapes.graphml" "x&lt;y&gt;"
fcontains "`tmp'/escapes.graphml" "a&amp;b &lt;c&gt; &apos;q&apos;"
nwexport und, type(gexf) fname("`tmp'/escapes") replace
fcontains "`tmp'/escapes.gexf" `"defaultedgetype="undirected""'
fcontains "`tmp'/escapes.gexf" `"label="x&lt;y&gt;""'
nwexport und, type(dot) fname("`tmp'/escapes") replace attributes(age grp)
fcontains "`tmp'/escapes.dot" "graph nw {"
fcontains "`tmp'/escapes.dot" `" -- "'
fcontains "`tmp'/escapes.dot" `""A&B" [age=25, grp="g1"]"''
nwclear

* ---- directed, valued, every tie reciprocated: stays directed in GraphML and GEXF (they declare it), VNA gives undirected
capture program drop mk_rec
program mk_rec
nwclear
nwset, mat((0,2,3\2,0,1\3,1,0)) name(rec) directed labs(a,b,c)
end
foreach t in graphml gexf vna {
	mk_rec
	rtrip rec `t', tmp("`tmp'") vnasym
}
mk_rec
nwexport rec, type(graphml) fname("`tmp'/rec") replace
fcontains "`tmp'/rec.graphml" `"edgedefault="directed""'
nwexport rec, type(dot) fname("`tmp'/rec") replace
fcontains "`tmp'/rec.dot" "digraph nw {"
fcontains "`tmp'/rec.dot" `" -> "'
nwclear

* ---- directed, binary, asymmetric, all four formats (no tie values are written for a binary network)
capture program drop mk_bin
program mk_bin
nwclear
nwset, mat((0,1,0,1\0,0,1,0\1,0,0,0\0,0,0,0)) name(bin) directed labs(a,b,c,d)
end
foreach t in graphml gexf vna {
	mk_bin
	rtrip bin `t', tmp("`tmp'")
}
mk_bin
nwexport bin, type(graphml) fname("`tmp'/bin") replace
assert strpos(fileread("`tmp'/bin.graphml"), "weight") == 0
nwexport bin, type(gexf) fname("`tmp'/bin") replace
assert strpos(fileread("`tmp'/bin.gexf"), "weight") == 0
nwexport bin, type(dot) fname("`tmp'/bin") replace
assert strpos(fileread("`tmp'/bin.dot"), "weight") == 0
nwclear

* ---- undirected, binary
capture program drop mk_ub
program mk_ub
nwclear
nwset, mat((0,1,1,0\1,0,0,0\1,0,0,0\0,0,0,0)) name(ub) undirected labs(a,b,c,d)
end
foreach t in graphml gexf vna {
	mk_ub
	rtrip ub `t', tmp("`tmp'")
}
nwclear

* ---- two-mode: the modes come back (attribute nwmode), the level labels in GraphML
clear
input str4 w str6 e
"anna" "party"
"anna" "dance"
"bob" "party"
"cleo" "dance"
"cleo" "choir"
end
tempfile affdata
save `affdata'
capture program drop mk_aff
program mk_aff
	args affdata
	nwclear
	use `affdata', clear
	nw2fromedge w e, name(aff)
	nwname aff, newmode1desc("women") newmode2desc("events")
end
foreach t in graphml gexf vna {
	mk_aff `affdata'
	rtrip aff `t', tmp("`tmp'")
	nwsummarize back
	assert r(mode2) == "true" & r(edges) == 5 & r(nodes1) == 3 & r(nodes2) == 3
	if "`t'" == "graphml" assert "`r(mode1_desc)'" == "women" & "`r(mode2_desc)'" == "events"
}
mk_aff `affdata'
nwexport aff, type(dot) fname("`tmp'/aff") replace
fcontains "`tmp'/aff.dot" "nwmode=2"
nwclear

* ---- errors: an existing file without replace, a file of another format, an unreadable file, nothing is changed
mk_ub
capture nwexport ub, type(graphml) fname("`tmp'/ub") replace
nwexport ub, type(graphml) fname("`tmp'/ub") replace
capture nwexport ub, type(graphml) fname("`tmp'/ub")
assert _rc != 0
capture nwexport ub, type(xml) fname("`tmp'/ub") replace
assert _rc == 6556
capture nwimport "`tmp'/does_not_exist.graphml", type(graphml) nwappend name(zz)
assert _rc != 0
nwexport ub, type(gexf) fname("`tmp'/ub") replace
capture nwimport "`tmp'/ub.gexf", type(graphml) nwappend name(zz)
assert _rc != 0
capture nwimport "`tmp'/ub.graphml", type(vna) nwappend name(zz)
assert _rc != 0
qui nwset
assert r(networks) == 1
capture nwimport "`tmp'/ub.graphml", type(graphml) nwappend name(ub)
assert _rc == 483
nwclear

* ---- a temporal network cannot go into these formats (error 198) unless the ties are aggregated
nwclear
clear
input str3 a str3 b double t
"p" "q" 1
"q" "r" 2
"p" "r" 3
end
nwset a b, edgelist name(tmp) eventtime(t) directed
foreach t in graphml gexf dot vna {
	capture nwexport tmp, type(`t') fname("`tmp'/tmp") replace
	assert _rc == 198
	nwexport tmp, type(`t') fname("`tmp'/tmp") replace aggregate
	confirm file "`tmp'/tmp.`t'"
}
nwclear
