cscript

* Edge cases of the exchange formats GraphML, GEXF, DOT and VNA (and the leading zero of the older text formats):
* labels with XML entities, one node, isolates, a single tie, files without nodes, truncated or malformed XML, tie values
* (NaN, text, many digits), reserved variable names, tabs and quotes in VNA files, undirected ties given from both ends,
* the names the writers reserve. Stops with an error at the first difference.

clear mata
set more off
nwclear
local tmp `"`c(tmpdir)'"'

capture program drop wf
program wf
	// wf file, text(...) : writes the text (one line) to the file; "|" stands for a double quote
	syntax anything(name=file), text(string)
	tempname fh
	local text = subinstr(`"`text'"', "|", char(34), .)
	file open `fh' using `file', write replace text
	file write `fh' `"`text'"' _n
	file close `fh'
end

capture program drop edges_of
program edges_of
	// the ties of a network as text: "from>to:value" in the order of nwtoedge, nonzero ties only
	args net
	preserve
	qui nwtoedge `net', compress
	qui keep if `net' != 0 & `net' != .
	local s ""
	forvalues i = 1/`=_N' {
		local s "`s' `=_ego[`i']'>`=_alter[`i']':`=`net'[`i']'"
	}
	restore
	c_local edges "`s'"
end

* ---- a label that starts with an XML entity: &lt; at the start of a text came back as "&<"
nwset, mat((0,1\1,0)) name(ent) undirected labs(a,b)
foreach t in graphml gexf {
	nwexport ent, type(`t') fname("`tmp'/ent") replace
	wf "`tmp'/ent2.`t'", text(`"<`t' xmlns=|http://x|><graph edgedefault=|undirected| defaultedgetype=|undirected|><nodes><node id=|1| label=|&lt;tag&gt; &amp;amp; end&amp;|/><node id=|2| label=|&amp;start|/></nodes><edges><edge source=|1| target=|2|/></edges></graph></`t'>"')
}
wf "`tmp'/ent3.graphml", text(`"<graphml><key id=|l| for=|node| attr.name=|label| attr.type=|string|/><graph edgedefault=|undirected|><node id=|a|><data key=|l|>&lt;tag&gt; &amp;amp; end&amp;</data></node><node id=|b|><data key=|l|>&amp;start</data></node><edge source=|a| target=|b|/></graph></graphml>"')
nwimport "`tmp'/ent3.graphml", type(graphml) nwclear name(e3)
unw_defs
assert `nw_nodename'[1] == "<tag> &amp; end&"
assert `nw_nodename'[2] == "&start"
nwimport "`tmp'/ent2.gexf", type(gexf) nwclear name(e4)
assert `nw_nodename'[1] == "<tag> &amp; end&"
assert `nw_nodename'[2] == "&start"
nwclear

* ---- one node, isolates only, one self-loop, one directed tie: round trip in all three formats
capture program drop rtn
program rtn
	args mk type
	local ext `type'
	`mk'
	edges_of net
	local e0 "`edges'"
	qui nwsummarize net
	local n0 = r(nodes)
	local d0 = r(directed)
	nwexport net, type(`type') fname("`c(tmpdir)'/rtn") replace
	nwimport "`c(tmpdir)'/rtn.`ext'", type(`type') nwclear name(net)
	edges_of net
	assert "`edges'" == "`e0'"
	qui nwsummarize net
	assert r(nodes) == `n0'
	if "`type'" != "vna" assert r(directed) == "`d0'"
end
capture program drop mk1
program mk1
	nwclear
	nwset, mat((0)) name(net) undirected labs(solo)
end
capture program drop mk2
program mk2
	nwclear
	nwset, mat((0,0,0\0,0,0\0,0,0)) name(net) directed labs(a,b,c)
end
capture program drop mk3
program mk3
	nwclear
	nwset, mat((1)) name(net) directed selfloop labs(solo)
end
capture program drop mk4
program mk4
	nwclear
	nwset, mat((0,2.5,0\0,0,0\0,0,0)) name(net) directed labs(a,b,c)
end
foreach mk in mk1 mk2 mk3 mk4 {
	foreach t in graphml gexf vna {
		rtn `mk' `t'
	}
}
* a network of one node can be saved and read again (nwfromedge with one row)
mk1
nwsave "`tmp'/one", replace
nwclear
nwuse "`tmp'/one", nwclear clear
qui nwsummarize
assert r(nodes) == 1
nwclear

* ---- a file without nodes, a file that is not XML, truncated or malformed XML: an error and no network
wf "`tmp'/e1.graphml", text(`"<graphml><graph edgedefault=|undirected|></graph></graphml>"')
wf "`tmp'/e2.gexf", text(`"<gexf><graph><nodes/><edges/></graph></gexf>"')
wf "`tmp'/e3.graphml", text(`"this is not xml"')
wf "`tmp'/e4.graphml", text(`"<graphml><graph edgedefault=|undirected|><node id=|a|/><node id=|b|/><edge source=|a| target=|b|/>"')
wf "`tmp'/e5.graphml", text(`"<graphml><graph edgedefault=|undirected|><node id=|a|/><node id=|b|/><edge source=|a| tar"')
wf "`tmp'/e6.graphml", text(`"<graphml><graph edgedefault=|undirected|><node id=|a|></edge><node id=|b|/></graph></graphml>"')
wf "`tmp'/e7.gexf", text(`"<gexf><graph><nodes><node id=|1|/><node id=|2|/></nodes><edges><edge source=|1| target=|2|/></edges></graph>"')
foreach f in e1.graphml e2.gexf e3.graphml e4.graphml e5.graphml e6.graphml e7.gexf {
	local ty = substr("`f'", strpos("`f'", ".") + 1, .)
	capture nwimport "`tmp'/`f'", type(`ty') nwclear name(bad)
	assert _rc != 0
}
nwclear

* ---- tie values: NaN and NA are no tie, no value is 1, text is an error, "the last tie counts" also across directions
wf "`tmp'/w1.graphml", text(`"<graphml><key id=|w| for=|edge| attr.name=|weight| attr.type=|double|/><graph edgedefault=|directed|><node id=|a|/><node id=|b|/><node id=|c|/><node id=|d|/><edge source=|a| target=|b|><data key=|w|>NaN</data></edge><edge source=|a| target=|c|><data key=|w|>2.5</data></edge><edge source=|a| target=|d|/><edge source=|b| target=|c|><data key=|w|>-1e-3</data></edge></graph></graphml>"')
nwimport "`tmp'/w1.graphml", type(graphml) nwclear name(w1)
edges_of w1
assert "`edges'" == " a>c:2.5 a>d:1 b>c:-.001" | "`edges'" == " b>c:-.001 a>c:2.5 a>d:1" | strpos("`edges'", "a>b") == 0
assert strpos("`edges'", "a>b") == 0 & strpos("`edges'", "a>c:2.5") > 0 & strpos("`edges'", "a>d:1") > 0 & strpos("`edges'", "b>c:-.001") > 0
wf "`tmp'/w2.graphml", text(`"<graphml><key id=|w| for=|edge| attr.name=|weight| attr.type=|double|/><graph edgedefault=|directed|><node id=|a|/><node id=|b|/><edge source=|a| target=|b|><data key=|w|>inf</data></edge></graph></graphml>"')
capture nwimport "`tmp'/w2.graphml", type(graphml) nwclear name(w2)
assert _rc != 0
wf "`tmp'/w3.gexf", text(`"<gexf><graph defaultedgetype=|directed|><nodes><node id=|1|/><node id=|2|/></nodes><edges><edge source=|1| target=|2| weight=|abc|/></edges></graph></gexf>"')
capture nwimport "`tmp'/w3.gexf", type(gexf) nwclear name(w3)
assert _rc != 0
wf "`tmp'/w4.vna", text(`"*Tie data"')
tempname fh
file open `fh' using "`tmp'/w4.vna", write replace text
file write `fh' "*Node data" _n "ID" _n "A" _n "B" _n "C" _n "*Tie data" _n "from to s" _n "A B NA" _n "B C 3" _n "A C" _n
file close `fh'
nwimport "`tmp'/w4.vna", type(vna) nwclear name(w4) forcedirected
edges_of w4
assert strpos("`edges'", "A>B") == 0 & strpos("`edges'", "B>C:3") > 0 & strpos("`edges'", "A>C:1") > 0
file open `fh' using "`tmp'/w5.vna", write replace text
file write `fh' "*Node data" _n "ID" _n "A" _n "B" _n "*Tie data" _n "from to s" _n "A B abc" _n
file close `fh'
capture nwimport "`tmp'/w5.vna", type(vna) nwclear name(w5)
assert _rc != 0
* an undirected tie that the file lists from both ends: the last one counts
wf "`tmp'/w6.graphml", text(`"<graphml><key id=|w| for=|edge| attr.name=|weight| attr.type=|double|/><graph edgedefault=|undirected|><node id=|a|/><node id=|b|/><edge source=|a| target=|b|><data key=|w|>2</data></edge><edge source=|b| target=|a|><data key=|w|>5</data></edge><edge source=|a| target=|b|><data key=|w|>3</data></edge></graph></graphml>"')
nwimport "`tmp'/w6.graphml", type(graphml) nwclear name(w6)
edges_of w6
assert strpos("`edges'", ":3") > 0 & strpos("`edges'", ":5") == 0 & strpos("`edges'", ":2") == 0
nwclear

* ---- numbers are written with as many digits as they need and read back exactly; a leading zero
capture program drop mkdig
program mkdig
	nwclear
	nwset, mat((0,0.1,0,0\0.1,0,1/3,0\0,1/3,0,2/3\0,0,2/3,0)) name(dig) undirected labs(a,b,c,d)
	gen double x1 = 1/3 * _n in 1/4
	gen double x2 = 123456789.123456789 * _n in 1/4
	gen double x3 = 0.5 * _n - 1 in 1/4
end
foreach t in graphml gexf vna {
	mkdig
	nwexport dig, type(`t') fname("`tmp'/dig") replace attributes(x1 x2 x3)
	nwimport "`tmp'/dig.`t'", type(`t') nwclear name(back)
	forvalues i = 1/4 {
		assert x1[`i'] == 1/3 * `i'
		assert x2[`i'] == 123456789.123456789 * `i'
		assert x3[`i'] == 0.5 * `i' - 1
	}
	qui nwtoedge back, compress
	qui sum back if _ego == "c" & _alter == "b"
	assert r(mean) == 1/3
	qui sum back if _ego == "b" & _alter == "a"
	assert r(mean) == 0.1
}
nwclear
nwset, mat((0,0.5,0\0.5,0,-0.25\0,-0.25,0)) name(lz) undirected labs(a,b,c)
foreach t in graphml gexf dot vna gml pajek ucinet {
	nwexport lz, type(`t') fname("`tmp'/lz") replace
	local ext = cond("`t'" == "pajek", "net", cond("`t'" == "ucinet", "dl", "`t'"))
	local all = fileread("`tmp'/lz.`ext'")
	assert strpos(`"`all'"', "0.5") > 0 & strpos(`"`all'"', "-0.25") > 0
	assert !regexm(`"`all'"', "[ >=\t]\.[0-9]")
	assert !regexm(`"`all'"', "-\.[0-9]")
}
nwclear

* ---- node variables with names Stata reserves or the data set uses itself get a trailing underscore
wf "`tmp'/k1.graphml", text(`"<graphml><key id=|k1| for=|node| attr.name=|if| attr.type=|int|/><key id=|k2| for=|node| attr.name=|_n| attr.type=|double|/><key id=|k3| for=|node| attr.name=|_nwnode| attr.type=|string|/><key id=|k4| for=|node| attr.name=|str5| attr.type=|int|/><key id=|k5| for=|node| attr.name=|vertex.names| attr.type=|string|/><graph edgedefault=|undirected|><node id=|a|><data key=|k1|>1</data><data key=|k2|>2</data><data key=|k3|>x</data><data key=|k4|>4</data><data key=|k5|>Ann</data></node><node id=|b|><data key=|k5|>Bob</data></node><edge source=|a| target=|b|/></graph></graphml>"')
nwimport "`tmp'/k1.graphml", type(graphml) nwclear name(k1)
unw_defs
assert `nw_nodename'[1] == "Ann" & `nw_nodename'[2] == "Bob"
confirm numeric variable if_ _n_ str5_
confirm string variable _nwnode_
assert if_[1] == 1 & _n_[1] == 2 & str5_[1] == 4
nwclear

* ---- VNA: tabs separate the fields, a double quote that is not closed is refused
file open `fh' using "`tmp'/t1.vna", write replace text
file write `fh' "*Node data" _n "ID" _char(9) "x" _n "A" _char(9) "1" _n "B" _char(9) "2" _n "*Tie data" _n "from" _char(9) "to" _char(9) "s" _n "A" _char(9) "B" _char(9) "5" _n
file close `fh'
nwimport "`tmp'/t1.vna", type(vna) nwclear name(t1)
unw_defs
assert `nw_nodename'[1] == "A" & `nw_nodename'[2] == "B" & x[2] == 2
edges_of t1
assert strpos("`edges'", "A>B:5") > 0
file open `fh' using "`tmp'/t2.vna", write replace text
file write `fh' "*Node data" _n "ID" _n `"""' "A" _n "B" _n "*Tie data" _n "from to" _n
file close `fh'
capture nwimport "`tmp'/t2.vna", type(vna) nwclear name(t2)
assert _rc != 0
nwclear

* ---- names that the files use themselves cannot be node variables; an existing file is not touched
nwset, mat((0,1\1,0)) name(res) undirected labs(a,b)
gen label = "L" + string(_n)
gen nwmode = _n
gen age = 3
nwexport res, type(graphml) fname("`tmp'/res") replace attributes(age)
local before = fileread("`tmp'/res.graphml")
capture nwexport res, type(graphml) fname("`tmp'/res") replace attributes(label)
assert _rc == 198
capture nwexport res, type(gexf) fname("`tmp'/res") replace attributes(label)
assert _rc == 198
capture nwexport res, type(vna) fname("`tmp'/res") replace attributes(nwmode)
assert _rc == 198
nwexport res, type(vna) fname("`tmp'/res") replace attributes(label age)
assert fileread("`tmp'/res.graphml") == `"`before'"'
nwclear

* ---- a line break in a node variable of a VNA file does not break the file (it becomes a blank)
nwset, mat((0,1\1,0)) name(brk) undirected labs(a,b)
gen str20 s1 = "x" + char(10) + "y" in 1/2
gen str20 s2 = "t" + char(9) + "u" in 1/2
nwexport brk, type(vna) fname("`tmp'/brk") replace attributes(s1 s2)
nwimport "`tmp'/brk.vna", type(vna) nwclear name(back)
unw_defs
assert s1[1] == "x y" & s2[2] == "t u"
nwclear

* ---- the older readers: igraph writes the node name as "name" in GML; tie values stay double (0.1 was read as float)
file open `fh' using "`tmp'/ig.gml", write replace text
file write `fh' "graph [" _n "  directed 0" _n "  node [" _n "    id 0" _n "    name " _char(34) "Ann Lee" _char(34) _n "  ]" _n "  node [" _n "    id 1" _n "    name " _char(34) "Bo" _char(34) _n "  ]" _n "  edge [" _n "    source 0" _n "    target 1" _n "    weight 0.1" _n "  ]" _n "]" _n
file close `fh'
nwimport "`tmp'/ig.gml", type(gml) nwclear name(ig)
edges_of ig
assert strpos("`edges'", "Ann Lee") > 0 & strpos("`edges'", "Bo") > 0
qui nwtoedge ig, compress
qui sum ig if ig != 0 & ig != .
assert r(mean) == 0.1
foreach t in pajek ucinet gml edgelist {
	nwclear
	nwset, mat((0,0.1\0.1,0)) name(f1) undirected labs(a,b)
	local ext = cond("`t'" == "pajek", "net", cond("`t'" == "ucinet", "dl", cond("`t'" == "edgelist", "txt", "`t'")))
	nwexport f1, type(`t') fname("`tmp'/f1") replace
	nwimport "`tmp'/f1.`ext'", type(`t') nwclear name(back) forceundirected
	qui nwtoedge back, compress
	qui sum back if back != 0 & back != .
	assert r(mean) == 0.1
}
nwclear

* ---- attributes of a tag on several lines (and with tabs), a node name longer than a variable can hold
file open `fh' using "`tmp'/ml.graphml", write replace text
file write `fh' "<graphml>" _n "<graph" _n "  edgedefault=" _char(34) "undirected" _char(34) ">" _n "<node" _n _char(9) "id=" _char(34) "a>b" _char(34) _n "  label=" _char(34) "x>y" _char(34) "/>" _n "<node id='b'" _n "  label='it" _char(34) "s'>" _n "</node>" _n "<edge" _n "  source=" _char(34) "a>b" _char(34) _n "  target='b' />" _n "</graph>" _n "</graphml>" _n
file close `fh'
nwimport "`tmp'/ml.graphml", type(graphml) nwclear name(ml)
unw_defs
assert `nw_nodename'[1] == "x>y" & `nw_nodename'[2] == "it's"
edges_of ml
assert strpos("`edges'", "x>y") > 0 & strpos("`edges'", "it's") > 0
nwclear
local long = "x" * 2100
wf "`tmp'/long.graphml", text(`"<graphml><key id=|l| for=|node| attr.name=|label| attr.type=|string|/><graph edgedefault=|undirected|><node id=|a|><data key=|l|>`long'</data></node><node id=|b|/><edge source=|a| target=|b|/></graph></graphml>"')
capture nwimport "`tmp'/long.graphml", type(graphml) nwclear name(lg)
assert _rc != 0
nwclear

* GML: a value nan is no tie
file open `fh' using "`tmp'/nan.gml", write replace text
file write `fh' "graph [" _n " directed 0" _n " node [ id 0 label " _char(34) "a" _char(34) " ]" _n " node [ id 1 label " _char(34) "b" _char(34) " ]" _n " node [ id 2 label " _char(34) "c" _char(34) " ]" _n " edge [ source 0 target 1 weight nan ]" _n " edge [ source 1 target 2 weight 2.5 ]" _n "]" _n
file close `fh'
nwimport "`tmp'/nan.gml", type(gml) nwclear name(nn)
qui nwsummarize nn
assert r(nodes) == 3
edges_of nn
assert strpos("`edges'", "a") == 0 | strpos("`edges'", "b>a") == 0
assert strpos("`edges'", ":2.5") > 0
assert strpos("`edges'", "b>a") == 0 & strpos("`edges'", "a>b") == 0
nwclear

di as result "test_edge_formats: ok"
