/*
	nwtemporal.h -- native (C) kernel of nwtpath (plugin generation 14, kernel code 56): time-respecting paths of a
	temporal network.

	#included by nwcomb.h after nwnative390.h (one plugin binary); NWCOMB_VERSION 14 announces it.  Wire protocol as in
	nwcomb.h, with one difference: variable 4 holds one value per TIE (the end of an interval), not one per node.

	56  tpath   par (after "56 n nties"):  p3 interval (1: contacts are intervals [start, end), a missing end is open;
	            0: contacts at single times), p4 directed, p5 T0 (start), p6 T1 (no departure at T1 or later; 1e300 = no
	            end), p7 delta (step time), p8 task, p9 betweenness (task 1), p10 source (task 2, node number),
	            p11 closed (task 4).
	            Ties: ego, alter, start in variables 1..3, the end in variable 4 (read only when p3 = 1).
	            A path leaves a node at the earliest when it has arrived there, and arrives delta later than it left.  A
	            contact at one time is used at that time only, an interval at every time in it; the departure lies in
	            [T0, T1).  Earliest arrival times; ties of the arrival time are broken by fewer steps.
	            task 1: n x 4 (n x 5 with betweenness): size of the forward set, of the backward set (the node itself
	                    included), sum of the elapsed times (arrival - T0) to the nodes reached, sum of the elapsed
	                    times from the nodes that reach it; temporal betweenness (contacts at single times, delta > 0).
	            task 2: n x 2: elapsed time and steps of the earliest path from the source (missing: not reached).
	            task 3: n x n: elapsed times of the earliest paths of all pairs (row = source).
	            task 4: n x 4: total duration of the tie spells inside [T0, T1) (p11 = 1: closed at T1) as sender (an
	                    undirected network: of any tie) and as receiver, and the numbers of these spells.
	            Status 2 = out of memory.
*/

#define ALG_TPATH 56
#define TP_INF 1e300

static int tp_miss(double x) { return x >= 1e300 || x != x; }

typedef struct {
	nwint n, m;          /* nodes, contacts (undirected ones twice) */
	int sweep;           /* 1: all contacts at single times, sorted by time */
	nwint *tl, *hd;      /* tail, head (0-based) */
	double *s, *e;       /* start (time), end */
	nwint *ptr;          /* sweep: first contact of each time group (ng + 1 entries); otherwise the first contact of each node (n + 1) */
	nwint ng;
} tp_g_t;

static void tp_gfree(tp_g_t *g) {
	free(g->tl); free(g->hd); free(g->s); free(g->e); free(g->ptr);
	memset(g, 0, sizeof(*g));
}

static const double *tp_sort_s;
static const nwint *tp_sort_a, *tp_sort_b;
static int tp_cmp_time(const void *x, const void *y) {
	nwint i = *(const nwint *)x, j = *(const nwint *)y;
	if (tp_sort_s[i] != tp_sort_s[j]) return tp_sort_s[i] < tp_sort_s[j] ? -1 : 1;
	if (tp_sort_a[i] != tp_sort_a[j]) return tp_sort_a[i] < tp_sort_a[j] ? -1 : 1;
	if (tp_sort_b[i] != tp_sort_b[j]) return tp_sort_b[i] < tp_sort_b[j] ? -1 : 1;
	return 0;
}
static int tp_cmp_tail(const void *x, const void *y) {
	nwint i = *(const nwint *)x, j = *(const nwint *)y;
	if (tp_sort_a[i] != tp_sort_a[j]) return tp_sort_a[i] < tp_sort_a[j] ? -1 : 1;
	if (tp_sort_s[i] != tp_sort_s[j]) return tp_sort_s[i] < tp_sort_s[j] ? -1 : 1;
	if (tp_sort_b[i] != tp_sort_b[j]) return tp_sort_b[i] < tp_sort_b[j] ? -1 : 1;
	return 0;
}

