/*
	nwbatch1.h -- native (C) kernels of the centrality commands (plugin generation 17, kernel codes 64 and 65).

	#included by nwcomb.h after nwlayout.h (one plugin binary); NWCOMB_VERSION 17 announces it.  Wire protocol as in nwcomb.h:
	the arcs (v1 = from, v2 = to, 1-based) are given as they are (an undirected tie as two arcs), no per-node values.

	64  bfsstats   par (after "64 n nties"):  p3 reverse (1: search along the in-ties), p4 cutoff (the search stops at this
	               number of steps; 0 = no limit), p5 alpha.  Breadth-first search from every node, without tie values;
	               self-loops are ignored.  Result n x 4: sum of the distances to the nodes reached (not the node itself),
	               number of these nodes, sum of alpha^distance, sum of 1/distance.  No n x n matrix.
	65  btwfamily  par: p3 kind (0 betweenness, 1 stress, 2 load), p4 directed (0: the sums count every pair twice and are
	               halved, for betweenness and stress), p5 cutoff (kinds 0 and 1: only shortest paths of at most this length
	               count; 0 = no limit; not for load), p6 edge (kind 0 only: 1 = one value per arc, the dependency summed over
	               all sources, in the order of the arcs given).  Result n x 1 (node scores) or nties x 1 (edge = 1; the
	               caller adds the two arcs of an undirected tie and halves).
	               Betweenness: Brandes (2001).  Stress: sigma(s,v) times the number of shortest-path continuations from v,
	               summed over the sources s (sna::stresscent).  Load: every node sends a packet to the target, divided in
	               equal shares between the successors that are one step closer to the target (Goh et al. 2001; sna::loadcent),
	               all ordered pairs, endpoints included.
	               Arcs must not repeat (a repeated arc counts as a second path).
	66  arcalt     par: p3 cutoff (0 = none).  For every arc (i -> j) given: the length of the shortest path from i to j that
	               does not use this arc (the other arcs, also j -> i, stay); a self-loop (i -> i) gets the length of the
	               shortest cycle through i that does not use it.  -1 = there is no such path (the arc is a bridge in the
	               sense of nwbridges), or none of at most cutoff steps.  Result nties x 1, in the order of the arcs.
	Status 2 = out of memory.
*/

#define ALG_BFSSTATS 64
#define ALG_BTWFAMILY 65
#define ALG_ARCALT 66

typedef struct {
	nwint n, m;
	nwint *fp, *fc, *fa;    /* forward: first arc of each node (n + 2), head, arc number */
	nwint *rp, *rc, *ra;    /* reverse: first arc into each node, tail, arc number */
} b1_g_t;

static void b1_free(b1_g_t *g) {
	free(g->fp); free(g->fc); free(g->fa); free(g->rp); free(g->rc); free(g->ra);
	g->fp = g->fc = g->fa = g->rp = g->rc = g->ra = NULL;
}

static int b1_build(b1_g_t *g, nwint n, nwint nties, const nwint *ei, const nwint *ej, int want_rev) {
	nwint k, v, *cur;
	memset(g, 0, sizeof(*g));
	g->n = n;
	g->fp = (nwint *)calloc((size_t)n + 3, sizeof(nwint));
	g->fc = (nwint *)malloc((size_t)(nties > 0 ? nties : 1) * sizeof(nwint));
	g->fa = (nwint *)malloc((size_t)(nties > 0 ? nties : 1) * sizeof(nwint));
	cur = (nwint *)malloc((size_t)(n + 3) * sizeof(nwint));
	if (want_rev) {
		g->rp = (nwint *)calloc((size_t)n + 3, sizeof(nwint));
		g->rc = (nwint *)malloc((size_t)(nties > 0 ? nties : 1) * sizeof(nwint));
		g->ra = (nwint *)malloc((size_t)(nties > 0 ? nties : 1) * sizeof(nwint));
	}
	if (!g->fp || !g->fc || !g->fa || !cur || (want_rev && (!g->rp || !g->rc || !g->ra))) { free(cur); b1_free(g); return 1; }
	for (k = 0; k < nties; k++) {
		if (ei[k] < 1 || ej[k] < 1 || ei[k] > n || ej[k] > n || ei[k] == ej[k]) continue;
		g->fp[ei[k] + 1]++;
		if (want_rev) g->rp[ej[k] + 1]++;
	}
	g->fp[1] = 0;
	for (v = 1; v <= n; v++) g->fp[v + 1] += g->fp[v];
	for (v = 1; v <= n; v++) cur[v] = g->fp[v];
	for (k = 0; k < nties; k++) {
		if (ei[k] < 1 || ej[k] < 1 || ei[k] > n || ej[k] > n || ei[k] == ej[k]) continue;
		g->fc[cur[ei[k]]] = ej[k]; g->fa[cur[ei[k]]] = k; cur[ei[k]]++;
	}
	g->m = g->fp[n + 1];
	if (want_rev) {
		g->rp[1] = 0;
		for (v = 1; v <= n; v++) g->rp[v + 1] += g->rp[v];
		for (v = 1; v <= n; v++) cur[v] = g->rp[v];
		for (k = 0; k < nties; k++) {
			if (ei[k] < 1 || ej[k] < 1 || ei[k] > n || ej[k] > n || ei[k] == ej[k]) continue;
			g->rc[cur[ej[k]]] = ei[k]; g->ra[cur[ej[k]]] = k; cur[ej[k]]++;
		}
	}
	free(cur);
	return 0;
}

