/*
	nwsna1.h -- kernels of the group centrality, network statistics (efficiency, small world, rich club) and
	community (Girvan-Newman, k-clique percolation) options (plugin generation 19, kernel codes 68 to 71).

	#included by nwcomb.h after nwbackbone.h. Wire protocol as in nwcomb.h: v1, v2 = arcs (1-based), v3 = weight.
	All graphs are used without self-loops and without repeated arcs; the undirected ones are symmetrised here.

	68  group    par: p3 directed, p4 number of groups G, p5 reverse, p6 betweenness wanted; v4 = group of the node (0: none, 1..G).
	             Result G x 6 : size, outsiders reached by an arc out of the group, outsiders with an arc into the
	             group, sum of the distances from the group to the outsiders it reaches (reverse: from the outsiders
	             to the group), number of these outsiders, betweenness (ordered pairs (s,t) outside the group: share
	             of the shortest paths s-t that pass through the group).
	69  netstat  par: p3 task.
	             0 efficiency     p4 directed. Result 1 x 2: global, local.
	             1 small world    p4 swaps per tie, p5 random graphs, p6 seed. Undirected; the largest component.
	                              Result 1 x 8: transitivity, average clustering, average path length, mean
	                              transitivity and mean path length of the random graphs, clustering of the lattice
	                              reference, nodes, ties of the component.
	             2 rich club      p4 normalize, p5 random graphs, p6 swaps per tie, p7 seed. Undirected.
	                              Result kmax x 5: k, nodes of degree > k, ties among them, phi, mean phi random.
	70  girvan   par: p3 communities wanted (0: the partition of highest modularity), p4 resolution. v1, v2, v3 =
	             one row per pair with its weight (used by modularity only; betweenness counts steps).
	             Result n x 1 membership; a1 = modularity, a2 = communities, a3 = ties removed.
	71  kclique  par: p3 k, p4 largest number of maximal cliques. Result rows (node, community); a1 = communities,
	             a2 = maximal cliques of size >= k. status 1: more cliques than p4.
	status 2 = out of memory.
*/

#define ALG_GROUPCENT 68
#define ALG_NETSTAT   69
#define ALG_GIRVAN    70
#define ALG_KCLIQUE   71

/* random numbers (splitmix64) */
static uint64_t s1_next(uint64_t *s) {
	uint64_t z = (*s += 0x9E3779B97F4A7C15ULL);
	z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
	z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
	return z ^ (z >> 31);
}
static nwint s1_below(uint64_t *s, nwint k) { return (nwint)(s1_next(s) % (uint64_t)k); }

/* simple graph in compressed rows, 0-based, neighbours sorted; arc a -> b when both = 0, else also b -> a */
typedef struct { nwint n, m; nwint *p, *c; } s1_g_t;

typedef struct { nwint a, b; } s1_arc_t;

static int s1_cmp(const void *x, const void *y) {
	const s1_arc_t *u = (const s1_arc_t *)x, *v = (const s1_arc_t *)y;
	if (u->a != v->a) return u->a < v->a ? -1 : 1;
	if (u->b != v->b) return u->b < v->b ? -1 : 1;
	return 0;
}

static void s1_free(s1_g_t *g) { free(g->p); free(g->c); g->p = g->c = NULL; }

/* rev = 1: arcs are turned around (used for the reverse search) */
static int s1_build(s1_g_t *g, nwint n, nwint nties, const nwint *ei, const nwint *ej, int both, int rev) {
	nwint k, m = 0, u;
	s1_arc_t *a;
	g->n = n; g->m = 0; g->p = NULL; g->c = NULL;
	a = (s1_arc_t *)malloc((size_t)(2 * nties + 1) * sizeof(s1_arc_t));
	g->p = (nwint *)calloc((size_t)n + 2, sizeof(nwint));
	if (!a || !g->p) { free(a); s1_free(g); return 1; }
	for (k = 0; k < nties; k++) {
		nwint i = ei[k] - 1, j = ej[k] - 1;
		if (i == j || i < 0 || j < 0 || i >= n || j >= n) continue;
		a[m].a = rev ? j : i; a[m].b = rev ? i : j; m++;
		if (both) { a[m].a = rev ? i : j; a[m].b = rev ? j : i; m++; }
	}
	qsort(a, (size_t)m, sizeof(s1_arc_t), s1_cmp);
	g->c = (nwint *)malloc((size_t)(m > 0 ? m : 1) * sizeof(nwint));
	if (!g->c) { free(a); s1_free(g); return 1; }
	u = 0;
	for (k = 0; k < m; k++) {
		if (k > 0 && a[k].a == a[k - 1].a && a[k].b == a[k - 1].b) continue;
		g->c[u++] = a[k].b;
		g->p[a[k].a + 1]++;
	}
	for (k = 0; k < n; k++) g->p[k + 1] += g->p[k];
	g->m = u;
	free(a);
	return 0;
}

/* breadth-first search from the nodes already in q[0..nq-1] (dist 0); skip[v] != 0: not entered. sigma may be NULL */
static nwint s1_bfs(const s1_g_t *g, nwint *q, nwint nq, nwint *dist, double *sigma, const char *skip) {
	nwint h = 0, k;
	while (h < nq) {
		nwint u = q[h++];
		for (k = g->p[u]; k < g->p[u + 1]; k++) {
			nwint v = g->c[k];
			if (skip && skip[v]) continue;
			if (dist[v] < 0) { dist[v] = dist[u] + 1; q[nq++] = v; if (sigma) sigma[v] = 0; }
			if (sigma && dist[v] == dist[u] + 1) sigma[v] += sigma[u];
		}
	}
	return nq;
}

/* ---------------- 68: group centrality ------------------------------ */

