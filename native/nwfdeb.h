/*
	nwfdeb.h -- native (C) kernel of the force-directed edge bundling of nwplot (plugin generation 15, kernel code 61).

	#included by nwcomb.h after nwtemporal.h (one plugin binary); NWCOMB_VERSION 15 announces it.  Wire protocol as in
	nwcomb.h, with one difference: the four variables hold the end points of the ties as doubles (x1, y1, x2, y2), one
	row per tie, not node numbers.

	61  fdeb   par (after "61 n nties"):  p3 K (spring constant), p4 C (cycles), p5 Pn (inner points at the start),
	           p6 Prate (growth of Pn per cycle), p7 S (step), p8 Iter (iterations of the first cycle), p9 Irate,
	           p10 thr (compatibility threshold), p11 eps (distance below which two points do not attract).
	           Edge bundling after Holten and van Wijk (2009), as edge_bundle_force() of the R package edgebundle:
	           compatibility = angle x scale x position x visibility (the smaller of the two visibilities) >= thr; every
	           inner point feels the springs of its two neighbours and the electrostatic attraction of the same-numbered
	           point of every compatible tie.  A tie with a missing end point or of length zero feels no force and is
	           compatible with nothing; a tie with a missing end point stays missing.
	           Output: nties x (2 np): the x of the np = Pn_last + 2 points, then their y (np columns each).
	           Status 2 = out of memory, 198 = invalid parameters (np must be an integer, at most 4096).
*/

#define ALG_FDEB 61

static int fd_missing(double x) { return x >= 1e300 || x != x; }

/* the visibility of the end points (a0, a1: positions on the line of the tie in units of its length) */
static double fd_vis(double r0, double r1) {
	double dd = fabs(r1 - r0), v;
	if (!(dd > 0)) return 0;
	v = 1.0 - fabs(1.0 - (r0 + r1)) / dd;
	return v > 0 ? v : 0;
}

/* does tie j belong to the compatible ties of tie i (both with positive length)? same factors and order as nwplot.ado */
static int fd_compat(const double *E, const double *len, const double *len2, nwint i, nwint j, double thr) {
	const double *a = E + 4 * i, *b = E + 4 * j;
	double li = len[i], lj = len[j];
	double lavg = (li + lj) / 2.0;
	double mn = lj < li ? lj : li, mx = lj > li ? lj : li;
	double dix = a[2] - a[0], diy = a[3] - a[1], djx = b[2] - b[0], djy = b[3] - b[1];
	double ang, sc, pos, r0, r1, v1, v2, v, mx1, my1, mx2, my2;
	sc = 2.0 / (lavg / mn + mx / lavg);
	if (sc < thr) return 0;               /* every other factor is at most 1 */
	ang = fabs(djx * dix + djy * diy) / (li * lj);
	mx1 = (a[0] + a[2]) / 2.0; my1 = (a[1] + a[3]) / 2.0;
	mx2 = (b[0] + b[2]) / 2.0; my2 = (b[1] + b[3]) / 2.0;
	pos = lavg / (lavg + sqrt((mx2 - mx1) * (mx2 - mx1) + (my2 - my1) * (my2 - my1)));
	r0 = ((b[0] - a[0]) * dix + (b[1] - a[1]) * diy) / len2[i];
	r1 = ((b[2] - a[0]) * dix + (b[3] - a[1]) * diy) / len2[i];
	v1 = fd_vis(r0, r1);
	r0 = ((a[0] - b[0]) * djx + (a[1] - b[1]) * djy) / len2[j];
	r1 = ((a[2] - b[0]) * djx + (a[3] - b[1]) * djy) / len2[j];
	v2 = fd_vis(r0, r1);
	v = v1 <= v2 ? v1 : v2;
	return ang * sc * pos * v >= thr;
}

