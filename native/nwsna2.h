/*
	nwsna2.h -- kernels of plugin generation 20 (kernel codes 73 to 78).

	#included by nwcomb.h after nwbackbone.h (one plugin binary).  Wire protocol as in nwcomb.h: v1, v2 the ego and alter of
	an arc (1-based), v3 its weight; par from p[3].  Arcs must not repeat and have no self-loops.

	73  current-flow betweenness (Newman 2005; Brandes and Fleischer 2005).  Ties once (i < j), v3 = conductance > 0.
	    Result n x 1, normalised by (n-1)(n-2)/2.  Status 1 = the network is not connected.
	74  VoteRank (Zhang et al. 2016; as NetworkX voterank).  Arcs from a node to the nodes that vote for it being elected,
	    i.e. score(v) = sum of the voting ability of the nodes v has an arc to (an undirected tie as two arcs).
	    par: p3 number of nodes to elect, p4 average degree.  Result n x 1: election rank, 0 = not elected.
	75  trophic levels (Levine 1980; Johnson et al. 2014).  Arcs source -> target, v3 = weight > 0.
	    Result n x 1; a1 = number of nodes not reachable from a basal node (status 1), a2 = trophic incoherence
	    (population sd of the level differences over the arcs), a3 = iterations.  Status 3 = no convergence.
	76  onion layers (Hebert-Dufresne et al. 2016).  Symmetric ties as two arcs.  Result n x 1.
	77  truss number of every tie.  Ties once (i < j).  Result nties x 1, in the order of the ties.
	78  LFR benchmark network (Lancichinetti et al. 2008).  No ties on input.  par: p3 mu, p4 tau1, p5 tau2,
	    p6 average degree (0 = use p7), p7 minimum degree, p8 maximum degree, p9 minimum and p10 maximum community size,
	    p11 seed.  Result max(m, n) x 3: column 1, 2 the m ties, column 3 the community of node 1..n.
	    a1 = m, a2 = number of communities, a3 = ties that could not be placed, a4 = nodes whose within-community degree
	    was capped.  Status 1 = no community structure with these sizes.
*/

#define ALG_CFBETW   73
#define ALG_VOTERANK 74
#define ALG_TROPHIC  75
#define ALG_ONION    76
#define ALG_TRUSS    77
#define ALG_LFR      78

/* compressed adjacency of the arcs: out (head) lists of node 1..n */
typedef struct { nwint *ptr, *idx, *arc; } s2_adj_t;

static void s2_free(s2_adj_t *g) { free(g->ptr); free(g->idx); free(g->arc); g->ptr = g->idx = g->arc = NULL; }

/* by = 0: lists of the heads of the arcs out of a node; by = 1: tails of the arcs into it; by = 2: both */
static int s2_build(s2_adj_t *g, nwint n, nwint m, const nwint *ei, const nwint *ej, int by) {
	nwint k, v, total = (by == 2 ? 2 * m : m);
	nwint *cur;
	g->ptr = (nwint *)calloc((size_t)(n + 2), sizeof(nwint));
	g->idx = (nwint *)malloc((size_t)(total > 0 ? total : 1) * sizeof(nwint));
	g->arc = (nwint *)malloc((size_t)(total > 0 ? total : 1) * sizeof(nwint));
	cur = (nwint *)malloc((size_t)(n + 2) * sizeof(nwint));
	if (!g->ptr || !g->idx || !g->arc || !cur) { free(cur); s2_free(g); return 1; }
	for (k = 0; k < m; k++) {
		if (by != 1) g->ptr[ei[k] + 1]++;
		if (by != 0) g->ptr[ej[k] + 1]++;
	}
	for (v = 1; v <= n; v++) g->ptr[v + 1] += g->ptr[v];
	for (v = 0; v <= n + 1; v++) cur[v] = g->ptr[v];
	for (k = 0; k < m; k++) {
		if (by != 1) { g->idx[cur[ei[k]]] = ej[k]; g->arc[cur[ei[k]]++] = k; }
		if (by != 0) { g->idx[cur[ej[k]]] = ei[k]; g->arc[cur[ej[k]]++] = k; }
	}
	free(cur);
	return 0;
}

static int s2_cmp_dbl(const void *a, const void *b) {
	double x = *(const double *)a, y = *(const double *)b;
	return (x > y) - (x < y);
}

/* ---------------- 73 current-flow betweenness ---------------- */