static int comb_groupcent(nwint n, nwint nties, const nwint *ei, const nwint *ej, const double *nv, const double *p) {
	int directed = (int)p[3], reverse = (int)p[5], paths = (int)p[6];
	nwint ng = (nwint)p[4], gr, s, t, k, v, nq;
	s1_g_t g, r;
	nwint *grp = NULL, *q = NULL, *d1 = NULL, *d2 = NULL;
	double *s1 = NULL, *s2 = NULL, *res = NULL;
	char *in = NULL, *mo = NULL, *mi = NULL;
	int rc = 2;

	r.p = r.c = NULL;
	if (s1_build(&g, n, nties, ei, ej, !directed, 0)) return 2;
	if (s1_build(&r, n, nties, ei, ej, !directed, 1)) { s1_free(&g); return 2; }
	grp = (nwint *)malloc((size_t)n * sizeof(nwint));
	q = (nwint *)malloc((size_t)n * sizeof(nwint));
	d1 = (nwint *)malloc((size_t)n * sizeof(nwint));
	d2 = (nwint *)malloc((size_t)n * sizeof(nwint));
	s1 = (double *)malloc((size_t)n * sizeof(double));
	s2 = (double *)malloc((size_t)n * sizeof(double));
	in = (char *)malloc((size_t)n);
	mo = (char *)malloc((size_t)n);
	mi = (char *)malloc((size_t)n);
	res = (double *)calloc((size_t)(ng > 0 ? ng : 1) * 6, sizeof(double));
	if (!grp || !q || !d1 || !d2 || !s1 || !s2 || !in || !mo || !mi || !res) goto done;
	for (v = 0; v < n; v++) grp[v] = (nwint)nv[v];
	for (gr = 1; gr <= ng; gr++) {
		double *o = res + (gr - 1) * 6, bet = 0;
		nwint size = 0, nout = 0, nin = 0;
		memset(in, 0, (size_t)n); memset(mo, 0, (size_t)n); memset(mi, 0, (size_t)n);
		for (v = 0; v < n; v++) if (grp[v] == gr) { in[v] = 1; size++; }
		for (v = 0; v < n; v++) {
			if (!in[v]) continue;
			for (k = g.p[v]; k < g.p[v + 1]; k++) if (!in[g.c[k]] && !mo[g.c[k]]) { mo[g.c[k]] = 1; nout++; }
			for (k = r.p[v]; k < r.p[v + 1]; k++) if (!in[r.c[k]] && !mi[r.c[k]]) { mi[r.c[k]] = 1; nin++; }
		}
		o[0] = (double)size; o[1] = (double)nout; o[2] = (double)nin;
		/* closeness: multi-source search from the group */
		nq = 0;
		for (v = 0; v < n; v++) { d1[v] = -1; if (in[v]) { d1[v] = 0; q[nq++] = v; } }
		nq = s1_bfs(reverse ? &r : &g, q, nq, d1, NULL, NULL);
		for (v = 0; v < n; v++) if (!in[v] && d1[v] > 0) { o[3] += (double)d1[v]; o[4] += 1; }
		/* betweenness: paths that avoid the group against all paths */
		for (s = 0; paths && s < n; s++) {
			if (in[s]) continue;
			for (v = 0; v < n; v++) { d1[v] = -1; d2[v] = -1; }
			d1[s] = 0; s1[s] = 1; q[0] = s;
			s1_bfs(&g, q, 1, d1, s1, NULL);
			d2[s] = 0; s2[s] = 1; q[0] = s;
			s1_bfs(&g, q, 1, d2, s2, in);
			for (t = 0; t < n; t++) {
				if (t == s || in[t] || d1[t] < 0) continue;
				bet += (d2[t] == d1[t]) ? 1.0 - s2[t] / s1[t] : 1.0;
			}
		}
		o[5] = bet;
	}
	if (res_alloc(ng, 6)) goto done;
	memcpy(g_res, res, (size_t)ng * 6 * sizeof(double));
	pub_result(0, ng, 6);
	rc = 0;
done:
	free(grp); free(q); free(d1); free(d2); free(s1); free(s2); free(in); free(mo); free(mi); free(res);
	s1_free(&g); s1_free(&r);
	return rc;
}

/* ---------------- 69: efficiency, small world, rich club ------------ */

/* sum of 1/d over the ordered pairs of g restricted to the nodes of set (NULL: all); buffers of size n */
static double s1_effsum(const s1_g_t *g, const nwint *set, nwint ns, nwint *q, nwint *dist) {
	nwint i, k, h, nq;
	double sum = 0;
	/* dist[v] == -2: outside the set; -1: not reached */
	for (i = 0; i < ns; i++) {
		nwint s = set ? set[i] : i;
		dist[s] = 0; q[0] = s; nq = 1; h = 0;
		while (h < nq) {
			nwint u = q[h++];
			for (k = g->p[u]; k < g->p[u + 1]; k++) {
				nwint v = g->c[k];
				if (dist[v] == -1) { dist[v] = dist[u] + 1; q[nq++] = v; sum += 1.0 / (double)dist[v]; }
			}
		}
		for (h = 0; h < nq; h++) dist[q[h]] = -1;
	}
	return sum;
}

/* per node the number of ties among its neighbours (undirected simple graph given as rows of neighbours) */
static void s1_clustering(nwint n, nwint *const *nb, const nwint *deg, char *mark, double *trans, double *avg) {
	nwint v, i, k;
	double tri = 0, triples = 0, sum = 0;
	for (v = 0; v < n; v++) {
		double t = 0, d = (double)deg[v];
		for (i = 0; i < deg[v]; i++) mark[nb[v][i]] = 1;
		for (i = 0; i < deg[v]; i++) {
			nwint u = nb[v][i];
			for (k = 0; k < deg[u]; k++) if (mark[nb[u][k]]) t += 1;
		}
		for (i = 0; i < deg[v]; i++) mark[nb[v][i]] = 0;
		/* t counts every tie among the neighbours twice */
		tri += t / 2;
		triples += d * (d - 1) / 2;
		if (deg[v] > 1) sum += t / (d * (d - 1));
	}
	*trans = triples > 0 ? tri / triples : 0;
	*avg = n > 0 ? sum / (double)n : 0;
}

