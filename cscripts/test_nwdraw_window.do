* Round trip through the drawing window (needs a display; on a server: xvfb-run). The page is opened with autosend, so it
* sends what it shows without a click; what comes back must be the network that went in. Ends with "nwdraw window: ALL TESTS PASSED".
version 17
set more off
clear all
nwclear
mata: st_local("v", NweditViewerAvailable() ? "1" : "0")
di "viewer available: `v'"
assert `v' == 1

* directed, valued, a string and a numeric attribute
set seed 3
nwrandom 9, prob(.35) name(src) directed
nwtomata src, mat(S)
mata: _diag(S, 0)
generate str6 job = "j" + string(_n) in 1/9
generate age = 20 + _n in 1/9
nwdraw src, attributes(job age) name(back) autosend
assert "`r(netname)'" == "back" & r(nodes) == 9
nwtomata back, mat(B)
mata: _diag(B, 0)
mata: assert(B == S)
nwname back
assert "`r(directed)'" == "true"
assert job[4] == "j4" & age[9] == 29

* undirected
nwrandom 7, prob(.4) name(u) undirected
nwtomata u, mat(U)
mata: _diag(U, 0)
nwdraw u, name(u2) autosend
nwname u2
assert "`r(directed)'" == "false"
nwtomata u2, mat(U2)
mata: _diag(U2, 0)
mata: assert(U2 == U)

* a map with a network on it, rings and sectors named (an empty map has nothing to send: the page asks for a node)
nwdraw u, map rings(inner outer) sectors(home work) name(m) autosend
assert r(nodes) == 7
nwtomata m, mat(M)
mata: _diag(M, 0)
mata: assert(M == U)
confirm numeric variable nwd_ring
confirm string variable nwd_sector
assert "`: label (nwd_ring) 1'" == "inner" & "`: label (nwd_ring) 3'" == "outside"
* pictures: the page of a network, made to send its JPEG and its EPS through the viewer as soon as it is open
* (a click on Save as JPEG / EPS shows a Save dialog instead, which a test cannot answer)
if "`c(os)'" == "Unix" {
	findfile lib/plugins/unix/nwedit_viewer_unix
	local viewer "`r(fn)'"
	tempfile pg
	nwdraw src, html("`pg'.html")
	foreach f in EPS JPEG {
		filefilter "`pg'.html" "`pg'_`f'.html", from("</body>") ///
			to(`"<script>setTimeout(() => nativeSaver({filename: "drawing.nwdraw", dataBase64: to`f'()}), 500);</script></body>"') replace
		capture erase "`pg'_`f'.nwdraw"
		shell "`viewer'" "`pg'_`f'.html" "`pg'_`f'.nwdraw"
		confirm file "`pg'_`f'.nwdraw"
	}
	file open h using "`pg'_EPS.nwdraw", read text
	file read h line
	file close h
	assert `"`line'"' == "%!PS-Adobe-3.0 EPSF-3.0"
	file open h using "`pg'_JPEG.nwdraw", read binary
	file read h %1bu b1
	file read h %1bu b2
	file close h
	assert b1 == 255 & b2 == 216
}

di as result "nwdraw window: ALL TESTS PASSED"