static int s2_cfbetween(nwint n, nwint m, const nwint *ei, const nwint *ej, const double *ew) {
	nwint r = n - 1, i, j, k, e, u;
	double *L = NULL, *C = NULL, *x = NULL, *s = NULL, *b = NULL;
	if (n < 2) { if (res_alloc(n, 1)) return 2; if (n == 1) g_res[0] = 0; pub_result(0, n, 1); return 0; }
	L = (double *)calloc((size_t)r * (size_t)r, sizeof(double));
	C = (double *)calloc((size_t)n * (size_t)n, sizeof(double));
	x = (double *)malloc((size_t)n * sizeof(double));
	s = (double *)malloc((size_t)n * sizeof(double));
	b = (double *)calloc((size_t)n, sizeof(double));
	if (!L || !C || !x || !s || !b) { free(L); free(C); free(x); free(s); free(b); return 2; }
	/* Laplacian with node 1 grounded */
	for (k = 0; k < m; k++) {
		nwint a = ei[k] - 2, c = ej[k] - 2;
		double w = ew[k];
		if (a >= 0) L[a * r + a] += w;
		if (c >= 0) L[c * r + c] += w;
		if (a >= 0 && c >= 0) { L[a * r + c] -= w; L[c * r + a] -= w; }
	}
	/* Cholesky L = G G' (lower triangle), row-oriented */
	for (i = 0; i < r; i++) {
		for (j = 0; j <= i; j++) {
			double v = L[i * r + j];
			const double *gi = L + i * r, *gj = L + j * r;
			for (k = 0; k < j; k++) v -= gi[k] * gj[k];
			if (j < i) L[i * r + j] = v / gj[j];
			else {
				if (!(v > 1e-12 * (1 + fabs(v)))) { free(L); free(C); free(x); free(s); free(b); pub_result(1, 0, 0); return 0; }
				L[i * r + i] = sqrt(v);
			}
		}
	}
	/* M = G^-1 (lower), stored by rows in C's lower block; then inverse = M' M */
	{
		double *M = (double *)calloc((size_t)r * (size_t)r, sizeof(double));
		double *row = (double *)malloc((size_t)r * sizeof(double));
		if (!M || !row) { free(M); free(row); free(L); free(C); free(x); free(s); free(b); return 2; }
		for (i = 0; i < r; i++) {
			double d = L[i * r + i];
			for (k = 0; k < i; k++) row[k] = 0;
			for (j = 0; j < i; j++) {
				double g = L[i * r + j];
				const double *mj = M + j * r;
				if (g == 0) continue;
				for (k = 0; k <= j; k++) row[k] += g * mj[k];
			}
			for (k = 0; k < i; k++) M[i * r + k] = -row[k] / d;
			M[i * r + i] = 1 / d;
		}
		for (u = 0; u < r; u++) {
			const double *mu = M + u * r;
			for (i = 0; i <= u; i++) {
				double f = mu[i];
				double *ci = C + (i + 1) * n + 1;
				if (f == 0) continue;
				for (j = 0; j <= i; j++) ci[j] += f * mu[j];
			}
		}
		free(M); free(row);
		for (i = 1; i < n; i++) for (j = 1; j < i; j++) C[j * n + i] = C[i * n + j];
	}
	free(L);
	for (e = 0; e < m; e++) {
		nwint a = ei[e] - 1, c = ej[e] - 1;
		double total = 0, sa = 0, sc = 0;
		for (i = 0; i < n; i++) { x[i] = ew[e] * (C[a * n + i] - C[c * n + i]); s[i] = x[i]; }
		qsort(s, (size_t)n, sizeof(double), s2_cmp_dbl);
		for (i = 0; i < n; i++) total += s[i] * (double)(2 * i - n + 1);
		for (i = 0; i < n; i++) { sa += fabs(x[a] - x[i]); sc += fabs(x[c] - x[i]); }
		b[a] += 0.5 * (total - sa);
		b[c] += 0.5 * (total - sc);
	}
	free(C); free(x); free(s);
	if (res_alloc(n, 1)) { free(b); return 2; }
	for (i = 0; i < n; i++) {
		double v = n > 2 ? b[i] / (0.5 * (double)(n - 1) * (double)(n - 2)) : 0;
		g_res[i] = fabs(v) < 1e-12 ? 0 : v;
	}
	free(b);
	pub_result(0, n, 1);
	return 0;
}

/* ---------------- 74 VoteRank ---------------- */

static void s2_tree_set(double *t, nwint size, nwint pos, double v) {
	nwint i = size + pos;
	t[i] = v;
	for (i /= 2; i >= 1; i /= 2) t[i] = t[2 * i] > t[2 * i + 1] ? t[2 * i] : t[2 * i + 1];
}