/* sum of distances from every node; returns the number of ordered pairs reached */
static double s1_pathsum(nwint n, nwint *const *nb, const nwint *deg, nwint *q, nwint *dist, double *sum) {
	nwint s, h, nq, i, v;
	double pairs = 0;
	*sum = 0;
	for (v = 0; v < n; v++) dist[v] = -1;
	for (s = 0; s < n; s++) {
		dist[s] = 0; q[0] = s; nq = 1; h = 0;
		while (h < nq) {
			nwint u = q[h++];
			for (i = 0; i < deg[u]; i++) {
				v = nb[u][i];
				if (dist[v] < 0) { dist[v] = dist[u] + 1; q[nq++] = v; *sum += (double)dist[v]; }
			}
		}
		pairs += (double)(nq - 1);
		for (h = 0; h < nq; h++) dist[q[h]] = -1;
	}
	return pairs;
}

/* a graph that is rewired in place: degrees are fixed, rows are unsorted */
typedef struct {
	nwint n, m;
	nwint **nb, *deg, *buf;
	nwint *ea, *eb;
} s1_rw_t;

static void s1_rw_free(s1_rw_t *w) {
	free(w->nb); free(w->deg); free(w->buf); free(w->ea); free(w->eb);
	memset(w, 0, sizeof(*w));
}

/* copy of the nodes of g with label[v] >= 0 (new numbers label[v]); g symmetric */
static int s1_rw_make(s1_rw_t *w, const s1_g_t *g, const nwint *label, nwint nn) {
	nwint v, k, u, tot = 0, ne = 0, off = 0;
	memset(w, 0, sizeof(*w));
	for (v = 0; v < g->n; v++) if (label[v] >= 0) tot += g->p[v + 1] - g->p[v];
	w->n = nn; w->m = tot / 2;
	w->nb = (nwint **)malloc((size_t)(nn + 1) * sizeof(nwint *));
	w->deg = (nwint *)calloc((size_t)(nn + 1), sizeof(nwint));
	w->buf = (nwint *)malloc((size_t)(tot + 1) * sizeof(nwint));
	w->ea = (nwint *)malloc((size_t)(tot / 2 + 1) * sizeof(nwint));
	w->eb = (nwint *)malloc((size_t)(tot / 2 + 1) * sizeof(nwint));
	if (!w->nb || !w->deg || !w->buf || !w->ea || !w->eb) { s1_rw_free(w); return 1; }
	for (v = 0; v < g->n; v++) {
		if (label[v] < 0) continue;
		u = label[v];
		w->nb[u] = w->buf + off;
		for (k = g->p[v]; k < g->p[v + 1]; k++) {
			nwint x = label[g->c[k]];
			w->nb[u][w->deg[u]++] = x;
			if (x > u) { w->ea[ne] = u; w->eb[ne] = x; ne++; }
		}
		off += w->deg[u];
	}
	return 0;
}

static int s1_has(const s1_rw_t *w, nwint a, nwint b) {
	nwint i;
	if (w->deg[b] < w->deg[a]) { nwint t = a; a = b; b = t; }
	for (i = 0; i < w->deg[a]; i++) if (w->nb[a][i] == b) return 1;
	return 0;
}

static void s1_replace(s1_rw_t *w, nwint a, nwint from, nwint to) {
	nwint i;
	for (i = 0; i < w->deg[a]; i++) if (w->nb[a][i] == from) { w->nb[a][i] = to; return; }
}

static int s1_connected(const s1_rw_t *w, nwint *q, char *mark) {
	nwint h = 0, nq = 1, i;
	memset(mark, 0, (size_t)w->n);
	mark[0] = 1; q[0] = 0;
	while (h < nq) {
		nwint u = q[h++];
		for (i = 0; i < w->deg[u]; i++) if (!mark[w->nb[u][i]]) { mark[w->nb[u][i]] = 1; q[nq++] = w->nb[u][i]; }
	}
	memset(mark, 0, (size_t)w->n);
	return nq == w->n;
}

static nwint s1_ring(nwint a, nwint b, nwint n) {
	nwint d = a > b ? a - b : b - a;
	return d < n - d ? d : n - d;
}

/* attempts degree preserving double edge swaps (a-b, c-d -> a-d, c-b). pos (the place of every node on a ring; NULL:
   any swap): only swaps that do not lengthen the ties on that ring (lattice reference). connected: the swaps are made in blocks, and a block that disconnects the graph
   is undone (the block is then shortened) */
static int s1_rewire(s1_rw_t *w, nwint attempts, const nwint *pos, int connected, uint64_t *rng, nwint *q, char *mark) {
	nwint it = 0, block = 1, maxblock = w->m / 10 + 1, nu = 0, inblock = 0;
	nwint *undo;                      /* e1, e2, a, b, c, d of every swap of the block */
	if (w->m < 2) return 0;
	undo = (nwint *)malloc((size_t)(maxblock + 1) * 6 * sizeof(nwint));
	if (!undo) return 1;
	while (it < attempts || inblock > 0) {
		if (it < attempts) {
			nwint e1 = s1_below(rng, w->m), e2 = s1_below(rng, w->m), a, b, c, d;
			uint64_t o = s1_next(rng);
			it++;
			a = w->ea[e1]; b = w->eb[e1]; c = w->ea[e2]; d = w->eb[e2];
			if (o & 1) { nwint t = c; c = d; d = t; }
			if (e1 != e2 && a != c && a != d && b != c && b != d && !s1_has(w, a, d) && !s1_has(w, c, b) &&
				(!pos || s1_ring(pos[a], pos[d], w->n) + s1_ring(pos[c], pos[b], w->n) <=
					s1_ring(pos[a], pos[b], w->n) + s1_ring(pos[c], pos[d], w->n))) {
				s1_replace(w, a, b, d); s1_replace(w, d, c, a);
				s1_replace(w, c, d, b); s1_replace(w, b, a, c);
				if (connected) {
					nwint *u = undo + 6 * nu++;
					u[0] = e1; u[1] = e2; u[2] = a; u[3] = b; u[4] = c; u[5] = d;
					inblock++;
				}
				w->ea[e1] = a; w->eb[e1] = d; w->ea[e2] = c; w->eb[e2] = b;
			}
		}
		if (connected && inblock > 0 && (inblock >= block || it >= attempts)) {
			if (s1_connected(w, q, mark)) {
				block = block * 2 < maxblock ? block * 2 : maxblock;
			}
			else {
				while (nu > 0) {
					nwint *u = undo + 6 * --nu;
					nwint e1 = u[0], e2 = u[1], a = u[2], b = u[3], c = u[4], d = u[5];
					s1_replace(w, a, d, b); s1_replace(w, d, a, c);
					s1_replace(w, c, b, d); s1_replace(w, b, c, a);
					w->ea[e1] = a; w->eb[e1] = b; w->ea[e2] = c; w->eb[e2] = d;
				}
				block = block / 2 > 0 ? block / 2 : 1;
			}
			nu = 0; inblock = 0;
		}
	}
	free(undo);
	return 0;
}