/* new division of a polyline of k points (x, y) into pn + 2 points (as _nwp_fdeb_divide); out: pn + 2 points */
static int fd_divide(const double *x, const double *y, nwint k, nwint pn, double *ox, double *oy) {
	nwint i, nd = 0, want = pn + 2;
	double dl = 0, seg, cur, old, pc;
	double *tx = (double *)malloc((size_t)(k + want + 4) * sizeof(double));
	double *ty = (double *)malloc((size_t)(k + want + 4) * sizeof(double));
	if (!tx || !ty) { free(tx); free(ty); return 1; }
	for (i = 1; i < k; i++) dl += sqrt((x[i] - x[i - 1]) * (x[i] - x[i - 1]) + (y[i] - y[i - 1]) * (y[i] - y[i - 1]));
	seg = dl / (double)(pn + 1);
	cur = seg;
	tx[nd] = x[0]; ty[nd] = y[0]; nd++;
	for (i = 1; i < k; i++) {
		double p0x = x[i - 1], p0y = y[i - 1], p1x = x[i], p1y = y[i];
		old = sqrt((p1x - p0x) * (p1x - p0x) + (p1y - p0y) * (p1y - p0y));
		while (old > cur) {
			pc = cur / old;
			if (nd >= k + want + 2) break;     /* cannot happen: at most pn + 1 cut points */
			tx[nd] = p0x + pc * (p1x - p0x); ty[nd] = p0y + pc * (p1y - p0y); nd++;
			old -= cur;
			cur = seg;
		}
		cur -= old;
	}
	tx[nd] = x[k - 1]; ty[nd] = y[k - 1]; nd++;
	if (nd > want) { tx[want - 1] = x[k - 1]; ty[want - 1] = y[k - 1]; nd = want; }
	while (nd < want) {                       /* duplicate the last inner point, keep the end */
		tx[nd] = x[k - 1]; ty[nd] = y[k - 1];
		tx[nd - 1] = tx[nd - 2]; ty[nd - 1] = ty[nd - 2];
		nd++;
	}
	for (i = 0; i < want; i++) { ox[i] = tx[i]; oy[i] = ty[i]; }
	free(tx); free(ty);
	return 0;
}

/* The forces on the points of every tie depend only on the positions of the previous iteration, so the ties can be shared
   out over threads (tie i goes to thread i mod nthreads; the numbers are the same for any number of threads). */
typedef struct {
	double *X, *Y, *FX, *FY;
	const double *len;
	const nwint *cs, *cl;
	nwint m, np, cur, first, step;
	double K, pn, eps;
} fd_job;

static void fd_forces(const fd_job *q) {
	double *X = q->X, *Y = q->Y, K = q->K, pn = q->pn, eps = q->eps;
	const nwint *cs = q->cs, *cl = q->cl;
	nwint i, k, c, np = q->np, cur = q->cur;
	for (i = q->first; i < q->m; i += q->step) {
		double kP = q->len[i] > 0 ? K / q->len[i] / (pn + 1.0) : 0;
		double *x = X + i * np, *y = Y + i * np, *fx = q->FX + i * np, *fy = q->FY + i * np;
		fx[0] = fy[0] = fx[cur - 1] = fy[cur - 1] = 0;
		for (k = 1; k < cur - 1; k++) {
			fx[k] = (x[k - 1] - x[k] + x[k + 1] - x[k]) * kP;
			fy[k] = (y[k - 1] - y[k] + y[k + 1] - y[k]) * kP;
		}
		if (cs[i + 1] > cs[i]) {
			for (k = 1; k < cur - 1; k++) {
				double sx = 0, sy = 0;
				for (c = cs[i]; c < cs[i + 1]; c++) {
					double dx = X[cl[c] * np + k] - x[k], dy = Y[cl[c] * np + k] - y[k], d;
					if (fabs(dx) > eps || fabs(dy) > eps) {
						d = sqrt(dx * dx + dy * dy);
						sx += dx / d; sy += dy / d;
					}
				}
				fx[k] += sx; fy[k] += sy;
			}
		}
	}
}

#ifndef NW_NO_THREADS
static void *fd_thread(void *arg) { fd_forces((const fd_job *)arg); return NULL; }
#endif