static int s2_voterank(nwint n, nwint m, const nwint *ei, const nwint *ej, const double *p) {
	nwint want = (nwint)p[3], size = 1, v, k, q, rank = 0;
	double weaken = p[4] > 0 ? 1.0 / p[4] : 0, *tree = NULL, *ab = NULL;
	nwint *rk = NULL, *stamp = NULL;
	s2_adj_t out = {0, 0, 0}, in = {0, 0, 0};
	while (size < n) size *= 2;
	tree = (double *)malloc((size_t)(2 * size) * sizeof(double));
	ab = (double *)malloc((size_t)(n + 1) * sizeof(double));
	rk = (nwint *)calloc((size_t)(n + 1), sizeof(nwint));
	stamp = (nwint *)calloc((size_t)(n + 1), sizeof(nwint));
	if (!tree || !ab || !rk || !stamp || s2_build(&out, n, m, ei, ej, 0) || s2_build(&in, n, m, ei, ej, 1)) {
		free(tree); free(ab); free(rk); free(stamp); s2_free(&out); s2_free(&in); return 2;
	}
	for (k = 0; k < 2 * size; k++) tree[k] = -1;
	for (v = 1; v <= n; v++) ab[v] = 1;
	for (v = 1; v <= n; v++) tree[size + v - 1] = (double)(out.ptr[v + 1] - out.ptr[v]);
	for (k = size - 1; k >= 1; k--) tree[k] = tree[2 * k] > tree[2 * k + 1] ? tree[2 * k] : tree[2 * k + 1];
	while (rank < want && tree[1] > 1e-9) {
		double best = tree[1] - 1e-9;
		nwint i = 1;
		while (i < size) i = (tree[2 * i] >= best) ? 2 * i : 2 * i + 1;
		v = i - size + 1;
		rk[v] = ++rank;
		ab[v] = 0;
		s2_tree_set(tree, size, v - 1, -1);
		for (k = out.ptr[v]; k < out.ptr[v + 1]; k++) {
			nwint y = out.idx[k];
			ab[y] -= weaken;
			if (ab[y] < 0) ab[y] = 0;
		}
		/* new scores of all nodes that count the vote of a changed node (v itself and its out-neighbours) */
		for (k = out.ptr[v] - 1; k < out.ptr[v + 1]; k++) {
			nwint y = k < out.ptr[v] ? v : out.idx[k];
			for (q = in.ptr[y]; q < in.ptr[y + 1]; q++) {
				nwint z = in.idx[q], t;
				double sc = 0;
				if (rk[z] || stamp[z] == rank) continue;
				stamp[z] = rank;
				for (t = out.ptr[z]; t < out.ptr[z + 1]; t++) sc += ab[out.idx[t]];
				s2_tree_set(tree, size, z - 1, sc);
			}
		}
	}
	free(tree); free(ab); free(stamp); s2_free(&out); s2_free(&in);
	if (res_alloc(n, 1)) { free(rk); return 2; }
	for (v = 0; v < n; v++) g_res[v] = (double)rk[v + 1];
	free(rk);
	pub_result(0, n, 1);
	return 0;
}

/* ---------------- 75 trophic levels ---------------- */

/* y = A x with A = I - P (rows of basal nodes are the identity); x, y indexed 1..n */
static void s2_tro_mul(nwint n, const s2_adj_t *in, const double *ew, const double *kin, const double *x, double *y) {
	nwint v, k;
	for (v = 1; v <= n; v++) {
		double s = 0;
		if (kin[v] > 0) {
			for (k = in->ptr[v]; k < in->ptr[v + 1]; k++) s += ew[in->arc[k]] * x[in->idx[k]];
			s /= kin[v];
		}
		y[v] = x[v] - s;
	}
}

/* Gauss-Seidel sweep as preconditioner, nodes in breadth-first order from the basal nodes */
static void s2_tro_pre(nwint n, const s2_adj_t *in, const double *ew, const double *kin, const nwint *order, const double *r, double *z) {
	nwint i, k;
	for (i = 1; i <= n; i++) z[i] = 0;
	for (i = 0; i < n; i++) {
		nwint v = order[i];
		double s = 0;
		if (kin[v] > 0) {
			for (k = in->ptr[v]; k < in->ptr[v + 1]; k++) s += ew[in->arc[k]] * z[in->idx[k]];
			s /= kin[v];
		}
		z[v] = r[v] + s;
	}
}

static double s2_dot(nwint n, const double *a, const double *b) {
	nwint i; double s = 0;
	for (i = 1; i <= n; i++) s += a[i] * b[i];
	return s;
}