static int comb_netstat(nwint n, nwint nties, const nwint *ei, const nwint *ej, const double *p) {
	int task = (int)p[3];
	s1_g_t g;
	nwint v, k, *q = NULL, *dist = NULL, *label = NULL, *set = NULL;
	char *mark = NULL;
	int rc = 2;

	if (s1_build(&g, n, nties, ei, ej, task == 0 ? !(int)p[4] : 1, 0)) return 2;
	q = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	dist = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	label = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	set = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	mark = (char *)calloc((size_t)(n + 1), 1);
	if (!q || !dist || !label || !set || !mark) goto done;
	for (v = 0; v < n; v++) dist[v] = -1;

	if (task == 0) {
		/* global efficiency, and the mean over nodes of the efficiency of the graph among the neighbours */
		s1_g_t r;
		double glob, loc = 0;
		if (s1_build(&r, n, nties, ei, ej, !(int)p[4], 1)) goto done;
		glob = n > 1 ? s1_effsum(&g, NULL, n, q, dist) / ((double)n * (double)(n - 1)) : 0;
		for (v = 0; v < n; v++) dist[v] = -2;
		for (v = 0; v < n; v++) {
			nwint ns = 0;
			for (k = g.p[v]; k < g.p[v + 1]; k++) { set[ns++] = g.c[k]; mark[g.c[k]] = 1; }
			for (k = r.p[v]; k < r.p[v + 1]; k++) if (!mark[r.c[k]]) { set[ns++] = r.c[k]; mark[r.c[k]] = 1; }
			for (k = 0; k < ns; k++) { dist[set[k]] = -1; mark[set[k]] = 0; }
			if (ns > 1) loc += s1_effsum(&g, set, ns, q, dist) / ((double)ns * (double)(ns - 1));
			for (k = 0; k < ns; k++) dist[set[k]] = -2;
		}
		s1_free(&r);
		if (res_alloc(1, 2)) goto done;
		g_res[0] = glob; g_res[1] = n > 0 ? loc / (double)n : 0;
		pub_result(0, 1, 2);
		rc = 0;
	}
	else if (task == 1) {
		nwint niter = (nwint)p[4], reps = (nwint)p[5], best = 0, bestsize = 0, nn = 0, rep;
		uint64_t rng = (uint64_t)p[6];
		s1_rw_t w;
		double trans, avg, sum, pairs, L, ctr = 0, lr = 0, cl;
		/* largest component */
		for (v = 0; v < n; v++) label[v] = -1;
		for (v = 0; v < n; v++) {
			nwint nq, h;
			if (dist[v] >= 0) continue;
			dist[v] = 0; q[0] = v;
			nq = s1_bfs(&g, q, 1, dist, NULL, NULL);
			if (nq > bestsize) {
				bestsize = nq; best = v;
			}
			for (h = 0; h < nq; h++) set[q[h]] = v;
		}
		for (v = 0; v < n; v++) if (bestsize > 0 && set[v] == best) label[v] = nn++;
		if (s1_rw_make(&w, &g, label, nn)) goto done;
		s1_clustering(nn, w.nb, w.deg, mark, &trans, &avg);
		pairs = s1_pathsum(nn, w.nb, w.deg, q, dist, &sum);
		L = pairs > 0 ? sum / pairs : 0;
		cl = avg;
		for (rep = 0; rep < reps; rep++) {
			s1_rw_t x;
			double t2, a2, s2;
			/* random reference */
			if (s1_rw_make(&x, &g, label, nn)) { s1_rw_free(&w); goto done; }
			if (s1_rewire(&x, niter * x.m, NULL, 1, &rng, q, mark)) { s1_rw_free(&x); s1_rw_free(&w); goto done; }
			s1_clustering(nn, x.nb, x.deg, mark, &t2, &a2);
			pairs = s1_pathsum(nn, x.nb, x.deg, q, dist, &s2);
			ctr += t2; lr += pairs > 0 ? s2 / pairs : 0;
			s1_rw_free(&x);
			/* lattice reference: ten times as many attempts, since most are refused */
			if (s1_rw_make(&x, &g, label, nn)) { s1_rw_free(&w); goto done; }
			/* the nodes go on the ring in random order, so that the result does not depend on how they are numbered */
			for (v = 0; v < nn; v++) set[v] = v;
			for (v = nn - 1; v > 0; v--) { nwint j = s1_below(&rng, v + 1), t = set[v]; set[v] = set[j]; set[j] = t; }
			if (s1_rewire(&x, 10 * niter * x.m, set, 1, &rng, q, mark)) { s1_rw_free(&x); s1_rw_free(&w); goto done; }
			s1_clustering(nn, x.nb, x.deg, mark, &t2, &a2);
			if (a2 > cl) cl = a2;
			s1_rw_free(&x);
		}
		if (res_alloc(1, 8)) { s1_rw_free(&w); goto done; }
		g_res[0] = trans; g_res[1] = avg; g_res[2] = L;
		g_res[3] = reps > 0 ? ctr / (double)reps : 0;
		g_res[4] = reps > 0 ? lr / (double)reps : 0;
		g_res[5] = cl; g_res[6] = (double)nn; g_res[7] = (double)w.m;
		s1_rw_free(&w);
		pub_result(0, 1, 8);
		rc = 0;
	}
	else {
		int norm = (int)p[4];
		nwint reps = (nwint)p[5], niter = (nwint)p[6], kmax = 0, rep, nr = 0, u;
		uint64_t rng = (uint64_t)p[7];
		double *ek = NULL, *er = NULL;
		nwint *nk = NULL;
		s1_rw_t x;
		for (v = 0; v < n; v++) if (g.p[v + 1] - g.p[v] > kmax) kmax = g.p[v + 1] - g.p[v];
		nk = (nwint *)calloc((size_t)(kmax + 2), sizeof(nwint));
		ek = (double *)calloc((size_t)(kmax + 2), sizeof(double));
		er = (double *)calloc((size_t)(kmax + 2), sizeof(double));
		if (!nk || !ek || !er) { free(nk); free(ek); free(er); goto done; }
		/* nk[k], ek[k]: nodes of degree > k, ties whose two ends have degree > k */
		for (v = 0; v < n; v++) {
			nwint dv = g.p[v + 1] - g.p[v];
			if (dv > 0) nk[dv - 1]++;
			for (k = g.p[v]; k < g.p[v + 1]; k++) {
				nwint du;
				u = g.c[k];
				if (u <= v) continue;
				du = g.p[u + 1] - g.p[u];
				ek[(du < dv ? du : dv) - 1] += 1;
			}
		}
		for (k = kmax - 1; k >= 0; k--) { nk[k] += nk[k + 1]; ek[k] += ek[k + 1]; }
		if (norm) {
			for (v = 0; v < n; v++) label[v] = v;
			for (rep = 0; rep < reps; rep++) {
				double *et = (double *)calloc((size_t)(kmax + 2), sizeof(double));
				nwint e;
				if (!et || s1_rw_make(&x, &g, label, n)) { free(et); free(nk); free(ek); free(er); goto done; }
				s1_rewire(&x, niter * x.m, NULL, 0, &rng, q, mark);
				for (e = 0; e < x.m; e++) {
					nwint da = x.deg[x.ea[e]], db = x.deg[x.eb[e]];
					et[(da < db ? da : db) - 1] += 1;
				}
				for (k = kmax - 1; k >= 0; k--) et[k] += et[k + 1];
				for (k = 0; k < kmax; k++) er[k] += et[k];
				free(et);
				s1_rw_free(&x);
			}
		}
		for (k = 0; k < kmax; k++) if (nk[k] > 1) nr = k + 1;
		if (res_alloc(nr, 5)) { free(nk); free(ek); free(er); goto done; }
		for (k = 0; k < nr; k++) {
			double pr = (double)nk[k] * (double)(nk[k] - 1) / 2;
			g_res[k * 5] = (double)k;
			g_res[k * 5 + 1] = (double)nk[k];
			g_res[k * 5 + 2] = ek[k];
			g_res[k * 5 + 3] = ek[k] / pr;
			g_res[k * 5 + 4] = (norm && reps > 0) ? er[k] / (double)reps / pr : -1;
		}
		free(nk); free(ek); free(er);
		pub_result(0, nr, 5);
		rc = 0;
	}
done:
	free(q); free(dist); free(label); free(set); free(mark);
	s1_free(&g);
	return rc;
}