#define FD_MAXTHREADS 64
static void fd_all(const fd_job *base, int nthreads) {
	fd_job jobs[FD_MAXTHREADS];
	int t;
#ifndef NW_NO_THREADS
	pthread_t th[FD_MAXTHREADS];
	int started[FD_MAXTHREADS];
	if (nthreads > FD_MAXTHREADS) nthreads = FD_MAXTHREADS;
	if (nthreads < 1 || base->m < 200) nthreads = 1;       /* few ties: starting threads costs more than it saves */
#else
	nthreads = 1;
#endif
	for (t = 0; t < nthreads; t++) { jobs[t] = *base; jobs[t].first = t; jobs[t].step = nthreads; }
#ifndef NW_NO_THREADS
	for (t = 1; t < nthreads; t++) started[t] = (nw_thread_create(&th[t], fd_thread, &jobs[t]) == 0);
	fd_forces(&jobs[0]);
	for (t = 1; t < nthreads; t++) {
		if (started[t]) pthread_join(th[t], NULL);
		else fd_forces(&jobs[t]);
	}
#else
	fd_forces(&jobs[0]);
#endif
}

static int comb_fdeb(nwint m, const double *p) {
	int nthreads = (int)p[12];                  /* 0 (not given) = one */
	double K = p[3], Cc = p[4], Pn = p[5], Prate = p[6], S = p[7], Iter = p[8], Irate = p[9], thr = p[10], eps = p[11];
	double *E = NULL, *len = NULL, *len2 = NULL, *X = NULL, *Y = NULL, *FX = NULL, *FY = NULL, *X2 = NULL, *Y2 = NULL;
	char *miss = NULL;
	nwint *cs = NULL, *cl = NULL;               /* compatible ties of every tie: start (m + 1), list */
	nwint i, j, k, e, cy, np, np0, ncy, cnt, tot = 0, nf = 0;
	double it;
	nwint v;
	int rc = 2;

	if (m < 1) return 0;
	if (!(Pn >= 1) || Pn != floor(Pn) || !(Prate >= 1) || (Prate != floor(Prate) && Cc > 1) || Pn + 2 > 4096) return 198;
	ncy = (nwint)Cc;
	E = (double *)malloc((size_t)m * 4 * sizeof(double));
	len = (double *)malloc((size_t)m * sizeof(double));
	len2 = (double *)malloc((size_t)m * sizeof(double));
	miss = (char *)calloc((size_t)m, 1);
	cs = (nwint *)calloc((size_t)m + 1, sizeof(nwint));
	if (!E || !len || !len2 || !miss || !cs) goto done;
	for (i = 0; i < m; i++)
		for (v = 0; v < 4; v++) {
			double d;
			NW_VDATA(v + 1, i + 1, &d);
			E[4 * i + v] = d;
			if (fd_missing(d)) miss[i] = 1;
		}
	for (i = 0; i < m; i++) {
		if (miss[i]) { len[i] = 0; len2[i] = 0; continue; }
		len[i] = sqrt((E[4 * i + 2] - E[4 * i]) * (E[4 * i + 2] - E[4 * i]) + (E[4 * i + 3] - E[4 * i + 1]) * (E[4 * i + 3] - E[4 * i + 1]));
		len2[i] = (E[4 * i + 2] - E[4 * i]) * (E[4 * i + 2] - E[4 * i]) + (E[4 * i + 3] - E[4 * i + 1]) * (E[4 * i + 3] - E[4 * i + 1]);
	}
	/* compatible ties: pass 1 counts, pass 2 fills (ascending order of the partner, as in nwplot.ado) */
	{
		nwint *deg = (nwint *)calloc((size_t)m, sizeof(nwint));
		nwint *fill;
		if (!deg) goto done;
		for (i = 0; i < m; i++) if (len[i] > 0) for (j = i + 1; j < m; j++) if (len[j] > 0 && fd_compat(E, len, len2, i, j, thr)) { deg[i]++; deg[j]++; }
		for (i = 0; i < m; i++) { cs[i + 1] = cs[i] + deg[i]; if (deg[i] > 0) nf++; }
		tot = cs[m];
		cl = (nwint *)malloc((size_t)(tot > 0 ? tot : 1) * sizeof(nwint));
		fill = deg;
		if (!cl) { free(deg); goto done; }
		for (i = 0; i < m; i++) fill[i] = cs[i];
		for (i = 0; i < m; i++) if (len[i] > 0) for (j = i + 1; j < m; j++) if (len[j] > 0 && fd_compat(E, len, len2, i, j, thr)) { cl[fill[i]++] = j; cl[fill[j]++] = i; }
		free(deg);
	}
	/* final number of points per tie */
	{
		double pn = Pn;
		for (cy = 1; cy < ncy; cy++) pn *= Prate;
		np0 = (nwint)Pn + 2;
		np = (nwint)pn + 2;
		if (np > 4096) { rc = 198; goto done; }
	}
	X = (double *)malloc((size_t)m * (size_t)np * sizeof(double));
	Y = (double *)malloc((size_t)m * (size_t)np * sizeof(double));
	FX = (double *)malloc((size_t)m * (size_t)np * sizeof(double));
	FY = (double *)malloc((size_t)m * (size_t)np * sizeof(double));
	if (!X || !Y || !FX || !FY) goto done;
	/* start: the end points and the middle (Pn = 1), or the even division of the straight tie */
	{
		nwint cur = np0;
		for (i = 0; i < m; i++) {
			if (miss[i]) { for (k = 0; k < cur; k++) { X[i * np + k] = SV_missval; Y[i * np + k] = SV_missval; } continue; }
			if (Pn == 1) {
				X[i * np] = E[4 * i]; X[i * np + 1] = (E[4 * i] + E[4 * i + 2]) / 2.0; X[i * np + 2] = E[4 * i + 2];
				Y[i * np] = E[4 * i + 1]; Y[i * np + 1] = (E[4 * i + 1] + E[4 * i + 3]) / 2.0; Y[i * np + 2] = E[4 * i + 3];
			}
			else {
				double sx[2], sy[2];
				sx[0] = E[4 * i]; sy[0] = E[4 * i + 1]; sx[1] = E[4 * i + 2]; sy[1] = E[4 * i + 3];
				if (fd_divide(sx, sy, 2, (nwint)Pn, X + i * np, Y + i * np)) goto done;
			}
		}
	}
	{
		double pn = Pn, step = S, iters = Iter;
		nwint cur = np0;
		for (cy = 1; cy <= ncy; cy++) {
			for (it = 1; it <= iters; it++) {
				{
					fd_job base;
					base.X = X; base.Y = Y; base.FX = FX; base.FY = FY; base.len = len; base.cs = cs; base.cl = cl;
					base.m = m; base.np = np; base.cur = cur; base.K = K; base.pn = pn; base.eps = eps;
					fd_all(&base, nthreads);
				}
				for (i = 0; i < m; i++) {
					if (miss[i]) continue;
					for (k = 0; k < cur; k++) { X[i * np + k] += step * FX[i * np + k]; Y[i * np + k] += step * FY[i * np + k]; }
				}
			}
			step /= 2.0;
			pn *= Prate;
			iters = floor(iters * Irate);
			if (cy < ncy) {
				nwint nn = (nwint)pn + 2;
				for (i = 0; i < m; i++) {
					if (miss[i]) { for (k = 0; k < nn; k++) { X[i * np + k] = SV_missval; Y[i * np + k] = SV_missval; } continue; }
					{
						double *nx = (double *)malloc((size_t)nn * sizeof(double)), *ny = (double *)malloc((size_t)nn * sizeof(double));
						if (!nx || !ny) { free(nx); free(ny); goto done; }
						if (fd_divide(X + i * np, Y + i * np, cur, (nwint)pn, nx, ny)) { free(nx); free(ny); goto done; }
						for (k = 0; k < nn; k++) { X[i * np + k] = nx[k]; Y[i * np + k] = ny[k]; }
						free(nx); free(ny);
					}
				}
				cur = nn;
			}
		}
		np = cur;
	}
	(void)nf; (void)X2; (void)Y2; (void)e; (void)cnt;
	if (res_alloc(m, 2 * np)) goto done;
	/* the buffers were laid out with the stride of the final np (cur == np here), so the rows are contiguous */
	for (i = 0; i < m; i++)
		for (k = 0; k < np; k++) {
			g_res[i * 2 * np + k] = miss[i] ? SV_missval : X[i * np + k];
			g_res[i * 2 * np + np + k] = miss[i] ? SV_missval : Y[i * np + k];
		}
	pub_result(0, m, 2 * np);
	rc = 0;
done:
	free(E); free(len); free(len2); free(miss); free(cs); free(cl); free(X); free(Y); free(FX); free(FY);
	return rc;
}