static int s2_trophic(nwint n, nwint m, const nwint *ei, const nwint *ej, const double *ew) {
	s2_adj_t in = {0, 0, 0}, out = {0, 0, 0};
	double *kin = NULL, *w = NULL;
	double *x, *r, *r0, *pv, *v_, *ph, *sv, *sh, *t;
	nwint *order = NULL, v, k, i, head = 0, tail = 0, it = 0;
	char *seen = NULL;
	int status = 0;
	double rho = 1, alpha = 1, omega = 1, bnorm, mean = 0, var = 0;
	kin = (double *)calloc((size_t)(n + 1), sizeof(double));
	w = (double *)calloc((size_t)(n + 1) * 9, sizeof(double));
	order = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	seen = (char *)calloc((size_t)(n + 1), 1);
	if (!kin || !w || !order || !seen || s2_build(&in, n, m, ei, ej, 1) || s2_build(&out, n, m, ei, ej, 0)) {
		free(kin); free(w); free(order); free(seen); s2_free(&in); s2_free(&out); return 2;
	}
	x = w; r = w + (n + 1); r0 = r + (n + 1); pv = r0 + (n + 1); v_ = pv + (n + 1); ph = v_ + (n + 1);
	sv = ph + (n + 1); sh = sv + (n + 1); t = sh + (n + 1);
	for (k = 0; k < m; k++) kin[ej[k]] += ew[k];
	for (v = 1; v <= n; v++) if (!(kin[v] > 0)) { seen[v] = 1; order[tail++] = v; }
	while (head < tail) {
		v = order[head++];
		for (k = out.ptr[v]; k < out.ptr[v + 1]; k++) {
			nwint u = out.idx[k];
			if (!seen[u]) { seen[u] = 1; order[tail++] = u; }
		}
	}
	pub_a(1, (double)(n - tail));
	if (tail < n) status = 1;
	else {
		/* BiCGSTAB for (I - P) x = 1 */
		for (v = 1; v <= n; v++) x[v] = 1;
		s2_tro_mul(n, &in, ew, kin, x, t);
		for (v = 1; v <= n; v++) { r[v] = 1 - t[v]; r0[v] = r[v]; }
		bnorm = sqrt((double)n);
		while (sqrt(s2_dot(n, r, r)) > 1e-13 * bnorm) {
			double rho1 = s2_dot(n, r0, r), beta, den, tt;
			if (++it > 20000) { status = 3; break; }
			if (fabs(rho1) < 1e-300) { for (v = 1; v <= n; v++) r0[v] = r[v]; rho1 = s2_dot(n, r, r); rho = alpha = omega = 1; for (v = 1; v <= n; v++) pv[v] = v_[v] = 0; }
			beta = (rho1 / rho) * (alpha / omega);
			for (v = 1; v <= n; v++) pv[v] = r[v] + beta * (pv[v] - omega * v_[v]);
			s2_tro_pre(n, &in, ew, kin, order, pv, ph);
			s2_tro_mul(n, &in, ew, kin, ph, v_);
			den = s2_dot(n, r0, v_);
			if (fabs(den) < 1e-300) { for (v = 1; v <= n; v++) { r0[v] = r[v]; pv[v] = v_[v] = 0; } rho = alpha = omega = 1; continue; }
			alpha = rho1 / den;
			for (v = 1; v <= n; v++) sv[v] = r[v] - alpha * v_[v];
			if (sqrt(s2_dot(n, sv, sv)) <= 1e-13 * bnorm) { for (v = 1; v <= n; v++) x[v] += alpha * ph[v]; break; }
			s2_tro_pre(n, &in, ew, kin, order, sv, sh);
			s2_tro_mul(n, &in, ew, kin, sh, t);
			tt = s2_dot(n, t, t);
			omega = tt > 0 ? s2_dot(n, t, sv) / tt : 0;
			for (v = 1; v <= n; v++) { x[v] += alpha * ph[v] + omega * sh[v]; r[v] = sv[v] - omega * t[v]; }
			rho = rho1;
			if (omega == 0) { for (v = 1; v <= n; v++) { r0[v] = r[v]; pv[v] = v_[v] = 0; } rho = alpha = omega = 1; }
		}
		if (m > 0) {
			for (k = 0; k < m; k++) mean += x[ej[k]] - x[ei[k]];
			mean /= (double)m;
			for (k = 0; k < m; k++) { double d = x[ej[k]] - x[ei[k]] - mean; var += d * d; }
			var /= (double)m;
		}
	}
	pub_a(2, sqrt(var));
	pub_a(3, (double)it);
	if (status == 0 && res_alloc(n, 1)) status = 2;
	if (status == 0) for (i = 0; i < n; i++) g_res[i] = x[i + 1];
	free(kin); free(w); free(order); free(seen); s2_free(&in); s2_free(&out);
	if (status == 2) return 2;
	pub_result(status, status ? 0 : n, status ? 0 : 1);
	return 0;
}

/* ---------------- 76 onion layers ---------------- */

static int s2_onion(nwint n, nwint m, const nwint *ei, const nwint *ej) {
	s2_adj_t g = {0, 0, 0};
	nwint *deg, *head, *next, *prev, *layer, *cur, *nxt;
	nwint v, k, ncur = 0, nnxt = 0, core = 1, lay = 1, left = n, d, j;
	nwint *w = (nwint *)malloc((size_t)(n + 1) * 7 * sizeof(nwint));
	char *q = (char *)calloc((size_t)(n + 1), 1);
	if (!w || !q || s2_build(&g, n, m, ei, ej, 0)) { free(w); free(q); s2_free(&g); return 2; }
	deg = w; head = w + (n + 1); next = head + (n + 1); prev = next + (n + 1); layer = prev + (n + 1); cur = layer + (n + 1); nxt = cur + (n + 1);
	for (v = 0; v <= n; v++) head[v] = 0;
	for (v = n; v >= 1; v--) {
		d = deg[v] = g.ptr[v + 1] - g.ptr[v];
		next[v] = head[d]; prev[v] = 0;
		if (head[d]) prev[head[d]] = v;
		head[d] = v;
	}
#define S2_UNLINK(v) do { if (prev[v]) next[prev[v]] = next[v]; else head[deg[v]] = next[v]; if (next[v]) prev[next[v]] = prev[v]; } while (0)
	/* isolates form the first layer on their own */
	if (n > 0 && head[0]) {
		for (v = head[0]; v; v = next[v]) { layer[v] = lay; q[v] = 1; left--; }
		head[0] = 0;
		lay++;
	}
	while (left > 0) {
		if (ncur == 0) {
			for (d = 0; d <= core && d < n; d++) if (head[d]) break;
			while (d < n && !head[d]) d++;
			if (d > core) core = d;
			for (d = 0; d <= core && d < n; d++) for (v = head[d]; v; v = next[v]) if (!q[v]) { q[v] = 1; cur[ncur++] = v; }
		}
		for (j = 0; j < ncur; j++) { v = cur[j]; layer[v] = lay; S2_UNLINK(v); left--; }
		nnxt = 0;
		for (j = 0; j < ncur; j++) {
			v = cur[j];
			for (k = g.ptr[v]; k < g.ptr[v + 1]; k++) {
				nwint u = g.idx[k];
				if (q[u] && (layer[u] > 0)) continue;
				S2_UNLINK(u);
				deg[u]--;
				d = deg[u];
				next[u] = head[d]; prev[u] = 0;
				if (head[d]) prev[head[d]] = u;
				head[d] = u;
				if (!q[u] && d <= core) { q[u] = 1; nxt[nnxt++] = u; }
			}
		}
		for (j = 0; j < nnxt; j++) cur[j] = nxt[j];
		ncur = nnxt;
		lay++;
	}
#undef S2_UNLINK
	s2_free(&g);
	if (res_alloc(n, 1)) { free(w); free(q); return 2; }
	for (v = 0; v < n; v++) g_res[v] = (double)layer[v + 1];
	free(w); free(q);
	pub_result(0, n, 1);
	return 0;
}