/* ---------------- 70: Girvan-Newman --------------------------------- */

static int comb_girvan(nwint n, nwint nties, const nwint *ei, const nwint *ej, const double *ew, const double *par) {
	nwint target = (nwint)par[3];
	double res_ = par[4];
	nwint m = 0, k, v, e, u, h, nq, removed = 0, left, ncomp = 0, bestnc = 0;
	nwint *a = NULL, *b = NULL, *p = NULL, *c = NULL, *id = NULL, *pos = NULL, *q = NULL, *dist = NULL, *comp = NULL, *best = NULL, *nodes = NULL, *mem = NULL;
	double *w = NULL, *eb = NULL, *sig = NULL, *delta = NULL, *strength = NULL, *cin = NULL, *ctot = NULL, W = 0, bestq = -1e300, q_ = 0;
	char *dead = NULL;
	int rc = 2, first = 1;

	a = (nwint *)malloc((size_t)(nties + 1) * sizeof(nwint));
	b = (nwint *)malloc((size_t)(nties + 1) * sizeof(nwint));
	w = (double *)malloc((size_t)(nties + 1) * sizeof(double));
	for (k = 0; a && b && w && k < nties; k++) {
		nwint i = ei[k] - 1, j = ej[k] - 1;
		if (i == j) continue;
		a[m] = i < j ? i : j; b[m] = i < j ? j : i; w[m] = ew[k]; m++;
	}
	p = (nwint *)calloc((size_t)n + 2, sizeof(nwint));
	c = (nwint *)malloc((size_t)(2 * m + 1) * sizeof(nwint));
	id = (nwint *)malloc((size_t)(2 * m + 1) * sizeof(nwint));
	pos = (nwint *)calloc((size_t)n + 2, sizeof(nwint));
	q = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	nodes = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	dist = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	comp = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	best = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	mem = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	eb = (double *)calloc((size_t)(m + 1), sizeof(double));
	sig = (double *)malloc((size_t)(n + 1) * sizeof(double));
	delta = (double *)malloc((size_t)(n + 1) * sizeof(double));
	strength = (double *)calloc((size_t)(n + 1), sizeof(double));
	cin = (double *)malloc((size_t)(n + 1) * sizeof(double));
	ctot = (double *)malloc((size_t)(n + 1) * sizeof(double));
	dead = (char *)calloc((size_t)(m + 1), 1);
	if (!a || !b || !w || !p || !c || !id || !pos || !q || !nodes || !dist || !comp || !best || !mem || !eb || !sig || !delta || !strength || !cin || !ctot || !dead) goto done;
	for (e = 0; e < m; e++) { p[a[e] + 1]++; p[b[e] + 1]++; strength[a[e]] += w[e]; strength[b[e]] += w[e]; W += w[e]; }
	for (v = 0; v < n; v++) p[v + 1] += p[v];
	for (e = 0; e < m; e++) {
		c[p[a[e]] + pos[a[e]]] = b[e]; id[p[a[e]] + pos[a[e]]++] = e;
		c[p[b[e]] + pos[b[e]]] = a[e]; id[p[b[e]] + pos[b[e]]++] = e;
	}
	left = m;
	/* betweenness of the ties: initially from all sources, afterwards only for the components of the removed tie */
	for (v = 0; v < n; v++) { dist[v] = -1; nodes[v] = v; }
	{
		nwint nsrc = n;
		for (;;) {
			nwint si;
			for (si = 0; si < nsrc; si++) {
				nwint s = nodes[si];
				dist[s] = 0; sig[s] = 1; delta[s] = 0; q[0] = s; nq = 1; h = 0;
				while (h < nq) {
					u = q[h++];
					for (k = p[u]; k < p[u + 1]; k++) {
						if (dead[id[k]]) continue;
						v = c[k];
						if (dist[v] < 0) { dist[v] = dist[u] + 1; sig[v] = 0; delta[v] = 0; q[nq++] = v; }
						if (dist[v] == dist[u] + 1) sig[v] += sig[u];
					}
				}
				for (h = nq - 1; h > 0; h--) {
					v = q[h];
					for (k = p[v]; k < p[v + 1]; k++) {
						double x;
						if (dead[id[k]]) continue;
						u = c[k];
						if (dist[u] != dist[v] - 1) continue;
						x = sig[u] / sig[v] * (1 + delta[v]);
						delta[u] += x;
						eb[id[k]] += x;
					}
				}
				for (h = 0; h < nq; h++) dist[q[h]] = -1;
			}
			/* components and modularity of the present graph */
			ncomp = 0;
			for (v = 0; v < n; v++) comp[v] = -1;
			for (v = 0; v < n; v++) {
				if (comp[v] >= 0) continue;
				comp[v] = ncomp; q[0] = v; nq = 1; h = 0;
				while (h < nq) {
					u = q[h++];
					for (k = p[u]; k < p[u + 1]; k++) if (!dead[id[k]] && comp[c[k]] < 0) { comp[c[k]] = ncomp; q[nq++] = c[k]; }
				}
				ncomp++;
			}
			for (k = 0; k < ncomp; k++) { cin[k] = 0; ctot[k] = 0; }
			for (v = 0; v < n; v++) ctot[comp[v]] += strength[v];
			for (e = 0; e < m; e++) if (comp[a[e]] == comp[b[e]]) cin[comp[a[e]]] += w[e];
			q_ = 0;
			if (W != 0) for (k = 0; k < ncomp; k++) q_ += cin[k] / W - res_ * (ctot[k] / (2 * W)) * (ctot[k] / (2 * W));
			if (first || (target > 0 ? bestnc < target : q_ > bestq + 1e-12)) {
				bestq = q_; bestnc = ncomp;
				memcpy(best, comp, (size_t)n * sizeof(nwint));
				first = 0;
			}
			if (left == 0 || (target > 0 && bestnc >= target)) break;
			/* the tie with the largest betweenness (the first one in node order among equals) goes */
			{
				nwint top = -1;
				for (e = 0; e < m; e++) {
					if (dead[e]) continue;
					if (top < 0 || eb[e] > eb[top] * (1 + 1e-10)) top = e;
					else if (eb[e] >= eb[top] * (1 - 1e-10) && (a[e] < a[top] || (a[e] == a[top] && b[e] < b[top]))) top = e;
				}
				dead[top] = 1; left--; removed++;
				/* nodes of the components of its two ends, and their ties start again at 0 */
				nsrc = 0;
				for (v = 0; v < n; v++) mem[v] = 0;
				nodes[nsrc++] = a[top]; mem[a[top]] = 1;
				for (h = 0; h < nsrc; h++) {
					u = nodes[h];
					for (k = p[u]; k < p[u + 1]; k++) {
						if (dead[id[k]]) continue;
						eb[id[k]] = 0;
						if (!mem[c[k]]) { mem[c[k]] = 1; nodes[nsrc++] = c[k]; }
					}
					if (h == nsrc - 1 && !mem[b[top]]) { mem[b[top]] = 1; nodes[nsrc++] = b[top]; }
				}
			}
		}
	}
	if (res_alloc(n, 1)) goto done;
	for (v = 0; v < n; v++) g_res[v] = (double)(best[v] + 1);
	pub_a(1, W != 0 ? bestq : 0);
	pub_a(2, (double)bestnc);
	pub_a(3, (double)removed);
	pub_result(0, n, 1);
	rc = 0;
done:
	free(a); free(b); free(w); free(p); free(c); free(id); free(pos); free(q); free(nodes); free(dist); free(comp); free(best); free(mem);
	free(eb); free(sig); free(delta); free(strength); free(cin); free(ctot); free(dead);
	return rc;
}

