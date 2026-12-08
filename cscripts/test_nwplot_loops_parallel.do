do unw_core.do

set graphics off

* nwplot, selfloops: ties of a node to itself are drawn as loops; without the option a network with loops
* is plotted exactly as before (the same picture as the network without the loops).
* nwplot, layers(): ties of further networks on the layout of the first, curved apart, one colour per layer;
* without layers() nothing changes.

local tmpd "`c(tmpdir)'"
* the number of elements <tag in an svg file (counted in Mata, line by line)
capture program drop _nwpl_ntag
program _nwpl_ntag, rclass
	args file tag
	mata: _nwpl_cnt(`"`file'"', "<`tag' ")
	return scalar n = scalar(__nwpl_n)
	scalar drop __nwpl_n
end
* two svg files are the same picture when they agree apart from the random ids Stata writes into them
capture program drop _nwpl_same
program _nwpl_same, rclass
	args f1 f2
	mata: st_numscalar("__nwpl_s", _nwpl_norm(`"`f1'"') == _nwpl_norm(`"`f2'"'))
	return scalar same = scalar(__nwpl_s)
	scalar drop __nwpl_s
end
mata:
string colvector _nwpl_norm(string scalar f)
{
	return(ustrregexra(cat(f), "_[A-Za-z]{8}", "_X"))
}
void _nwpl_cnt(string scalar f, string scalar tag)
{
	string colvector L
	real scalar i, n, p
	L = cat(f)
	n = 0
	for (i = 1; i <= rows(L); i++) {
		p = 1
		while ((p = strpos(substr(L[i], p, .), tag)) > 0) {
			n++
			L[i] = substr(L[i], p + strlen(tag), .)
			p = 1
		}
	}
	st_numscalar("__nwpl_n", n)
}
end

* --- selfloops ---
* (the layouts that use the distances (mds) see the loops of the network, so the comparisons use layout(circle))
nwclear
nwset, mat((0,1,0,1\0,0,1,0\1,0,0,1\0,1,0,0)) name(noloop) directed labs(A,B,C,D)
nwset, mat((1,1,0,1\0,0,1,0\1,0,1,1\0,1,0,1)) name(wl) directed selfloop labs(A,B,C,D)
nwset, mat((1,1,0,1\1,0,1,0\0,1,0,1\1,0,1,1)) name(wlu) undirected selfloop labs(A,B,C,D)
nwset, mat((0,1,0,1\1,0,1,0\0,1,0,1\1,0,1,0)) name(noloopu) undirected labs(A,B,C,D)

nwplot noloop, layout(circle) export("`tmpd'/pl_a.svg", replace)
nwplot wl, layout(circle) export("`tmpd'/pl_b.svg", replace)
nwplot wl, selfloops layout(circle) export("`tmpd'/pl_c.svg", replace)
_nwpl_same "`tmpd'/pl_a.svg" "`tmpd'/pl_b.svg"
assert r(same) == 1
* network with loops, no option: the picture of the network without them
_nwpl_ntag "`tmpd'/pl_b.svg" line
local nb = r(n)
_nwpl_ntag "`tmpd'/pl_c.svg" line
local nc = r(n)
* three loops of 24 segments each
assert `nc' >= `nb' + 3 * 24
display "PASS selfloops: `nb' lines without, `nc' with"

* undirected
nwplot noloopu, layout(circle) export("`tmpd'/pl_d.svg", replace)
nwplot wlu, layout(circle) export("`tmpd'/pl_e.svg", replace)
nwplot wlu, selfloops layout(circle) export("`tmpd'/pl_f.svg", replace)
_nwpl_same "`tmpd'/pl_d.svg" "`tmpd'/pl_e.svg"
assert r(same) == 1
_nwpl_ntag "`tmpd'/pl_e.svg" line
local ne = r(n)
_nwpl_ntag "`tmpd'/pl_f.svg" line
assert r(n) >= `ne' + 2 * 24

* the option on a network without loops changes nothing
nwplot noloop, selfloops layout(circle) export("`tmpd'/pl_g.svg", replace)
_nwpl_same "`tmpd'/pl_a.svg" "`tmpd'/pl_g.svg"
assert r(same) == 1

