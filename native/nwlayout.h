/*
	nwlayout.h -- native (C) kernel of the force-directed layout of nwplot (plugin generation 16, kernel code 62).

	#included by nwcomb.h after nwfdeb.h (one plugin binary); NWCOMB_VERSION 16 announces it.  Wire protocol as in nwcomb.h.

	62  frucht  par (after "62 n nties"):  p3 Iter (number of iterations).
	            Fruchterman-Reingold layout as fruchtrein() and nw_wfruchtrein() of nwplot.ado (the box W = L = 2, k = sqrt(4 / n),
	            temperature 2/3 falling by a tenth per iteration, nodes kept inside the circle of radius 1).  Ties (v1, v2, v3):
	            the pairs (e1 < e2) of the interpreted loop with their attraction factor, one row each, in the order of the loop
	            (e1 ascending, then e2); factor 1 for an unvalued network.  v4: the start coordinates, the x of the n nodes and then
	            the y of the n nodes (the start is drawn by the Mata caller, so the random-number stream is the same with and without
	            the plugin).  Same arithmetic and the same order of the sums as the interpreted loop: the repulsion between two nodes is
	            computed once and added to one node and subtracted from the other (the two interpreted terms differ only in sign).
	            Note that, as in the interpreted code, the displacement is not reset between the iterations.
	            Output: n x 2 coordinates.  Status 1 = two nodes coincided or a displacement was zero (the interpreted loop gives missing
	            values there and must run), 2 = out of memory.
*/

#define ALG_FRUCHT 62
#define FR_BLOCK 64

static int comb_frucht(nwint n, nwint m, const nwint *ei, const nwint *ej, const double *ew, const double *nv, const double *p) {
	nwint it, iter = (nwint)p[3], v, e, i;
	double *px = NULL, *py = NULL, *dx = NULL, *dy = NULL;
	double k, temp, radius = 1.0, k2;
	int status = 0, rc = 2;

	if (n < 1) return 0;
	px = (double *)malloc((size_t)n * sizeof(double));
	py = (double *)malloc((size_t)n * sizeof(double));
	dx = (double *)calloc((size_t)n, sizeof(double));
	dy = (double *)calloc((size_t)n, sizeof(double));
	if (!px || !py || !dx || !dy) goto done;
	for (i = 0; i < n; i++) { px[i] = nv[i]; py[i] = nv[n + i]; }
	k = sqrt(4.0 / (double)n);
	k2 = k * k;
	temp = 2.0 / 3.0;
	for (it = 0; it < iter && !status; it++) {
		/* repulsion: node v gets the terms of u = 1..n in ascending order (those of u < v were added while u was the outer node) */
		for (v = 0; v < n && !status; v++) {
			double xv = px[v], yv = py[v], ax = dx[v], ay = dy[v];
			/* in blocks: the terms of a block are computed first (which the compiler can do several at a time), then
			   added in the order of the nodes */
			{
				double tx[FR_BLOCK], ty[FR_BLOCK];
				nwint a;
				for (a = v + 1; a < n; a += FR_BLOCK) {
					int len = n - a < FR_BLOCK ? (int)(n - a) : FR_BLOCK, b, bad = 0;
					const double *X = px + a, *Y = py + a;
					for (b = 0; b < len; b++) {
						double ddx = xv - X[b], ddy = yv - Y[b];
						double nd = sqrt(ddx * ddx + ddy * ddy), f = k2 / nd;
						bad |= !(nd > 0);
						tx[b] = (ddx / nd) * f;
						ty[b] = (ddy / nd) * f;
					}
					if (bad) { status = 1; break; }
					for (b = 0; b < len; b++) { dx[a + b] = dx[a + b] - tx[b]; dy[a + b] = dy[a + b] - ty[b]; }
					for (b = 0; b < len; b++) { ax = ax + tx[b]; ay = ay + ty[b]; }
				}
			}
			dx[v] = ax; dy[v] = ay;
		}
		if (status) break;
		/* attraction along the ties */
		for (e = 0; e < m; e++) {
			nwint a = ei[e] - 1, b = ej[e] - 1;
			double ddx = px[a] - px[b], ddy = py[a] - py[b];
			double nd = sqrt(ddx * ddx + ddy * ddy), f, w = ew[e];
			if (!(nd > 0)) { status = 1; break; }
			f = (nd * nd) / k;
			{
				double fx = (w * (ddx / nd)) * f, fy = (w * (ddy / nd)) * f;
				dx[a] = dx[a] - fx; dy[a] = dy[a] - fy;
				dx[b] = dx[b] + fx; dy[b] = dy[b] + fy;
			}
		}
		if (status) break;
		for (v = 0; v < n; v++) {
			double nd = sqrt(dx[v] * dx[v] + dy[v] * dy[v]), s, nx, ny, np;
			if (!(nd > 0)) { status = 1; break; }
			s = nd < temp ? nd : temp;
			nx = px[v] + (dx[v] / nd) * s;
			ny = py[v] + (dy[v] / nd) * s;
			np = sqrt(nx * nx + ny * ny);
			if (np > radius) { nx = radius * nx / np; ny = radius * ny / np; }
			px[v] = nx; py[v] = ny;
		}
		temp = temp - temp / 10.0;
	}
	if (status) { pub_result(1, 0, 0); rc = 0; goto done; }
	if (res_alloc(n, 2)) goto done;
	for (i = 0; i < n; i++) { g_res[i * 2] = px[i]; g_res[i * 2 + 1] = py[i]; }
	pub_result(0, n, 2);
	rc = 0;
done:
	free(px); free(py); free(dx); free(dy);
	return rc;
}