/* ---------------- 71: k-clique percolation -------------------------- */

typedef struct {
	const s1_g_t *g;
	nwint k, maxc, nc;
	ilist_t mem, start;         /* members of the cliques found, start of each */
	nwint *r, nr;
	char *mark;
	int err;                    /* 1: too many cliques, 2: memory */
} s1_bk_t;

static int s1_adj(const s1_g_t *g, nwint a, nwint b) {
	nwint lo = g->p[a], hi = g->p[a + 1];
	while (lo < hi) {
		nwint mid = (lo + hi) / 2;
		if (g->c[mid] < b) lo = mid + 1;
		else if (g->c[mid] > b) hi = mid;
		else return 1;
	}
	return 0;
}

/* Bron-Kerbosch with pivot: P[0..np-1] candidates, X[0..nx-1] excluded */
static void s1_bk(s1_bk_t *s, nwint *P, nwint np, nwint *X, nwint nx) {
	const s1_g_t *g = s->g;
	nwint i, j, piv = -1, bestc = -1, nc, *cand, *P2, *X2;
	if (s->err) return;
	if (np == 0 && nx == 0) {
		if (s->nr >= s->k) {
			if (s->nc >= s->maxc) { s->err = 1; return; }
			if (il_push(&s->start, s->mem.len)) { s->err = 2; return; }
			for (i = 0; i < s->nr; i++) if (il_push(&s->mem, s->r[i])) { s->err = 2; return; }
			s->nc++;
		}
		return;
	}
	if (s->nr + np < s->k) return;
	for (i = 0; i < np + nx; i++) {
		nwint u = i < np ? P[i] : X[i - np], cnt = 0;
		for (j = 0; j < np; j++) cnt += s1_adj(g, u, P[j]);
		if (cnt > bestc) { bestc = cnt; piv = u; }
	}
	cand = (nwint *)malloc((size_t)(3 * np + nx + 4) * sizeof(nwint));
	if (!cand) { s->err = 2; return; }
	P2 = cand + np + 1;
	X2 = P2 + np + 1;
	for (nc = 0, i = 0; i < np; i++) if (!s1_adj(g, piv, P[i])) cand[nc++] = P[i];
	{
		nwint *Pw = (nwint *)malloc((size_t)(np + 1) * sizeof(nwint));
		nwint *Xw = (nwint *)malloc((size_t)(nx + np + 1) * sizeof(nwint));
		nwint npw = np, nxw = nx;
		if (!Pw || !Xw) { free(Pw); free(Xw); free(cand); s->err = 2; return; }
		memcpy(Pw, P, (size_t)np * sizeof(nwint));
		if (nx > 0) memcpy(Xw, X, (size_t)nx * sizeof(nwint));
		for (i = 0; i < nc && !s->err; i++) {
			nwint v = cand[i], np2 = 0, nx2 = 0, *Xsub = (nwint *)malloc((size_t)(nxw + 1) * sizeof(nwint));
			if (!Xsub) { s->err = 2; break; }
			for (j = 0; j < npw; j++) if (s1_adj(g, v, Pw[j])) P2[np2++] = Pw[j];
			for (j = 0; j < nxw; j++) if (s1_adj(g, v, Xw[j])) Xsub[nx2++] = Xw[j];
			s->r[s->nr++] = v;
			s1_bk(s, P2, np2, Xsub, nx2);
			s->nr--;
			free(Xsub);
			for (j = 0; j < npw; j++) if (Pw[j] == v) { Pw[j] = Pw[--npw]; break; }
			Xw[nxw++] = v;
		}
		free(Pw); free(Xw);
	}
	(void)X2;
	free(cand);
}

