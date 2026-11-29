// test_lostnames.do: _nwnode deleted or renamed (data that had node names and lost them). Commands that need the rows stop (they never give names to the
// user's rows by position); nwsync, id() and nwsync, byposition bring the names back.

version 17
clear all
nwclear
set more off

capture program drop _stops
program _stops
	// the command must stop with rc 459 and leave the data as they are
	datasignature set, reset
	capture noisily `0'
	assert _rc == 459
	datasignature confirm
end

capture program drop _nonames
program _nonames
	capture confirm variable _nwnode
	if _rc == 0 assert _nwnode == ""
end

capture program drop _club
program _club
	nwclear
	clear
	nwset, mat((0,1,0,0\0,0,1,0\0,0,0,1\1,0,0,0)) directed name(club) labs(anna, ben, carl, dora)
	generate age = cond(_nwnode == "anna", 20, cond(_nwnode == "ben", 30, cond(_nwnode == "carl", 40, 50)))
	generate who = _nwnode
end

capture program drop _right
program _right
	// every row carries its own name and values again, in node order
	nwsync club, label
	assert _nwnode == who if _nwinclude == 1
	assert age == cond(who == "anna", 20, cond(who == "ben", 30, cond(who == "carl", 40, 50)))
	assert _nwnode[1] == "anna" & _nwnode[4] == "dora"
end

tempfile lg

* ---- 1. renamed, then sorted: commands stop, id() brings the names back
_club
rename _nwnode person
gsort -age
log using "`lg'", replace text name(a)
_stops nwassortativity club, attribute(age)
log close a
mata: t = invtokens(cat(st_local("lg"))', " "); assert(strpos(t, "id(") > 0 & strpos(t, "byposition") > 0 & strpos(t, "removed") > 0)
_stops nwgenerate old = club if age > 20
_stops nwgenerate z = club * age
_stops nwdegree club, generate(outd ind)
_stops nwsync club, label
nwsync club, id(person)
assert _nwnode == person
_right
nwassortativity club, attribute(age)

* ---- 2. dropped, with a stable name variable of the user's own under any name; an unrelated one is refused
_club
drop _nwnode
gsort -age
generate nonsense = "x" + string(_n)
_stops nwsync club, id(nonsense)
nwsync club, id(who)
_right

* ---- 3. dropped, rows not moved: byposition
_club
drop _nwnode
_stops nwassortativity club, attribute(age)
nwsync club, byposition
_right

* ---- 4. keep that leaves _nwnode out
_club
keep age who
sort age
_stops nwassortativity club, attribute(age)
nwsync club, id(who)
_right

* ---- 5. blanked instead of deleted
_club
replace _nwnode = ""
_stops nwassortativity club, attribute(age)
nwsync club, id(who)
_right

* ---- 6. byposition refuses another number of rows, and data that have names
_club
capture noisily nwsync club, byposition
assert _rc == 110
drop _nwnode
drop in 4
_stops nwsync club, byposition
* id() with a missing row: the node without a row gets one at the next alignment
nwsync club, id(who)
assert _N == 4 & _nwnode[4] == "dora" & missing(age[4])

* ---- 7. id() with a name twice
_club
drop _nwnode
replace who = "anna" in 2
_stops nwsync club, id(who)
capture confirm variable _nwnode
assert _rc != 0

* ---- 8. other data that never had names are named by position, with a note; with only the package's own
* variables or none, rows are made
_club
clear
input age
20
30
40
50
end
log using "`lg'", replace text name(d)
nwassortativity club, attribute(age)
log close d
mata: assert(any(strpos(cat(st_local("lg")), "taken to be node")))
assert _nwnode[1] == "anna" & _nwnode[4] == "dora"
clear
nwdegree club, generate(outd ind)
assert _N == 4 & _nwnode[1] == "anna"
_club
drop _nwnode age who
nwdegree club, generate(outd ind)
assert _N == 4 & _nwnode[1] == "anna"
* a matrix without names: the same note, since its rows are taken as node i; generators say nothing
nwclear
clear
input age
20
30
40
end
log using "`lg'", replace text name(e)
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(plain)
log close e
mata: assert(any(strpos(cat(st_local("lg")), "taken to be node")))
assert _nwnode[1] == "n1" & age[3] == 40
nwclear
clear
input age
20
30
40
end
log using "`lg'", replace text name(f)
nwrandom 3, prob(.5) name(rnd)
nwpref 3, name(pref)
nwring 3, k(2) undirected name(ringnet)
log close f
mata: assert(!any(strpos(cat(st_local("lg")), "taken to be node")))

* clear and drop _all end the old data: what is loaded afterwards has lost nothing
_club
drop _all
quietly set obs 4
generate z = _n
nwassortativity club, attribute(z)

* ---- 9. declaring another network after the names were deleted: it is created, the rows are not named
_club
drop _nwnode
gsort -age
log using "`lg'", replace text name(b)
nwset, mat((0,1,0,0\0,0,1,0\0,0,0,1\1,0,0,0)) directed name(club2) labs(anna, ben, carl, dora)
log close b
mata: t = invtokens(cat(st_local("lg"))', " "); assert(strpos(t, "removed") > 0 & strpos(t, "nwsync") > 0)
* no row has a name
_nonames
assert who[1] == "dora" & age[1] == 50
_stops nwassortativity club2, attribute(age)
nwsync club2, id(who)
nwsync club2, label
assert _nwnode == who
* the same when the declared network is reordered to match the first (this crashed an earlier version)
_club
drop _nwnode
nwset, mat((0,0,0,1\1,0,0,0\0,1,0,0\0,0,1,0)) directed name(rev) labs(dora, carl, ben, anna)
_nonames
assert _N == 4 & who[1] == "anna"

* ---- 10. data that never had names: declaring names the rows by position (convenient), with a note
nwclear
clear
input age
20
30
40
end
log using "`lg'", replace text name(c)
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(new) labs(a, b, c)
log close c
mata: assert(any(strpos(cat(st_local("lg")), "taken to be node")))
assert _nwnode[1] == "a" & age[3] == 40
* a data set whose only variable is a blank _nwnode keeps its rows when named (and reordered)
nwclear
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(base) labs(a, b, c)
clear
quietly set obs 3
generate str1 _nwnode = ""
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(back) labs(c, b, a)
assert _N == 3

* ---- 11. saved without _nwnode and opened again: the mark is kept in the file
_club
drop _nwnode
tempfile f
quietly save "`f'"
clear
use "`f'", clear
_stops nwassortativity club, attribute(age)
nwsync club, id(who)
_right

* ---- 12. numeric identifiers: nodes n1, n2, n10 from an edge list with numbers
nwclear
clear
input ego alter
1 2
2 10
10 1
end
nwset ego alter, edgelist directed name(num)
generate id = real(subinstr(_nwnode, "n", "", 1))
generate val = id * 100
drop _nwnode
gsort -id
_stops nwassortativity num, attribute(val)
nwsync num, id(id)
nwsync num, label
assert val == real(subinstr(_nwnode, "n", "", 1)) * 100

* ---- 13. edge lists of the package have no node rows: no complaint afterwards
nwclear
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(e) labs(a, b, c)
nwtoedge e
nwdegree e, generate(outd ind)
nwclear
nwwebuse florentine, nwclear
nwtoedge flomarriage
clear
nwdegree flomarriage, generate(outd ind)

display as result "test_lostnames: all cases passed"
