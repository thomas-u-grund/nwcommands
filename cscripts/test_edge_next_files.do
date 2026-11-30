// Pajek and DL files in Windows-1252 and UTF-16, edge lists without an ending and with decimal commas, delimiter(,) of
// compressed lists, the ending of nwsave and nwuse in any case, the dropvars box of the nwset dialog. Run from the root.
clear all
set more off
local root "`c(pwd)'"
tempfile base
local d "`base'_dir"
mkdir "`d'"
qui cd "`d'"

capture program drop nxwrite
program nxwrite
	args file enc text
	mata: nxwrite(st_local("file"), st_local("enc"), st_local("text"))
end
mata:
void nxwrite(string scalar f, string scalar enc, string scalar t)
{
	real scalar fh
	string scalar s
	s = subinstr(t, "|", char((13, 10)))
	if (enc == "utf-16") s = char((255, 254)) + ustrto(s, "UTF-16LE", 1)
	else if (enc != "utf-8") s = ustrto(s, enc, 1)
	if (fileexists(f)) unlink(f)
	fh = fopen(f, "w")
	fwrite(fh, s)
	fclose(fh)
}
end

* ---- Pajek and DL files: names and ties are the same in every encoding
foreach enc in utf-8 windows-1252 utf-16 {
	nxwrite p.net `enc' `"*Vertices 3|1 "Jürgen"|2 "Zoë"|3 "Ann"|*Arcs|1 2|2 3|"'
	nxwrite e.dl `enc' "dl n=3 format=edgelist1|labels:|Jürgen,Zoë,Ann|data:|1 2|2 3|"
	nxwrite f.dl `enc' "dl n=3 format=fullmatrix|labels:|Jürgen,Zoë,Ann|data:|0 1 0|0 0 1|0 0 0|"
	foreach f in p.net e.dl f.dl {
		local type = cond("`f'" == "p.net", "pajek", "ucinet")
		nwclear
		qui nwimport `f', type(`type')
		qui nwname
		assert `"`r(labs)'"' == "Jürgen,Zoë,Ann"
		qui nwtomata `r(netname)', mat(M)
		mata: _diag(M, 0); assert(M == (0,1,0 \ 0,0,1 \ 0,0,0))
	}
}

* ---- edge list without an ending
nxwrite noending utf-8 "from,to|a,b|b,c|"
nwclear
qui nwimport noending, type(edgelist)
qui nwname
assert r(nodes) == 3 & `"`r(labs)'"' == "a,b,c"

* ---- decimal commas in lists separated by semicolons or tabs
nxwrite semi.csv utf-8 "from;to;value|a;b;1,5|b;c;2|"
foreach opt in "" `"delimiter(";")"' {
	nwclear
	qui nwimport semi.csv, type(edgelist) `opt'
	qui nwname
	qui nwtomata `r(netname)', mat(M)
	mata: _diag(M, 0); assert(M == (0,1.5,0 \ 0,0,2 \ 0,0,0))
}
* a comma list is not changed: a value in quotes with a comma stays text and is refused as before
nxwrite quoted.csv utf-8 `"from,to,value|a,b,"1,5"|b,c,"2"|"'
nwclear
capture nwimport quoted.csv, type(edgelist)
assert _rc != 0

* ---- compressed lists
nxwrite comp.csv utf-8 "a,b,c|b,c|"
foreach opt in "" "delimiter(comma)" "delimiter(,)" `"delimiter(",")"' {
	nwclear
	qui nwimport comp.csv, type(compressed) `opt'
	qui nwsummarize
	assert r(nodes) == 3 & r(arcs) == 3
}
nxwrite comps.csv utf-8 "a;b;c|b;c|"
nwclear
qui nwimport comps.csv, type(compressed) delimiter(;)
qui nwsummarize
assert r(nodes) == 3 & r(arcs) == 3

* ---- nwsave and nwuse: the ending in any case
nwclear
qui nwrandom 5, prob(.5) name(r)
qui nwsave "CASE.NWDTA", replace
local files : dir . files "CASE*", respectcase
assert `"`files'"' == `""CASE.nwdta""'
foreach u in CASE.NWDTA CASE CASE.nwdta {
	qui nwuse "`u'", nwclear
	qui nwset
	assert r(networks) == 1
}
* a file written before with both endings is still read by the name that wrote it
qui copy CASE.nwdta OLD.NWDTA.nwdta
qui nwuse "OLD.NWDTA", nwclear
qui nwset
assert r(networks) == 1

* ---- the nwset dialog offers dropvars
qui cd "`root'"
mata: txt = invtokens(cat("nwset.dlg")', " ")
mata: assert(strpos(txt, "option(dropvars)") > 0 & strpos(txt, "option main.cx_dropvars") > 0)

di as result "test_edge_next_files: all passed"