static nwint s1_find(nwint *f, nwint i) {
	while (f[i] != i) { f[i] = f[f[i]]; i = f[i]; }
	return i;
}

static int comb_kclique(nwint n, nwint nties, const nwint *ei, const nwint *ej, const double *par) {
	nwint k_ = (nwint)par[3], maxc = (nwint)par[4];
	s1_g_t g;
	s1_bk_t s;
	nwint v, u, i, j, c, h, *order = NULL, *deg = NULL, *bin = NULL, *where = NULL, *P = NULL, *X = NULL;
	nwint *np_ = NULL, *nstart = NULL, *ncl = NULL, *count = NULL, *touched = NULL, *f = NULL, *lab = NULL, *size = NULL;
	ilist_t out;
	int rc = 2;

	memset(&s, 0, sizeof(s));
	memset(&out, 0, sizeof(out));
	if (s1_build(&g, n, nties, ei, ej, 1, 0)) return 2;
	order = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	where = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	deg = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	bin = (nwint *)calloc((size_t)(n + 2), sizeof(nwint));
	P = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	X = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	s.r = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	if (!order || !where || !deg || !bin || !P || !X || !s.r) goto done;
	/* degeneracy order (Batagelj-Zaversnik) */
	for (v = 0; v < n; v++) { deg[v] = g.p[v + 1] - g.p[v]; bin[deg[v]]++; }
	{
		nwint start = 0, d;
		for (d = 0; d <= n; d++) { nwint num = bin[d]; bin[d] = start; start += num; }
		for (v = 0; v < n; v++) { where[v] = bin[deg[v]]++; order[where[v]] = v; }
		for (d = n; d > 0; d--) bin[d] = bin[d - 1];
		bin[0] = 0;
	}
	for (i = 0; i < n; i++) {
		v = order[i];
		for (h = g.p[v]; h < g.p[v + 1]; h++) {
			u = g.c[h];
			if (deg[u] > deg[v]) {
				nwint du = deg[u], pu = where[u], pw = bin[du], wv = order[pw];
				if (u != wv) { where[u] = pw; order[pu] = wv; where[wv] = pu; order[pw] = u; }
				bin[du]++;
				deg[u]--;
			}
		}
	}
	s.g = &g; s.k = k_; s.maxc = maxc;
	for (i = 0; i < n && !s.err; i++) {
		nwint np = 0, nx = 0;
		v = order[i];
		for (h = g.p[v]; h < g.p[v + 1]; h++) {
			u = g.c[h];
			if (where[u] > where[v]) P[np++] = u;
			else X[nx++] = u;
		}
		if (np + 1 < k_) continue;
		s.r[0] = v; s.nr = 1;
		s1_bk(&s, P, np, X, nx);
	}
	if (s.err) {
		pub_a(2, (double)s.nc);
		pub_result(s.err, 0, 0);
		rc = 0;
		goto done;
	}
	if (il_push(&s.start, s.mem.len)) goto done;
	/* two cliques are joined when they share k - 1 nodes */
	np_ = (nwint *)calloc((size_t)(n + 2), sizeof(nwint));
	ncl = (nwint *)malloc((size_t)(s.mem.len + 1) * sizeof(nwint));
	nstart = (nwint *)calloc((size_t)(n + 2), sizeof(nwint));
	count = (nwint *)calloc((size_t)(s.nc + 1), sizeof(nwint));
	touched = (nwint *)malloc((size_t)(s.nc + 1) * sizeof(nwint));
	f = (nwint *)malloc((size_t)(s.nc + 1) * sizeof(nwint));
	lab = (nwint *)malloc((size_t)(s.nc + 1) * sizeof(nwint));
	size = (nwint *)calloc((size_t)(s.nc + 1), sizeof(nwint));
	if (!np_ || !ncl || !nstart || !count || !touched || !f || !lab || !size) goto done;
	for (i = 0; i < s.mem.len; i++) nstart[s.mem.a[i] + 1]++;
	for (v = 0; v < n; v++) nstart[v + 1] += nstart[v];
	for (c = 0; c < s.nc; c++) {
		f[c] = c;
		for (i = s.start.a[c]; i < s.start.a[c + 1]; i++) { v = s.mem.a[i]; ncl[nstart[v] + np_[v]++] = c; }
	}
	for (c = 0; c < s.nc; c++) {
		nwint nt = 0;
		for (i = s.start.a[c]; i < s.start.a[c + 1]; i++) {
			v = s.mem.a[i];
			for (j = nstart[v]; j < nstart[v + 1]; j++) {
				nwint d = ncl[j];
				if (d <= c) continue;
				if (count[d]++ == 0) touched[nt++] = d;
			}
		}
		for (i = 0; i < nt; i++) {
			nwint d = touched[i];
			if (count[d] >= k_ - 1) { nwint x = s1_find(f, c), y = s1_find(f, d); if (x != y) f[y] = x; }
			count[d] = 0;
		}
	}
	{
		/* communities, numbered by their number of nodes (largest first; then by their lowest node) */
		nwint ncom = 0, *root = NULL, *low = NULL, *head = NULL, *nxt = NULL, *stamp = NULL, *rank = NULL;
		s1_arc_t *key = NULL;
		root = (nwint *)malloc((size_t)(s.nc + 1) * sizeof(nwint));
		head = (nwint *)malloc((size_t)(s.nc + 1) * sizeof(nwint));
		nxt = (nwint *)malloc((size_t)(s.nc + 1) * sizeof(nwint));
		low = (nwint *)malloc((size_t)(s.nc + 1) * sizeof(nwint));
		stamp = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
		rank = (nwint *)malloc((size_t)(s.nc + 1) * sizeof(nwint));
		key = (s1_arc_t *)malloc((size_t)(s.nc + 1) * sizeof(s1_arc_t));
		if (root && head && nxt && low && stamp && rank && key) {
			for (c = 0; c < s.nc; c++) lab[c] = -1;
			for (c = 0; c < s.nc; c++) {
				nwint x = s1_find(f, c);
				if (lab[x] < 0) { lab[x] = ncom; head[ncom] = -1; ncom++; }
				root[c] = lab[x];
				nxt[c] = head[lab[x]]; head[lab[x]] = c;
			}
			for (v = 0; v < n; v++) stamp[v] = -1;
			for (h = 0; h < ncom; h++) {
				low[h] = n;
				for (c = head[h]; c >= 0; c = nxt[c]) for (i = s.start.a[c]; i < s.start.a[c + 1]; i++) {
					v = s.mem.a[i];
					if (stamp[v] != h) { stamp[v] = h; size[h]++; if (v < low[h]) low[h] = v; }
				}
				key[h].a = -size[h]; key[h].b = low[h] * (s.nc + 1) + h;
			}
			qsort(key, (size_t)ncom, sizeof(s1_arc_t), s1_cmp);
			for (v = 0; v < n; v++) stamp[v] = -1;
			rc = 0;
			for (j = 0; j < ncom; j++) {
				h = key[j].b % (s.nc + 1);
				for (c = head[h]; c >= 0; c = nxt[c]) for (i = s.start.a[c]; i < s.start.a[c + 1]; i++) {
					v = s.mem.a[i];
					if (stamp[v] != h) { stamp[v] = h; if (il_push(&out, v) || il_push(&out, j)) rc = 2; }
				}
			}
			if (rc == 0 && res_alloc(out.len / 2, 2)) rc = 2;
			if (rc == 0) {
				for (i = 0; i < out.len / 2; i++) { g_res[2 * i] = (double)(out.a[2 * i] + 1); g_res[2 * i + 1] = (double)(out.a[2 * i + 1] + 1); }
				pub_a(1, (double)ncom);
				pub_a(2, (double)s.nc);
				pub_result(0, out.len / 2, 2);
			}
		}
		free(root); free(head); free(nxt); free(low); free(stamp); free(rank); free(key);
	}
done:
	free(order); free(where); free(deg); free(bin); free(P); free(X); free(s.r); free(np_); free(nstart); free(ncl); free(count); free(touched);
	free(f); free(lab); free(size);
	il_free(&s.mem); il_free(&s.start); il_free(&out);
	s1_free(&g);
	return rc;
}

static int comb_sna1(nwint alg, nwint n, nwint nties, const nwint *ei, const nwint *ej, const double *ew, const double *nv, const double *p) {
	if (alg == ALG_GROUPCENT) return comb_groupcent(n, nties, ei, ej, nv, p);
	if (alg == ALG_NETSTAT) return comb_netstat(n, nties, ei, ej, p);
	if (alg == ALG_GIRVAN) return comb_girvan(n, nties, ei, ej, ew, p);
	return comb_kclique(n, nties, ei, ej, p);
}