/*
	63  stress  par (after "63 n nties"):  p3 Iter (maximum number of sweeps), p4 tol (relative change of the stress below which
	            the sweeps stop).  Stress majorization of one connected component as _nwp_stress_comp() of nwplot.ado
	            (layout(stress)): w_ij = 1 / d_ij^2 with d_ij the shortest-path distance, Jacobi sweeps
	              x_i <- (sum_j w_ij x_j + (sum_j z_ij) x_i - sum_j z_ij x_j) / sum_j w_ij,   z_ij = w_ij d_ij / |x_i - x_j|
	            (a distance below 1e-8 counts as 1e-8), the stress sum_{i<j} w_ij (|x_i - x_j| - d_ij)^2 checked after every sweep.
	            Ties (v1, v2): the undirected edges of the component once each, nodes numbered 1..n; v4: the start, the x of the n
	            nodes then the y.  Every pair is computed once and added to both nodes, so the sums run in another order than the
	            interpreted matrix products (differences at the level of rounding).  Output: n x 2 coordinates, the stress in
	            __nwg_a1.  Status 1 = the component is not connected, 2 = out of memory.
*/

#define ALG_STRESS 63

static int comb_stress(nwint n, nwint m, const nwint *ei, const nwint *ej, const double *nv, const double *p) {
	nwint iter = (nwint)p[3], t, i, j, e, k;
	double tol = p[4], s0, s1;
	nwint *rp = NULL, *ci = NULL, *cur = NULL, *queue = NULL;
	unsigned short *D = NULL;
	double *px = NULL, *py = NULL, *ax = NULL, *ay = NULL, *zs = NULL, *ws = NULL, *w = NULL;
	int status = 0, rc = 2;

	if (n < 2 || n > 60000) return 0;
	rp = (nwint *)calloc((size_t)n + 2, sizeof(nwint));
	cur = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	queue = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	ci = (nwint *)malloc((size_t)(2 * m + 1) * sizeof(nwint));
	D = (unsigned short *)malloc((size_t)n * (size_t)n * sizeof(unsigned short));
	px = (double *)malloc((size_t)n * sizeof(double));
	py = (double *)malloc((size_t)n * sizeof(double));
	ax = (double *)malloc((size_t)n * sizeof(double));
	ay = (double *)malloc((size_t)n * sizeof(double));
	zs = (double *)malloc((size_t)n * sizeof(double));
	ws = (double *)malloc((size_t)n * sizeof(double));
	w = (double *)malloc((size_t)(n < 65536 ? 65536 : n) * sizeof(double));   /* 1 / d^2 by distance */
	if (!rp || !cur || !queue || !ci || !D || !px || !py || !ax || !ay || !zs || !ws || !w) goto done;
	for (e = 0; e < m; e++) { rp[ei[e]]++; rp[ej[e]]++; }              /* degrees at index node (1-based): rp[1..n] */
	{ nwint acc = 0; for (i = 1; i <= n; i++) { nwint d = rp[i]; rp[i] = acc; acc += d; } rp[n + 1] = acc; }
	for (i = 1; i <= n; i++) cur[i] = rp[i];
	for (e = 0; e < m; e++) { ci[cur[ei[e]]++] = ej[e]; ci[cur[ej[e]]++] = ei[e]; }
	for (i = 1; i <= n && !status; i++) {
		unsigned short *Di = D + (size_t)(i - 1) * (size_t)n;
		nwint qh = 0, qt = 0;
		for (j = 0; j < n; j++) Di[j] = 0xFFFF;
		Di[i - 1] = 0;
		queue[qt++] = i;
		while (qh < qt) {
			nwint v = queue[qh++];
			for (k = rp[v]; k < rp[v + 1]; k++) {
				nwint u = ci[k];
				if (Di[u - 1] == 0xFFFF) { Di[u - 1] = (unsigned short)(Di[v - 1] + 1); queue[qt++] = u; }
			}
		}
		if (qt < n) status = 1;
	}
	if (status) { pub_result(1, 0, 0); rc = 0; goto done; }
	for (j = 1; j < 65536 && j < 65535; j++) w[j] = 1.0 / ((double)j * (double)j);
	w[0] = 0;
	for (i = 0; i < n; i++) { px[i] = nv[i]; py[i] = nv[n + i]; }
	for (i = 0; i < n; i++) {
		double s = 0;
		const unsigned short *Di = D + (size_t)i * (size_t)n;
		for (j = 0; j < n; j++) if (j != i) s = s + w[Di[j]];
		ws[i] = s;
	}
	/* the stress of the start */
	s0 = 0;
	for (i = 0; i < n; i++) {
		const unsigned short *Di = D + (size_t)i * (size_t)n;
		for (j = i + 1; j < n; j++) {
			double dx = px[i] - px[j], dy = py[i] - py[j], dd = sqrt(dx * dx + dy * dy) - (double)Di[j];
			s0 = s0 + w[Di[j]] * dd * dd;
		}
	}
	s1 = s0;
	for (t = 1; t <= iter; t++) {
		for (i = 0; i < n; i++) { ax[i] = 0; ay[i] = 0; zs[i] = 0; }
		for (i = 0; i < n; i++) {
			const unsigned short *Di = D + (size_t)i * (size_t)n;
			double xi = px[i], yi = py[i], axi = ax[i], ayi = ay[i], zsi = zs[i];
			for (j = i + 1; j < n; j++) {
				double dx = xi - px[j], dy = yi - py[j], dd = sqrt(dx * dx + dy * dy), z, wij = w[Di[j]];
				if (dd < 1e-8) dd = dd + 1e-8;
				z = (wij * (double)Di[j]) / dd;
				axi = axi + wij * px[j] - z * px[j]; ayi = ayi + wij * py[j] - z * py[j];
				ax[j] = ax[j] + wij * xi - z * xi; ay[j] = ay[j] + wij * yi - z * yi;
				zsi = zsi + z; zs[j] = zs[j] + z;
			}
			ax[i] = axi; ay[i] = ayi; zs[i] = zsi;
		}
		for (i = 0; i < n; i++) {
			double nx = (ax[i] + zs[i] * px[i]) / ws[i], ny = (ay[i] + zs[i] * py[i]) / ws[i];
			ax[i] = nx; ay[i] = ny;
		}
		for (i = 0; i < n; i++) { px[i] = ax[i]; py[i] = ay[i]; }
		s1 = 0;
		for (i = 0; i < n; i++) {
			const unsigned short *Di = D + (size_t)i * (size_t)n;
			for (j = i + 1; j < n; j++) {
				double dx = px[i] - px[j], dy = py[i] - py[j], dd = sqrt(dx * dx + dy * dy) - (double)Di[j];
				s1 = s1 + w[Di[j]] * dd * dd;
			}
		}
		if (s0 > 0) { if (fabs(s0 - s1) / s0 < tol) break; }
		s0 = s1;
	}
	if (res_alloc(n, 2)) goto done;
	for (i = 0; i < n; i++) { g_res[i * 2] = px[i]; g_res[i * 2 + 1] = py[i]; }
	pub_a(1, s1);
	pub_result(0, n, 2);
	rc = 0;
done:
	free(rp); free(cur); free(queue); free(ci); free(D); free(px); free(py); free(ax); free(ay); free(zs); free(ws); free(w);
	return rc;
}