/* builds the contacts; returns 1 on out of memory */
static int tp_gbuild(tp_g_t *g, nwint n, nwint nties, const nwint *ei, const nwint *ej, const double *st, const double *en,
		int interval, int directed, double T0, double T1) {
	nwint k, c = 0, m = 0, r;
	nwint *ta = NULL, *tb = NULL, *ord = NULL;
	double *ts = NULL, *te = NULL;
	size_t cap = (size_t)nties * (directed ? 1 : 2) + 1;
	memset(g, 0, sizeof(*g));
	g->n = n;
	ta = (nwint *)malloc(cap * sizeof(nwint)); tb = (nwint *)malloc(cap * sizeof(nwint));
	ts = (double *)malloc(cap * sizeof(double)); te = (double *)malloc(cap * sizeof(double));
	ord = (nwint *)malloc(cap * sizeof(nwint));
	if (!ta || !tb || !ts || !te || !ord) { free(ta); free(tb); free(ts); free(te); free(ord); return 1; }
	g->sweep = !interval;
	for (k = 0; k < nties; k++) {
		nwint a = ei[k] - 1, b = ej[k] - 1;
		double s = st[k], e;
		int pass;
		if (a < 0 || b < 0 || a >= n || b >= n || a == b || tp_miss(s)) continue;
		e = interval ? (tp_miss(en[k]) ? TP_INF : en[k]) : s;
		if (!interval && !(s >= T0 && s < T1)) continue;
		for (pass = 0; pass < (directed ? 1 : 2); pass++) {
			ta[m] = pass ? b : a; tb[m] = pass ? a : b; ts[m] = s; te[m] = e; m++;
		}
	}
	for (c = 0; c < m; c++) ord[c] = c;
	tp_sort_s = ts;
	if (g->sweep) { tp_sort_a = ta; tp_sort_b = tb; qsort(ord, (size_t)m, sizeof(nwint), tp_cmp_time); }
	else { tp_sort_a = ta; tp_sort_b = tb; qsort(ord, (size_t)m, sizeof(nwint), tp_cmp_tail); }
	g->m = m;
	g->tl = (nwint *)malloc((size_t)(m + 1) * sizeof(nwint)); g->hd = (nwint *)malloc((size_t)(m + 1) * sizeof(nwint));
	g->s = (double *)malloc((size_t)(m + 1) * sizeof(double)); g->e = (double *)malloc((size_t)(m + 1) * sizeof(double));
	if (!g->tl || !g->hd || !g->s || !g->e) { free(ta); free(tb); free(ts); free(te); free(ord); tp_gfree(g); return 1; }
	for (c = 0; c < m; c++) { g->tl[c] = ta[ord[c]]; g->hd[c] = tb[ord[c]]; g->s[c] = ts[ord[c]]; g->e[c] = te[ord[c]]; }
	free(ta); free(tb); free(ts); free(te); free(ord);
	if (g->sweep) {
		nwint ng = 0;
		g->ptr = (nwint *)malloc((size_t)(m + 2) * sizeof(nwint));
		if (!g->ptr) { tp_gfree(g); return 1; }
		for (c = 0; c < m; c++) if (c == 0 || g->s[c] != g->s[c - 1]) g->ptr[ng++] = c;
		g->ptr[ng] = m;
		g->ng = ng;
	}
	else {
		g->ptr = (nwint *)calloc((size_t)n + 2, sizeof(nwint));
		if (!g->ptr) { tp_gfree(g); return 1; }
		for (r = 0; r < m; r++) g->ptr[g->tl[r] + 1]++;
		for (r = 0; r < n; r++) g->ptr[r + 1] += g->ptr[r];
	}
	return 0;
}

typedef struct { double *k1; nwint *k2, *hn; nwint sz; } tp_heap_t;

static void tp_push(tp_heap_t *h, double a, nwint hp, nwint u) {
	nwint i = ++h->sz, p;
	while (i > 1) {
		p = i / 2;
		if (h->k1[p] < a || (h->k1[p] == a && h->k2[p] <= hp)) break;
		h->k1[i] = h->k1[p]; h->k2[i] = h->k2[p]; h->hn[i] = h->hn[p];
		i = p;
	}
	h->k1[i] = a; h->k2[i] = hp; h->hn[i] = u;
}

static void tp_pop(tp_heap_t *h, double *a, nwint *hp, nwint *u) {
	double la; nwint lh, lu, i, c;
	*a = h->k1[1]; *hp = h->k2[1]; *u = h->hn[1];
	la = h->k1[h->sz]; lh = h->k2[h->sz]; lu = h->hn[h->sz];
	h->sz--;
	if (h->sz < 1) return;
	i = 1;
	while (2 * i <= h->sz) {
		c = 2 * i;
		if (c < h->sz && (h->k1[c + 1] < h->k1[c] || (h->k1[c + 1] == h->k1[c] && h->k2[c + 1] < h->k2[c]))) c++;
		if (h->k1[c] < la || (h->k1[c] == la && h->k2[c] < lh)) {
			h->k1[i] = h->k1[c]; h->k2[i] = h->k2[c]; h->hn[i] = h->hn[c];
			i = c;
		}
		else break;
	}
	h->k1[i] = la; h->k2[i] = lh; h->hn[i] = lu;
}

