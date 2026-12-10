cscript

* nwplot on a network of 1,000 nodes and about 10,000 ties: the static graph and the interactive page. The page must
* hold every tie once (undirected) or as many ties as the directed network has, the graph must be drawn and exported,
* and the page must be written in seconds (building the page was once quadratic in the number of ties: 79 seconds for
* 10,000 ties). Run from the repository root.

set graphics off
set seed 11
nwclear
nwrandom 1000, density(0.02) undirected name(gu)
nwrandom 1000, density(0.02) name(gd)
quietly nwgen du = degree(gu)
quietly nwgen dd = outdegree(gd)
quietly summarize du, meanonly
local tu = r(sum) / 2
quietly summarize dd, meanonly
local td = r(sum)

* count the ties of a page: the page lists every tie as "source"
mata:
real scalar nwtestcnt(string scalar f)
{
	transmorphic fh, ch
	string scalar s, pat
	fh = fopen(f, "r"); s = ""; ch = fread(fh, 1000000)
	while (ch != J(0,0,"")) {
		s = s + ch
		ch = fread(fh, 1000000)
	}
	fclose(fh)
	pat = char(34) + "source" + char(34) + ":"
	return((strlen(s) - strlen(subinstr(s, pat, ""))) / strlen(pat))
}
end

tempfile html
local f "`html'.html"
timer clear 1
timer on 1
quietly nwplot gu, interactive noopen fname("`f'")
timer off 1
quietly timer list 1
local t1 = r(t1)
mata: st_numscalar("nties", nwtestcnt(st_local("f")))
assert scalar(nties) == `tu'
display "interactive undirected: " scalar(nties) " ties, " %5.1f `t1' " seconds"
assert `t1' < 40

quietly nwplot gd, arrows interactive noopen fname("`f'")
mata: st_numscalar("nties", nwtestcnt(st_local("f")))
assert scalar(nties) == `td'

* coordinates do not depend on how the network is drawn
set seed 5
quietly nwplot gu, generate(x1 y1) nodraw
set seed 5
quietly nwplot gu, generate(x2 y2)
assert x1 == x2 & y1 == y2 in 1/1000
quietly count if !missing(x1) in 1/1000
assert r(N) == 1000

* the static graph: drawn and exported
tempfile png
local png = subinstr("`png'", ".", "_", .)
quietly nwplot gu, export("`png'.png") replace
confirm file "`png'.png"
quietly nwplot gu, size(du) color(du) export("`png'_2.png") replace
confirm file "`png'_2.png"
erase "`png'.png"
erase "`png'_2.png"
graph describe
* directed network with arrowheads: the fast drawing (heads as polylines, in Stata 18 as segments) and nofast both draw; the page is the same
quietly nwplot gd, arrows export("`png'_3.png") replace
confirm file "`png'_3.png"
quietly nwplot gd, arrows nofast export("`png'_4.png") replace
confirm file "`png'_4.png"
erase "`png'_3.png"
erase "`png'_4.png"
quietly nwplot gd, arrows nofast interactive noopen fname("`f'")
mata: st_numscalar("nties", nwtestcnt(st_local("f")))
assert scalar(nties) == `td'
display "PASS nwplot_large"