static int comb_bfsstats(nwint n, nwint nties, const nwint *ei, const nwint *ej, const double *p) {
	b1_g_t g;
	nwint s, h, t, v, w, k, *queue, *dist;
	int reverse = (int)p[3];
	nwint cutoff = (nwint)p[4];
	double alpha = p[5];
	const nwint *cp, *cc;

	queue = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	dist = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	if (!queue || !dist || b1_build(&g, n, nties, ei, ej, reverse)) { free(queue); free(dist); return 2; }
	if (reverse) { cp = g.rp; cc = g.rc; } else { cp = g.fp; cc = g.fc; }
	if (res_alloc(n, 4)) { free(queue); free(dist); b1_free(&g); return 2; }
	for (v = 0; v <= n; v++) dist[v] = -1;
	for (s = 1; s <= n; s++) {
		double far = 0, kz = 0, hm = 0;
		nwint cnt = 0;
		h = 0; t = 0;
		queue[t++] = s;
		dist[s] = 0;
		while (h < t) {
			v = queue[h++];
			if (cutoff > 0 && dist[v] >= cutoff) continue;
			for (k = cp[v]; k < cp[v + 1]; k++) {
				w = cc[k];
				if (dist[w] < 0) { dist[w] = dist[v] + 1; queue[t++] = w; }
			}
		}
		for (h = 1; h < t; h++) {
			double d = (double)dist[queue[h]];
			far += d; kz += pow(alpha, d); hm += 1.0 / d; cnt++;
		}
		g_res[(s - 1) * 4 + 0] = far;
		g_res[(s - 1) * 4 + 1] = (double)cnt;
		g_res[(s - 1) * 4 + 2] = kz;
		g_res[(s - 1) * 4 + 3] = hm;
		for (h = 0; h < t; h++) dist[queue[h]] = -1;
	}
	free(queue); free(dist); b1_free(&g);
	pub_result(0, n, 4);
	return 0;
}