/* earliest arrival times arr (TP_INF = not reached) and steps hop (-1) from src */
static void tp_run(const tp_g_t *g, nwint src, double T0, double T1, double delta, double *arr, nwint *hop, tp_heap_t *h) {
	nwint n = g->n, i, r, u, v, nh, hp, gi;
	double a, t, d, na;
	for (i = 0; i < n; i++) { arr[i] = TP_INF; hop[i] = -1; }
	arr[src] = T0; hop[src] = 0;
	if (g->sweep) {
		for (gi = 0; gi < g->ng; gi++) {
			int changed = 1;
			while (changed) {
				changed = 0;
				for (r = g->ptr[gi]; r < g->ptr[gi + 1]; r++) {
					u = g->tl[r]; a = arr[u];
					if (a >= TP_INF) continue;
					t = g->s[r];
					if (a > t) continue;
					na = t + delta; nh = hop[u] + 1; v = g->hd[r];
					if (na < arr[v] || (na == arr[v] && nh < hop[v])) { arr[v] = na; hop[v] = nh; changed = 1; }
				}
				if (delta > 0) break;
			}
		}
		return;
	}
	h->sz = 0;
	tp_push(h, T0, 0, src);
	while (h->sz > 0) {
		tp_pop(h, &a, &hp, &u);
		if (a != arr[u] || hp != hop[u]) continue;
		for (r = g->ptr[u]; r < g->ptr[u + 1]; r++) {
			double cs = g->s[r], ce = g->e[r];
			d = a > cs ? a : cs;
			if (!(d < ce)) continue;
			if (!(d < T1)) continue;
			v = g->hd[r];
			na = d + delta; nh = hp + 1;
			if (na < arr[v] || (na == arr[v] && nh < hop[v])) { arr[v] = na; hop[v] = nh; tp_push(h, na, nh, v); }
		}
	}
}

/* fewest steps among the paths that arrive at each node at its earliest arrival time arr (layers of at most k steps:
   cur[] = earliest arrival with at most k steps; a node gets the first k at which cur equals arr). hop[] = -1: not reached.
   Returns 1 on out of memory. */
static int tp_steps(const tp_g_t *g, nwint src, double T0, double T1, double delta, const double *arr, nwint *hop) {
	nwint n = g->n, r, i, k, u, v;
	double *cur = (double *)malloc((size_t)(n + 1) * sizeof(double)), *nxt = (double *)malloc((size_t)(n + 1) * sizeof(double));
	double a, d, na;
	int changed;
	if (!cur || !nxt) { free(cur); free(nxt); return 1; }
	for (i = 0; i < n; i++) { cur[i] = TP_INF; hop[i] = -1; }
	cur[src] = T0; hop[src] = 0;
	for (k = 1; k <= n; k++) {
		for (i = 0; i < n; i++) nxt[i] = cur[i];
		for (r = 0; r < g->m; r++) {
			u = g->tl[r]; a = cur[u];
			if (a >= TP_INF) continue;
			if (g->sweep) { d = g->s[r]; if (a > d) continue; }
			else { d = a > g->s[r] ? a : g->s[r]; if (!(d < g->e[r]) || !(d < T1)) continue; }
			v = g->hd[r]; na = d + delta;
			if (na < nxt[v]) nxt[v] = na;
		}
		changed = 0;
		for (i = 0; i < n; i++) {
			if (nxt[i] < cur[i]) changed = 1;
			if (hop[i] < 0 && nxt[i] == arr[i]) hop[i] = k;
		}
		if (!changed) break;
		{ double *tmp = cur; cur = nxt; nxt = tmp; }
	}
	free(cur); free(nxt);
	return 0;
}