/* ---------------- 77 truss numbers ---------------- */

typedef struct { nwint v, e; } s2_nb_t;

static int s2_cmp_nb(const void *a, const void *b) {
	nwint x = ((const s2_nb_t *)a)->v, y = ((const s2_nb_t *)b)->v;
	return (x > y) - (x < y);
}

static nwint s2_find(const s2_nb_t *a, nwint lo, nwint hi, nwint v) {
	while (lo < hi) {
		nwint mid = lo + (hi - lo) / 2;
		if (a[mid].v < v) lo = mid + 1;
		else if (a[mid].v > v) hi = mid;
		else return a[mid].e;
	}
	return -1;
}

static int s2_truss(nwint n, nwint m, const nwint *ei, const nwint *ej) {
	s2_adj_t g = {0, 0, 0};
	s2_nb_t *nb = NULL;
	nwint *sup = NULL, *bin = NULL, *pos = NULL, *ord = NULL;
	char *gone = NULL;
	nwint v, k, e, i, maxs = 0, start;
	size_t mm = (size_t)(m > 0 ? m : 1);
	nb = (s2_nb_t *)malloc(2 * mm * sizeof(s2_nb_t));
	sup = (nwint *)calloc(mm, sizeof(nwint));
	pos = (nwint *)malloc(mm * sizeof(nwint));
	ord = (nwint *)malloc(mm * sizeof(nwint));
	bin = (nwint *)calloc((size_t)(n + 2), sizeof(nwint));
	gone = (char *)calloc(mm, 1);
	if (!nb || !sup || !pos || !ord || !bin || !gone || s2_build(&g, n, m, ei, ej, 2)) {
		free(nb); free(sup); free(pos); free(ord); free(bin); free(gone); s2_free(&g); return 2;
	}
	for (k = 0; k < 2 * m; k++) { nb[k].v = g.idx[k]; nb[k].e = g.arc[k]; }
	for (v = 1; v <= n; v++) qsort(nb + g.ptr[v], (size_t)(g.ptr[v + 1] - g.ptr[v]), sizeof(s2_nb_t), s2_cmp_nb);
	for (e = 0; e < m; e++) {
		nwint a = ei[e], b = ej[e];
		if (g.ptr[a + 1] - g.ptr[a] > g.ptr[b + 1] - g.ptr[b]) { nwint t = a; a = b; b = t; }
		for (k = g.ptr[a]; k < g.ptr[a + 1]; k++)
			if (nb[k].v != b && s2_find(nb, g.ptr[b], g.ptr[b + 1], nb[k].v) >= 0) sup[e]++;
	}
	/* bucket sort of the ties by support (at most n - 2) */
	for (e = 0; e < m; e++) { bin[sup[e]]++; if (sup[e] > maxs) maxs = sup[e]; }
	for (start = 0, i = 0; i <= maxs; i++) { nwint c = bin[i]; bin[i] = start; start += c; }
	for (e = 0; e < m; e++) { pos[e] = bin[sup[e]]++; ord[pos[e]] = e; }
	for (i = maxs; i >= 1; i--) bin[i] = bin[i - 1];
	bin[0] = 0;
	for (i = 0; i < m; i++) {
		nwint a, b;
		e = ord[i];
		a = ei[e]; b = ej[e];
		if (g.ptr[a + 1] - g.ptr[a] > g.ptr[b + 1] - g.ptr[b]) { nwint t = a; a = b; b = t; }
		for (k = g.ptr[a]; k < g.ptr[a + 1]; k++) {
			nwint e1 = nb[k].e, e2, j, f[2];
			if (gone[e1] || e1 == e) continue;
			e2 = s2_find(nb, g.ptr[b], g.ptr[b + 1], nb[k].v);
			if (e2 < 0 || gone[e2]) continue;
			f[0] = e1; f[1] = e2;
			for (j = 0; j < 2; j++) {
				nwint x = f[j], d = sup[x], pw, y;
				if (d <= sup[e]) continue;
				pw = bin[d]; y = ord[pw];
				if (x != y) { ord[pos[x]] = y; pos[y] = pos[x]; pos[x] = pw; ord[pw] = x; }
				bin[d]++;
				sup[x]--;
			}
		}
		gone[e] = 1;
	}
	free(nb); free(pos); free(ord); free(bin); free(gone); s2_free(&g);
	if (res_alloc(m, 1)) { free(sup); return 2; }
	for (e = 0; e < m; e++) g_res[e] = (double)(sup[e] + 2);
	free(sup);
	pub_result(0, m, 1);
	return 0;
}

