cscript

* nwload ..., xvars with the node rows of another network in memory: when no row of the data belongs to a node of the
* loaded network, the data hold one row per node of that network (the rows of the other network hold names only and
* are not kept). Rows with variables of the user, and data in which some rows match, are kept as before.

do unw_core.do

* a 6-actor event network and a 3-actor network declared after it, with other actor names
clear
input str3 sender str3 receiver t
"a1" "a2" 1
"a3" "a4" 2
"a5" "a6" 3
"a2" "a1" 4
end
nwset sender receiver, eventtime(t) name(big)
clear
input str3 sender str3 receiver t
"x1" "x2" 1
"x1" "x3" 2
"x2" "x1" 3
end
nwset sender receiver, eventtime(t) name(small)
assert _N == 3

nwload big, xvars
assert _N == 6
qui count if _nwnode == ""
assert r(N) == 0
qui count if inlist(_nwnode, "a1", "a2", "a3", "a4", "a5", "a6")
assert r(N) == 6

* the other way round, and twice
nwload small, xvars
assert _N == 3
nwload small, xvars
assert _N == 3

* the same with a clear in between gives the same number of rows
clear
nwload big, xvars
assert _N == 6

* data with a variable of the user: its rows are kept
nwload small, xvars
gen myvar = _n
nwload big, xvars
assert _N == 9
qui count if !missing(myvar)
assert r(N) == 3

