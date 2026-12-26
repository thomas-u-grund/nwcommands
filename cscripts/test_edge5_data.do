* edge-testing round 5, data commands
clear all
do unw_core.do
set more off

* --- nwtoedge / nwrecode / nwtabulate keep tie values exact
mata: M = (0,16777217,1,0\100000004,0,0,0\0.123456789,0,0,123456789\0,1234567.25,0,0)
nwset, mat(M) name(n) directed labs(a,b,c,d)
nwtoedge n
assert n == 16777217 if _ego=="a" & _alter=="b"
assert n == 100000004 if _ego=="b" & _alter=="a"
assert n == 0.123456789 if _ego=="c" & _alter=="a"
assert n == 123456789 if _ego=="c" & _alter=="d"
assert n == 1234567.25 if _ego=="d" & _alter=="b"
clear
nwrecode n (1=2)
nwtomata n, mat(B)
mata: assert(B[1,2] == 16777217 & B[2,1] == 100000004 & B[3,1] == 0.123456789 & B[3,4] == 123456789 & B[1,3] == 2 & B[4,2] == 1234567.25)
nwrecode n (100000001/max = 1) (nonmissing = 0), generate(r)
nwtomata r, mat(B)
mata: _editmissing(B, 0); A = J(4,4,0); A[2,1] = 1; A[3,4] = 1; assert(B == A)
nwtabulate n
* values stored as float are matched and shown as typed
nwclear
clear
mata: M = (0,strtoreal("1.99999999999999x-004"),0\0,0,floatround(2.3)\0,0,0)
mata: M[1,2] = floatround(0.1)
nwset, mat(M) name(f) directed labs(a,b,c)
nwtoedge f
assert f == 0.1 if _ego=="a" & _alter=="b"
assert f == 2.3 if _ego=="b" & _alter=="c"
clear
nwrecode f (0.1=5)
nwtomata f, mat(B)
mata: assert(B[1,2] == 5 & B[2,3] == 2.3)

* --- nwcollapse by(): one node per group, values by brute force, fast and slow path
mata:
// values expected between the groups g of the nodes of X
real matrix t5_expect(real matrix X, real colvector G, string scalar stat)
{
	real matrix E, N
	real scalar i, j

	_editmissing(X, 0)
	E = J(5, 5, 0)
	N = J(5, 1, 0)
	for (i = 1; i <= rows(X); i++) {
		N[G[i]] = N[G[i]] + 1
		for (j = 1; j <= rows(X); j++) if (G[i] != G[j]) E[G[i], G[j]] = E[G[i], G[j]] + X[i, j]
	}
	if (stat == "max") return(E :> 0)
	if (stat == "mean") {
		N = N * N'
		_diag(N, 1)
		return(E :/ N)
	}
	return(E)
}

// the collapsed matrix C put into the order of the groups
real matrix t5_order(real matrix C, string scalar labels, string colvector nm, real colvector G)
{
	string rowvector labs
	real colvector P
	real scalar i, k

	labs = tokens(labels, ",")
	labs = select(labs, labs :!= ",")
	P = J(5, 1, .)
	for (k = 1; k <= 5; k++) for (i = 1; i <= rows(nm); i++) if (subinstr(labs[k], "new_", "") == nm[i]) P[G[i]] = k
	_editmissing(C, 0)
	return(C[P, P])
}
end

foreach und in undirected directed {
	nwclear
	clear
	set seed 11
	nwrandom 30, prob(.3) name(r) `und'
	nwload r
	gen g = ceil(runiform()*5)
	nwtomata r, mat(X)
	mata: G = st_data((1::30), "g")
	mata: nm = st_sdata((1::30), "_nwnode")
	foreach stat in sum mean max {
		foreach slow in "" 1 {
			global NW_COLLAPSE_SLOW "`slow'"
			capture nwdrop c
			nwload r
			capture drop g
			mata: (void) st_addvar("double", "g"); st_store((1::30), "g", G)
			nwcollapse (`stat') r, by(g) name(c)
			nwname c
			assert r(nodes) == 5
			local labs "`r(labs)'"
			nwtomata c, mat(C)
			mata: assert(mreldif(t5_order(C, st_local("labs"), nm, G), t5_expect(X, G, st_local("stat"))) < 1e-6)
		}
	}
	global NW_COLLAPSE_SLOW
}
nwclear
clear
nwset, mat((0,1\1,0)) name(k) undirected
capture nwcollapse k
assert _rc == 198

