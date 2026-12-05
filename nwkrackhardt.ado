capture program drop nwkrackhardt
program nwkrackhardt, rclass
	version 12
	syntax [anything(name=netname)] [, silent]

	_nwsyntax `netname', max(1)
	_nw2guard `netname', cmd(nwkrackhardt)
	_nwsyntax `netname', max(1)
	local __net "`netname'"
	local __isdir = ("`directed'" == "true")
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	// the reachability matrix and a few working copies: about five n x n matrices
	_nwdenseguard, command(nwkrackhardt) nodes(`nodes') copies(5)

	tempname __nw_k
	mata: `__nw_k' = nwx_krack(`netobj')
	tempname c h hr e l
	scalar `c' = .
	scalar `h' = .
	scalar `hr' = .
	scalar `e' = .
	scalar `l' = .
	mata: st_numscalar("`c'", `__nw_k'[1]); st_numscalar("`h'", `__nw_k'[2]); st_numscalar("`hr'", `__nw_k'[3]); st_numscalar("`e'", `__nw_k'[4]); st_numscalar("`l'", `__nw_k'[5])
	mata: mata drop `__nw_k'

	return scalar N = `nodes'
	return scalar connectedness = `c'
	return scalar hierarchy = `h'
	return scalar hierarchy_recip = `hr'
	return scalar efficiency = `e'
	return scalar lubness = `l'
	return local network "`__net'"

	if "`silent'" == "" {
		di "{hline 52}"
		di "{txt}  Network name: {res}`__net'"
		di "{hline 52}"
		di "{txt}    Krackhardt's measures of hierarchy"
		di "{txt}{p 3 3 2}(ties are read as present or absent; `nodes' nodes" cond(`__isdir', "", "; undirected network: every tie counts in both directions") "){p_end}"
		di "{txt}    Connectedness {col 34}{res}" %10.6f `c'
		di "{txt}    Hierarchy (reachability) {col 34}{res}" %10.6f `h'
		di "{txt}    Hierarchy (1 - reciprocity) {col 34}{res}" %10.6f `hr'
		di "{txt}    Efficiency {col 34}{res}" %10.6f `e'
		di "{txt}    LUBness {col 34}{res}" %10.6f `l'
		if `__nmiss' > 0 {
			di "{txt}{p 3 3 2}(`__nmiss' missing ties treated as 0){p_end}"
		}
		if missing(`h') | missing(`e') | missing(`l') {
			di "{txt}{p 3 3 2}(a measure shown as . is not defined for this network, for example hierarchy without any asymmetric or mutual reachable pair, LUBness without a component of three nodes){p_end}"
		}
	}
end

capture mata: mata drop nwx_krack()
mata:
// Krackhardt's measures (sna::connectedness, hierarchy, efficiency, lubness). Returns a 1 x 5 vector:
// connectedness, hierarchy (reachability), hierarchy (1 - dyadic reciprocity), efficiency, LUBness. Not defined: missing.
real rowvector nwx_krack(pointer(class nw_def scalar) scalar p)
{
	real matrix A, S, R
	real colvector memb, csz, u, cnt
	real rowvector res
	real scalar n, i, j, k, nc, q, ncomp, mut, asy, nul, con, reqedge, maxv, edgec, viol, maxviol, c, found
	real colvector queue, mem

	A = editmissing(*(p->get_matrix()), 0)
	n = rows(A)
	A = (A :!= 0)
	for (i = 1; i <= n; i++) A[i, i] = 0
	res = J(1, 5, .)
	// weak components
	S = (A :| A')
	memb = J(n, 1, 0)
	nc = 0
	for (i = 1; i <= n; i++) {
		if (memb[i] != 0) continue
		nc++
		memb[i] = nc
		queue = i
		while (rows(queue) > 0) {
			j = queue[1]
			queue = (rows(queue) > 1 ? queue[|2 \ .|] : J(0, 1, .))
			for (k = 1; k <= n; k++) if (S[j, k] & memb[k] == 0) {
				memb[k] = nc
				queue = queue \ k
			}
		}
	}
	csz = J(nc, 1, 0)
	for (i = 1; i <= n; i++) csz[memb[i]] = csz[memb[i]] + 1
	// connectedness
	if (n <= 1) res[1] = 1
	else {
		con = 0
		for (q = 1; q <= nc; q++) con = con + csz[q] * (csz[q] - 1) / 2
		res[1] = con / (n * (n - 1) / 2)
	}
	// hierarchy as 1 - reciprocity of the dyads (sna: measure "reciprocity", dyadic)
	mut = 0; asy = 0
	for (i = 1; i < n; i++) for (j = i + 1; j <= n; j++) {
		if (A[i, j] & A[j, i]) mut++
		else if (A[i, j] | A[j, i]) asy++
	}
	nul = n * (n - 1) / 2 - mut - asy
	if (n > 1) res[3] = 1 - (mut + nul) / (n * (n - 1) / 2)
	// reachability (Warshall), the diagonal is 1
	R = A
	for (i = 1; i <= n; i++) R[i, i] = 1
	for (k = 1; k <= n; k++) R = R :| (R[., k] * R[k, .])
	// hierarchy of the reachability matrix, dyads with a reachability tie only (sna: measure "krackhardt")
	mut = 0; asy = 0
	for (i = 1; i < n; i++) for (j = i + 1; j <= n; j++) {
		if (R[i, j] & R[j, i]) mut++
		else if (R[i, j] | R[j, i]) asy++
	}
	if (mut + asy > 0) res[2] = 1 - mut / (mut + asy)
	// efficiency
	reqedge = 0; maxv = 0
	for (q = 1; q <= nc; q++) {
		reqedge = reqedge + csz[q] - 1
		maxv = maxv + (csz[q] - 1)^2
	}
	edgec = sum(A)
	if (maxv > 0) res[4] = 1 - (edgec - reqedge) / maxv
	// LUBness
	viol = 0; maxviol = 0
	R = (R :!= 0)
	for (q = 1; q <= nc; q++) {
		c = csz[q]
		if (c <= 2) continue
		mem = select((1::n), memb :== q)
		maxviol = maxviol + (c - 1) * (c - 2) / 2
		for (i = 1; i < c; i++) for (j = i + 1; j <= c; j++) {
			// upper bounds of the pair: the nodes that reach both; a least upper bound reaches every upper bound
			u = R[mem, mem[i]] :& R[mem, mem[j]]
			found = 0
			if (sum(u) > 0) {
				cnt = R[mem, mem] * u
				found = any((cnt :== sum(u)) :& u)
			}
			if (!found) viol++
		}
	}
	if (maxviol > 0) res[5] = 1 - viol / maxviol
	return(res)
}
end