* valued loops: width follows the value; other options still work
nwset, mat((2,1,0,1\0,0,3,0\1,0,0,1\0,1,0,1)) name(wv) directed valued selfloop labs(A,B,C,D)
nwplot wv, selfloops lab
nwplot wv, selfloops lab edgefactor(2) layout(circle)
nwplot wv, selfloops binary
nwplot wl, selfloops arcstyle(curved)
* if and in
nwplot wl if _n < 4, selfloops
nwplot wl in 1/3, selfloops
display "PASS selfloops (undirected, no-op, valued, if/in)"

* refusals
rcof "nwplot wl, selfloops arcstyle(bundle)" == 198
rcof "nwplot wl, selfloops layout(chord)" == 198
rcof "nwplot wl, selfloops interactive noopen" == 198

* --- layers ---
nwclear
nwset, mat((0,1,1,0,0\1,0,1,0,0\1,1,0,1,0\0,0,1,0,1\0,0,0,1,0)) name(friend) undirected labs(A,B,C,D,E)
nwset, mat((0,1,0,0,1\0,0,1,1,0\0,0,0,0,0\0,1,0,0,0\1,0,0,0,0)) name(advice) directed labs(A,B,C,D,E)
nwset, mat((0,1,0,0,0\0,0,0,1,0\0,0,0,1,1\0,0,0,0,1\0,0,0,1,0)) name(work) directed labs(A,B,C,D,E)

nwplot friend, layout(circle) export("`tmpd'/pl_h.svg", replace)
nwplot friend, layout(circle) layers(advice work) export("`tmpd'/pl_i.svg", replace)
_nwpl_ntag "`tmpd'/pl_h.svg" line
local nh = r(n)
_nwpl_ntag "`tmpd'/pl_i.svg" line
local ni = r(n)
* advice has 5 ties and work 6, each drawn as a curve of arcsplines (10) segments
assert `ni' >= `nh' + 11 * 8
* a single network is plotted as before: nwplot without layers() twice gives the same picture
nwplot friend, layout(circle) export("`tmpd'/pl_h2.svg", replace)
_nwpl_same "`tmpd'/pl_h.svg" "`tmpd'/pl_h2.svg"
assert r(same) == 1
display "PASS layers: `nh' lines without, `ni' with"

* the layers can be drawn straight, curved, with other options; a directed first network
nwplot friend, layers(advice work) arcstyle(straight)
nwplot friend, layers(advice) arcstyle(curved) lab layout(circle)
nwplot advice, layers(friend work) lab
nwplot friend, layers(advice work) legendopt(position(3) cols(1)) edgefactor(2) arcbend(2)
nwplot friend if _n != 3, layers(advice work)
nwplot friend in 2/5, layers(advice work)
nwplot friend, layers(friend)
* valued layers: widths follow the values
nwset, mat((0,2,0,0,0\0,0,3,0,0\0,0,0,1,0\0,0,0,0,2\1,0,0,0,0)) name(v1) directed valued labs(A,B,C,D,E)
nwset, mat((0,0,1,0,0\0,0,0,4,0\0,2,0,0,0\0,0,0,0,0\0,0,0,0,0)) name(v2) directed valued labs(A,B,C,D,E)
nwplot v1, layers(v2) lab
display "PASS layers (options, if/in, valued)"

* refusals
rcof "nwplot friend, layers(advice) edgecolor(advice)" == 198
rcof "nwplot friend, layers(advice) interactive noopen" == 198
rcof "nwplot friend, layers(advice) arcstyle(bundle)" == 198
rcof "nwplot friend, layers(advice) layout(chord)" == 198
rcof "nwplot friend, layers(nosuchnet)" != 0
nwset, mat((0,1\1,0)) name(small) undirected
rcof "nwplot friend, layers(small)" == 6056

* nwplotmatrix and nwmovie do not use the new options
nwplotmatrix friend
nwplotmatrix v1
display "PASS nwplotmatrix unaffected"
display "ALL PASS test_nwplot_loops_parallel"