* --- nwegomerge keeps negative ties
nwclear
clear
nwset, mat((0,-3\-3,0)) name(s1) undirected labs(p,q)
nwegomerge s1, name(s)
nwtomata s, mat(B)
mata: _editmissing(B, 0); assert(B == (0,-3\-3,0))

* --- nwrandomwalk: missing ties and several components
nwclear
clear
nwset, mat((0,.,1\.,0,1\1,1,0)) name(m) undirected
nwrandomwalk m, target(n1) generate(h) silent
* path 1 - 3 - 2
assert h[1] == 0 & reldif(h[2], 4) < 1e-8 & reldif(h[3], 3) < 1e-8
nwclear
clear
mata: M = J(4,4,0); M[1,2]=1; M[2,1]=1; M[3,4]=1; M[4,3]=1
nwset, mat(M) name(d) undirected
foreach min in 1500 1 {
	mata: (void) crexternal("nw_hitting_cg_min_x"); *findexternal("nw_hitting_cg_min_x") = `min'
	nwrandomwalk d, target(n1) generate(h) silent replace
	assert h[1] == 0 & reldif(h[2], 1) < 1e-8 & h[3] >= . & h[4] >= .
	mata: rmexternal("nw_hitting_cg_min_x")
}

* --- two-mode edge list with blank identifiers
nwclear
clear
input str8 p str8 q v
a x 1
iso1 "" .
"" iso2 .
end
nwfromedge p q v, name(t) twomode
nwname t
assert r(nodes) == 4
assert "`r(labs)'" == "a,iso1,iso2,x"
assert "`r(modes)'" == "a=1,iso1=1,iso2=2,x=2"

* --- two-mode import with a network of the same names in another order in memory
clear
input str8 p str8 q v
a x 1
b y 2
c y 3
end
tempfile edges
save `edges'
mata:
// the modes and the tie values by node name, in the order of the names
string colvector t5_key(string scalar labels, string scalar modes, real matrix B)
{
	string rowvector labs
	string colvector out
	real scalar i, j

	labs = tokens(labels, ",")
	labs = select(labs, labs :!= ",")
	out = J(0, 1, "")
	for (i = 1; i <= cols(labs); i++) for (j = 1; j <= cols(labs); j++) {
		if (B[i, j] != 0 & B[i, j] < .) out = out \ (labs[i] + " " + labs[j] + " " + strofreal(B[i, j]))
	}
	labs = tokens(modes, ",")
	labs = select(labs, labs :!= ",")
	out = out \ labs'
	return(sort(out, 1))
}
end
foreach type in pajek gml graphml {
	nwclear
	use `edges', clear
	nwfromedge p q v, name(n) twomode
	qui nwname n
	local labs "`r(labs)'"
	local modes "`r(modes)'"
	nwtomata n, mat(W0)
	mata: k0 = t5_key(st_local("labs"), st_local("modes"), W0)
	local ext = cond("`type'" == "pajek", "net", "`type'")
	nwexport n, type(`type') fname(t5_two) replace
	nwclear
	clear
	nwset, mat(J(6,6,0)) name(other) labs(x,y,a,b,c,z) undirected
	nwdrop other
	nwset, mat(J(5,5,0)) name(other) labs(x,y,a,b,c) undirected
	clear
	nwimport t5_two.`ext', type(`type') name(imp) nwappend
	qui nwname imp
	local labs "`r(labs)'"
	local modes "`r(modes)'"
	nwtomata imp, mat(B)
	mata: assert(t5_key(st_local("labs"), st_local("modes"), B) == k0)
	erase t5_two.`ext'
}

* --- nwrandom census() with undirected
nwclear
clear
capture nwrandom 6, census(3 2) undirected
assert _rc == 198
nwrandom 6, census(3) undirected name(u)
nwtomata u, mat(B)
mata: _editmissing(B, 0); assert(sum(B) == 6 & B == B')

di "PASS: test_edge5_data"
