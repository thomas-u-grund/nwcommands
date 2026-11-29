cscript

* One node order for one set of node names: a network declared with the node names of a network in memory, listed in
* another order, takes over that order, so that commands which combine two networks by position combine the right
* nodes. Ties must stay between the same names whatever happens.

do unw_core.do

* ties of a network as a data set from - to - value, by node NAME (independent of the node order)
capture program drop _ties
program _ties
	args net file
	_nwsyntax `net', max(1) other(t)
	mata: _t_dump(*(`tnetobj'->get_matrix()), `tnetobj'->get_nodenames())
	sort from to
	quietly save `"`file'"', replace
end
capture mata: mata drop _t_dump()
mata:
void _t_dump(real matrix M, string rowvector names){
	string colvector nm, f, t
	real colvector v
	real scalar i, j, n
	nm = names'
	n = rows(nm)
	f = J(n*n, 1, "")
	t = f
	v = J(n*n, 1, .)
	for (i=1; i<=n; i++) {
		for (j=1; j<=n; j++) {
			f[(i-1)*n+j] = nm[i]
			t[(i-1)*n+j] = nm[j]
			v[(i-1)*n+j] = M[i,j]
		}
	}
	stata("quietly drop _all")
	st_addobs(n*n)
	(void) st_addvar("str40", ("from", "to"))
	(void) st_addvar("double", "value")
	st_sstore(., ("from","to"), (f,t))
	st_store(., "value", v)
}
end

capture program drop _nodelist
program _nodelist, rclass
	args net
	_nwsyntax `net', max(1) other(o)
	mata: st_local("o", invtokens(`onetobj'->get_nodenames()))
	return local order "`o'"
end

capture program drop _ref
program _ref
	nwclear
	clear
	nwset, mat((0,1,1,0,0,0\0,0,1,0,1,0\0,0,0,1,0,0\1,0,0,0,0,1\0,1,0,0,0,0\0,0,1,0,1,0)) directed name(one) labs(a, b, c, d, e, f)
	clear
end

* the same ties by name, with the nodes listed f e d c b a
mata: M1 = (0,1,1,0,0,0\0,0,1,0,1,0\0,0,0,1,0,0\1,0,0,0,0,1\0,1,0,0,0,0\0,0,1,0,1,0)
mata: M2 = M1[(6,5,4,3,2,1), (6,5,4,3,2,1)]

* ---- 1. mat() with labs() in another order, data cleared
_ref
nwset, mat(M2) directed name(two) labs(f, e, d, c, b, a)
_nodelist two
assert "`r(order)'" == "a b c d e f"
tempfile t1 t2
_ties one "`t1'"
_ties two "`t2'"
use "`t1'", clear
cf _all using "`t2'"
clear
nwcorrelate one two
assert reldif(r(corr), 1) < 1e-10
nwgenerate dif = one - two
nwsummarize dif
assert r(minval) == 0 & r(maxval) == 0

* ---- 2. an edge list typed in another order (node order is alphabetical either way)
_ref
input str1 s str1 r
"f" "e"
"f" "c"
"d" "f"
"d" "a"
"c" "d"
"b" "e"
"b" "c"
"e" "b"
"a" "c"
"a" "b"
end
nwset s r, edgelist directed name(el)
_nodelist el
assert "`r(order)'" == "a b c d e f"

* ---- 3. undirected, valued (with negative values) and selfloops
nwclear
clear
nwset, mat((0,2,-1\2,0,5\-1,5,0)) undirected name(u1) labs(x, y, z)
clear
nwset, mat((0,5,-1\5,0,2\-1,2,0)) undirected name(u2) labs(z, y, x)
_nodelist u2
assert "`r(order)'" == "x y z"
_ties u1 "`t1'"
_ties u2 "`t2'"
use "`t1'", clear
cf _all using "`t2'"
nwclear
clear
nwset, mat((7,1\0,0)) directed selfloop name(s1) labs(p, q)
clear
nwset, mat((0,0\1,7)) directed selfloop name(s2) labs(q, p)
_ties s1 "`t1'"
_ties s2 "`t2'"
use "`t1'", clear
cf _all using "`t2'"

