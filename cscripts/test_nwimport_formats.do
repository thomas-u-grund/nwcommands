cscript

* nwimport, type(graphml), type(gexf), type(vna): the files written by igraph (GraphML), rgexf (GEXF) and xucinet (VNA), and
* hand-written files in the style of yEd (GraphML) and Gephi (GEXF), are imported and compared with what R reads from the
* same files (cscripts/ref/xchg_make.R: igraph 2.3.2, rgexf 0.17.0, xucinet 2.0.0.9000; GEXF read with xml2): node names,
* node variables, every tie with its value, direction, and the valued flag. Run from the core directory.

clear mata
set more off
nwclear

capture program drop xchk_norm
program xchk_norm
	// ties as (from, to, weight): an undirected tie with the smaller name first
	args isdir
	if !`isdir' {
		qui gen str244 __a = cond(from <= to, from, to)
		qui gen str244 __b = cond(from <= to, to, from)
		qui replace from = __a
		qui replace to = __b
		drop __a __b
	}
	qui duplicates drop from to, force
end

capture program drop xchk
program xchk
	// xchk net refname, isdir(0|1) isval(0|1) [vars(varlist)]: the network and the data in memory against R's csv files
	syntax anything(name=args), isdir(integer) isval(integer) [vars(string)]
	gettoken net refname : args
	local refname = strtrim("`refname'")
	unw_defs
	_nwsyntax `net'
	assert "`directed'" == cond(`isdir', "true", "false")
	assert "`valued'" == cond(`isval', "true", "false")
	local n0 = `nodes'
	tempfile mine nd
	* nodes and node variables of the data in memory
	preserve
	qui keep if _n <= `n0'
	rename `nw_nodename' name
	local kl name
	foreach v of local vars {
		rename `v' m_`v'
		local kl `kl' m_`v'
	}
	qui keep `kl'
	qui save `nd'
	qui import delimited using "cscripts/ref/xchg/`refname'.nodes.csv", clear varnames(1) case(preserve) stringcols(1) encoding(UTF-8)
	assert _N == `n0'
	qui merge 1:1 name using `nd', assert(match) nogenerate
	foreach v of local vars {
		capture confirm string variable `v'
		if _rc == 0 {
			assert `v' == m_`v'
		}
		else {
			assert abs(`v' - m_`v') < 1e-9 | (`v' >= . & m_`v' >= .)
		}
	}
	restore
	* ties
	preserve
	qui nwtoedge `net', compress aggregate
	qui keep if `net' != 0 & `net' != .
	rename `nw_ego' from
	rename `nw_alter' to
	rename `net' w_mine
	xchk_norm `isdir'
	qui save `mine'
	qui import delimited using "cscripts/ref/xchg/`refname'.edges.csv", clear varnames(1) case(preserve) stringcols(1 2) encoding(UTF-8)
	xchk_norm `isdir'
	qui merge 1:1 from to using `mine', assert(match) nogenerate
	qui count if abs(weight - w_mine) > 1e-9
	assert r(N) == 0
	restore
	di "{txt}xchk `net' against `refname': ok"
end

local ref "cscripts/ref/xchg"

* ---- GraphML written by igraph: undirected, valued, labels with & < > and a non-ASCII letter, an isolate, a self-loop,
*      numeric (with a missing value), string and logical node variables
nwimport "`ref'/ig_und.graphml", type(graphml) nwclear name(igund)
xchk igund ig_und, isdir(0) isval(1) vars(age grp active)
* the self-loop of Eve and the isolate Isolde are there
qui nwtoedge igund, compress aggregate
qui count if _ego == "Eve" & _alter == "Eve"
assert r(N) == 1
nwclear

* ---- igraph, directed and valued
nwimport "`ref'/ig_dir.graphml", type(graphml) nwclear name(igdir)
xchk igdir ig_dir, isdir(1) isval(1)
nwclear

* ---- igraph, no vertex names (nodes n0 ... n5, the ids of the file), directed ring, binary
nwimport "`ref'/ig_ring.graphml", type(graphml) nwclear name(igring)
xchk igring ig_ring, isdir(1) isval(0)
nwclear

* ---- yEd-like GraphML: comment, CDATA label, key defaults, key for="all", an edge with directed="false", a node without label
nwimport "`ref'/yed_like.graphml", type(graphml) nwclear name(yed)
xchk yed yed_like, isdir(0) isval(1) vars(size)
nwclear

* ---- rgexf
nwimport "`ref'/rg_und.gexf", type(gexf) nwclear name(rgund)
xchk rgund rg_und, isdir(0) isval(1) vars(age grp)
nwclear
nwimport "`ref'/rg_dir.gexf", type(gexf) nwclear name(rgdir)
xchk rgdir rg_dir, isdir(1) isval(1) vars(age grp)
nwclear

* ---- Gephi-like GEXF: viz elements, default of an attribute, a directed and a mutual edge in an undirected graph
nwimport "`ref'/gephi_like.gexf", type(gexf) nwclear name(gephi)
xchk gephi gephi_like, isdir(1) isval(1) vars(Modularity_Class kind)
nwclear

* ---- xucinet VNA: names with blanks, node variables, valued symmetric ties (read as an undirected network)
nwimport "`ref'/xu_und.vna", type(vna) nwclear name(xuund)
xchk xuund xu_und, isdir(0) isval(1) vars(age grp)
nwclear

* ---- VNA with two relations: the first is read, and a note says so
nwimport "`ref'/xu_multi.vna", type(vna) nwclear name(xumulti)
_nwsyntax xumulti
assert "`directed'" == "true" & `nodes' == 3
qui nwtoedge xumulti, compress aggregate
qui keep if xumulti != 0 & xumulti != .
assert _N == 3
sort _ego _alter
assert _ego[1] == "A" & _alter[1] == "B" & _ego[2] == "B" & _alter[2] == "A" & _ego[3] == "C" & _alter[3] == "B"
nwclear

* ---- robustness: byte-order mark, CRLF line ends, everything on one line, numeric character references, comments, boolean keys,
*      a key declared after use of other keys, two graphs in one file (the first is read)
tempfile one
local nl = char(13) + char(10)
local bom = char(239) + char(187) + char(191)
local x `"`bom'<?xml version="1.0"?><graphml xmlns="http://graphml.graphdrawing.org/xmlns"><key id="k0" for="node" attr.name="name" attr.type="string"/><key id="k1" for="node" attr.name="flag" attr.type="boolean"/><key id="k2" for="edge" attr.name="value" attr.type="double"/>"'
local x `"`x'<graph edgedefault="directed"><node id="1"><data key="k0">Caf&#233; &#xE9;t&#233;</data><data key="k1">true</data></node><node id="2"><data key="k0">B</data><data key="k1">false</data></node><node id="3"><data key="k0">C</data></node>"'
local x `"`x'<!-- <node id="9"/> --><edge source="1" target="2"><data key="k2">2</data></edge><edge source="2" target="3"><data key="k2">5</data></edge><edge source="3" target="1"/></graph><graph edgedefault="undirected"><node id="x"/></graph></graphml>"'
file open fh using `"`one'"', write text replace
file write fh `"`x'"'
file close fh
nwimport `"`one'"', type(graphml) nwclear name(oneline)
_nwsyntax oneline
assert "`directed'" == "true" & `nodes' == 3 & "`valued'" == "true"
assert _nwnode[1] == "Café été" & _nwnode[2] == "B" & _nwnode[3] == "C"
assert flag[1] == 1 & flag[2] == 0 & flag[3] == .
qui nwtoedge oneline, compress aggregate
qui keep if oneline != 0 & oneline != .
assert _N == 3
sort _ego _alter
assert _ego[1] == "B" & _alter[1] == "C" & oneline[1] == 5
assert _ego[2] == "C" & _alter[2] == "Café été" & oneline[2] == 1
assert _ego[3] == "Café été" & _alter[3] == "B" & oneline[3] == 2
nwclear

* ---- errors: an edge to a node the file does not declare, a node id twice, a file that is no graph; nothing is changed
nwset, mat((0,1\1,0)) name(keep) undirected labs(a,b)
tempfile bad
foreach part in `"<graphml><graph edgedefault="undirected"><node id="a"/><edge source="a" target="zz"/></graph></graphml>"' `"<graphml><graph><node id="a"/><node id="a"/></graph></graphml>"' `"<html><body>hello</body></html>"' {
	file open fh using `"`bad'"', write text replace
	file write fh `"`part'"'
	file close fh
	capture nwimport `"`bad'"', type(graphml) nwappend name(bad)
	assert _rc != 0
	qui nwset
	assert r(networks) == 1
}
capture nwimport `"`bad'"', type(vna) nwappend name(bad)
assert _rc != 0
nwclear
