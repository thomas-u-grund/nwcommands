cscript

do unw_core.do

nwclear
nwrandom 7, density(1) name(mynet1) 
nwreplace mynet1[2,3] = 99
nwvalue mynet1[2,3]
assert         r(value) == 99

nwreplace mynet1[.,3] = 55
nwvalue mynet1[1,3]
assert         r(value) == 55

nwreplace mynet1 = 77 ifego _n < 3
nwvalue mynet1[1,2]
assert r(value) == 77

nwvalue mynet1[4,5]
assert r(value) == 1

nwreplace mynet1 = 88 ifalter _n > 3
nwvalue mynet1[1,4]
assert r(value) == 88


nwrandom 7, density(1) name(mynet2)
nwreplace mynet1 = mynet2 * exp(mynet1)
nwvalue mynet1[2,3]
assert         r(value) < 2.76e+33
assert         r(value) > 2.74e+33

gen x = 2
nwreplace mynet1 = mynet1 * x * 2
nwvalue mynet1[2,3]
assert         r(value) < 1.104e+34
assert         r(value) > 1.102e+34

* moderate-severity pass, manipulation_transform group: r(symmetric)/
* r(valued) were computed but always wiped before nwreplace returned -
* the program was never declared rclass, and its own final nwsync call
* cleared the r()-results area first.
nwclear
nwset, mat((0,1\1,0)) name(rtest) undirected
nwreplace rtest = 5
assert r(symmetric) == 1
assert r(valued) == 1
di "=== r(symmetric)/r(valued) REGRESSION VERIFIED ==="

* Found while preparing this package's own Stata Journal submission
* (the article's generate/replace example hit this directly, via
* `nwcorrelate ..., permutations(100)' followed by `nwrandom ...
* undirected' occasionally producing a not-quite-symmetric matrix): the
* fix above only captured r(symmetric)/r(valued) into locals - it never
* exercised the branch where the correction actually FIRES (`_nwname
* ..., newdirected(false)'), which is itself a separate ado call that
* wipes r() the moment it runs. Only a bracket-replace that makes an
* undirected network's matrix genuinely asymmetric (one cell, not its
* mirror) triggers that branch; replacing the whole matrix at once
* (rtest above) never does, since _nwsyntax's own symmetrization keeps
* it symmetric throughout.
nwclear
nwset, mat((0,1\1,0)) name(rtest2) undirected
nwreplace rtest2[1,2] = 0
assert r(symmetric) == 0
assert r(valued) == 0
nwsummarize rtest2
* the matrix is no longer symmetric: the network is directed now
assert r(directed) == "true"
di "=== _nwname-clobbers-r() REGRESSION VERIFIED ==="

* --- failure paths: a name that isn't a loaded network is rejected via
* _nwsyntax's own "Network X not found" check (error 482); an
* out-of-range bracket subscript is rejected with this command's own
* "nwsubset ... invalid" error (198).
nwclear
nwset, mat((0,1\1,0)) name(replnet)
capture noisily nwreplace nonexistent = 5
assert _rc == 482

capture noisily nwreplace replnet[99,1] = 5
assert _rc == 198

* --- a selection by node names, in quotes
nwclear
nwset, mat((0,1,0,1\1,0,1,0\0,1,0,1\1,0,1,0)) directed name(lab) labs(Sophie, Gwen, Leh, Anna)
nwreplace lab["Sophie","Gwen"] = 7
nwvalue lab, ego(Sophie) alter(Gwen)
assert r(value) == 7
nwvalue lab, ego(Gwen) alter(Sophie)
assert r(value) == 1
* spaces, compound quotes and no space around =
nwreplace lab [ `"Leh"' , "Anna" ]=5
nwvalue lab, ego(Leh) alter(Anna)
assert r(value) == 5
* one name and one position, one name and "." (a whole row or column)
nwreplace lab["Anna",1] = 3
nwvalue lab[4,1]
assert r(value) == 3
nwreplace lab["Gwen",.] = .
nwtomata lab, mat(M)
mata: assert(missing(M[2, (1,3,4)]) == 3)
nwreplace lab[.,"Leh"] = 0
nwtomata lab, mat(M)
mata: assert(sum(M[(1,4), 3]) == 0)
* a condition after the value still applies
nwreplace lab["Sophie","Gwen"] = 9 if _n < 0
nwvalue lab[1,2]
assert r(value) == 7
* the positions work as before
nwreplace lab[1,2] = 2
nwvalue lab[1,2]
assert r(value) == 2
* an unknown name stops, and nothing changes
nwtomata lab, mat(B)
capture noisily nwreplace lab["Sophie","Nobody"] = 0
assert _rc == 111
nwtomata lab, mat(M)
mata: assert(M == B)
* a name without quotes is not a name
capture noisily nwreplace lab[Sophie,Gwen] = 0
assert _rc == 198
di "=== nwreplace by node names VERIFIED ==="