/* ---------------- 78 LFR benchmark ---------------- */

static uint64_t s2_rng;
static uint64_t s2_next(void) {
	uint64_t z = (s2_rng += 0x9e3779b97f4a7c15ULL);
	z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
	z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
	return z ^ (z >> 31);
}
static double s2_unif(void) { return (double)(s2_next() >> 11) * (1.0 / 9007199254740992.0); }
static nwint s2_below(nwint k) { return (nwint)(s2_unif() * (double)k); }

/* cumulative weights k^-tau, k = 1..kmax */
static void s2_powcdf(double *cdf, nwint kmax, double tau) {
	nwint k;
	cdf[0] = 0;
	for (k = 1; k <= kmax; k++) cdf[k] = cdf[k - 1] + pow((double)k, -tau);
}

/* a draw from the truncated power law on lo..hi */
static nwint s2_powdraw(const double *cdf, nwint lo, nwint hi) {
	double u = cdf[lo - 1] + s2_unif() * (cdf[hi] - cdf[lo - 1]);
	nwint a = lo, b = hi;
	while (a < b) {
		nwint mid = a + (b - a) / 2;
		if (cdf[mid] >= u) b = mid; else a = mid + 1;
	}
	return a;
}

static double s2_powmean(double tau, nwint lo, nwint hi) {
	double num = 0, den = 0;
	nwint k;
	for (k = lo; k <= hi; k++) { double f = pow((double)k, -tau); num += f * (double)k; den += f; }
	return num / den;
}

/* adjacency under construction: one growing list per node */
typedef struct { ilist_t *a; } s2_dyn_t;

static int s2_linked(const s2_dyn_t *g, nwint u, nwint v) {
	const ilist_t *l = g->a[u].len <= g->a[v].len ? &g->a[u] : &g->a[v];
	nwint other = g->a[u].len <= g->a[v].len ? v : u, k;
	for (k = 0; k < l->len; k++) if (l->a[k] == other) return 1;
	return 0;
}

static void s2_unlink(ilist_t *l, nwint v) {
	nwint k;
	for (k = 0; k < l->len; k++) if (l->a[k] == v) { l->a[k] = l->a[--l->len]; return; }
}

typedef struct { nwint u, v; } s2_edge_t;

/* random matching of the stubs; comm != NULL: ties must join two different communities.
   Pairs that are not allowed are repaired by a swap with a tie already placed.  Returns the number of ties added. */
static nwint s2_match(s2_dyn_t *g, nwint *stub, nwint ns, const nwint *comm, s2_edge_t *ed, nwint *lost, int *oom) {
	nwint i, ne = 0, nb = 0, round;
	s2_edge_t *bad = (s2_edge_t *)malloc((size_t)(ns / 2 + 1) * sizeof(s2_edge_t));
	if (!bad) { *oom = 1; return 0; }
#define S2_OK(u, v) ((u) != (v) && !(comm && comm[u] == comm[v]) && !s2_linked(g, (u), (v)))
#define S2_ADD(u, v) do { if (il_push(&g->a[u], (v)) || il_push(&g->a[v], (u))) *oom = 1; } while (0)
	for (i = ns - 1; i > 0; i--) { nwint j = s2_below(i + 1), t = stub[i]; stub[i] = stub[j]; stub[j] = t; }
	for (i = 0; i + 1 < ns; i += 2) {
		nwint u = stub[i], v = stub[i + 1];
		if (S2_OK(u, v)) { S2_ADD(u, v); ed[ne].u = u; ed[ne].v = v; ne++; }
		else { bad[nb].u = u; bad[nb].v = v; nb++; }
	}
	for (round = 0; round < nb; round++) {
		nwint u = bad[round].u, v = bad[round].v, tries;
		int done = 0;
		if (S2_OK(u, v)) { S2_ADD(u, v); ed[ne].u = u; ed[ne].v = v; ne++; continue; }
		for (tries = 0; tries < 200 && ne > 0 && !done; tries++) {
			nwint j = s2_below(ne), c = ed[j].u, d = ed[j].v;
			if (s2_unif() < 0.5) { nwint t = c; c = d; d = t; }
			/* (c, d) and (u, v) become (u, c) and (v, d) */
			s2_unlink(&g->a[c], d); s2_unlink(&g->a[d], c);
			if (S2_OK(u, c)) {
				S2_ADD(u, c);
				if (S2_OK(v, d)) {
					S2_ADD(v, d);
					ed[j].u = u; ed[j].v = c; ed[ne].u = v; ed[ne].v = d; ne++;
					done = 1;
					continue;
				}
				s2_unlink(&g->a[u], c); s2_unlink(&g->a[c], u);
			}
			S2_ADD(c, d);
		}
		if (!done) (*lost)++;
	}
#undef S2_OK
#undef S2_ADD
	free(bad);
	return ne;
}