/* betweenness of contacts at single times (g->sweep, delta > 0); returns 1 on out of memory */
static int tp_betw(const tp_g_t *g, double delta, double *bet, int directed) {
	nwint n = g->n, m = g->m, s, c, j, v, u, Hs, i, accc = 0;
	double *Acc = NULL, *NC = NULL, *cnt = NULL, *sig = NULL, *cum = NULL, base, acc;
	nwint *hC = NULL, *bestH = NULL, *fh = NULL;
	double *firstT = NULL;
	int oom = 0;
	for (i = 0; i < n; i++) bet[i] = 0;
	if (m == 0) return 0;
	hC = (nwint *)malloc((size_t)m * sizeof(nwint)); NC = (double *)malloc((size_t)m * sizeof(double));
	cum = (double *)malloc((size_t)m * sizeof(double));
	bestH = (nwint *)malloc((size_t)n * sizeof(nwint)); cnt = (double *)malloc((size_t)n * sizeof(double));
	firstT = (double *)malloc((size_t)n * sizeof(double)); fh = (nwint *)malloc((size_t)n * sizeof(nwint));
	sig = (double *)malloc((size_t)n * sizeof(double));
	if (!hC || !NC || !cum || !bestH || !cnt || !firstT || !fh || !sig) { oom = 1; goto done; }
	for (s = 0; s < n; s++) {
		Hs = 0;
		for (i = 0; i < n; i++) { bestH[i] = -1; cnt[i] = 0; firstT[i] = TP_INF; fh[i] = -1; sig[i] = 0; }
		bestH[s] = 0; cnt[s] = 1;
		for (c = 0; c < m; c++) { hC[c] = -1; NC[c] = 0; cum[c] = 0; }
		j = 0;
		for (c = 0; c < m; c++) {
			while (j < m && g->s[j] + delta <= g->s[c]) {
				if (hC[j] >= 0) {
					v = g->hd[j];
					if (bestH[v] < 0 || hC[j] < bestH[v]) { bestH[v] = hC[j]; cnt[v] = NC[j]; }
					else if (hC[j] == bestH[v]) cnt[v] += NC[j];
				}
				j++;
			}
			u = g->tl[c];
			if (bestH[u] >= 0) {
				hC[c] = bestH[u] + 1; NC[c] = cnt[u];
				if (hC[c] > Hs) Hs = hC[c];
				v = g->hd[c];
				if (v != s) {
					if (firstT[v] >= TP_INF) { firstT[v] = g->s[c]; fh[v] = hC[c]; sig[v] = NC[c]; }
					else if (g->s[c] == firstT[v]) {
						if (hC[c] < fh[v]) { fh[v] = hC[c]; sig[v] = NC[c]; }
						else if (hC[c] == fh[v]) sig[v] += NC[c];
					}
				}
			}
		}
		if (Hs == 0) continue;
		if (accc < Hs + 2) {
			if ((double)n * (double)(Hs + 2) > 4e8) { oom = 1; goto done; }
			free(Acc);
			Acc = (double *)calloc((size_t)n * (size_t)(Hs + 2), sizeof(double));
			if (!Acc) { oom = 1; goto done; }
			accc = Hs + 2;
		}
		j = m - 1;
		for (c = m - 1; c >= 0; c--) {
			while (j >= 0 && g->s[j] >= g->s[c] + delta) {
				if (hC[j] >= 0 && cum[j] > 0) Acc[(size_t)g->tl[j] * (size_t)accc + (size_t)hC[j]] += cum[j];
				j--;
			}
			if (hC[c] < 0) continue;
			v = g->hd[c];
			acc = Acc[(size_t)v * (size_t)accc + (size_t)hC[c] + 1];
			base = 0;
			if (v != s && g->s[c] == firstT[v] && hC[c] == fh[v]) base = 1.0 / sig[v];
			cum[c] = base + acc;
			if (acc > 0) bet[v] += NC[c] * acc;
		}
		for (c = 0; c < m; c++) if (hC[c] >= 0) Acc[(size_t)g->tl[c] * (size_t)accc + (size_t)hC[c]] = 0;
	}
	if (!directed) for (i = 0; i < n; i++) bet[i] /= 2;
done:
	free(Acc); free(hC); free(NC); free(cum); free(bestH); free(cnt); free(firstT); free(fh); free(sig);
	return oom;
}