* ---- 4. the names n1, n2, ... that nwset makes up are names like any other: matched by name
nwwebuse lazega, nwclear
clear
mata: R = J(71, 71, 0); R[10, 2] = 1
nwset, mat(R) directed name(plain)
_nodelist lazega_adv
local o "`r(order)'"
_nodelist plain
assert "`r(order)'" == "`o'"
* row 10 of the matrix is the node called n10, wherever it now stands
_nwsyntax plain, max(1) other(x)
mata: nm = `xnetobj'->get_nodenames(); M = editmissing(*`xnetobj'->get_matrix(), 0)
mata: assert(nm[selectindex(rowsum(M))] == "n10" & nm[selectindex(colsum(M))] == "n2" & sum(M) == 1)
* random networks all match, with each other and with a network of the same names
nwwebuse lazega, nwclear
set seed 8
forvalues i = 1/10 {
	clear
	nwrandom 71, prob(.1) name(r`i')
	_nodelist r`i'
	assert "`r(order)'" == "`o'"
}
nwclear
clear
forvalues i = 1/10 {
	nwrandom 12, prob(.3) name(s`i')
}
_nodelist s1
local o1 "`r(order)'"
forvalues i = 2/10 {
	_nodelist s`i'
	assert "`r(order)'" == "`o1'"
}
* rows without names belong to the nodes in the declared order, also when the network is then reordered
nwclear
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(base) labs(a, b, c)
clear
input str1 who
"c"
"b"
"a"
end
tempfile lg4
log using "`lg4'", replace text name(q)
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(rev) labs(c, b, a)
log close q
assert _nwnode == who
assert _nwnode[1] == "a" & _nwnode[3] == "c"
mata: assert(any(strpos(cat(st_local("lg4")), "taken to be node i")))
* the same for made-up names: row i of the data belongs to row i of the matrix (n_i)
nwwebuse lazega, nwclear
clear
quietly set obs 71
generate row = _n
mata: R = J(71, 71, 0); R[10, 2] = 1
nwset, mat(R) directed name(plain)
assert _nwnode == "n" + string(row)

* ---- 4b. commands that make a network from another one keep the node names with the ties
nwwebuse lazega, nwclear
_nodelist lazega_fr
local o "`r(order)'"
clear
nwconstraint lazega_fr, name(dc)
_nodelist dc
assert "`r(order)'" == "`o'"
clear
nwcorrelate lazega_fr, name(nodecorr)
_nodelist nodecorr
assert "`r(order)'" == "`o'"
clear
nwburt lazega_fr, dyadconstraint dyadredundancy
_nodelist dyadconstraint
assert "`r(order)'" == "`o'"
* dyadic constraint is positive only where the two are tied or share a contact: never between unconnected nodes
_nwsyntax lazega_fr, max(1) other(a)
_nwsyntax dyadconstraint, max(1) other(b)
mata: A = editmissing(*`anetobj'->get_matrix(), 0); A = (A + A') :> 0; C = editmissing(*`bnetobj'->get_matrix(), 0); _diag(C, 0)
mata: assert(sum((C :!= 0) :& !(A :| ((A * A) :> 0))) == 0)

* ---- 4c. nwdropnodes: attributes stay with their nodes when the remaining names are those of another network
nwclear
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(small) labs(c, b, a)
clear
nwset, mat((0,1,0,0\0,0,1,0\0,0,0,1\1,0,0,0)) directed name(big) labs(a, b, c, d)
generate keepme = _nwnode
generate wiped = _nwnode
nwdropnodes big, nodes(d) attributes(wiped)
_nodelist big
assert "`r(order)'" == "c b a"
quietly count if _nwnode != "" & _nwinclude == 1
assert r(N) == 3
assert keepme == _nwnode if _nwinclude == 1
assert wiped == _nwnode if wiped != ""
quietly count if wiped != ""
assert r(N) == 3

* ---- 5. different node names: nothing is reordered
_ref
nwset, mat(M2) directed name(other) labs(f, e, d, c, b, g)
_nodelist other
assert "`r(order)'" == "f e d c b g"
* more nodes
nwset, mat((0,1\1,0)) directed name(small) labs(b, a)
_nodelist small
assert "`r(order)'" == "b a"

* ---- 6. several networks: the order of the first; a network that already has the order of another stays
_ref
nwset, mat(M2) directed name(two) labs(f, e, d, c, b, a)
clear
nwset, mat(M2) directed name(three) labs(f, e, d, c, b, a)
_nodelist three
assert "`r(order)'" == "a b c d e f"

* ---- 7. nwpermute still permutes (it must not be put back)
_ref
set seed 3
nwpermute one, generate(perm1)
_nodelist perm1
assert "`r(order)'" == "a b c d e f"
nwcorrelate one perm1
assert abs(r(corr) - 1) > .01

* ---- 8. derived networks keep the order
_ref
nwduplicate one, name(copy)
nwtranspose one, generate(tr)
foreach n in copy tr {
	_nodelist `n'
	assert "`r(order)'" == "a b c d e f"
}

* ---- 9. a Pajek file that lists the vertices in another order
_ref
tempname fh
tempfile paj
file open `fh' using "`paj'.net", write replace text
file write `fh' "*Vertices 6" _n
local i 0
foreach v in f e d c b a {
	local ++i
	file write `fh' `"`i' "`v'""' _n
}
file write `fh' "*Arcs" _n
mata: st_local("arcs", "")
forvalues i = 1/6 {
	forvalues j = 1/6 {
		mata: st_local("x", strofreal(M2[`i', `j']))
		if `x' == 1 file write `fh' "`i' `j'" _n
	}
}
file close `fh'
* the network "one" is still in memory when the file is imported
clear
nwimport "`paj'.net", type(pajek) name(imp) nwappend
_nodelist one
assert "`r(order)'" == "a b c d e f"
_nodelist imp
assert "`r(order)'" == "a b c d e f"
tempfile i1 i2
_ties one "`i1'"
_ties imp "`i2'"
use "`i1'", clear
cf _all using "`i2'"
clear
* a one-mode projection takes the shared order too
nwclear
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(base) labs(p3, p2, p1)
clear
input str2 s str2 r
"p1" "g1"
"p2" "g1"
"p2" "g2"
"p3" "g2"
end
nwset s r, edgelist twomode name(tm)
nw2project tm, project(1) name(proj)
_nodelist proj
assert "`r(order)'" == "p3 p2 p1"