static int s2_lfr(nwint n, const double *p) {
	double mu = p[3], tau1 = p[4], tau2 = p[5], avg = p[6];
	nwint kmin = (nwint)p[7], kmax = (nwint)p[8], cmin = (nwint)p[9], cmax = (nwint)p[10];
	nwint v, c, i, k, nc = 0, sum = 0, total = 0, stubs = 0, ne = 0, lost = 0, capped = 0, kcap;
	double frac = 0, *cdf = NULL;
	nwint *deg = NULL, *kin = NULL, *comm = NULL, *size = NULL, *freec = NULL, *bydeg = NULL, *cnt = NULL, *stub = NULL, *mstart = NULL, *member = NULL;
	s2_edge_t *ed = NULL;
	s2_dyn_t g = {0};
	int status = 0, oom = 0;
	s2_rng = (uint64_t)p[11];
	if (kmax > n - 1) kmax = n - 1;
	if (cmax > n) cmax = n;
	kcap = kmax;
	cdf = (double *)malloc((size_t)(n + 1) * sizeof(double));
	deg = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	kin = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	comm = (nwint *)calloc((size_t)(n + 1), sizeof(nwint));
	size = (nwint *)calloc((size_t)(n + 1), sizeof(nwint));
	freec = (nwint *)calloc((size_t)(n + 1), sizeof(nwint));
	bydeg = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	cnt = (nwint *)calloc((size_t)(n + 2), sizeof(nwint));
	if (!cdf || !deg || !kin || !comm || !size || !freec || !bydeg || !cnt) { oom = 1; goto done; }
	/* degrees: minimum degree given, or the two neighbouring minima whose mixture has the wanted mean */
	if (avg > 0) {
		nwint lo = 1, hi = kmax;
		while (lo < hi) {
			nwint mid = lo + (hi - lo + 1) / 2;
			if (s2_powmean(tau1, mid, kmax) <= avg) lo = mid; else hi = mid - 1;
		}
		kmin = lo;
		{
			double a = s2_powmean(tau1, kmin, kmax), b = kmin < kmax ? s2_powmean(tau1, kmin + 1, kmax) : a;
			frac = b > a ? (avg - a) / (b - a) : 0;
			if (frac < 0) frac = 0;
		}
	}
	s2_powcdf(cdf, kcap, tau1);
	for (v = 1; v <= n; v++) {
		nwint low = kmin + (kmin < kmax && s2_unif() < frac ? 1 : 0);
		deg[v] = s2_powdraw(cdf, low, kmax);
		total += deg[v];
	}
	/* an odd sum: one degree goes up, or down, without leaving [kmin, kmax]; if neither can, one tie end stays open */
	if (total % 2) {
		nwint up = 0, dn = 0, x, step;
		for (v = 1; v <= n; v++) { up += deg[v] < kmax; dn += deg[v] > kmin; }
		step = up ? 1 : -1;
		if (!up && !dn) lost++;
		x = s2_below(up ? up : dn ? dn : n);
		for (v = 1; v <= n; v++) if ((up ? deg[v] < kmax : dn ? deg[v] > kmin : 1) && x-- == 0) break;
		deg[v] += step;
	}
	/* within-community degrees */
	for (v = 1; v <= n; v++) {
		double want = (1 - mu) * (double)deg[v];
		kin[v] = (nwint)floor(want);
		if (s2_unif() < want - (double)kin[v]) kin[v]++;
		cnt[kin[v]]++;
	}
	/* community sizes: drawn until they add up to n and have room for the within-community degrees (a node with k
	   such ties needs a community of more than k nodes); among the sums of n, the one that leaves fewest nodes out */
	s2_powcdf(cdf, cmax, tau2);
	{
		nwint *ge = (nwint *)calloc((size_t)(n + 2), sizeof(nwint));      /* nodes with k or more such ties */
		nwint *tot = (nwint *)calloc((size_t)(cmax + 2), sizeof(nwint));  /* nodes in communities of that size */
		nwint *best = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
		nwint bestnc = 0, bestex = n + 1, floor_ex, tries, last = 0;
		double draws = 0;
		if (!ge || !tot || !best) { free(ge); free(tot); free(best); oom = 1; goto done; }
		for (k = n - 1; k >= 0; k--) ge[k] = ge[k + 1] + cnt[k];
		floor_ex = ge[cmax];
		for (tries = 0; tries < 100000 && draws < 2e7; tries++) {
			nwint ex = floor_ex, room = 0;
			sum = 0; nc = 0;
			while (sum < n) { size[nc] = s2_powdraw(cdf, cmin, cmax); sum += size[nc]; nc++; }
			draws += (double)nc;
			if (bestnc && tries - last > 5000) break;
			if (sum != n) continue;
			for (c = 0; c < nc; c++) tot[size[c]] += size[c];
			for (k = cmax - 1; k >= 0; k--) { room += tot[k + 1]; if (ge[k] - room > ex) ex = ge[k] - room; }
			for (c = 0; c < nc; c++) tot[size[c]] = 0;
			if (ex < bestex) { bestex = ex; bestnc = nc; last = tries; memcpy(best, size, (size_t)nc * sizeof(nwint)); }
			if (ex <= floor_ex) break;
		}
		if (bestnc) { nc = bestnc; sum = n; memcpy(size, best, (size_t)nc * sizeof(nwint)); }
		free(ge); free(tot); free(best);
	}
	/* no draw added up to n: the last one is cut down */
	{
		nwint over = sum - n, guard = 0;
		while (over > 0 && guard < 100 * n + 1000) {
			c = s2_below(nc);
			if (size[c] > cmin) { size[c]--; over--; }
			guard++;
		}
		if (over > 0) {
			nwint deficit = size[nc - 1] - over;   /* drop the last community and hand its other members out */
			nc--;
			guard = 0;
			while (deficit > 0 && nc > 0 && guard < 100 * n + 1000) {
				c = s2_below(nc);
				if (size[c] < cmax) { size[c]++; deficit--; }
				guard++;
			}
			if (deficit != 0 || nc == 0) { status = 1; goto done; }
		}
	}
	/* nodes to communities, the largest within-community degree first */
	for (k = n - 1, i = 0; k >= 0; k--) { nwint q = cnt[k]; cnt[k] = i; i += q; }
	for (v = 1; v <= n; v++) bydeg[cnt[kin[v]]++] = v;
	for (c = 0; c < nc; c++) freec[c] = size[c];
	for (i = 0; i < n; i++) {
		nwint room = 0, pick = -1, x;
		v = bydeg[i];
		for (c = 0; c < nc; c++) if (size[c] > kin[v]) room += freec[c];
		if (room > 0) {
			x = s2_below(room);
			for (c = 0; c < nc; c++) if (size[c] > kin[v]) { if (x < freec[c]) { pick = c; break; } x -= freec[c]; }
		}
		else {
			for (c = 0; c < nc; c++) if (freec[c] > 0 && (pick < 0 || size[c] > size[pick])) pick = c;
			kin[v] = size[pick] - 1;
			capped++;
		}
		comm[v] = pick + 1;
		freec[pick]--;
	}
	/* even number of within-community stubs in every community */
	for (c = 0; c < nc; c++) freec[c] = 0;
	for (v = 1; v <= n; v++) freec[comm[v] - 1] += kin[v];
	for (i = n - 1; i >= 0; i--) {
		v = bydeg[i];
		c = comm[v] - 1;
		if (freec[c] % 2) {
			if (kin[v] > 0) { kin[v]--; freec[c]--; }
			else if (kin[v] < size[c] - 1 && kin[v] < deg[v]) { kin[v]++; freec[c]++; }
		}
	}
	total = 0;
	for (v = 1; v <= n; v++) total += deg[v];
	g.a = (ilist_t *)calloc((size_t)(n + 1), sizeof(ilist_t));
	ed = (s2_edge_t *)malloc((size_t)(total / 2 + 1) * sizeof(s2_edge_t));
	stub = (nwint *)malloc((size_t)(total + 1) * sizeof(nwint));
	mstart = (nwint *)calloc((size_t)(nc + 2), sizeof(nwint));
	member = (nwint *)malloc((size_t)(n + 1) * sizeof(nwint));
	if (!g.a || !ed || !stub || !mstart || !member) { oom = 1; goto done; }
	for (v = 1; v <= n; v++) mstart[comm[v]]++;
	for (c = 1; c <= nc; c++) mstart[c] += mstart[c - 1];
	for (v = n; v >= 1; v--) member[--mstart[comm[v]]] = v;
	mstart[nc + 1] = n;
	for (c = 1; c <= nc; c++) {
		stubs = 0;
		for (i = mstart[c]; i < mstart[c + 1]; i++) {
			v = member[i];
			for (k = 0; k < kin[v]; k++) stub[stubs++] = v;
		}
		if (stubs % 2) { lost++; }
		ne += s2_match(&g, stub, stubs, NULL, ed + ne, &lost, &oom);
		if (oom) goto done;
	}
	stubs = 0;
	for (v = 1; v <= n; v++) for (k = kin[v]; k < deg[v]; k++) stub[stubs++] = v;
	ne += s2_match(&g, stub, stubs, comm, ed + ne, &lost, &oom);
	if (oom) goto done;
	if (res_alloc(ne > n ? ne : n, 3)) { oom = 1; goto done; }
	for (i = 0; i < (ne > n ? ne : n); i++) {
		g_res[i * 3] = i < ne ? (double)ed[i].u : 0;
		g_res[i * 3 + 1] = i < ne ? (double)ed[i].v : 0;
		g_res[i * 3 + 2] = i < n ? (double)comm[i + 1] : 0;
	}
	pub_a(1, (double)ne); pub_a(2, (double)nc); pub_a(3, (double)lost); pub_a(4, (double)capped);
done:
	if (g.a) for (v = 0; v <= n; v++) il_free(&g.a[v]);
	free(g.a); free(cdf); free(deg); free(kin); free(comm); free(size); free(freec); free(bydeg); free(cnt); free(stub); free(mstart); free(member); free(ed);
	if (oom) return 2;
	if (status) { pub_result(status, 0, 0); return 0; }
	pub_result(0, ne > n ? ne : n, 3);
	return 0;
}

static int comb_sna2(nwint alg, nwint n, nwint m, const nwint *ei, const nwint *ej, const double *ew, const double *p) {
	switch (alg) {
		case ALG_CFBETW:   return s2_cfbetween(n, m, ei, ej, ew);
		case ALG_VOTERANK: return s2_voterank(n, m, ei, ej, p);
		case ALG_TROPHIC:  return s2_trophic(n, m, ei, ej, ew);
		case ALG_ONION:    return s2_onion(n, m, ei, ej);
		case ALG_TRUSS:    return s2_truss(n, m, ei, ej);
		case ALG_LFR:      return s2_lfr(n, p);
	}
	return 198;
}