static int comb_tpath(nwint n, nwint nties, const nwint *ei, const nwint *ej, const double *st, const double *en, const double *p) {
	int interval = (int)p[3], directed = (int)p[4], task = (int)p[8], wantb = (int)p[9], closed = (int)p[11];
	double T0 = p[5], T1 = p[6], delta = p[7];
	nwint src = (nwint)p[10] - 1, s, i, cols, k;
	tp_g_t g;
	double *arr = NULL, *dd = NULL;
	nwint *hop = NULL;
	tp_heap_t h;
	memset(&h, 0, sizeof(h));

	if (task == 4) {
		/* durations: from the ties, no search */
		cols = 4;
		if (res_alloc(n, cols)) return 2;
		for (i = 0; i < n * cols; i++) g_res[i] = 0;
		for (k = 0; k < nties; k++) {
			nwint a = ei[k] - 1, b = ej[k] - 1;
			double s0 = st[k], e, d;
			if (a < 0 || b < 0 || a >= n || b >= n || tp_miss(s0)) continue;
			if (!interval) {
				if (s0 < T0 || s0 > T1 || (s0 == T1 && !closed)) continue;
				d = 0;
			}
			else {
				e = tp_miss(en[k]) ? TP_INF : en[k];
				if (e < s0) continue;   /* a tie that ends before it starts does not exist */
				if (e > T1) e = T1;
				if (!((s0 < T1 || (closed && s0 == T1)) && e > T0)) continue;
				d = e - (s0 > T0 ? s0 : T0);
			}
			if (directed) {
				g_res[a * 4 + 0] += d; g_res[a * 4 + 2] += 1;
				g_res[b * 4 + 1] += d; g_res[b * 4 + 3] += 1;
			}
			else {
				g_res[a * 4 + 0] += d; g_res[a * 4 + 2] += 1;
				g_res[b * 4 + 0] += d; g_res[b * 4 + 2] += 1;
			}
		}
		pub_result(0, n, cols);
		return 0;
	}

	if (tp_gbuild(&g, n, nties, ei, ej, st, en, interval, directed, T0, T1)) return 2;
	arr = (double *)malloc((size_t)n * sizeof(double));
	hop = (nwint *)malloc((size_t)n * sizeof(nwint));
	dd = (double *)calloc((size_t)n + 1, sizeof(double));
	h.k1 = (double *)malloc((size_t)(g.m + 3) * sizeof(double));
	h.k2 = (nwint *)malloc((size_t)(g.m + 3) * sizeof(nwint));
	h.hn = (nwint *)malloc((size_t)(g.m + 3) * sizeof(nwint));
	if (!arr || !hop || !dd || !h.k1 || !h.k2 || !h.hn) { free(arr); free(hop); free(dd); free(h.k1); free(h.k2); free(h.hn); tp_gfree(&g); return 2; }

	if (task == 2) {
		if (res_alloc(n, 2)) goto oom;
		if (src < 0 || src >= n) { for (i = 0; i < n * 2; i++) g_res[i] = SV_missval; }
		else {
			tp_run(&g, src, T0, T1, delta, arr, hop, &h);
			if (tp_steps(&g, src, T0, T1, delta, arr, hop)) goto oom;
			for (i = 0; i < n; i++) {
				g_res[i * 2] = arr[i] < TP_INF ? arr[i] - T0 : SV_missval;
				g_res[i * 2 + 1] = arr[i] < TP_INF ? (double)hop[i] : SV_missval;
			}
		}
		pub_result(0, n, 2);
	}
	else if (task == 3) {
		if (res_alloc(n, n)) goto oom;
		for (s = 0; s < n; s++) {
			tp_run(&g, s, T0, T1, delta, arr, hop, &h);
			for (i = 0; i < n; i++) g_res[s * n + i] = arr[i] < TP_INF ? arr[i] - T0 : SV_missval;
		}
		pub_result(0, n, n);
	}
	else {
		cols = wantb ? 5 : 4;
		if (res_alloc(n, cols)) goto oom;
		for (i = 0; i < n * cols; i++) g_res[i] = 0;
		for (s = 0; s < n; s++) {
			double sum = 0;
			nwint reach = 0;
			tp_run(&g, s, T0, T1, delta, arr, hop, &h);
			for (i = 0; i < n; i++) {
				if (arr[i] < TP_INF) {
					reach++; sum += arr[i] - T0;
					g_res[i * cols + 1] += 1;
					g_res[i * cols + 3] += arr[i] - T0;
				}
			}
			g_res[s * cols + 0] = (double)reach;
			g_res[s * cols + 2] = sum;
		}
		if (wantb) {
			if (tp_betw(&g, delta, dd, directed)) goto oom;
			for (i = 0; i < n; i++) g_res[i * cols + 4] = dd[i];
		}
		pub_result(0, n, cols);
	}
	free(arr); free(hop); free(dd); free(h.k1); free(h.k2); free(h.hn); tp_gfree(&g);
	return 0;
oom:
	free(arr); free(hop); free(dd); free(h.k1); free(h.k2); free(h.hn); tp_gfree(&g);
	return 2;
}