* ---- 10. nwsave and nwuse of networks saved in different orders
nwclear
clear
tempfile f2
nwset, mat(M2) directed name(two) labs(f, e, d, c, b, a)
nwsave "`f2'", replace
_ref
nwuse "`f2'", nwappend
_nodelist two
assert "`r(order)'" == "a b c d e f"
nwcorrelate one two
assert reldif(r(corr), 1) < 1e-10

* ---- 11. a temporal (event) network keeps who sent what, and when
nwclear
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(base) labs(c, a, b)
clear
input str1 s str1 r double t
"a" "b" 1
"b" "c" 2
"c" "a" 3
"a" "c" 4
end
nwset s r, edgelist directed eventtime(t) name(ev)
_nodelist ev
assert "`r(order)'" == "c a b"
_nwsyntax ev, max(1) other(e)
mata: E = *(`enetobj'->get_eventlist()); nm = `enetobj'->get_nodenames(); E = sort(E, 3)
mata: assert(nm[E[., 1]'] == ("a", "b", "c", "a"))
mata: assert(nm[E[., 2]'] == ("b", "c", "a", "c"))

* ---- 12. two-mode networks are left as they are
nwclear
clear
input str2 s str2 r
"p1" "o1"
"p2" "o1"
"p2" "o2"
end
nwfromedge s r, twomode name(tm)
_nodelist tm
local before "`r(order)'"
assert word("`before'", 1) == "p1"

* ---- 13. an edge list after a network whose order is not alphabetical (nwset and nwfromedge)
nwclear
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(base) labs(c, a, b)
clear
input str1 s str1 r
"c" "a"
"a" "b"
"b" "c"
end
nwset s r, edgelist directed name(viaset)
clear
input str1 s str1 r
"c" "a"
"a" "b"
"b" "c"
end
nwfromedge s r, name(viafrom) directed
foreach n in viaset viafrom {
	_nodelist `n'
	assert "`r(order)'" == "c a b"
	nwcorrelate base `n'
	assert reldif(r(corr), 1) < 1e-10
}

* ---- 14. nwnetworkdata and the importers rename placeholder nodes by position: a network with the names 1, 2, 3
* in memory must not reorder the placeholders first
nwclear
clear
nwset, mat((0,0,1\1,0,0\0,1,0)) directed name(num) labs(3, 1, 2)
clear
input str1 s str1 r
"x" "y"
"y" "z"
end
nwfromedge s r, name(xyz) directed
_nodelist xyz
assert "`r(order)'" == "x y z"

* ---- 15. renaming nodes until the names are those of another network
_ref
nwset, mat(M2) directed name(two) labs(f, e, d, c, b, g)
nwnoderename two, old(g) new(a)
_nodelist two
assert "`r(order)'" == "a b c d e f"
nwcorrelate one two
assert reldif(r(corr), 1) < 1e-10

display "test_nodeorder: all assertions passed"

* ---- 16. different node names: the commands that combine two networks say that nodes are matched by position
_ref
nwset, mat(M2) directed name(other) labs(f, e, d, c, b, g)
clear
tempfile lg
foreach cmd in "nwcorrelate one other" "nwqap one other, type(reg) permutations(10)" "nwgenerate s = one + other" {
	log using "`lg'", replace text name(p)
	`cmd'
	log close p
	mata: assert(any(strpos(cat(st_local("lg")), "do not have the same node names")))
}
nwcorrelate one other
assert r(corr) < .
* and say nothing for the same names
_ref
nwset, mat(M2) directed name(two) labs(f, e, d, c, b, a)
clear
log using "`lg'", replace text name(p)
nwcorrelate one two
nwqap one two, type(reg) permutations(10)
nwgenerate s = one + two
log close p
mata: assert(!any(strpos(cat(st_local("lg")), "do not have the same node names")))
display "test_nodeorder: position notes passed"

* ---- 17. made-up names are matched, so there is nothing to report
nwwebuse lazega, nwclear
clear
mata: R = J(71, 71, 0); R[1, 2] = 1
nwset, mat(R) directed name(plain)
clear
log using "`lg'", replace text name(p)
nwcorrelate lazega_adv plain
log close p
mata: assert(!any(strpos(cat(st_local("lg")), "node i of one is compared")))

* ---- 18. two-mode networks with the same names and modes share one node order
* (mat() with bipartite: the columns are the mode-1 nodes a, b; the rows the mode-2 nodes x, y, z)
nwclear
clear
mata: B = (1,0\1,1\0,0)
nwset, mat(B) bipartite name(m1) labs(a, b, x, y, z)
clear
* the same ties, with the nodes of each mode in reverse order
mata: B2 = B[(3,2,1), (2,1)]
nwset, mat(B2) bipartite name(m2) labs(b, a, z, y, x)
_nodelist m2
assert "`r(order)'" == "a b x y z"
tempfile m1t m2t
_ties m1 "`m1t'"
_ties m2 "`m2t'"
use "`m1t'", clear
cf _all using "`m2t'"
clear
nwgenerate d = m1 - m2
nwsummarize d
assert r(minval) == 0 & r(maxval) == 0
* saved, and loaded next to a network that lists the nodes in another order
nwclear
clear
tempfile tm
mata: B = (1,0\1,1\0,0); B2 = B[(3,2,1), (2,1)]
nwset, mat(B2) bipartite name(b2) labs(b, a, z, y, x)
nwsave "`tm'", replace
nwclear
clear
nwset, mat(B) bipartite name(b1) labs(a, b, x, y, z)
clear
nwuse "`tm'", nwappend
_nodelist b2
assert "`r(order)'" == "a b x y z"
_ties b1 "`m1t'"
_ties b2 "`m2t'"
use "`m1t'", clear
cf _all using "`m2t'"
* two edge lists of the same people and groups
nwclear
clear
input str2 s str2 r
"p2" "g2"
"p1" "g1"
"p1" "g2"
end
nwset s r, edgelist twomode name(el1)
clear
input str2 s str2 r
"p1" "g2"
"p2" "g1"
end
nwset s r, edgelist twomode name(el2)
_nodelist el1
local o1 "`r(order)'"
_nodelist el2
assert "`r(order)'" == "`o1'"
* the same names with other modes are other nodes: no reordering, but a note when combined
nwclear
clear
nwset, mat((1,0\0,1)) bipartite name(x1) labs(a, b, c, d)
clear
nwset, mat((1,0\0,1)) bipartite name(x2) labs(c, d, a, b)
_nodelist x2
assert "`r(order)'" == "c d a b"

* ---- 19. attributes belong to names across waves with a changing set of nodes
nwclear
clear
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(t1) labs(anna, ben, carl)
generate age = cond(_nwnode == "anna", 20, cond(_nwnode == "ben", 30, 40))
nwset, mat((0,1,0\0,0,1\1,0,0)) directed name(t2) labs(carl, dora, ben)
nwsync t2, label
assert _nwnode[1] == "carl" & age[1] == 40 & missing(age[2]) & age[3] == 30
assert _nwnode[4] == "anna" & age[4] == 20 & _nwinclude[4] == 0
nwsync t1, label
assert age[1] == 20 & age[2] == 30 & age[3] == 40
display "test_nodeorder: two-mode and changing node sets passed"
