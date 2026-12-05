capture program drop nwcentral
program nwcentral, rclass
	version 12
	syntax [anything(name=netname)] , MEAsure(string) GENerate(string) [replace REVerse SYMmetrize BINary STANDardize ///
		BEta(real 1) ALpha(real 1) EXO(string) force silent]

	// generate() is required (suite-wide style: a command whose whole purpose is producing a variable has no default name)
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	capture confirm name `generate'
	if _rc {
		di "{err}generate() must be a valid variable name."
		exit 198
	}
	local __m = lower("`measure'")
	local __k = 0
	if "`__m'" == "harmonic"    local __k = 1
	if "`__m'" == "stress"      local __k = 2
	if "`__m'" == "load"        local __k = 3
	if "`__m'" == "information" local __k = 4
	if "`__m'" == "subgraph"    local __k = 5
	if "`__m'" == "alpha"       local __k = 6
	if "`__m'" == "bonpow"      local __k = 7
	if `__k' == 0 {
		di "{err}measure() must be one of harmonic, stress, load, information, subgraph, alpha, bonpow."
		exit 198
	}
	if "`standardize'" != "" & `__k' != 1 {
		di "{err}Option {bf:standardize} is available for measure(harmonic) only."
		exit 198
	}
	if "`exo'" != "" & `__k' != 6 {
		di "{err}Option {bf:exo()} is available for measure(alpha) only."
		exit 198
	}
	if "`reverse'" != "" & inlist(`__k', 2, 3, 4, 5) {
		di "{err}Option {bf:reverse} does not apply to measure(`__m')."
		exit 198
	}

	_nw2guard `netname', cmd(nwcentral)
	local netname "`r(net)'"
	_nwsyntax `netname', max(1)
	local __net "`netname'"
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	if `nodes' < 2 {
		di "{err}Centralities need a network with at least two nodes."
		exit 198
	}
	local __isdir0 = ("`directed'" == "true")
	local __isval = ("`valued'" == "true" & "`binary'" == "")

	// guards: dense matrices for information, subgraph, alpha, bonpow; searches from every node for the path measures
	if `__k' >= 4 {
		local __cp = 4
		if `__k' == 5 local __cp = 6
		_nwdenseguard, command(nwcentral) nodes(`nodes') copies(`__cp') `force' alternative(Use {bf:nwevcent}, {bf:nwpagerank} or {bf:nwdegree} for a large network.)
		// measured seconds at 20,000 nodes (cubic in the number of nodes)
		local __base = 600
		if `__k' == 4 local __base = 3200
		if `__k' == 5 local __base = 18000
		_nwtimeguard, command(nwcentral) nodes(`nodes') model(power) base(`__base') exponent(3) `force' alternative(Use {bf:nwevcent}, {bf:nwpagerank} or {bf:nwdegree} for a large network.)
	}
	else {
		local __rate = 3e6
		if `__k' == 1 local __rate = 5e6
		if `__k' == 1 & `__isval' local __rate = 4e5
		if `__k' == 3 local __rate = 2e6
		_nwtimeguard, command(nwcentral) nodes(`nodes') model(bfs) netobj(`netobj') rate(`__rate') ///
			alternative(Compute it for a part of the network (nwsubset), or use nwdegree, nwpagerank or nwevcent, which scale to millions of ties.) `force'
		if `__isval' & `__k' == 1 & `nodes' > 5000 & "`force'" == "" {
			di "{err}Harmonic centrality of a valued network on `nodes' nodes needs a weighted search from every node and is refused above 5000 nodes; option {bf:force} runs it anyway, {bf:binary} ignores the tie values."
			exit 484
		}
	}

	capture confirm variable `generate', exact
	if _rc == 0 & "`replace'" == "" {
		di "{err}Variable {bf:`generate'} already exists; specify {bf:replace}"
		exit 110
	}
	local __exov ""
	if "`exo'" != "" {
		capture confirm numeric variable `exo'
		if _rc {
			di "{err}exo() must be a numeric variable with one value per node."
			exit 198
		}
		if "`exo'" == "`generate'" {
			di "{err}exo() and generate() must be different variables."
			exit 198
		}
		local __exov "`exo'"
	}

	_nwsetobs `__net'
	_nwsyncrows `__net'
	_nwsyntax `__net', max(1)
	local __isdir = ("`directed'" == "true")
	local __sym = ("`symmetrize'" != "" & `__isdir')
	local __rev = ("`reverse'" != "")

	tempname __nw_c
	local __exovec = 0
	if "`__exov'" != "" {
		local __exovec = 1
		tempname __nw_exo
		mata: `__nw_exo' = st_data((1::`nodes'), "`__exov'")
	}
	else {
		tempname __nw_exo
		mata: `__nw_exo' = J(0, 1, .)
	}
	mata: `__nw_c' = nwx_central(`netobj', `__k', `__isdir', `__isval', `__sym', `__rev', `beta', `alpha', `__nw_exo')
	mata: mata drop `__nw_exo'
	if "`__nwx_singular'" == "1" {
		mata: mata drop `__nw_c'
		if `__k' == 4 {
			di "{err}The information matrix of this network is singular; information centrality is not defined."
		}
		else {
			di "{err}The matrix I - beta*A is singular for beta(`beta'); choose another value."
		}
		exit 498
	}
	if "`__nwx_exomiss'" == "1" {
		mata: mata drop `__nw_c'
		di "{err}exo() has a missing value."
		exit 416
	}
	if "`standardize'" != "" mata: `__nw_c' = `__nw_c' :/ (`nodes' - 1)
	capture drop `generate'
	qui gen double `generate' = .
	mata: st_store((1::`nodes'), "`generate'", `__nw_c')
	mata: mata drop `__nw_c'
	local __nm = proper("`__m'")
	if `__k' == 7 local __nm "Bonacich power"
	local __lab "`__nm' centrality"
	label variable `generate' "`__lab' (`__net')"

	return scalar N = `nodes'
	return local network "`__net'"
	return local measure "`__m'"
	return local generate "`generate'"

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__net'"
		di "{hline 40}"
		di "{txt}    `__nm' centrality"
		if `__k' == 1 {
			if `__isdir' & !`__sym' & !`__rev' di "{txt}{p 4 4 2}(directed network: sum of 1/distance from the node to every other node){p_end}"
			if `__isdir' & !`__sym' &  `__rev' di "{txt}{p 4 4 2}(directed network: sum of 1/distance from every other node to the node){p_end}"
			if `__isval' di "{txt}{p 4 4 2}(valued network: step cost 1/value^alpha, alpha = `alpha'){p_end}"
			if "`standardize'" != "" di "{txt}{p 4 4 2}(divided by nodes - 1){p_end}"
		}
		if inlist(`__k', 2, 3) {
			if `__isdir' & !`__sym' {
				di "{txt}{p 4 4 2}(directed network: shortest paths follow the direction of the ties; tie values ignored){p_end}"
			}
			else {
				di "{txt}{p 4 4 2}(shortest paths between all pairs; tie values ignored){p_end}"
			}
		}
		if `__k' == 4 {
			if `__isdir' di "{txt}{p 4 4 2}(directed network symmetrized: a tie in either direction, the larger of the two values){p_end}"
			if `__isval' di "{txt}{p 4 4 2}(valued network: tie values used as weights){p_end}"
		}
		if `__k' == 5 {
			if `__isdir' di "{txt}{p 4 4 2}(directed network symmetrized: a tie in either direction, the larger of the two values){p_end}"
			if `__isval' di "{txt}{p 4 4 2}(valued network: tie values used as weights){p_end}"
		}
		if inlist(`__k', 6, 7) {
			if `__k' == 6 di "{txt}{p 4 4 2}(beta = `beta'; x = (I - beta A') x0, walks arriving at the node, x0 = " cond(`__exovec', "`__exov'", "1") "){p_end}"
			if `__k' == 7 di "{txt}{p 4 4 2}(beta = `beta'; (I - beta A)^-1 A 1 scaled to a sum of squares equal to the number of nodes){p_end}"
			if `__isdir' & `__rev' di "{txt}{p 4 4 2}(reversed: the direction of the ties is turned around){p_end}"
			if `__isval' di "{txt}{p 4 4 2}(valued network: tie values used as weights){p_end}"
		}
		if `__sym' & inlist(`__k', 1, 2, 3, 6, 7) di "{txt}{p 4 4 2}(directed network symmetrized: the larger of the two directions of a tie){p_end}"
		if `__nmiss' > 0 di "{txt}{p 4 4 2}(`__nmiss' missing ties treated as 0){p_end}"
		summarize `generate'
	}
	capture nwdrop __nw1m
end

capture mata: mata drop nwx_central()
mata:
// Classic centralities. kind: 1 harmonic, 2 stress, 3 load, 4 information, 5 subgraph, 6 alpha, 7 bonpow.
// Locals set in the calling ado: __nwx_singular, __nwx_exomiss.
real colvector nwx_central(pointer(class nw_def scalar) scalar p, real scalar kind, real scalar directed,
	real scalar valued, real scalar sym, real scalar rev, real scalar beta, real scalar alpha, real colvector exo)
{
	real matrix A, M, el, V
	real colvector x, c, d, s, ix
	real rowvector L
	real scalar n, ev

	n = p->get_nodes()
	st_local("__nwx_singular", "0")
	st_local("__nwx_exomiss", "0")
	if (kind <= 3) {
		el = p->edgelist()
		return(nwx_pathcent(el, n, directed, kind, valued, sym, rev, alpha))
	}
	A = *(p->get_matrix())
	A = editmissing(A, 0)
	if (!valued) A = (A :!= 0)
	_diag(A, 0)
	if (sym) A = A + (A' :> A) :* (A' - A)
	if (kind == 4) {
		// Stephenson and Zelen (1989) as sna::infocent: the larger of the two directions of a tie, isolates scored 0,
		// n counts every node; matrix with 1 - a_ij off the diagonal (1 where there is no tie) and 1 + degree on it
		if (directed) A = A + (A' :> A) :* (A' - A)
		d = rowsum(A)
		s = (rowsum(A :!= 0) :== 0) :& (colsum(A :!= 0)' :== 0)
		M = 1 :- A
		M = M :* (A :!= 0) + (A :== 0)
		_diag(M, 1 :+ d)
		ix = selectindex(!s)
		c = J(n, 1, 0)
		if (rows(ix) > 0) {
			M = M[ix, ix]
			V = luinv(M)
			if (hasmissing(V)) {
				st_local("__nwx_singular", "1")
				return(c)
			}
			x = 1 :/ (diagonal(V) :+ (sum(diagonal(V)) :- 2 :* rowsum(V)) :/ n)
			c[ix] = x
		}
		return(c)
	}
	if (kind == 5) {
		// diagonal of the matrix exponential of the symmetrized adjacency matrix (Estrada and Rodriguez-Velazquez 2005)
		if (directed) A = A + (A' :> A) :* (A' - A)
		symeigensystem(A, V, L)
		return(rowsum((V :* V) :* exp(L)))
	}
	// alpha and bonpow
	if (rev) A = A'
	if (kind == 6) {
		// igraph::alpha_centrality: x = (I - beta A') x0, walks arriving at the node
		if (rows(exo) == 0) x = J(n, 1, 1)
		else {
			if (hasmissing(exo)) {
				st_local("__nwx_exomiss", "1")
				return(J(n, 1, 0))
			}
			x = exo
		}
		c = lusolve(I(n) - beta * A', x)
		if (hasmissing(c)) st_local("__nwx_singular", "1")
		return(c)
	}
	// bonpow: sna::bonpow, (I - beta A)^-1 A 1, scaled to sum of squares n
	c = lusolve(I(n) - beta * A, rowsum(A))
	if (hasmissing(c)) {
		st_local("__nwx_singular", "1")
		return(c)
	}
	ev = sum(c :^ 2)
	if (ev > 0) c = c :* sqrt(n / ev)
	return(c)
}

end

capture mata: mata drop nwx_pathcent()
mata:
// Path-based measures: 1 harmonic (igraph::harmonic_centrality; a valued network gets step cost 1/value^alpha),
// 2 stress (sna::stresscent: number of shortest paths through the node, as intermediate; ordered pairs for a
// directed network, unordered for an undirected one), 3 load (sna::loadcent: Goh et al. 2001 packet load, counting
// all ordered pairs and the endpoints, every reached node holding one packet of its own).
real colvector nwx_pathcent(real matrix el, real scalar n, real scalar directed, real scalar kind,
	real scalar valued, real scalar sym, real scalar rev, real scalar alpha)
{
	real colvector eu, ev, ew, keep, rp, rrp, rci, res, dist, sig, qu, cc, done, o
	real scalar m, s, h, tl, u, k, v, w, e, dn, best, bi, npred, p
	real matrix tmp

	if (rows(el) == 0) return(J(n, 1, 0))
	eu = el[., 1]; ev = el[., 2]; ew = el[., 3]
	keep = selectindex((eu :!= ev) :& (ew :!= 0) :& (ew :< .))
	if (rows(keep) == 0) return(J(n, 1, 0))
	eu = eu[keep]; ev = ev[keep]; ew = ew[keep]
	if (!directed | sym) {
		tmp = (eu, ev, ew) \ (ev, eu, ew)
		tmp = sort(tmp, (1, 2, -3))
		keep = J(rows(tmp), 1, 1)
		if (rows(tmp) > 1) keep[|2 \ rows(tmp)|] = (tmp[|2, 1 \ rows(tmp), 1|] :!= tmp[|1, 1 \ rows(tmp) - 1, 1|]) :| (tmp[|2, 2 \ rows(tmp), 2|] :!= tmp[|1, 2 \ rows(tmp) - 1, 2|])
		tmp = tmp[selectindex(keep), .]
		eu = tmp[., 1]; ev = tmp[., 2]; ew = tmp[., 3]
	}
	if (rev & kind == 1) {
		tmp = eu
		eu = ev
		ev = tmp
	}
	if (kind == 1 & valued) ew = 1 :/ abs(ew) :^ alpha
	else ew = J(rows(eu), 1, 1)
	m = rows(eu)
	tmp = sort((eu, ev, ew), (1, 2))
	eu = tmp[., 1]; ev = tmp[., 2]; ew = tmp[., 3]
	rp = J(n + 1, 1, 0)
	for (k = 1; k <= m; k++) rp[eu[k] + 1] = rp[eu[k] + 1] + 1
	for (k = 1; k <= n; k++) rp[k + 1] = rp[k + 1] + rp[k]
	// reverse CSR (tails of arcs into each node), needed by load
	rrp = J(n + 1, 1, 0)
	rci = J(m, 1, 0)
	if (kind == 3) {
		for (k = 1; k <= m; k++) rrp[ev[k] + 1] = rrp[ev[k] + 1] + 1
		for (k = 1; k <= n; k++) rrp[k + 1] = rrp[k + 1] + rrp[k]
		o = rrp[|1 \ n|]
		for (k = 1; k <= m; k++) {
			o[ev[k]] = o[ev[k]] + 1
			rci[o[ev[k]]] = eu[k]
		}
	}
	res = J(n, 1, 0)
	dist = J(n, 1, .)
	sig = J(n, 1, 0)
	qu = J(n, 1, 0)
	cc = J(n, 1, 0)
	for (s = 1; s <= n; s++) {
		dist[.] = J(n, 1, .)
		dist[s] = 0
		if (kind == 1 & valued) {
			done = J(n, 1, 0)
			while (1) {
				best = .; bi = 0
				for (k = 1; k <= n; k++) {
					if (!done[k] & dist[k] < best) {
						best = dist[k]
						bi = k
					}
				}
				if (bi == 0) break
				done[bi] = 1
				if (bi != s) res[s] = res[s] + 1 / best
				for (e = rp[bi] + 1; e <= rp[bi + 1]; e++) {
					v = ev[e]
					if (!done[v]) {
						dn = best + ew[e]
						if (dist[v] >= . | dn < dist[v]) dist[v] = dn
					}
				}
			}
			continue
		}
		sig[.] = J(n, 1, 0)
		sig[s] = 1
		h = 1; tl = 1; qu[1] = s
		while (h <= tl) {
			u = qu[h]; h++
			for (e = rp[u] + 1; e <= rp[u + 1]; e++) {
				v = ev[e]
				if (dist[v] >= .) {
					dist[v] = dist[u] + 1
					sig[v] = sig[u]
					qu[++tl] = v
				}
				else if (dist[v] == dist[u] + 1) sig[v] = sig[v] + sig[u]
			}
		}
		if (kind == 1) {
			for (k = 2; k <= tl; k++) res[s] = res[s] + 1 / dist[qu[k]]
			continue
		}
		cc[.] = J(n, 1, 0)
		if (kind == 2) {
			// c(u): number of shortest-path continuations from u to nodes beyond it; the paths from s through u: sig(u) c(u)
			for (k = tl; k >= 1; k--) {
				u = qu[k]
				for (e = rp[u] + 1; e <= rp[u + 1]; e++) {
					w = ev[e]
					if (dist[w] == dist[u] + 1) cc[u] = cc[u] + 1 + cc[w]
				}
				if (u != s) res[u] = res[u] + sig[u] * cc[u]
			}
		}
		else {
			for (k = tl; k >= 1; k--) {
				v = qu[k]
				cc[v] = cc[v] + 1
				res[v] = res[v] + cc[v]
				if (v == s) continue
				npred = 0
				for (e = rrp[v] + 1; e <= rrp[v + 1]; e++) {
					if (dist[rci[e]] == dist[v] - 1) npred++
				}
				for (e = rrp[v] + 1; e <= rrp[v + 1]; e++) {
					p = rci[e]
					if (dist[p] == dist[v] - 1) cc[p] = cc[p] + cc[v] / npred
				}
			}
		}
	}
	// an undirected network counts every pair twice in the ordered-pair sums of stress
	if (kind == 2 & (!directed | sym)) res = res :/ 2
	return(res)
}
end
