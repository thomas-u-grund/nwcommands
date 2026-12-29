/*
	nwbackbone.h -- shortest-path kernel of nwbackbone (plugin generation 18, kernel code 67).

	#included by nwcomb.h after nwbatch1.h (uses its graph builder). Arcs v1 -> v2 (1-based; an undirected tie as two
	arcs) with v3 = length of the arc (> 0). Arcs must not repeat.

	67  bbpaths  par: p3 mode (0: the length of a path is the sum of its arc lengths; 1: its longest arc, minimax).
	    Dijkstra from every node. Result nties x 2, in the order of the arcs:
	      column 1  (mode 0) credit summed over all roots: in the shortest-path tree of a root every node reached hands
	                one unit to the arcs that enter it on a shortest path, shared equally between them (high salience
	                skeleton, Grady et al. 2012; the caller divides by the number of nodes);
	      column 2  1 if no path from the tail to the head is strictly shorter than the arc itself (metric or
	                ultrametric backbone), else 0.
	    Predecessors are the nodes settled earlier (an arc may be too short to change a sum of lengths).
	Path lengths are compared with a relative tolerance. Status 2 = out of memory.
*/

#define ALG_BBPATHS 67
#define BB_TOL_TIE 1e-12
#define BB_TOL_KEEP 1e-9

typedef struct { double d; nwint v; } bb_item_t;

static void bb_push(bb_item_t *h, nwint *len, double d, nwint v) {
	nwint i = (*len)++;
	while (i > 0) {
		nwint up = (i - 1) / 2;
		if (h[up].d <= d) break;
		h[i] = h[up];
		i = up;
	}
	h[i].d = d; h[i].v = v;
}

static bb_item_t bb_pop(bb_item_t *h, nwint *len) {
	bb_item_t top = h[0], last = h[--(*len)];
	nwint i = 0, c;
	while ((c = 2 * i + 1) < *len) {
		if (c + 1 < *len && h[c + 1].d < h[c].d) c++;
		if (h[c].d >= last.d) break;
		h[i] = h[c];
		i = c;
	}
	if (*len > 0) h[i] = last;
	return top;
}

static int comb_bbpaths(nwint n, nwint nties, const nwint *ei, const nwint *ej, const double *ew, const double *p) {
	b1_g_t g;
	int minimax = (int)p[3];
	nwint s, v, u, k, t, cnt, len, *order = NULL, *rank = NULL;
	double *dist = NULL, *res = NULL;
	char *done = NULL;
	bb_item_t *heap = NULL;

	order = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	dist = (double *)malloc((size_t)(n + 1) * sizeof(double));
	rank = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	done = (char *)malloc((size_t)(n + 1));
	heap = (bb_item_t *)malloc((size_t)(nties + 2) * sizeof(bb_item_t));
	res = (double *)calloc((size_t)(nties > 0 ? nties : 1) * 2, sizeof(double));
	if (!order || !rank || !dist || !done || !heap || !res || b1_build(&g, n, nties, ei, ej, 1)) {
		free(order); free(rank); free(dist); free(done); free(heap); free(res); return 2;
	}
	for (s = 1; s <= n; s++) {
		for (v = 0; v <= n; v++) { dist[v] = -1; done[v] = 0; }
		dist[s] = 0; len = 0; cnt = 0;
		bb_push(heap, &len, 0, s);
		while (len > 0) {
			bb_item_t it = bb_pop(heap, &len);
			u = it.v;
			if (done[u]) continue;
			done[u] = 1;
			rank[u] = cnt;
			order[cnt++] = u;
			for (k = g.fp[u]; k < g.fp[u + 1]; k++) {
				double w = ew[g.fa[k]], d;
				v = g.fc[k];
				if (done[v]) continue;
				d = minimax ? (dist[u] > w ? dist[u] : w) : dist[u] + w;
				if (dist[v] < 0 || d < dist[v]) { dist[v] = d; bb_push(heap, &len, d, v); }
			}
		}
		/* arcs out of the root: is the arc itself a shortest path to its head? */
		for (k = g.fp[s]; k < g.fp[s + 1]; k++) {
			v = g.fc[k];
			if (ew[g.fa[k]] <= dist[v] * (1 + BB_TOL_KEEP)) res[g.fa[k] * 2 + 1] = 1;
		}
		if (!minimax) {
			for (t = 1; t < cnt; t++) {
				nwint np = 0;
				v = order[t];
				for (k = g.rp[v]; k < g.rp[v + 1]; k++) {
					u = g.rc[k];
					if (done[u] && rank[u] < rank[v] && dist[u] + ew[g.ra[k]] <= dist[v] * (1 + BB_TOL_TIE)) np++;
				}
				if (!np) continue;
				for (k = g.rp[v]; k < g.rp[v + 1]; k++) {
					u = g.rc[k];
					if (done[u] && rank[u] < rank[v] && dist[u] + ew[g.ra[k]] <= dist[v] * (1 + BB_TOL_TIE))
						res[g.ra[k] * 2] += 1.0 / (double)np;
				}
			}
		}
	}
	free(order); free(rank); free(dist); free(done); free(heap); b1_free(&g);
	if (res_alloc(nties, 2)) { free(res); return 2; }
	for (k = 0; k < nties * 2; k++) g_res[k] = res[k];
	free(res);
	pub_result(0, nties, 2);
	return 0;
}
