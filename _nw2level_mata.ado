* version 1.0.0 _nw2level_mata - Mata functions of nw2level (network-level indices of a two-mode network, after R bipartite::networklevel)
* Copyright (C) 2026 Thomas U. Grund
* This file is part of nwcommands (GPL-3, see the file LICENSE).
* The Mata code lives here (not in the nwcommands library) so that nw2level adds no function to lnwcommands.mlib. nw2level runs
* this file whenever nw2l_all() is not in memory (first call of a session, or after -clear mata-).
mata:

real scalar nw2l_median(real colvector x)
{
	real colvector y
	real scalar n
	y = sort(x, 1)
	n = rows(y)
	return(mod(n, 2) ? y[(n + 1) / 2] : (y[n / 2] + y[n / 2 + 1]) / 2)
}

// entropy -sum(p log p) over the cells with p > 0
real scalar nw2l_ent(real matrix P)
{
	real matrix Q
	Q = select(vec(P), vec(P) :> 0)
	if (length(Q) == 0) return(0)
	return(-sum(Q :* ln(Q)))
}

// drop the empty rows and columns (R: bipartite::empty)
real matrix nw2l_empty(real matrix W)
{
	real colvector r, c
	r = selectindex(rowsum(W) :!= 0)
	c = selectindex(colsum(W)' :!= 0)
	if (length(r) == 0 | length(c) == 0) return(J(length(r), length(c), 0))
	return(W[r, c])
}

// number of connected components and the sizes of the components (rows plus columns) of the bipartite graph of W (all nodes)
real colvector nw2l_compsize(real matrix W)
{
	real scalar n1, n2, n, i, j, k, ncomp, head, tail, u
	real colvector lab, queue, sz
	n1 = rows(W)
	n2 = cols(W)
	n = n1 + n2
	lab = J(n, 1, 0)
	ncomp = 0
	sz = J(0, 1, 0)
	for (k = 1; k <= n; k++) {
		if (lab[k] != 0) continue
		ncomp++
		lab[k] = ncomp
		queue = J(n, 1, 0)
		head = 1
		tail = 1
		queue[1] = k
		while (head <= tail) {
			u = queue[head++]
			if (u <= n1) {
				for (j = 1; j <= n2; j++) if (W[u, j] > 0 & lab[n1 + j] == 0) {
					lab[n1 + j] = ncomp
					queue[++tail] = n1 + j
				}
			}
			else {
				for (i = 1; i <= n1; i++) if (W[i, u - n1] > 0 & lab[i] == 0) {
					lab[i] = ncomp
					queue[++tail] = i
				}
			}
		}
		sz = sz \ tail
	}
	return(sz)
}

// stable order, decreasing in the key(s) given as the columns of K
real colvector nw2l_orderdec(real matrix K)
{
	real matrix M
	real scalar j
	M = -K, (1::rows(K))
	return(order(M, 1..cols(M)))
}

// weighted NODF of vegan::nestednodf(web, order = TRUE, weighted = TRUE) as a percentage
real scalar nw2l_wnodf(real matrix W)
{
	real matrix C
	real colvector rfill, cfill, ro, co
	real scalar nr, nc, i, j, s, tot
	rfill = rowsum(W :> 0)
	cfill = colsum(W :> 0)'
	ro = nw2l_orderdec((rfill, rowsum(W)))
	co = nw2l_orderdec((cfill, colsum(W)'))
	C = W[ro, co]
	rfill = rfill[ro]
	cfill = cfill[co]
	nr = rows(C)
	nc = cols(C)
	tot = 0
	for (i = 1; i < nr; i++) for (j = i + 1; j <= nr; j++) {
		if (rfill[i] <= rfill[j] | rfill[i] == 0 | rfill[j] == 0) continue
		tot = tot + sum((C[i, ] :- C[j, ] :> 0) :& (C[j, ] :> 0)) / sum(C[j, ] :> 0)
	}
	for (i = 1; i < nc; i++) for (j = i + 1; j <= nc; j++) {
		if (cfill[i] <= cfill[j] | cfill[i] == 0 | cfill[j] == 0) continue
		tot = tot + sum((C[, i] :- C[, j] :> 0) :& (C[, j] :> 0)) / sum(C[, j] :> 0)
	}
	return(100 * tot / (nc * (nc - 1) / 2 + nr * (nr - 1) / 2))
}

// Bluethgen's d' of the rows of W (bipartite::dfun with abuns = NULL); ties of the integer search take the first candidate
real colvector nw2l_dprime(real matrix W)
{
	real colvector q, cs, dprime, xx
	real matrix X
	real scalar i, j, n, nit, k, xsum, best, dmin, draw, dmax, restuse
	real scalar tot
	real rowvector x, xn, p1, dstep, dchk, qq, pi1, sel
	n = rows(W)
	cs = colsum(W)'
	tot = sum(W)
	q = cs :/ tot
	qq = q'
	dprime = J(n, 1, .)
	for (i = 1; i <= n; i++) {
		x = W[i, ]
		xn = floor(q' :* sum(x))
		restuse = sum(x) - sum(xn)
		nit = floor(abs(restuse - 1) + 1e-10) + 1    // the length of R's 1:restuse (1, 0 when restuse is 0)
		for (j = 1; j <= nit; j++) {
			xsum = sum(xn)
			p1 = xn :/ (xsum + 1)
			// all columns at once (a column without ties adds nothing)
			dstep = editmissing(p1 :* ln(p1 :/ qq), 0)
			pi1 = (xn :+ 1) :/ (xsum + 1)
			dchk = (pi1 :* ln(pi1 :/ qq) :+ sum(dstep)) - dstep
			sel = selectindex((xn :< cs') :& (dchk :< .))
			if (length(sel) > 0) {
				// the first column with the smallest value
				best = sel[selectindex(dchk[sel] :== min(dchk[sel]))[1]]
				xn[best] = xn[best] + 1
			}
		}
		// d of the minimal and of the observed row
		draw = 0
		for (k = 1; k <= cols(x); k++) if (x[k] > 0) draw = draw + (x[k] / sum(x)) * ln((x[k] / sum(x)) / qq[k])
		dmin = 0
		for (k = 1; k <= cols(x); k++) if (xn[k] > 0) dmin = dmin + (xn[k] / sum(xn)) * ln((xn[k] / sum(xn)) / qq[k])
		dmax = ln(tot / sum(x))
		if (draw < dmin) dmin = draw
		dprime[i] = (draw - dmin) / (dmax - dmin)
	}
	return(dprime)
}

// H2' of Bluethgen et al. (2006), bipartite::H2fun (the tie-breaking draws of R take the first candidate here)
real scalar nw2l_h2(real matrix W, real scalar intg)
{
	real scalar tot, H2unc, H2max, H2imp, H2min, mn, gd, nr, nc, best, trow, thcol, mr, mc, scnd, thrd, i, j, k, rmax, cmax, v
	real colvector rs, cs, rsrest, csrest
	real matrix EX, NW, DF, FULL, OK, SM, NM, FST, GD, LG
	real scalar filled, level, pos, first
	real colvector rfull, cfull, cand, key
	rs = rowsum(W)
	cs = colsum(W)'
	tot = sum(W)
	nr = rows(W)
	nc = cols(W)
	H2unc = nw2l_ent(W :/ tot)
	EX = rs * (cs' :/ tot)
	if (!intg) {
		H2max = nw2l_ent(EX :/ tot)
		NW = EX
	}
	else {
		// fill up to the total, one unit at a time, as bipartite::H2fun does: among the open cells (row and column not full) with the
		// smallest count, the one with the largest difference to its expectation (first in column order). The first step
		// compares the expectations themselves. The cells of one count level are sorted once.
		NW = floor(EX)
		filled = sum(NW)
		rfull = (rowsum(NW) :== rs)
		cfull = (colsum(NW)' :== cs)
		level = .
		cand = J(0, 1, 0)
		pos = 1
		first = 1
		while (filled < tot) {
			while (pos <= rows(cand)) {
				best = cand[pos]
				i = mod(best - 1, nr) + 1
				j = floor((best - 1) / nr) + 1
				if (!rfull[i] & !cfull[j]) break
				pos++
			}
			if (pos > rows(cand) | first) {
				OK = J(nr, nc, 1) - ((rfull * J(1, nc, 1)) :| (J(nr, 1, 1) * cfull'))
				level = min(select(vec(NW), vec(OK)))
				cand = selectindex(vec(OK :& (NW :== level)))
				key = vec(EX)
				if (!first) key = key :- level
				key = key[cand]
				cand = cand[order((-key, cand), (1, 2))]
				pos = 1
				best = cand[1]
				i = mod(best - 1, nr) + 1
				j = floor((best - 1) / nr) + 1
			}
			NW[i, j] = NW[i, j] + 1
			filled = filled + 1
			rfull[i] = (sum(NW[i, ]) == rs[i])
			cfull[j] = (sum(NW[, j]) == cs[j])
			if (first) {
				first = 0
				cand = J(0, 1, 0)
				pos = 1
			}
			else pos++
		}
		H2max = nw2l_ent(NW :/ tot)
		if (max(EX) > 0.3679 * tot) {
			// R repeats this step 500 times on the same start matrix; every repetition gives the same result
			NM = NW
			DF = EX - NM
			GD = (DF :== min(DF))
			if (sum(GD) > 1) {
				LG = (NM :== max(select(vec(NM), vec(GD))))
				FST = GD :& LG
			}
			else FST = GD
			k = selectindex(vec(FST))
			k = k[1]
			i = mod(k - 1, nr) + 1
			j = floor((k - 1) / nr) + 1
			NM[i, j] = NM[i, j] - 1
			trow = selectindex(rowsum(FST) :> 0)
			trow = trow[1]
			thcol = selectindex(colsum(FST)' :> 0)
			thcol = thcol[1]
			mr = max(DF[trow, ])
			mc = max(DF[, thcol])
			if (mr >= mc) {
				scnd = selectindex((DF[trow, ] :== mr)')
				scnd = scnd[1]
				NM[trow, scnd] = NM[trow, scnd] + 1
				thrd = selectindex(DF[, scnd] :== min(DF[, scnd]))
				thrd = thrd[1]
				NM[thrd, scnd] = NM[thrd, scnd] - 1
				NM[thrd, thcol] = NM[thrd, thcol] + 1
			}
			else {
				scnd = selectindex(DF[, thcol] :== mc)
				scnd = scnd[1]
				NM[scnd, thcol] = NM[scnd, thcol] + 1
				thrd = selectindex((DF[scnd, ] :== min(DF[scnd, ]))')
				thrd = thrd[1]
				NM[scnd, thrd] = NM[scnd, thrd] - 1
				NM[trow, thrd] = NM[trow, thrd] + 1
			}
			NW = NM
		}
	}
	H2imp = nw2l_ent(NW :/ tot)
	H2max = (intg & H2max >= H2imp ? H2max : H2imp)
	// minimal entropy given the marginals: greedy filling
	NW = J(nr, nc, 0)
	rsrest = rs
	csrest = cs
	while (round(sum(rsrest) * 1e10) / 1e10 != 0) {
		rmax = max(rsrest)
		cmax = max(csrest)
		i = selectindex(rsrest :== rmax)
		i = i[1]
		j = selectindex(csrest :== cmax)
		j = j[1]
		NW[i, j] = min((rmax, cmax))
		rsrest[i] = rs[i] - sum(NW[i, ])
		csrest[j] = cs[j] - sum(NW[, j])
	}
	H2min = nw2l_ent(NW :/ sum(NW))
	if (H2unc < H2min) H2min = H2unc
	if (H2max < H2unc) H2max = H2unc
	return((H2max - H2unc) / (H2max - H2min))
}

// 1 - effective numbers: per-column Shannon entropy of the column proportions
real rowvector nw2l_colent(real matrix W)
{
	real rowvector h
	real scalar j
	h = J(1, cols(W), 0)
	for (j = 1; j <= cols(W); j++) if (colsum(W[, j]) != 0) h[j] = nw2l_ent(W[, j] :/ colsum(W[, j]))
	return(h)
}

// maximal C-score of two columns with a and b ones among n rows (the checkerboard arrangement of bipartite::C.score)
real scalar nw2l_cmax(real scalar a, real scalar b, real scalar n)
{
	real matrix res
	real colvector v, z
	real scalar k, rem, h, A, B, J2
	// both columns at most half full (the usual case in a sparse network): the ones never share a row
	if (a <= n / 2 & b <= n / 2) return((a == 0 | b == 0) ? 0 : a * b)
	res = J(n, 2, 0)
	if (!(a == 0 | b == 0 | a == n | b == n)) {
		if (a <= n / 2) {
			for (k = 1; k <= a; k++) res[2 * k - 1, 1] = 1
		}
		else {
			h = floor(n / 2)
			for (k = 1; k <= h; k++) res[2 * k - 1, 1] = 1
			rem = a - sum(res[, 1])
			z = selectindex(res[, 1] :== 0)
			for (k = 0; k < rem; k++) res[z[rows(z) - k], 1] = 1
		}
		if (b <= n / 2) {
			for (k = 1; k <= b; k++) res[2 * k, 2] = 1
		}
		else {
			h = floor(n / 2)
			for (k = 1; k <= h; k++) res[2 * k, 2] = 1
			rem = b - sum(res[, 2])
			z = selectindex(res[, 2] :== 0)
			for (k = 0; k < rem; k++) res[z[rows(z) - k], 2] = 1
		}
	}
	A = sum(res[, 1])
	B = sum(res[, 2])
	J2 = sum(res[, 1] :* res[, 2])
	return((A - J2) * (B - J2))
}

// weighted cluster coefficient of two-mode networks of Opsahl (2013), arithmetic-mean weight (tnet::clustering_tm, "am"):
// rows of W play the part of the nodes i (tnet's first column), columns the part of the primary nodes
real scalar nw2l_wcc(real matrix W)
{
	real matrix B, C
	real scalar n1, i1, i2, p1, p2, num, den, a, b
	real rowvector c1, c2
	real colvector i3, am
	pointer(real colvector) rowvector N
	B = (W :> 0)
	// N[b]: the rows tied to column b, so that the closing step visits these only
	n1 = rows(W)
	C = B * B'
	N = J(1, cols(W), NULL)
	for (p2 = 1; p2 <= cols(W); p2++) N[p2] = &(selectindex(B[, p2]))
	num = 0
	den = 0
	for (i1 = 1; i1 <= n1; i1++) {
		c1 = selectindex(B[i1, ]')'
		for (p1 = 1; p1 <= length(c1); p1++) {
			a = c1[p1]
			for (i2 = 1; i2 <= n1; i2++) {
				if (i2 == i1 | B[i2, a] == 0) continue
				c2 = selectindex(B[i2, ]')'
				for (p2 = 1; p2 <= length(c2); p2++) {
					b = c2[p2]
					if (b == a) continue
					i3 = *N[b]
					i3 = select(i3, (i3 :!= i1) :& (i3 :!= i2))
					if (rows(i3) == 0) continue
					am = ((W[i1, a] + W[i2, a] + W[i2, b]) :+ W[i3, b]) / 4
					den = den + sum(am)
					num = num + sum(am :* ((C[i3, i1] - B[i3, a] :- B[i1, b]) :> 0))
				}
			}
		}
	}
	return(num / den)
}

// complete Forsythe-Malcolm-Moler spline (R: splinefun(x, y), "fmm"); returns the integral over [x[1], x[n]]
real scalar nw2l_fmmint(real colvector x, real colvector y)
{
	real scalar n, nm1, i, t, s, h
	real colvector b, c, d
	n = rows(x)
	if (n < 2) return(.)
	b = J(n, 1, 0)
	c = J(n, 1, 0)
	d = J(n, 1, 0)
	if (n < 3) {
		t = (y[2] - y[1]) / (x[2] - x[1])
		b[1] = t
		b[2] = t
	}
	else {
		nm1 = n - 1
		d[1] = x[2] - x[1]
		c[2] = (y[2] - y[1]) / d[1]
		for (i = 2; i <= nm1; i++) {
			d[i] = x[i + 1] - x[i]
			b[i] = 2 * (d[i - 1] + d[i])
			c[i + 1] = (y[i + 1] - y[i]) / d[i]
			c[i] = c[i + 1] - c[i]
		}
		b[1] = -d[1]
		b[n] = -d[nm1]
		c[1] = 0
		c[n] = 0
		if (n > 3) {
			c[1] = c[3] / (x[4] - x[2]) - c[2] / (x[3] - x[1])
			c[n] = c[nm1] / (x[n] - x[n - 2]) - c[n - 2] / (x[nm1] - x[n - 3])
			c[1] = c[1] * d[1] * d[1] / (x[4] - x[1])
			c[n] = -c[n] * d[nm1] * d[nm1] / (x[n] - x[n - 3])
		}
		for (i = 2; i <= n; i++) {
			t = d[i - 1] / b[i - 1]
			b[i] = b[i] - t * d[i - 1]
			c[i] = c[i] - t * c[i - 1]
		}
		c[n] = c[n] / b[n]
		for (i = nm1; i >= 1; i--) c[i] = (c[i] - d[i] * c[i + 1]) / b[i]
		b[1] = (y[2] - y[1]) / d[1] - d[1] * (c[2] + 2 * c[1])
		for (i = 2; i <= nm1; i++) {
			b[i] = (y[i + 1] - y[i]) / d[i] - d[i] * (c[i + 1] + 2 * c[i])
			d[i] = (c[i + 1] - c[i]) / d[i]
			c[i] = 3 * c[i]
		}
		b[n] = (y[n] - y[nm1]) / d[nm1] + d[nm1] * (c[nm1] + 2 * c[n])
		d[1] = (c[2] - c[1]) / d[1]
		c[1] = 3 * c[1]
		c[n] = 3 * c[n]
		d[n] = d[nm1]
	}
	s = 0
	for (i = 1; i < n; i++) {
		h = x[i + 1] - x[i]
		s = s + y[i] * h + b[i] * h^2 / 2 + c[i] * h^3 / 3 + d[i] * h^4 / 4
	}
	return(s)
}

// one run of the secondary-extinction sequence (bipartite::second.extinct); kill = 1 columns (higher level), 2 rows (lower level);
// meth = 1 random order, 2 most connected first (ties drawn at random); returns the rows (no, empty rows, empty columns)
real matrix nw2l_extrun(real matrix W, real scalar kill, real scalar meth, real scalar nrep0)
{
	real matrix B, dead
	real colvector R, C, rdeg, cdeg, cand, deg
	real scalar i, ex, supposed, nr, nc, v, nzr, nzc
	// R, C: the rows and columns still in the web; rdeg, cdeg: their numbers of ties. A step takes one node out and updates
	// the numbers of the other mode, so the web itself is never copied
	B = (W :> 0)
	rdeg = rowsum(B)
	cdeg = colsum(B)'
	R = (1::rows(W))
	C = (1::cols(W))
	dead = J(max((rows(W), cols(W))) + 1, 3, 0)
	i = 1
	while (1) {
		nr = rows(R)
		nc = rows(C)
		deg = (kill == 1 ? cdeg[C] : rdeg[R])
		if (meth == 1) ex = ceil(runiform(1, 1) * rows(deg))
		else {
			cand = selectindex(deg :== max(deg))
			ex = cand[ceil(runiform(1, 1) * rows(cand))]
		}
		if (ex > rows(deg)) ex = rows(deg)
		if (kill == 1) {
			v = C[ex]
			rdeg = rdeg - B[, v]
			cdeg[v] = 0
		}
		else {
			v = R[ex]
			cdeg = cdeg - B[v, ]'
			rdeg[v] = 0
		}
		nzr = sum(rdeg[R] :== 0)
		nzc = sum(cdeg[C] :== 0)
		dead[i, ] = (i, nzr, nzc)
		R = select(R, rdeg[R] :> 0)
		C = select(C, cdeg[C] :> 0)
		if (kill == 2 & rows(R) < 2) break
		if (kill == 1 & rows(C) < 2) break
		if (nr == 1 | nc == 1) break
		i++
	}
	dead = dead[|1, 1 \ i, 3|] \ (i + 1, rows(R), rows(C))
	if (kill == 2 & meth == 2) {
		if (rows(uniqrows(dead[, 2])) > 1) dead[, 2] = J(rows(dead), 1, 1)
	}
	supposed = (kill == 1 ? cols(W) : rows(W))
	if (rows(dead) < supposed) dead = dead \ ((rows(dead) + 1)::supposed), J(supposed - rows(dead), 2, 0)
	return(dead)
}

// extinction slope (exponent of 1 - x^a) and robustness (area under the extinction curve) after the extinction of the columns (kill = 1) or the rows (kill = 2)
real rowvector nw2l_extinct(real matrix W, real scalar kill, real scalar meth, real scalar nrep)
{
	real matrix Z, O
	real colvector v, y, x, no, cum
	real scalar r, mxl, k, nr, a, da, it, num, dem, fx, fxl, rob, sy
	Z = J(0, 3, 0)
	if (meth == 2) Z = nw2l_extrun(W, kill, meth, nrep)
	else {
		mxl = 0
		for (r = 1; r <= nrep; r++) {
			O = nw2l_extrun(W, kill, meth, nrep)
			nr = rows(O)
			if (nr > rows(Z)) Z = Z \ J(nr - rows(Z), 3, 0)
			Z[|1, 1 \ nr, 3|] = Z[|1, 1 \ nr, 3|] + O
		}
		Z = Z :/ nrep
	}
	Z[, 1] = (1::rows(Z))
	v = (kill == 1 ? Z[, 2] : Z[, 3])
	sy = sum(v)
	if (sy == 0) return((., .))
	cum = runningsum(v)
	y = (sy :- cum) :/ sy
	no = Z[, 1]
	x = no :/ max(no)
	// Gauss-Newton fit of y = 1 - x^a
	a = 1
	for (it = 1; it <= 200; it++) {
		fx = 1 :- x:^a
		fxl = -(x:^a) :* ln(x)
		num = sum(fxl :* (y - fx))
		dem = sum(fxl :* fxl)
		if (dem == 0) break
		da = num / dem
		a = a + da
		if (abs(da) < 1e-12) break
	}
	rob = nw2l_fmmint(x, y)
	return((a, rob))
}

// average-linkage (UPGMA) tree height of the columns of W (bipartite::treeheight of hclust(dist(t(web)), "average"))
real scalar nw2l_fc(real matrix W)
{
	real matrix D, U
	real colvector size, act, rm, K, dn
	real scalar n, i, k, m, bi, bj, bd, mx, tot
	n = cols(W)
	if (n < 2) return(0)
	D = J(n, n, 0)
	for (i = 1; i < n; i++) {
		D[|i, i + 1 \ i, n|] = sqrt(colsum((W[|1, i + 1 \ ., n|] :- W[, i]) :^ 2))
		D[|i + 1, i \ n, i|] = D[|i, i + 1 \ i, n|]'
	}
	size = J(n, 1, 1)
	act = J(n, 1, 1)
	tot = 0
	mx = 0
	// U holds the distances of the pairs i < j of clusters that still exist (missing elsewhere)
	U = D
	for (i = 1; i <= n; i++) U[|i, 1 \ i, i|] = J(1, i, .)
	for (m = 1; m < n; m++) {
		// the closest pair; of equal ones the first by i and then j
		rm = rowmin(U)
		bd = min(rm)
		bi = selectindex(rm :== bd)[1]
		bj = selectindex(U[bi, ] :== bd)[1]
		tot = tot + bd
		if (bd > mx) mx = bd
		act[bj] = 0
		U[bj, ] = J(1, n, .)
		U[, bj] = J(n, 1, .)
		K = selectindex(act :& ((1::n) :!= bi))
		if (rows(K) > 0) {
			dn = (size[bi] :* D[K, bi] + size[bj] :* D[K, bj]) :/ (size[bi] + size[bj])
			D[K, bi] = dn
			D[bi, K] = dn'
			for (k = 1; k <= rows(K); k++) {
				if (K[k] < bi) U[K[k], bi] = dn[k]
				else U[bi, K[k]] = dn[k]
			}
		}
		size[bi] = size[bi] + size[bj]
	}
	return(tot + mx)
}

// the indices of one level; W has the focal level (R: higher level) in the columns; sfx is "hl" or "ll"; sets the Stata scalars __nw2l_<name>_<sfx>
void nw2l_group(real matrix W, string scalar sfx, real scalar weighted, real scalar norm, real scalar meth, real scalar nrep, string rowvector want)
{
	real matrix B, Dn
	real colvector Wh, cs, deg, ext, hn
	real rowvector hnk, sh, ex2
	real scalar n, m, i, j, s, k, nd, tot, a, b, jj, A1, B1, num, den, cnt, ssum, maxA, maxB, N1, N2, lam1, lam2, xy, mcs, Tm, vr, p
	real colvector Tj, ni, sg, ord1, ord2, S1, TG, CS1, CM, NO, AA, BB, q
	real matrix Ab, P2
	string scalar sf
	sf = "__nw2l_"
	B = (W :> 0)
	m = rows(W)
	n = cols(W)
	cs = colsum(W)'
	Wh = (weighted ? cs :/ sum(W) : J(n, 1, 1))
	deg = colsum(B)'
	st_numscalar(sf + "nspecies_" + sfx, n)
	if (any(want :== "meanlinks")) st_numscalar(sf + "meanlinks_" + sfx, sum(Wh :* deg) / sum(Wh))
	if (any(want :== "clustcoef")) st_numscalar(sf + "clustcoef_" + sfx, sum(Wh :* (deg :/ m)) / sum(Wh))
	if (any(want :== "wclustcoef")) st_numscalar(sf + "wclustcoef_" + sfx, nw2l_wcc(W))
	if (any(want :== "shared") | any(want :== "togetherness") | any(want :== "cscore") | any(want :== "nicheoverlap")) {
		// pairwise quantities over the pairs of columns (i < j)
		nd = n * (n - 1) / 2
		S1 = J(nd, 1, .)
		TG = J(nd, 1, .)
		CS1 = J(nd, 1, .)
		CM = J(nd, 1, .)
		NO = J(nd, 1, .)
		AA = J(nd, 1, .)
		BB = J(nd, 1, .)
		k = 0
		for (i = 1; i < n; i++) for (j = i + 1; j <= n; j++) {
			k++
			jj = sum(B[, i] :* B[, j])
			A1 = deg[i]
			B1 = deg[j]
			S1[k] = jj
			AA[k] = A1
			BB[k] = B1
			TG[k] = jj * (m - A1 - B1 + jj)
			CS1[k] = (A1 - jj) * (B1 - jj)
			if (any(want :== "cscore") & norm) CM[k] = nw2l_cmax(A1, B1, m)
			if (any(want :== "nicheoverlap")) {
				N1 = sum(W[, i])
				N2 = sum(W[, j])
				lam1 = sum(W[, i] :^ 2) / N1^2
				lam2 = sum(W[, j] :^ 2) / N2^2
				xy = sum(W[, i] :* W[, j])
				NO[k] = 2 * xy / ((lam1 + lam2) * N1 * N2)
			}
		}
		if (nd == 0) {
			if (any(want :== "shared")) st_numscalar(sf + "shared_" + sfx, .)
			if (any(want :== "togetherness")) st_numscalar(sf + "togetherness_" + sfx, .)
			if (any(want :== "cscore")) st_numscalar(sf + "cscore_" + sfx, .)
			if (any(want :== "nicheoverlap")) st_numscalar(sf + "nicheoverlap_" + sfx, .)
		}
		else {
			if (any(want :== "shared")) st_numscalar(sf + "shared_" + sfx, mean(S1))
			if (any(want :== "nicheoverlap")) st_numscalar(sf + "nicheoverlap_" + sfx, mean(NO))
			if (any(want :== "togetherness")) {
				if (norm) {
					// designdist: A is the degree of the first and B of the second column of every pair (i < j)
					maxA = max(AA :* (m :- AA))
					maxB = max(BB :* (m :- BB))
					st_numscalar(sf + "togetherness_" + sfx, mean(TG :/ min((maxA, maxB))))
				}
				else st_numscalar(sf + "togetherness_" + sfx, mean(TG))
			}
			if (any(want :== "cscore")) {
				if (norm) {
					q = CS1 :/ CM
					q = select(q, q :< .)
					st_numscalar(sf + "cscore_" + sfx, rows(q) > 0 ? mean(q) : .)
				}
				else st_numscalar(sf + "cscore_" + sfx, mean(CS1))
			}
		}
	}
	if (any(want :== "vratio")) {
		Tj = deg
		ni = rowsum(B)
		sg = (ni :/ n) :* (1 :- ni :/ n)
		vr = (sum((Tj :- mean(Tj)) :^ 2) / n) / sum(sg)
		st_numscalar(sf + "vratio_" + sfx, vr)
	}
	if (any(want :== "discrepancy")) {
		ord1 = nw2l_orderdec(rowsum(B))
		ord2 = nw2l_orderdec(colsum(B)')
		Ab = B[ord1, ord2]
		P2 = J(m, n, 0)
		for (i = 1; i <= m; i++) if (sum(Ab[i, ]) > 0) P2[i, 1..sum(Ab[i, ])] = J(1, sum(Ab[i, ]), 1)
		st_numscalar(sf + "discrepancy_" + sfx, sum(P2 :!= Ab) / 2)
	}
	if (any(want :== "partnerdiv") | any(want :== "generality")) {
		hnk = nw2l_colent(W)
		if (any(want :== "partnerdiv")) st_numscalar(sf + "partnerdiv_" + sfx, sum(Wh :* hnk') / sum(Wh))
		if (any(want :== "generality")) st_numscalar(sf + "generality_" + sfx, sum(Wh :* exp(hnk')) / sum(Wh))
	}
	if (any(want :== "fc")) st_numscalar(sf + "fc_" + sfx, nw2l_fc(W))
	if (any(want :== "extslope") | any(want :== "robustness")) {
		// the columns of W die in the higher level (kill = 1), the rows (the other level) in the lower level
		ex2 = nw2l_extinct(W, 1, meth, nrep)
		if (any(want :== "extslope")) st_numscalar(sf + "extslope_" + sfx, ex2[1])
		if (any(want :== "robustness")) st_numscalar(sf + "robustness_" + sfx, ex2[2])
	}
}

// all indices; W = mode 1 (rows) by mode 2 (columns) ties; higher is 1 or 2 (the mode whose nodes are the columns of R's web)
void nw2l_all(real matrix W0, real scalar higher, real scalar weighted, real scalar norm, real scalar meth, real scalar nrep, string scalar wantlist)
{
	real matrix W, B, P, Dp, DH, DL, W2, rsm, csm
	real colvector cmp, rs, cs
	real rowvector hnk, hpk, nodf3
	real scalar n1, n2, SH, tot, V, G, S, N, a, lo, hi, mid, f, wm1, wm2, k, ie, p, intg, s2
	real matrix LPm, HPm, dd
	real colvector sv, c1, r1, di, dj
	string rowvector want
	want = tokens(wantlist)
	W = nw2l_empty(editmissing(W0, 0))
	if (higher == 1) W = W'
	n1 = rows(W)
	n2 = cols(W)
	B = (W :> 0)
	st_numscalar("__nw2l_nrows", n1)
	st_numscalar("__nw2l_ncols", n2)
	if (n1 == 0 | n2 == 0) {
		st_numscalar("__nw2l_empty", 1)
		return
	}
	st_numscalar("__nw2l_empty", 0)
	if (any(want :== "connectance")) st_numscalar("__nw2l_connectance", sum(B) / (n1 * n2))
	if (any(want :== "webasym")) st_numscalar("__nw2l_webasym", (n2 - n1) / (n1 + n2))
	if (any(want :== "linksper")) st_numscalar("__nw2l_linksper", sum(B) / (n1 + n2))
	if (any(want :== "ncompart") | any(want :== "compdiv")) {
		cmp = nw2l_compsize(W)
		if (any(want :== "ncompart")) st_numscalar("__nw2l_ncompart", rows(cmp))
		if (any(want :== "compdiv")) {
			if (rows(cmp) > 1) {
				p = cmp :/ (n1 + n2)
				st_numscalar("__nw2l_compdiv", exp(-sum(p :* ln(p))))
			}
			else st_numscalar("__nw2l_compdiv", .)
		}
	}
	if (any(want :== "clustcoef")) st_numscalar("__nw2l_clustcoef", nw2l_median(colsum(B)' :/ n1))
	if (any(want :== "nodf")) {
		nodf3 = nw_nodf(B)
		st_numscalar("__nw2l_nodf", nodf3[1])
	}
	if (any(want :== "wnodf")) st_numscalar("__nw2l_wnodf", nw2l_wnodf(W))
	if (any(want :== "specrad")) {
		sv = svdsv(W)
		st_numscalar("__nw2l_specrad", max(sv))
	}
	if (any(want :== "isa")) {
		W2 = W
		rs = rowsum(W)
		cs = colsum(W)'
		c1 = selectindex(cs :== 1)
		r1 = selectindex(rs :== 1)
		for (k = 1; k <= length(c1); k++) W2[, c1[k]] = J(n1, 1, 0)
		for (k = 1; k <= length(r1); k++) W2[r1[k], ] = J(1, n2, 0)
		rsm = rowsum(W2) * J(1, n2, 1)
		csm = J(n1, 1, 1) * colsum(W2)
		DL = W2 :/ rsm
		DH = W2 :/ csm
		LPm = (DL :- 1 :/ rsm) :/ (1 :- 1 :/ rsm)
		HPm = (DH :- 1 :/ csm) :/ (1 :- 1 :/ csm)
		dd = HPm - LPm
		dd = select(vec(dd), (vec(DL) :> 0) :& (vec(DH) :> 0))
		dd = select(dd, dd :< .)
		st_numscalar("__nw2l_isa", rows(dd) > 0 ? mean(dd) : .)
	}
	if (any(want :== "sa")) {
		di = nw2l_dprime(W)
		dj = nw2l_dprime(W')
		wm1 = sum(di :* rowsum(W)) / sum(W)
		wm2 = sum(dj :* colsum(W)') / sum(W)
		st_numscalar("__nw2l_sa", (wm2 - wm1) / (wm1 + wm2))
	}
	if (any(want :== "linkdens") | any(want :== "wconn")) {
		hpk = nw2l_colent(W')    // per row: entropy of the row proportions
		hnk = nw2l_colent(W)
		V = sum((rowsum(W) :/ sum(W)) :* exp(hpk'))
		G = sum((colsum(W)' :/ sum(W)) :* exp(hnk'))
		if (any(want :== "linkdens")) st_numscalar("__nw2l_linkdens", 0.5 * (V + G))
		if (any(want :== "wconn")) st_numscalar("__nw2l_wconn", 0.5 * (V + G) / (n1 + n2))
	}
	if (any(want :== "fisher")) {
		S = sum(B)
		N = sum(W)
		if (S > 0 & S < N) {
			lo = 1e-12
			hi = 1
			while (hi * ln(1 + N / hi) < S & hi < 1e12) hi = hi * 2
			for (k = 1; k <= 300; k++) {
				mid = (lo + hi) / 2
				f = mid * ln(1 + N / mid) - S
				if (f < 0) lo = mid
				else hi = mid
			}
			st_numscalar("__nw2l_fisher", (lo + hi) / 2)
		}
		else st_numscalar("__nw2l_fisher", .)
	}
	if (any(want :== "shannon") | any(want :== "interevenness") | any(want :== "alatalo")) {
		P = W :/ sum(W)
		SH = nw2l_ent(P)
		if (any(want :== "shannon")) st_numscalar("__nw2l_shannon", SH)
		if (any(want :== "interevenness")) st_numscalar("__nw2l_interevenness", SH / ln(n1 * n2))
		if (any(want :== "alatalo")) st_numscalar("__nw2l_alatalo", (1 / sum(P :^ 2) - 1) / (exp(SH) - 1))
	}
	if (any(want :== "h2")) {
		intg = all(abs(W :- round(W)) :< 1.4901161193847656e-08)
		st_numscalar("__nw2l_h2", max((0, nw2l_h2(W, intg))))
	}
	// the two levels: the higher level is the columns of W
	nw2l_group(W, "hl", weighted, norm, meth, nrep, want)
	nw2l_group(W', "ll", weighted, norm, meth, nrep, want)
}

end