static int comb_btwfamily(nwint n, nwint nties, const nwint *ei, const nwint *ej, const double *p) {
	b1_g_t g;
	nwint s, h, t, v, w, u, k, *queue, *dist;
	double *sigma = NULL, *delta = NULL, *res = NULL, *earc = NULL;
	int kind = (int)p[3], directed = (int)p[4], edge = (int)p[6];
	nwint cutoff = (nwint)p[5], i;
	nwint nres = edge ? nties : n;

	queue = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	dist = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	sigma = (double *)malloc((size_t)(n + 1) * sizeof(double));
	delta = (double *)malloc((size_t)(n + 1) * sizeof(double));
	res = (double *)calloc((size_t)(nres > 0 ? nres : 1) + 1, sizeof(double));
	if (!queue || !dist || !sigma || !delta || !res || b1_build(&g, n, nties, ei, ej, 1)) {
		free(queue); free(dist); free(sigma); free(delta); free(res); return 2;
	}
	earc = res;
	for (v = 0; v <= n; v++) { dist[v] = -1; sigma[v] = 0; delta[v] = 0; }
	for (s = 1; s <= n; s++) {
		h = 0; t = 0;
		queue[t++] = s;
		dist[s] = 0;
		if (kind == 2) {
			/* load: the target is s; distances TO s along the reversed arcs */
			while (h < t) {
				u = queue[h++];
				for (k = g.rp[u]; k < g.rp[u + 1]; k++) {
					v = g.rc[k];
					if (dist[v] < 0) { dist[v] = dist[u] + 1; queue[t++] = v; }
				}
			}
			for (i = t - 1; i >= 0; i--) {
				nwint npred = 0;
				u = queue[i];
				delta[u] += 1.0;
				res[u - 1] += delta[u];
				if (u == s) continue;
				for (k = g.fp[u]; k < g.fp[u + 1]; k++) if (dist[g.fc[k]] == dist[u] - 1) npred++;
				for (k = g.fp[u]; k < g.fp[u + 1]; k++) {
					w = g.fc[k];
					if (dist[w] == dist[u] - 1) delta[w] += delta[u] / (double)npred;
				}
			}
		}
		else {
			sigma[s] = 1.0;
			while (h < t) {
				v = queue[h++];
				if (cutoff > 0 && dist[v] >= cutoff) continue;
				for (k = g.fp[v]; k < g.fp[v + 1]; k++) {
					w = g.fc[k];
					if (dist[w] < 0) { dist[w] = dist[v] + 1; queue[t++] = w; }
					if (dist[w] == dist[v] + 1) sigma[w] += sigma[v];
				}
			}
			for (i = t - 1; i >= 1; i--) {
				w = queue[i];
				if (kind == 1) {
					/* stress: delta = number of shortest-path continuations from the node to nodes beyond it */
					res[w - 1] += sigma[w] * delta[w];
					for (k = g.rp[w]; k < g.rp[w + 1]; k++) {
						v = g.rc[k];
						if (dist[v] == dist[w] - 1) delta[v] += 1.0 + delta[w];
					}
				}
				else {
					double coef = (1.0 + delta[w]) / sigma[w];
					for (k = g.rp[w]; k < g.rp[w + 1]; k++) {
						v = g.rc[k];
						if (dist[v] == dist[w] - 1) {
							double c = sigma[v] * coef;
							delta[v] += c;
							if (edge) earc[g.ra[k]] += c;
						}
					}
					if (!edge) res[w - 1] += delta[w];
				}
			}
		}
		for (h = 0; h < t; h++) { v = queue[h]; dist[v] = -1; sigma[v] = 0; delta[v] = 0; }
	}
	if (!directed && !edge && kind != 2) for (i = 0; i < nres; i++) res[i] /= 2.0;
	if (res_alloc(nres, 1)) { free(queue); free(dist); free(sigma); free(delta); free(res); b1_free(&g); return 2; }
	for (i = 0; i < nres; i++) g_res[i] = res[i];
	free(queue); free(dist); free(sigma); free(delta); free(res); b1_free(&g);
	pub_result(0, nres, 1);
	return 0;
}

static int comb_arcalt(nwint n, nwint nties, const nwint *ei, const nwint *ej, const double *p) {
	nwint *fp, *fc, *cur, *queue, *dist, *mark, k, v, w, a, stamp = 0, cutoff = (nwint)p[3], h, t, lvl, found;
	fp = (nwint *)calloc((size_t)n + 3, sizeof(nwint));
	fc = (nwint *)malloc((size_t)(nties > 0 ? nties : 1) * sizeof(nwint));
	cur = (nwint *)malloc((size_t)(n + 3) * sizeof(nwint));
	queue = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	dist = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	mark = (nwint *)calloc((size_t)n + 1, sizeof(nwint));
	if (!fp || !fc || !cur || !queue || !dist || !mark || res_alloc(nties, 1)) {
		free(fp); free(fc); free(cur); free(queue); free(dist); free(mark); return 2;
	}
	for (k = 0; k < nties; k++) if (ei[k] >= 1 && ei[k] <= n && ej[k] >= 1 && ej[k] <= n) fp[ei[k] + 1]++;
	fp[1] = 0;
	for (v = 1; v <= n; v++) fp[v + 1] += fp[v];
	for (v = 1; v <= n; v++) cur[v] = fp[v];
	for (k = 0; k < nties; k++) if (ei[k] >= 1 && ei[k] <= n && ej[k] >= 1 && ej[k] <= n) fc[cur[ei[k]]++] = ej[k];
	for (a = 0; a < nties; a++) {
		nwint s = ei[a], tg = ej[a];
		g_res[a] = -1;
		if (s < 1 || s > n || tg < 1 || tg > n) continue;
		stamp++;
		if (s != tg) mark[s] = stamp;
		h = 0; t = 0;
		for (k = fp[s]; k < fp[s + 1]; k++) {
			w = fc[k];
			if (w == tg) continue;
			if (mark[w] != stamp) { mark[w] = stamp; dist[w] = 1; queue[t++] = w; }
		}
		found = -1;
		while (h < t && found < 0) {
			v = queue[h++];
			lvl = dist[v] + 1;
			if (cutoff > 0 && lvl > cutoff) break;
			for (k = fp[v]; k < fp[v + 1]; k++) {
				w = fc[k];
				if (w == tg) { found = lvl; break; }
				if (mark[w] != stamp) { mark[w] = stamp; dist[w] = lvl; queue[t++] = w; }
			}
		}
		g_res[a] = (double)found;
	}
	free(fp); free(fc); free(cur); free(queue); free(dist); free(mark);
	pub_result(0, nties, 1);
	return 0;
}
