* nwgeodesic resistance and r(wiener), nwrandomwalk kemeny
cscript
do unw_core.do

* path a-b-c-d: resistance = distance, Wiener = Kirchhoff = 10; Kemeny 19/6
nwclear
nwset, mat((0,1,0,0\1,0,1,0\0,1,0,1\0,0,1,0)) name(p4) undirected
nwgeodesic p4
assert r(wiener) == 10
nwgeodesic p4, resistance
assert abs(r(kirchhoff) - 10) < 1e-9 & abs(r(diameter) - 3) < 1e-9
nwtomata _resistance, mat(R)
mata: assert(abs(R[1,4] - 3) < 1e-9 & abs(R[2,3] - 1) < 1e-9)
nwrandomwalk p4, kemeny
assert reldif(r(kemeny), 19/6) < 1e-10
* two parallel paths of length 2 give resistance 1
nwclear
nwset, mat((0,1,1,0\1,0,0,1\1,0,0,1\0,1,1,0)) name(c4) undirected
nwgeodesic c4, resistance name(rc)
nwtomata rc, mat(R)
mata: assert(abs(R[1,4] - 1) < 1e-9)
capture noisily nwgeodesic c4, resistance name(rc)
assert _rc == 483
nwgeodesic c4, resistance name(rc) replace
* directed network: ordered pairs in r(wiener); resistance needs sym
nwclear
nwset, mat((0,1,0\0,0,1\1,0,0)) name(cyc) directed
nwgeodesic cyc
assert r(wiener) == 9
capture noisily nwgeodesic cyc, resistance
assert _rc == 198
nwgeodesic cyc, resistance sym
assert abs(r(kirchhoff) - 2) < 1e-9
nwrandomwalk cyc, kemeny
assert abs(r(kemeny) - 1) < 1e-9
* disconnected
nwclear
nwset, mat((0,1,0\1,0,0\0,0,0)) name(d) undirected
nwgeodesic d
assert r(wiener) == -1
nwgeodesic d, unconnected(5)
assert r(wiener) == 11
nwgeodesic d, resistance
assert r(kirchhoff) == -1 & r(unconnected) == 2
nwgeodesic d, resistance unconnected(5) replace
assert abs(r(kirchhoff) - 11) < 1e-9
capture noisily nwrandomwalk d, kemeny
assert _rc == 498
capture noisily nwrandomwalk d, kemeny target(1)
assert _rc == 198
capture noisily nwrandomwalk d
assert _rc == 198
capture noisily nwgeodesic d, resistance plot
assert _rc == 198
capture noisily nwgeodesic d, resistance save(x)
assert _rc == 198
nwclear
nwset, mat((0,-1\-1,0)) name(neg) undirected
capture noisily nwgeodesic neg, resistance
assert _rc == 498
di "PASS test_sna2_distance"
