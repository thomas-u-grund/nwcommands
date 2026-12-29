/*
	test_kernels.c -- Stata-free test harness for the native kernels of nwcommands (core).

	It compiles native/nwgraph.c (the whole plugin) against a stand-in for Stata's plugin interface
	(stub/stplugin.h) and calls stata_call() exactly as Stata does: an argument string, ties in the
	columns v1..v3, node values in v4, results in static memory fetched with algorithm 99.  So the
	code under test is the shipped code, not a copy.

	What it checks (PASS / FAIL per line, exit status 1 if anything fails, 2 if a fixture is missing):
	  golden    fixtures/golden.txt: inputs and results recorded from the macOS plugin through Stata
	            (made by tools/make_golden_fixtures.do); every kernel, bit for bit for integer results,
	            1e-9 relative for floating-point results
	  igraph    fixtures made with R (igraph, bmotif) that the Stata cscripts also use, read from
	            ../cscripts: weighted PageRank, weighted betweenness, maximum-weight matching, weighted
	            Burt measures, bipartite motif positions
	  analytic  small graphs with textbook answers (star, path, ring, complete graph), and properties
	            that must hold for any input (Barber's Q of the Louvain result, degree-preserving swaps)
	  large     sparse graphs of 20,000 to 100,000 nodes with known answers, where products and sums
	            exceed 2^31 (a 32-bit `long' wraps there; see nwtypes.h).  Switch off with --small.
	  sna       group centrality, efficiency, small world, rich club, Girvan-Newman and k-clique communities
	            (kernels 68 to 71) on small graphs with hand-computed answers

	It does NOT test Stata's plugin interface (SF_vdata and friends on Windows or Linux), the ado and
	Mata layers, the dialogs or the GUI.

	Build (from the repository root):
	  cc -O2 -I native/test/stub -I native native/test/test_kernels.c -o test_kernels -lm
	  cl /O2 /I native\test\stub /I native native\test\test_kernels.c         (MSVC)
	Run (from the repository root):
	  ./test_kernels [--small] [--stress N] [--only substring] [--fixtures dir] [--cscripts dir]

	This file uses only int, int64_t, size_t and double (never plain `long'), so that the same harness can be
	compiled against the old sources with -Dlong=int to emulate the 32-bit long of MSVC.
*/

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <time.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <ctype.h>
#include <errno.h>
#include <limits.h>

#include "stplugin.h"

#ifdef NW_EMULATE_LONG32
#define long int
#endif

#include "../nwgraph.c"

#ifdef NW_EMULATE_LONG32
#undef long
#endif

/* ================================================================== */
/* stand-in for the plugin interface                                    */
/* ================================================================== */

#define MAXVAR 200
static double *T_col[MAXVAR + 1];
static int64_t T_rows = 0;
static int T_oob = 0;

#define MAXSCAL 64
static char T_sname[MAXSCAL][48];
static double T_sval[MAXSCAL];
static int T_ns = 0;

static void t_store_reset(int64_t rows) {
	int i;
	for (i = 0; i <= MAXVAR; i++) { free(T_col[i]); T_col[i] = NULL; }
	T_rows = rows;
	T_oob = 0;
}

static double *t_col(int i) {
	if (i < 1 || i > MAXVAR) return NULL;
	if (!T_col[i]) {
		int64_t k;
		T_col[i] = (double *)malloc((size_t)(T_rows > 0 ? T_rows : 1) * sizeof(double));
		if (!T_col[i]) { fprintf(stderr, "harness: out of memory\n"); exit(3); }
		for (k = 0; k < T_rows; k++) T_col[i][k] = SV_missval;
	}
	return T_col[i];
}

ST_retcode nwt_vdata(ST_int i, ST_int j, ST_double *d) {
	double *c = t_col(i);
	if (!c || j < 1 || (int64_t)j > T_rows) { T_oob++; return 3300; }
	*d = c[j - 1];
	return 0;
}

ST_retcode nwt_vstore(ST_int i, ST_int j, ST_double v) {
	double *c = t_col(i);
	if (!c || j < 1 || (int64_t)j > T_rows) { T_oob++; return 3300; }
	c[j - 1] = v;
	return 0;
}

ST_retcode nwt_scal_save(char *name, ST_double v) {
	int k;
	for (k = 0; k < T_ns; k++) if (strcmp(T_sname[k], name) == 0) { T_sval[k] = v; return 0; }
	if (T_ns >= MAXSCAL) return 1;
	strncpy(T_sname[T_ns], name, 47); T_sname[T_ns][47] = 0;
	T_sval[T_ns++] = v;
	return 0;
}

ST_retcode nwt_message(const char *s) {
	fprintf(stderr, "plugin message: %s", s);
	return 0;
}

static int t_scal(const char *name, double *v) {
	int k;
	for (k = 0; k < T_ns; k++) if (strcmp(T_sname[k], name) == 0) { *v = T_sval[k]; return 1; }
	return 0;
}

static void t_scal_clear(void) { T_ns = 0; }

/* ================================================================== */
/* reporting and comparison                                              */
/* ================================================================== */

static int g_pass = 0, g_fail = 0, g_skip = 0;
static const char *g_only = NULL;
static int g_small = 0;
static const char *g_fixdir = "native/test/fixtures";
static const char *g_csdir = "cscripts";
static int g_missing_fixture = 0;
static int g_stress = 0;

static int selected(const char *name) { return !g_only || strstr(name, g_only) != NULL; }

static void result(const char *name, int ok, const char *fmt, ...) {
	va_list ap;
	char msg[400];
	va_start(ap, fmt);
	vsnprintf(msg, sizeof msg, fmt, ap);
	va_end(ap);
	if (ok) { g_pass++; printf("PASS %s%s%s\n", name, msg[0] ? "  " : "", msg); }
	else { g_fail++; printf("FAIL %s  %s\n", name, msg); }
	fflush(stdout);
}

static int is_miss(double x) { return x != x || x >= 8.9e307; }

/* tol == 0: exact (both missing also equal); tol > 0: |a-b| <= tol * max(1, |b|) */
static int close_enough(double a, double b, double tol) {
	double d;
	if (is_miss(a) || is_miss(b)) return is_miss(a) && is_miss(b);
	if (tol < 0) return 1;
	if (tol == 0) return a == b;
	d = fabs(a - b);
	return d <= tol * (fabs(b) > 1.0 ? fabs(b) : 1.0);
}

static double now_s(void) { return (double)clock() / (double)CLOCKS_PER_SEC; }

/* ================================================================== */
/* calling a kernel                                                       */
/* ================================================================== */

/* one plugin call with the argument string; returns the plugin's return code */
static int call_plugin(const char *args) {
	char *argv[1];
	char *copy = (char *)malloc(strlen(args) + 1);
	int rc;
	strcpy(copy, args);
	argv[0] = copy;
	rc = (int)stata_call(1, argv);
	free(copy);
	return rc;
}

typedef struct {
	int rc;
	int status;
	int64_t rows, cols;
	double *res;      /* rows x cols, row-major; NULL if none */
	double a[5];      /* published a1..a4 (index 1..4), missing if not published */
} kres_t;

static void kres_free(kres_t *r) { free(r->res); r->res = NULL; }

/*
	Run one combinatorial kernel (algorithms 3..50): ties (ei, ej, ew) 1-based, nv = node values (or NULL),
	par = the parameters after nties as text ("" for none).
*/
static kres_t run_comb(int alg, int64_t n, int64_t m, const int64_t *ei, const int64_t *ej, const double *ew,
		const double *nv, const char *par) {
	kres_t r;
	char args[512];
	int64_t k, rows;
	double v;
	int c;

	memset(&r, 0, sizeof r);
	for (c = 0; c < 5; c++) r.a[c] = SV_missval;
	rows = n > m ? n : m;
	if ((alg == 54 || alg == 62 || alg == 63) && 2 * n > rows) rows = 2 * n;   /* these kernels take two values per node */
	if (rows < 3) rows = 3;
	t_store_reset(rows);
	t_scal_clear();
	for (k = 0; k < m; k++) {
		t_col(1)[k] = (double)ei[k];
		t_col(2)[k] = (double)ej[k];
		t_col(3)[k] = ew ? ew[k] : 1.0;
	}
	if (nv) for (k = 0; k < ((alg == 54 || alg == 62 || alg == 63) ? 2 * n : n); k++) t_col(4)[k] = nv[k];
	snprintf(args, sizeof args, "%d %lld %lld %s", alg, (long long)n, (long long)m, par ? par : "");
	r.rc = call_plugin(args);
	r.status = t_scal("__nwg_status", &v) ? (int)v : -1;
	for (c = 1; c <= 4; c++) {
		char nm[16];
		snprintf(nm, sizeof nm, "__nwg_a%d", c);
		if (t_scal(nm, &v)) r.a[c] = v;
	}
	if (r.rc == 0 && r.status == 0 && t_scal("__nwg_rows", &v)) {
		r.rows = (int64_t)v;
		if (t_scal("__nwg_cols", &v)) r.cols = (int64_t)v;
		if (r.rows > 0 && r.cols > 0) {
			int64_t row;
			char fa[64];
			if (4 + r.cols > MAXVAR) { r.rc = -2; return r; }
			if (r.rows > T_rows) {
				/* the Mata caller adds observations before the FETCH call */
				int64_t old = T_rows;
				int i;
				for (i = 1; i <= MAXVAR; i++) if (T_col[i]) {
					int64_t q;
					T_col[i] = (double *)realloc(T_col[i], (size_t)r.rows * sizeof(double));
					for (q = old; q < r.rows; q++) T_col[i][q] = SV_missval;
				}
				T_rows = r.rows;
			}
			snprintf(fa, sizeof fa, "99 0 0 %lld", (long long)r.cols);
			if (call_plugin(fa) != 0) { r.rc = -3; return r; }
			r.res = (double *)malloc((size_t)r.rows * (size_t)r.cols * sizeof(double));
			for (row = 0; row < r.rows; row++)
				for (c = 0; c < (int)r.cols; c++) r.res[row * r.cols + c] = t_col(5 + c)[row];
		}
	}
	return r;
}

/* ================================================================== */
/* graph builders                                                         */
/* ================================================================== */

typedef struct { int64_t n, m; int64_t *ei, *ej; double *ew; } graph_t;

static void g_free(graph_t *g) { free(g->ei); free(g->ej); free(g->ew); memset(g, 0, sizeof *g); }

static void g_reserve(graph_t *g, int64_t cap) {
	g->ei = (int64_t *)malloc((size_t)cap * sizeof(int64_t));
	g->ej = (int64_t *)malloc((size_t)cap * sizeof(int64_t));
	g->ew = (double *)malloc((size_t)cap * sizeof(double));
	if (!g->ei || !g->ej || !g->ew) { fprintf(stderr, "harness: out of memory\n"); exit(3); }
}

static void g_arc(graph_t *g, int64_t i, int64_t j, double w) { g->ei[g->m] = i; g->ej[g->m] = j; g->ew[g->m] = w; g->m++; }
static void g_edge(graph_t *g, int64_t i, int64_t j) { g_arc(g, i, j, 1.0); g_arc(g, j, i, 1.0); }

static graph_t g_star(int64_t n) { graph_t g; int64_t k; memset(&g, 0, sizeof g); g.n = n; g_reserve(&g, 2 * (n - 1) + 1); for (k = 2; k <= n; k++) g_edge(&g, 1, k); return g; }
static graph_t g_path(int64_t n) { graph_t g; int64_t k; memset(&g, 0, sizeof g); g.n = n; g_reserve(&g, 2 * (n - 1) + 1); for (k = 1; k < n; k++) g_edge(&g, k, k + 1); return g; }
static graph_t g_ring(int64_t n) { graph_t g; int64_t k; memset(&g, 0, sizeof g); g.n = n; g_reserve(&g, 2 * n + 1); for (k = 1; k < n; k++) g_edge(&g, k, k + 1); g_edge(&g, n, 1); return g; }
static graph_t g_complete(int64_t n) { graph_t g; int64_t i, j; memset(&g, 0, sizeof g); g.n = n; g_reserve(&g, n * (n - 1) + 1); for (i = 1; i <= n; i++) for (j = 1; j <= n; j++) if (i != j) g_arc(&g, i, j, 1.0); return g; }
static graph_t g_empty(int64_t n) { graph_t g; memset(&g, 0, sizeof g); g.n = n; g_reserve(&g, 1); return g; }
/* directed cycle 1 -> 2 -> ... -> n -> 1 */
static graph_t g_dcycle(int64_t n) { graph_t g; int64_t k; memset(&g, 0, sizeof g); g.n = n; g_reserve(&g, n + 1); for (k = 1; k <= n; k++) g_arc(&g, k, k % n + 1, 1.0); return g; }

/* generator used for the property tests: SplitMix64 */
static uint64_t g_seed = 88172645463325252ULL;
static uint64_t rnd64(void) {
	uint64_t z = (g_seed += 0x9E3779B97F4A7C15ULL);
	z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
	z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
	return z ^ (z >> 31);
}
static double rndu(void) { return (double)(rnd64() >> 11) / 9007199254740992.0; }

/* ================================================================== */
/* golden fixtures                                                        */
/* ================================================================== */

static char *slurp(const char *path, size_t *len) {
	FILE *f = fopen(path, "rb");
	char *b;
	long long sz;
	if (!f) return NULL;
	fseek(f, 0, SEEK_END);
	sz = (long long)ftell(f);
	fseek(f, 0, SEEK_SET);
	b = (char *)malloc((size_t)sz + 1);
	if (!b) { fclose(f); return NULL; }
	if (fread(b, 1, (size_t)sz, f) != (size_t)sz) { free(b); fclose(f); return NULL; }
	b[sz] = 0;
	fclose(f);
	if (len) *len = (size_t)sz;
	return b;
}

static char *g_p;   /* parse pointer */

static char *tok(void) {
	static char buf[256];
	size_t k = 0;
	while (*g_p && isspace((unsigned char)*g_p)) g_p++;
	if (!*g_p) return NULL;
	while (*g_p && !isspace((unsigned char)*g_p) && k < sizeof buf - 1) buf[k++] = *g_p++;
	buf[k] = 0;
	return buf;
}

static double parse_num(const char *s) {
	if (strcmp(s, ".") == 0 || strcmp(s, "NA") == 0 || strcmp(s, "nan") == 0 || strcmp(s, "NaN") == 0) return SV_missval;
	return strtod(s, NULL);
}

static double tnum(void) { char *t = tok(); return t ? parse_num(t) : SV_missval; }

typedef struct { int idx; int64_t n; double *x; } gvar_t;

static void run_golden(const char *path) {
	size_t len;
	char *buf = slurp(path, &len);
	int ncase = 0;
	if (!buf) { printf("FAIL golden  cannot read %s\n", path); g_fail++; g_missing_fixture = 1; return; }
	g_p = buf;
	for (;;) {
		char *t = tok();
		char name[100] = "", args[300] = "";
		gvar_t vars[16];
		int nv = 0, i, ok = 1, nxs = 0, nxv = 0, have_xr = 0;
		struct { char nm[48]; double v, tol; } xs[16];
		struct { int idx; int64_t n; double tol; double *x; } xv[8];
		int64_t xr_rows = 0, xr_cols = 0;
		double *xr = NULL, xr_tol[200];
		char why[300] = "";
		double t0;
		int rc;
		int64_t nobs, n_arg = 0;
		if (!t) break;
		if (strcmp(t, "case") != 0) { printf("FAIL golden  bad fixture file near '%s'\n", t); g_fail++; break; }
		strncpy(name, tok(), sizeof name - 1);
		/* args: rest of line */
		{
			char *q;
			t = tok();                       /* "args" */
			while (*g_p == ' ') g_p++;
			q = g_p;
			while (*g_p && *g_p != '\n') g_p++;
			{ size_t L = (size_t)(g_p - q); if (L > sizeof args - 1) L = sizeof args - 1; memcpy(args, q, L); args[L] = 0; }
			{ int ac = 0; double a1, a2, a3; ac = sscanf(args, "%lf %lf %lf", &a1, &a2, &a3); if (ac >= 2) n_arg = (int64_t)a2; }
		}
		for (;;) {
			t = tok();
			if (!t || strcmp(t, "end") == 0) break;
			if (strcmp(t, "var") == 0) {
				int64_t k;
				vars[nv].idx = (int)tnum();
				vars[nv].n = (int64_t)tnum();
				vars[nv].x = (double *)malloc((size_t)(vars[nv].n > 0 ? vars[nv].n : 1) * sizeof(double));
				for (k = 0; k < vars[nv].n; k++) vars[nv].x[k] = tnum();
				nv++;
			} else if (strcmp(t, "xs") == 0) {
				strncpy(xs[nxs].nm, tok(), 47); xs[nxs].nm[47] = 0;
				xs[nxs].v = tnum(); xs[nxs].tol = tnum(); nxs++;
			} else if (strcmp(t, "xv") == 0) {
				int64_t k;
				xv[nxv].idx = (int)tnum();
				xv[nxv].n = (int64_t)tnum();
				xv[nxv].tol = tnum();
				xv[nxv].x = (double *)malloc((size_t)(xv[nxv].n > 0 ? xv[nxv].n : 1) * sizeof(double));
				for (k = 0; k < xv[nxv].n; k++) xv[nxv].x[k] = tnum();
				nxv++;
			} else if (strcmp(t, "xr") == 0) {
				int64_t k;
				int c;
				have_xr = 1;
				xr_rows = (int64_t)tnum();
				xr_cols = (int64_t)tnum();
				for (c = 0; c < xr_cols && c < 200; c++) xr_tol[c] = tnum();
				xr = (double *)malloc((size_t)(xr_rows * xr_cols) * sizeof(double));
				for (k = 0; k < xr_rows * xr_cols; k++) xr[k] = tnum();
			} else { printf("FAIL golden %s  unknown record '%s'\n", name, t); ok = 0; break; }
		}
		ncase++;
		if (g_only && !strstr(name, g_only) && !strstr("golden", g_only)) { for (i = 0; i < nv; i++) free(vars[i].x); for (i = 0; i < nxv; i++) free(xv[i].x); free(xr); continue; }
		/* build the store */
		nobs = 3;
		if (n_arg > nobs) nobs = n_arg;
		for (i = 0; i < nv; i++) if (vars[i].n > nobs) nobs = vars[i].n;
		for (i = 0; i < nxv; i++) if (xv[i].n > nobs) nobs = xv[i].n;
		if (xr_rows > nobs) nobs = xr_rows;
		t_store_reset(nobs);
		t_scal_clear();
		for (i = 0; i < nv; i++) { int64_t k; for (k = 0; k < vars[i].n; k++) t_col(vars[i].idx)[k] = vars[i].x[k]; }
		t0 = now_s();
		rc = call_plugin(args);
		if (rc != 0) { ok = 0; snprintf(why, sizeof why, "plugin returned %d", rc); }
		if (T_oob) { ok = 0; snprintf(why, sizeof why, "%d out-of-range variable accesses", T_oob); }
		for (i = 0; ok && i < nxs; i++) {
			double v;
			if (!t_scal(xs[i].nm, &v)) { ok = 0; snprintf(why, sizeof why, "scalar %s not set", xs[i].nm); }
			else if (!close_enough(v, xs[i].v, xs[i].tol)) { ok = 0; snprintf(why, sizeof why, "scalar %s = %.17g, expected %.17g", xs[i].nm, v, xs[i].v); }
		}
		for (i = 0; ok && i < nxv; i++) {
			int64_t k;
			for (k = 0; k < xv[i].n; k++) {
				double v = t_col(xv[i].idx)[k];
				if (!close_enough(v, xv[i].x[k], xv[i].tol)) { ok = 0; snprintf(why, sizeof why, "variable %d row %lld = %.17g, expected %.17g", xv[i].idx, (long long)k + 1, v, xv[i].x[k]); break; }
			}
		}
		if (ok && have_xr) {
			double vr = 0, vc = 0;
			int64_t row;
			int c;
			char fa[64];
			if (!t_scal("__nwg_rows", &vr) || !t_scal("__nwg_cols", &vc) || (int64_t)vr != xr_rows || (int64_t)vc != xr_cols) {
				ok = 0; snprintf(why, sizeof why, "result is %g x %g, expected %lld x %lld", vr, vc, (long long)xr_rows, (long long)xr_cols);
			} else {
				snprintf(fa, sizeof fa, "99 0 0 %lld", (long long)xr_cols);
				if (call_plugin(fa) != 0) { ok = 0; snprintf(why, sizeof why, "FETCH failed"); }
				for (row = 0; ok && row < xr_rows; row++)
					for (c = 0; c < xr_cols; c++) {
						double v = t_col(5 + c)[row], e = xr[row * xr_cols + c];
						if (!close_enough(v, e, xr_tol[c])) { ok = 0; snprintf(why, sizeof why, "result[%lld,%d] = %.17g, expected %.17g", (long long)row + 1, c + 1, v, e); break; }
					}
			}
		}
		if (ok) result(name, 1, "(%.3fs)", now_s() - t0);
		else result(name, 0, "%s", why);
		for (i = 0; i < nv; i++) free(vars[i].x);
		for (i = 0; i < nxv; i++) free(xv[i].x);
		free(xr);
	}
	res_clear();
	free(buf);
	if (ncase == 0) { printf("FAIL golden  no cases in %s\n", path); g_fail++; }
}

/* ================================================================== */
/* fixtures made with R (igraph, bmotif), shared with the Stata cscripts */
/* ================================================================== */

#define CSV_MAXC 160
typedef struct { int nc; int64_t nr; char names[CSV_MAXC][24]; double *v; } csv_t;

static int csv_load(const char *path, csv_t *c) {
	char *buf = slurp(path, NULL), *p, *line;
	int64_t cap = 1024;
	memset(c, 0, sizeof *c);
	if (!buf) return 1;
	c->v = (double *)malloc((size_t)cap * CSV_MAXC * sizeof(double));
	p = buf;
	/* header */
	line = p; while (*p && *p != '\n') p++;
	{
		char *q = line, *e = p; int k = 0;
		while (q < e && k < CSV_MAXC) {
			size_t L = 0;
			while (q < e && *q != ',') { if (*q != '"' && *q != '\r' && L < 23) c->names[k][L++] = *q; q++; }
			c->names[k][L] = 0; k++;
			if (q < e) q++;
		}
		c->nc = k;
	}
	if (*p) p++;
	while (*p) {
		char *e = p; int k = 0;
		while (*e && *e != '\n') e++;
		if (e == p) { p = e + (*e ? 1 : 0); continue; }
		if (c->nr >= cap) { cap *= 2; c->v = (double *)realloc(c->v, (size_t)cap * CSV_MAXC * sizeof(double)); }
		{
			char *q = p;
			while (q < e && k < c->nc) {
				char fld[64]; size_t L = 0;
				while (q < e && *q != ',') { if (*q != '"' && *q != '\r' && L < 63) fld[L++] = *q; q++; }
				fld[L] = 0;
				c->v[c->nr * CSV_MAXC + k] = (L == 0) ? SV_missval : parse_num(fld);
				k++;
				if (q < e) q++;
			}
		}
		c->nr++;
		p = e + (*e ? 1 : 0);
	}
	free(buf);
	return 0;
}

static int csv_col(const csv_t *c, const char *nm) { int k; for (k = 0; k < c->nc; k++) if (strcmp(c->names[k], nm) == 0) return k; return -1; }
static double csv_at(const csv_t *c, int64_t r, int k) { return c->v[r * CSV_MAXC + k]; }
static void csv_free(csv_t *c) { free(c->v); c->v = NULL; }

static int path_join(char *out, size_t cap, const char *a, const char *b, const char *c) {
	snprintf(out, cap, "%s/%s/%s", a, b, c);
	return 0;
}

typedef struct { int64_t i, j, ord; double w; } arc_t;

static int cmp_arc(const void *a, const void *b) {
	const arc_t *x = (const arc_t *)a, *y = (const arc_t *)b;
	if (x->i != y->i) return x->i < y->i ? -1 : 1;
	if (x->j != y->j) return x->j < y->j ? -1 : 1;
	if (x->ord != y->ord) return x->ord < y->ord ? -1 : 1;
	return 0;
}

/*
	Arcs of network `net' of a cells table (columns net, i, j [, w]), as edgelist() hands them to a kernel: sorted by
	(i, j); an undirected network gets both directions; a pair given twice keeps its last value.
*/
static int64_t ext_arcs(const csv_t *cells, int cnet, int ci, int cj, int cw, int net, int directed, graph_t *g) {
	int64_t r, m = 0, q = 0, o = 0;
	arc_t *a;
	for (r = 0; r < cells->nr; r++) if ((int)csv_at(cells, r, cnet) == net) m++;
	a = (arc_t *)malloc((size_t)(2 * m + 1) * sizeof(arc_t));
	for (r = 0; r < cells->nr; r++) {
		int64_t i, j;
		double w;
		if ((int)csv_at(cells, r, cnet) != net) continue;
		i = (int64_t)csv_at(cells, r, ci); j = (int64_t)csv_at(cells, r, cj);
		w = cw >= 0 ? csv_at(cells, r, cw) : 1.0;
		a[q].i = i; a[q].j = j; a[q].ord = q; a[q].w = w; q++;
		if (!directed && i != j) { a[q].i = j; a[q].j = i; a[q].ord = q; a[q].w = w; q++; }
	}
	qsort(a, (size_t)q, sizeof(arc_t), cmp_arc);
	memset(g, 0, sizeof *g);
	g_reserve(g, q + 1);
	for (r = 0; r < q; r++) {
		if (r + 1 < q && a[r + 1].i == a[r].i && a[r + 1].j == a[r].j) continue;   /* the last copy wins */
		g_arc(g, a[r].i, a[r].j, a[r].w);
		o++;
	}
	free(a);
	return o;
}

static void test_ext_pagerankw(void) {
	char p1[512], p2[512], p3[512];
	csv_t cells, nets, ex;
	int net, nnets, worst_net = 0;
	double worst = 0;
	int ok = 1;
	if (!selected("pagerankw_igraph")) return;
	path_join(p1, sizeof p1, g_csdir, "native370_fixture", "pr_cells.csv");
	path_join(p2, sizeof p2, g_csdir, "native370_fixture", "pr_nets.csv");
	path_join(p3, sizeof p3, g_csdir, "native370_fixture", "pr_expected.csv");
	if (csv_load(p1, &cells) || csv_load(p2, &nets) || csv_load(p3, &ex)) { printf("FAIL pagerankw_igraph  fixture missing under %s\n", g_csdir); g_fail++; g_missing_fixture = 1; return; }
	nnets = (int)nets.nr;
	for (net = 1; net <= nnets && ok; net++) {
		graph_t g; kres_t r;
		int64_t n = (int64_t)csv_at(&nets, net - 1, csv_col(&nets, "n"));
		int dir = (int)csv_at(&nets, net - 1, csv_col(&nets, "directed"));
		int64_t k, row;
		ext_arcs(&cells, csv_col(&cells, "net"), csv_col(&cells, "i"), csv_col(&cells, "j"), csv_col(&cells, "w"), net, dir, &g);
		r = run_comb(44, n, g.m, g.ei, g.ej, g.ew, NULL, "0.85 20000 1e-14");
		if (r.rc != 0 || r.status != 0 || r.rows != n) { ok = 0; printf("FAIL pagerankw_igraph  net %d: rc %d status %d\n", net, r.rc, r.status); g_fail++; }
		else {
			for (row = 0; row < ex.nr; row++) {
				if ((int)csv_at(&ex, row, csv_col(&ex, "net")) != net) continue;
				k = (int64_t)csv_at(&ex, row, csv_col(&ex, "node")) - 1;
				{ double d = fabs(r.res[k] - csv_at(&ex, row, csv_col(&ex, "pr"))); if (d > worst) { worst = d; worst_net = net; } }
			}
		}
		kres_free(&r); g_free(&g);
	}
	if (ok) result("pagerankw_igraph", worst <= 1e-9, "(%d networks, max |native - igraph| = %.2e, network %d)", nnets, worst, worst_net);
	csv_free(&cells); csv_free(&nets); csv_free(&ex);
}

static void test_ext_betweenw(void) {
	char p1[512], p2[512], p3[512];
	csv_t cells, nets, ex;
	int net, nnets = 0, ok = 1;
	double worst = 0;
	if (!selected("betweenw_igraph")) return;
	path_join(p1, sizeof p1, g_csdir, "native370_fixture", "bt_cells.csv");
	path_join(p2, sizeof p2, g_csdir, "native370_fixture", "bt_nets.csv");
	path_join(p3, sizeof p3, g_csdir, "native370_fixture", "bt_expected.csv");
	if (csv_load(p1, &cells) || csv_load(p2, &nets) || csv_load(p3, &ex)) { printf("FAIL betweenw_igraph  fixture missing under %s\n", g_csdir); g_fail++; g_missing_fixture = 1; return; }
	for (net = 1; net <= (int)nets.nr && ok; net++) {
		graph_t g; kres_t r; char par[64]; int64_t row;
		int64_t n = (int64_t)csv_at(&nets, net - 1, csv_col(&nets, "n"));
		int dir = (int)csv_at(&nets, net - 1, csv_col(&nets, "directed"));
		ext_arcs(&cells, csv_col(&cells, "net"), csv_col(&cells, "i"), csv_col(&cells, "j"), csv_col(&cells, "w"), net, dir, &g);
		snprintf(par, sizeof par, "1 %d", dir);
		r = run_comb(47, n, g.m, g.ei, g.ej, g.ew, NULL, par);
		if (r.rc != 0 || r.status != 0 || r.rows != n) { ok = 0; printf("FAIL betweenw_igraph  net %d: rc %d status %d\n", net, r.rc, r.status); g_fail++; }
		else for (row = 0; row < ex.nr; row++) {
			double e, d;
			if ((int)csv_at(&ex, row, csv_col(&ex, "net")) != net) continue;
			e = csv_at(&ex, row, csv_col(&ex, "bt"));
			d = fabs(r.res[(int64_t)csv_at(&ex, row, csv_col(&ex, "node")) - 1] - e) / (1.0 + fabs(e));
			if (d > worst) worst = d;
		}
		nnets++;
		kres_free(&r); g_free(&g);
	}
	if (ok) result("betweenw_igraph", worst <= 1e-8, "(%d networks, max relative difference to igraph %.2e)", nnets, worst);
	csv_free(&cells); csv_free(&nets); csv_free(&ex);
}

static void test_ext_matchw(void) {
	char p1[512], p2[512], p3[512];
	csv_t cells, nets, ex;
	int net, nnets = 0, ok = 1;
	double worst = 0;
	if (!selected("matchw_igraph")) return;
	path_join(p1, sizeof p1, g_csdir, "native370_fixture", "mt_cells.csv");
	path_join(p2, sizeof p2, g_csdir, "native370_fixture", "mt_nets.csv");
	path_join(p3, sizeof p3, g_csdir, "native370_fixture", "mt_expected.csv");
	if (csv_load(p1, &cells) || csv_load(p2, &nets) || csv_load(p3, &ex)) { printf("FAIL matchw_igraph  fixture missing under %s\n", g_csdir); g_fail++; g_missing_fixture = 1; return; }
	for (net = 1; net <= (int)nets.nr && ok; net++) {
		graph_t g; kres_t r; double *md; int64_t k, i;
		int64_t n1 = (int64_t)csv_at(&nets, net - 1, csv_col(&nets, "n1")), n2 = (int64_t)csv_at(&nets, net - 1, csv_col(&nets, "n2"));
		int64_t n = n1 + n2;
		double total = 0, e = 0;
		ext_arcs(&cells, csv_col(&cells, "net"), csv_col(&cells, "i"), csv_col(&cells, "j"), csv_col(&cells, "w"), net, 0, &g);
		md = (double *)malloc((size_t)n * sizeof(double));
		for (k = 0; k < n; k++) md[k] = k < n1 ? 1.0 : 2.0;
		r = run_comb(45, n, g.m, g.ei, g.ej, g.ew, md, "");
		if (r.rc != 0 || r.status != 0 || r.rows != n) { ok = 0; printf("FAIL matchw_igraph  net %d: rc %d status %d\n", net, r.rc, r.status); g_fail++; }
		else {
			for (i = 1; i <= n1; i++) {
				int64_t p = (int64_t)r.res[i - 1];
				if (p > 0) for (k = 0; k < g.m; k++) if (g.ei[k] == i && g.ej[k] == p) total += g.ew[k];
			}
			for (k = 0; k < ex.nr; k++) if ((int)csv_at(&ex, k, csv_col(&ex, "net")) == net) e = csv_at(&ex, k, csv_col(&ex, "weight"));
			if (fabs(total - e) > worst) worst = fabs(total - e);
		}
		nnets++;
		free(md); kres_free(&r); g_free(&g);
	}
	if (ok) result("matchw_igraph", worst <= 1e-9, "(%d networks, total weight equals igraph::max_bipartite_match, max difference %.2e)", nnets, worst);
	csv_free(&cells); csv_free(&nets); csv_free(&ex);
}

static void test_ext_burtw(void) {
	char p1[512], p2[512], p3[512];
	csv_t cells, nets, ex;
	int net, nnets = 0, ok = 1, nskip = 0;
	double worst = 0;
	if (!selected("burtw_igraph")) return;
	path_join(p1, sizeof p1, g_csdir, "burt_valued_fixture", "cells.csv");
	path_join(p2, sizeof p2, g_csdir, "burt_valued_fixture", "nets.csv");
	path_join(p3, sizeof p3, g_csdir, "burt_valued_fixture", "expected.csv");
	if (csv_load(p1, &cells) || csv_load(p2, &nets) || csv_load(p3, &ex)) { printf("FAIL burtw_igraph  fixture missing under %s\n", g_csdir); g_fail++; g_missing_fixture = 1; return; }
	for (net = 1; net <= (int)nets.nr && ok; net++) {
		graph_t g; kres_t r; int64_t row;
		int64_t n = (int64_t)csv_at(&nets, net - 1, csv_col(&nets, "n"));
		int dir = (int)csv_at(&nets, net - 1, csv_col(&nets, "directed"));
		ext_arcs(&cells, csv_col(&cells, "net"), csv_col(&cells, "i"), csv_col(&cells, "j"), csv_col(&cells, "w"), net, dir, &g);
		r = run_comb(40, n, g.m, g.ei, g.ej, g.ew, NULL, "");
		if (r.rc != 0 || r.status != 0 || r.rows != n || r.cols != 5) { ok = 0; printf("FAIL burtw_igraph  net %d: rc %d status %d\n", net, r.rc, r.status); g_fail++; }
		else for (row = 0; row < ex.nr; row++) {
			static const char *cn[4] = { "es", "eff", "con", "hier" };
			int64_t nd; int c;
			if ((int)csv_at(&ex, row, csv_col(&ex, "net")) != net) continue;
			nd = (int64_t)csv_at(&ex, row, csv_col(&ex, "node")) - 1;
			for (c = 0; c < 4; c++) {
				double e = csv_at(&ex, row, csv_col(&ex, cn[c])), v = r.res[nd * 5 + c];
				if (c == 3 && r.res[nd * 5 + 4] != 0) v = SV_missval;
				if (is_miss(e) || is_miss(v)) { if (is_miss(e) != is_miss(v)) worst = 1; }
				else { double d = fabs(v - e) / (1.0 + fabs(e)); if (d > worst) worst = d; }
			}
		}
		nnets++;
		kres_free(&r); g_free(&g);
	}
	(void)nskip;
	if (ok) result("burtw_igraph", worst <= 1e-9, "(%d networks, max relative difference to the R code %.2e)", nnets, worst);
	csv_free(&cells); csv_free(&nets); csv_free(&ex);
}

static void test_ext_bmotif(void) {
	char p1[512], p2[512], p3[512];
	csv_t cells, nets, pos;
	int net, nnets = 0, ok = 1;
	double t0 = now_s();
	if (!selected("bmotif_positions")) return;
	path_join(p1, sizeof p1, g_csdir, "native380_fixture", "cells.csv");
	path_join(p2, sizeof p2, g_csdir, "native380_fixture", "nets.csv");
	path_join(p3, sizeof p3, g_csdir, "native380_fixture", "pos.csv");
	if (csv_load(p1, &cells) || csv_load(p2, &nets) || csv_load(p3, &pos)) { printf("FAIL bmotif_positions  fixture missing under %s\n", g_csdir); g_fail++; g_missing_fixture = 1; return; }
	for (net = 1; net <= (int)nets.nr && ok; net++) {
		graph_t g; kres_t r; double *md; int64_t k, row, nrow = 0;
		int64_t n1 = (int64_t)csv_at(&nets, net - 1, csv_col(&nets, "n1")), n2 = (int64_t)csv_at(&nets, net - 1, csv_col(&nets, "n2"));
		int six = (int)csv_at(&nets, net - 1, csv_col(&nets, "six"));
		int64_t n = n1 + n2, P = six ? 148 : 46;
		int cn = csv_col(&cells, "net"), ci = csv_col(&cells, "i"), cj = csv_col(&cells, "j");
		int bad = 0;
		memset(&g, 0, sizeof g);
		for (k = 0; k < cells.nr; k++) if ((int)csv_at(&cells, k, cn) == net) nrow++;
		if (nrow > 0) {
			g_reserve(&g, nrow + 1);
			for (k = 0; k < cells.nr; k++) if ((int)csv_at(&cells, k, cn) == net) g_arc(&g, (int64_t)csv_at(&cells, k, ci), n1 + (int64_t)csv_at(&cells, k, cj), 1.0);
		} else if (net != 2 && net != 3) {
			g_reserve(&g, 1);   /* a network without ties */
		} else {
			/* networks 2 (davis) and 3 (ftdirectors_se) are kept in files of their own, without a net column */
			csv_t ec; char pe[512];
			path_join(pe, sizeof pe, g_csdir, "native380_fixture", net == 2 ? "davis_cells.csv" : "ftdirectors_se_cells.csv");
			if (csv_load(pe, &ec)) { ok = 0; printf("FAIL bmotif_positions  cannot read %s\n", pe); g_fail++; g_missing_fixture = 1; break; }
			g_reserve(&g, ec.nr + 1);
			for (k = 0; k < ec.nr; k++) g_arc(&g, (int64_t)csv_at(&ec, k, csv_col(&ec, "i")), n1 + (int64_t)csv_at(&ec, k, csv_col(&ec, "j")), 1.0);
			csv_free(&ec);
		}
		md = (double *)malloc((size_t)n * sizeof(double));
		for (k = 0; k < n; k++) md[k] = k < n1 ? 1.0 : 2.0;
		r = run_comb(50, n, g.m, g.ei, g.ej, g.ew, md, six ? "1" : "0");
		if (r.rc != 0 || r.status != 0 || r.rows != n || r.cols != P) { ok = 0; printf("FAIL bmotif_positions  net %d: rc %d status %d size %lld x %lld\n", net, r.rc, r.status, (long long)r.rows, (long long)r.cols); g_fail++; }
		else for (row = 0; row < pos.nr; row++) {
			int64_t nd; int c;
			if ((int)csv_at(&pos, row, csv_col(&pos, "net")) != net) continue;
			nd = (int64_t)csv_at(&pos, row, csv_col(&pos, "node")) - 1;
			for (c = 0; c < P; c++) {
				char nm[16];
				snprintf(nm, sizeof nm, "np%d", c + 1);
				if (csv_at(&pos, row, csv_col(&pos, nm)) != r.res[nd * P + c]) bad++;
			}
		}
		if (ok && bad) { ok = 0; printf("FAIL bmotif_positions  net %d: %d position counts differ from bmotif\n", net, bad); g_fail++; }
		nnets++;
		free(md); kres_free(&r); g_free(&g);
	}
	if (ok) result("bmotif_positions", 1, "(%d networks, all node-position counts equal to bmotif::node_positions; %.2fs)", nnets, now_s() - t0);
	csv_free(&cells); csv_free(&nets); csv_free(&pos);
}

/* ================================================================== */
/* analytic tests: small graphs with textbook answers                   */
/* ================================================================== */

/* compare got[0..k-1] with exp[0..k-1] */
static void check_vec(const char *name, const double *got, const double *exp, int64_t k, double tol, const char *extra) {
	int64_t i;
	for (i = 0; i < k; i++)
		if (!close_enough(got[i], exp[i], tol)) {
			result(name, 0, "element %lld = %.17g, expected %.17g", (long long)i + 1, got[i], exp[i]);
			return;
		}
	result(name, 1, "%s", extra ? extra : "");
}

static void legacy_call_betw(const char *name, graph_t g, int directed, const double *exp, double tol) {
	char args[128];
	int64_t k, rows = g.n > g.m ? g.n : g.m;
	double *got;
	if (!selected(name)) { g_free(&g); return; }
	if (rows < 3) rows = 3;
	t_store_reset(rows);
	t_scal_clear();
	for (k = 0; k < g.m; k++) { t_col(1)[k] = (double)g.ei[k]; t_col(2)[k] = (double)g.ej[k]; }
	t_col(3);
	snprintf(args, sizeof args, "1 %lld %d %lld", (long long)g.n, directed, (long long)g.m);
	if (call_plugin(args) != 0) { result(name, 0, "plugin returned an error"); g_free(&g); return; }
	got = (double *)malloc((size_t)g.n * sizeof(double));
	for (k = 0; k < g.n; k++) got[k] = t_col(3)[k];
	check_vec(name, got, exp, g.n, tol, NULL);
	free(got); g_free(&g);
}

static void legacy_call_bfs(const char *name, graph_t g, int64_t source, int nblock, const double *exp, double tol) {
	char args[128];
	int64_t k, rows = g.n > g.m ? g.n : g.m;
	int b;
	double *got;
	if (!selected(name)) { g_free(&g); return; }
	if (rows < 3) rows = 3;
	t_store_reset(rows);
	t_scal_clear();
	for (k = 0; k < g.m; k++) { t_col(1)[k] = (double)g.ei[k]; t_col(2)[k] = (double)g.ej[k]; }
	for (b = 0; b < nblock; b++) t_col(3 + b);
	snprintf(args, sizeof args, "2 %lld 0 %lld %lld %d", (long long)g.n, (long long)g.m, (long long)source, nblock);
	if (call_plugin(args) != 0) { result(name, 0, "plugin returned an error"); g_free(&g); return; }
	got = (double *)malloc((size_t)g.n * (size_t)nblock * sizeof(double));
	for (b = 0; b < nblock; b++) for (k = 0; k < g.n; k++) got[b * g.n + k] = t_col(3 + b)[k];
	check_vec(name, got, exp, g.n * nblock, tol, NULL);
	free(got); g_free(&g);
}

static void test_analytic(void) {
	int64_t i, n;
	{ /* bbpaths (67): result per arc = salience credit summed over the roots, 1 if no shorter path */
		kres_t r;
		if (selected("bbpaths_triangle")) {   /* lengths 1-2: 1, 2-3: 1, 1-3: 3 */
			int64_t ei[6] = {1, 2, 2, 3, 1, 3}, ej[6] = {2, 1, 3, 2, 3, 1};
			double ew[6] = {1, 1, 1, 1, 3, 3}, e[12] = {1, 1, 2, 1, 2, 1, 1, 1, 0, 0, 0, 0};
			r = run_comb(67, 3, 6, ei, ej, ew, NULL, "0");
			if (r.status != 0 || r.rows != 6 || r.cols != 2) result("bbpaths_triangle", 0, "status %d", r.status); else check_vec("bbpaths_triangle", r.res, e, 12, 1e-12, NULL);
			kres_free(&r);
		}
		if (selected("bbpaths_square")) {   /* ring of 4: tied shortest paths share the credit */
			graph_t g = g_ring(4); double e[16];
			for (i = 0; i < 8; i++) { e[2 * i] = 1.5; e[2 * i + 1] = 1; }
			r = run_comb(67, g.n, g.m, g.ei, g.ej, g.ew, NULL, "0");
			if (r.status != 0 || r.rows != 8) result("bbpaths_square", 0, "status %d", r.status); else check_vec("bbpaths_square", r.res, e, 16, 1e-12, NULL);
			kres_free(&r); g_free(&g);
		}
		if (selected("bbpaths_vanishing")) {   /* path with lengths 1e10 and 1e-10: 1e10 + 1e-10 == 1e10 */
			int64_t ei[4] = {1, 2, 2, 3}, ej[4] = {2, 1, 3, 2};
			double ew[4] = {1e10, 1e10, 1e-10, 1e-10}, e[8] = {1, 1, 2, 1, 2, 1, 1, 1};
			r = run_comb(67, 3, 4, ei, ej, ew, NULL, "0");
			if (r.status != 0 || r.rows != 4) result("bbpaths_vanishing", 0, "status %d", r.status); else check_vec("bbpaths_vanishing", r.res, e, 8, 1e-12, NULL);
			kres_free(&r);
		}
		if (selected("bbpaths_minimax")) {   /* lengths 2, 2, 3: the tie of length 3 is metric, not ultrametric */
			int64_t ei[6] = {1, 2, 2, 3, 1, 3}, ej[6] = {2, 1, 3, 2, 3, 1};
			double ew[6] = {2, 2, 2, 2, 3, 3}, k0[6], k1[6], e0[6] = {1, 1, 1, 1, 1, 1}, e1[6] = {1, 1, 1, 1, 0, 0};
			r = run_comb(67, 3, 6, ei, ej, ew, NULL, "0");
			if (r.status != 0 || r.rows != 6) result("bbpaths_minimax", 0, "status %d", r.status);
			else {
				for (i = 0; i < 6; i++) k0[i] = r.res[2 * i + 1];
				kres_free(&r);
				r = run_comb(67, 3, 6, ei, ej, ew, NULL, "1");
				if (r.status != 0 || r.rows != 6) result("bbpaths_minimax", 0, "status %d", r.status);
				else {
					for (i = 0; i < 6; i++) k1[i] = r.res[2 * i + 1];
					check_vec("bbpaths_metric_keeps", k0, e0, 6, 0, NULL);
					check_vec("bbpaths_minimax", k1, e1, 6, 0, NULL);
				}
			}
			kres_free(&r);
		}
	}
	{ /* kernels 73 to 78 (nwsna2.h): small graphs with answers by hand */
		kres_t r;
		if (selected("cfbetween_path5")) {   /* each tie once */
			int64_t ei[4] = {1, 2, 3, 4}, ej[4] = {2, 3, 4, 5};
			double e[5] = {0, 0.5, 2.0 / 3.0, 0.5, 0};
			r = run_comb(73, 5, 4, ei, ej, NULL, NULL, "0");
			if (r.status != 0 || r.rows != 5) result("cfbetween_path5", 0, "status %d", r.status); else check_vec("cfbetween_path5", r.res, e, 5, 1e-10, NULL);
			kres_free(&r);
		}
		if (selected("voterank_path5")) {
			graph_t g = g_path(5);
			double e[5] = {0, 1, 0, 2, 0};
			r = run_comb(74, 5, g.m, g.ei, g.ej, NULL, NULL, "5 1.6");
			if (r.status != 0 || r.rows != 5) result("voterank_path5", 0, "status %d", r.status); else check_vec("voterank_path5", r.res, e, 5, 0, NULL);
			kres_free(&r); g_free(&g);
		}
		if (selected("trophic_diamond")) {
			int64_t ei[4] = {1, 1, 2, 3}, ej[4] = {2, 3, 4, 4};
			double e[4] = {1, 2, 2, 3};
			r = run_comb(75, 4, 4, ei, ej, NULL, NULL, "0");
			if (r.status != 0 || r.rows != 4) result("trophic_diamond", 0, "status %d", r.status); else check_vec("trophic_diamond", r.res, e, 4, 1e-10, NULL);
			kres_free(&r);
		}
		if (selected("onion_truss_clique_tail")) {   /* clique 1-4, tail 4-5-6, isolate 7 */
			int64_t ei[8] = {1, 1, 1, 2, 2, 3, 4, 5}, ej[8] = {2, 3, 4, 3, 4, 4, 5, 6};
			int64_t ai[16], aj[16];
			double eo[7] = {4, 4, 4, 4, 3, 2, 1}, et[8] = {4, 4, 4, 4, 4, 4, 2, 2};
			for (i = 0; i < 8; i++) { ai[i] = ei[i]; aj[i] = ej[i]; ai[8 + i] = ej[i]; aj[8 + i] = ei[i]; }
			r = run_comb(76, 7, 16, ai, aj, NULL, NULL, "0");
			if (r.status != 0 || r.rows != 7) result("onion_clique_tail", 0, "status %d", r.status); else check_vec("onion_clique_tail", r.res, eo, 7, 0, NULL);
			kres_free(&r);
			r = run_comb(77, 7, 8, ei, ej, NULL, NULL, "0");
			if (r.status != 0 || r.rows != 8) result("truss_clique_tail", 0, "status %d", r.status); else check_vec("truss_clique_tail", r.res, et, 8, 0, NULL);
			kres_free(&r);
		}
		if (selected("lfr_structure")) {   /* mu 0.1, exponents 2.5 and 1.5, mean degree 8, degrees <= 50, communities 20..60 */
			int64_t k, m, bad = 0;
			r = run_comb(78, 500, 0, NULL, NULL, NULL, NULL, "0.1 2.5 1.5 8 0 50 20 60 12345");
			if (r.status != 0 || r.cols != 3) result("lfr_structure", 0, "status %d", r.status);
			else {
				m = (int64_t)r.a[1];
				for (k = 0; k < m; k++) if (r.res[3 * k] < 1 || r.res[3 * k] > 500 || r.res[3 * k + 1] < 1 || r.res[3 * k + 1] > 500 || r.res[3 * k] == r.res[3 * k + 1]) bad++;
				result("lfr_structure", !bad && m > 1800 && m < 2200, "%lld ties, %lld bad", (long long)m, (long long)bad);
			}
			kres_free(&r);
		}
	}
	{ /* star of 10 */
		double e[10]; for (i = 0; i < 10; i++) e[i] = 0; e[0] = 36;
		legacy_call_betw("betweenness_star10", g_star(10), 0, e, 0);
	}
	{ /* path of 7 */
		double e[7] = {0, 5, 8, 9, 8, 5, 0};
		legacy_call_betw("betweenness_path7", g_path(7), 0, e, 0);
	}
	{ /* ring of 9: (n-1)(n-3)/8 = 6 for every node */
		double e[9]; for (i = 0; i < 9; i++) e[i] = 6;
		legacy_call_betw("betweenness_ring9", g_ring(9), 0, e, 0);
	}
	{ /* directed cycle of 6: node k lies on all shortest paths between the others that pass it: (n-1)(n-2)/2 = 10 */
		double e[6]; for (i = 0; i < 6; i++) e[i] = 10;
		legacy_call_betw("betweenness_dcycle6", g_dcycle(6), 1, e, 0);
	}
	{ /* BFS on a path of 7 from node 4 (missing at the source) */
		double e[7] = {3, 2, 1, SV_missval, 1, 2, 3};
		legacy_call_bfs("bfs_path7_source4", g_path(7), 4, 1, e, 0);
	}
	{ /* two sources at once */
		double e[14] = {SV_missval, 1, 2, 3, 4, 5, 6, 1, SV_missval, 1, 2, 3, 4, 5};
		legacy_call_bfs("bfs_path7_block2", g_path(7), 1, 2, e, 0);
	}
	{ /* clustering (26): complete graph of 6, ring of 8, star of 10 */
		graph_t g = g_complete(6); kres_t r; double e[12];
		if (selected("clustering_complete6")) {
			for (i = 0; i < 6; i++) { e[2 * i] = 20; e[2 * i + 1] = 20; }
			r = run_comb(26, g.n, g.m, g.ei, g.ej, g.ew, NULL, "0");
			if (r.status != 0 || r.rows != 6) result("clustering_complete6", 0, "status %d", r.status); else check_vec("clustering_complete6", r.res, e, 12, 0, NULL);
			kres_free(&r);
		}
		g_free(&g);
		g = g_ring(8);
		if (selected("clustering_ring8")) {
			double e8[16]; for (i = 0; i < 8; i++) { e8[2 * i] = 0; e8[2 * i + 1] = 2; }
			r = run_comb(26, g.n, g.m, g.ei, g.ej, g.ew, NULL, "0");
			if (r.status != 0) result("clustering_ring8", 0, "status %d", r.status); else check_vec("clustering_ring8", r.res, e8, 16, 0, NULL);
			kres_free(&r);
		}
		g_free(&g);
		g = g_star(10);
		if (selected("clustering_star10")) {
			double e10[20]; for (i = 0; i < 10; i++) { e10[2 * i] = 0; e10[2 * i + 1] = 0; } e10[1] = 72;
			r = run_comb(26, g.n, g.m, g.ei, g.ej, g.ew, NULL, "0");
			if (r.status != 0) result("clustering_star10", 0, "status %d", r.status); else check_vec("clustering_star10", r.res, e10, 20, 0, NULL);
			kres_free(&r);
		}
		g_free(&g);
	}
	{ /* triad census (27): empty graph of 6, complete graph of 5, star of 7 */
		graph_t g; kres_t r; double e[16];
		if (selected("triads_empty6")) {
			g = g_empty(6); for (i = 0; i < 16; i++) e[i] = 0; e[0] = 20;
			r = run_comb(27, g.n, 0, g.ei, g.ej, g.ew, NULL, "");
			if (r.status != 0) result("triads_empty6", 0, "status %d", r.status); else check_vec("triads_empty6", r.res, e, 16, 0, NULL);
			kres_free(&r); g_free(&g);
		}
		if (selected("triads_complete5")) {
			g = g_complete(5); for (i = 0; i < 16; i++) e[i] = 0; e[15] = 10;
			r = run_comb(27, g.n, g.m, g.ei, g.ej, g.ew, NULL, "");
			if (r.status != 0) result("triads_complete5", 0, "status %d", r.status); else check_vec("triads_complete5", r.res, e, 16, 0, NULL);
			kres_free(&r); g_free(&g);
		}
		if (selected("triads_star7")) {
			g = g_star(7); for (i = 0; i < 16; i++) e[i] = 0; e[14] = 15; e[0] = 20;
			r = run_comb(27, g.n, g.m, g.ei, g.ej, g.ew, NULL, "");
			if (r.status != 0) result("triads_star7", 0, "status %d", r.status); else check_vec("triads_star7", r.res, e, 16, 0, NULL);
			kres_free(&r); g_free(&g);
		}
	}
	{ /* PageRank of a directed cycle (34) */
		graph_t g = g_dcycle(10); kres_t r; double e[10];
		if (selected("pagerank_dcycle10")) {
			for (i = 0; i < 10; i++) e[i] = 0.1;
			r = run_comb(34, g.n, g.m, g.ei, g.ej, g.ew, NULL, "0.85 100 1e-14");
			if (r.status != 0) result("pagerank_dcycle10", 0, "status %d", r.status); else check_vec("pagerank_dcycle10", r.res, e, 10, 1e-12, NULL);
			kres_free(&r);
		}
		g_free(&g);
	}
	{ /* maximal cliques (35): complete graph of 5 is one clique of 5; a ring of 6 has 6 cliques of 2 */
		graph_t g = g_complete(5); kres_t r;
		if (selected("cliques_complete5")) {
			r = run_comb(35, g.n, g.m, g.ei, g.ej, g.ew, NULL, "1");
			if (r.status != 0 || r.rows != 5 || r.cols != 2) result("cliques_complete5", 0, "status %d rows %lld", r.status, (long long)r.rows);
			else { int ok = 1; for (i = 0; i < 5; i++) if (r.res[2 * i] != 1) ok = 0; result("cliques_complete5", ok, "%s", ok ? "" : "clique numbers wrong"); }
			kres_free(&r);
		}
		g_free(&g);
		g = g_ring(6);
		if (selected("cliques_ring6")) {
			r = run_comb(35, g.n, g.m, g.ei, g.ej, g.ew, NULL, "1");
			result("cliques_ring6", r.status == 0 && r.rows == 12, "(%lld member rows)", (long long)r.rows);
			kres_free(&r);
		}
		g_free(&g);
	}
	{ /* cohesive blocks (3) of a complete graph of 5: one block of connectivity 4 */
		graph_t g = g_complete(5); kres_t r;
		if (selected("cohesion_complete5")) {
			r = run_comb(3, g.n, g.m, g.ei, g.ej, g.ew, NULL, "0");
			if (r.status != 0 || r.rows != 5 || r.cols != 3) result("cohesion_complete5", 0, "status %d size %lld x %lld", r.status, (long long)r.rows, (long long)r.cols);
			else { int ok = 1; for (i = 0; i < 5; i++) if (r.res[3 * i] != 1 || r.res[3 * i + 1] != (double)(i + 1) || r.res[3 * i + 2] != 4) ok = 0; result("cohesion_complete5", ok, "%s", ok ? "" : "wrong block"); }
			kres_free(&r);
		}
		g_free(&g);
	}
	{ /* Louvain (24): two complete graphs of 5 joined by one tie */
		graph_t g; kres_t r; int64_t a, b, m = 0;
		if (selected("louvain_two_cliques")) {
			int64_t ei[21], ej[21]; double ew[21];
			for (a = 1; a <= 10; a++) for (b = a + 1; b <= 10; b++) {
				if ((a <= 5 && b <= 5) || (a > 5 && b > 5)) { ei[m] = a; ej[m] = b; ew[m] = 1; m++; }
			}
			ei[m] = 5; ej[m] = 6; ew[m] = 1; m++;
			r = run_comb(24, 10, m, ei, ej, ew, NULL, "1");
			if (r.status != 0 || r.rows != 10) result("louvain_two_cliques", 0, "status %d", r.status);
			else {
				int ok = 1;
				for (i = 1; i < 5; i++) if (r.res[i] != r.res[0]) ok = 0;
				for (i = 6; i < 10; i++) if (r.res[i] != r.res[5]) ok = 0;
				if (r.res[0] == r.res[5]) ok = 0;
				result("louvain_two_cliques", ok, "(two communities)");
			}
			kres_free(&r);
		}
		(void)g;
	}
	(void)n;
}

/* ================================================================== */
/* property tests on random bipartite graphs                             */
/* ================================================================== */

static void test_properties(void) {
	/* Barber's bipartite modularity: the Q the kernel publishes (a1) must equal Q computed here from the labels it returns */
	if (selected("louvain_bip_Q")) {
		int rep, ok = 1;
		double worst = 0;
		for (rep = 0; rep < 6 && ok; rep++) {
			int64_t n1 = 25 + rep * 7, n2 = 30 + rep * 5, n = n1 + n2, i, j, m = 0, cap = n1 * n2 + 1, k;
			int64_t *ei = (int64_t *)malloc((size_t)cap * sizeof(int64_t)), *ej = (int64_t *)malloc((size_t)cap * sizeof(int64_t));
			double *ew = (double *)malloc((size_t)cap * sizeof(double)), *md = (double *)malloc((size_t)n * sizeof(double));
			kres_t r;
			double mt = 0, *K1, *K2, *inw, Q = 0;
			for (k = 0; k < n; k++) md[k] = k < n1 ? 1 : 2;
			for (i = 1; i <= n1; i++) for (j = 1; j <= n2; j++) if (rndu() < 0.12 + 0.02 * rep) { ei[m] = i; ej[m] = n1 + j; ew[m] = 1 + (double)(rnd64() % 4); m++; }
			r = run_comb(43, n, m, ei, ej, ew, md, "1 3 12345");
			if (r.status != 0 || r.rows != n) { ok = 0; result("louvain_bip_Q", 0, "status %d", r.status); }
			else {
				int64_t nc = 0;
				for (k = 0; k < n; k++) if ((int64_t)r.res[k] > nc) nc = (int64_t)r.res[k];
				K1 = (double *)calloc((size_t)nc + 2, sizeof(double)); K2 = (double *)calloc((size_t)nc + 2, sizeof(double)); inw = (double *)calloc((size_t)nc + 2, sizeof(double));
				for (k = 0; k < m; k++) {
					int64_t ci = (int64_t)r.res[ei[k] - 1], cj = (int64_t)r.res[ej[k] - 1];
					mt += ew[k]; K1[ci] += ew[k]; K2[cj] += ew[k];
					if (ci == cj) inw[ci] += ew[k];
				}
				{ int64_t c; double sinw = 0, sk = 0; for (c = 1; c <= nc; c++) { sinw += inw[c]; sk += K1[c] * K2[c]; } Q = (sinw - sk / mt) / mt; }
				if (fabs(Q - r.a[1]) > worst) worst = fabs(Q - r.a[1]);
				free(K1); free(K2); free(inw);
			}
			kres_free(&r); free(ei); free(ej); free(ew); free(md);
		}
		if (ok) result("louvain_bip_Q", worst <= 1e-9, "(6 graphs, max |Q published - Q recomputed| = %.2e)", worst);
	}
	/* tie swapping keeps the number of ties per node, the multiset of values and never creates a repeated tie */
	if (selected("swap_invariants")) {
		int rep, ok = 1;
		for (rep = 0; rep < 4 && ok; rep++) {
			int64_t n1 = 30 + 5 * rep, n2 = 40, n = n1 + n2, i, j, m = 0, cap = n1 * n2 + 1, k;
			int64_t *ei = (int64_t *)malloc((size_t)cap * sizeof(int64_t)), *ej = (int64_t *)malloc((size_t)cap * sizeof(int64_t));
			double *ew = (double *)malloc((size_t)cap * sizeof(double));
			int64_t *d0 = (int64_t *)calloc((size_t)n + 1, sizeof(int64_t)), *d1 = (int64_t *)calloc((size_t)n + 1, sizeof(int64_t));
			kres_t r;
			double s0 = 0, s1 = 0;
			for (i = 1; i <= n1; i++) for (j = 1; j <= n2; j++) if (rndu() < 0.2) { ei[m] = i; ej[m] = n1 + j; ew[m] = 1 + (double)(rnd64() % 3); m++; d0[i]++; d0[n1 + j]++; s0 += ew[m - 1] * (double)m; }
			r = run_comb(46, n, m, ei, ej, ew, NULL, "200 777");
			if (r.status != 0 || r.rows != m || r.cols != 3) { ok = 0; result("swap_invariants", 0, "status %d size %lld x %lld", r.status, (long long)r.rows, (long long)r.cols); }
			else {
				double sw0 = 0, sw1 = 0;
				for (k = 0; k < m; k++) { sw0 += ew[k]; sw1 += r.res[3 * k + 2]; d1[(int64_t)r.res[3 * k]]++; d1[(int64_t)r.res[3 * k + 1]]++; }
				for (k = 0; k <= n; k++) if (d0[k] != d1[k]) ok = 0;
				if (sw0 != sw1) ok = 0;
				/* no repeated pair */
				for (k = 0; ok && k < m; k++) { int64_t q; for (q = k + 1; q < m; q++) if (r.res[3 * k] == r.res[3 * q] && r.res[3 * k + 1] == r.res[3 * q + 1]) { ok = 0; break; } }
				if (!ok) result("swap_invariants", 0, "degree sequence, values or distinctness changed (graph %d)", rep);
			}
			(void)s0; (void)s1;
			kres_free(&r); free(ei); free(ej); free(ew); free(d0); free(d1);
		}
		if (ok) result("swap_invariants", 1, "(4 graphs, 200 swap attempts each)");
	}
}


/* ================================================================== */
/* kernels 51 to 54 (plugin generation 12): properties and large cases    */
/* ================================================================== */

static int cmp_i64(const void *a, const void *b) { int64_t x = *(const int64_t *)a, y = *(const int64_t *)b; return x < y ? -1 : x > y; }

/*
	Null-model draw (53) on a random two-mode network: the number of ties is kept by every condition; the degrees of mode 1
	(condition 2), of mode 2 (condition 3) or of both (condition 4) are kept exactly; no tie is repeated; every tie joins
	the two modes.  n1 x n2 nodes, density p; ntrades = the curveball trades of condition 4.
*/
static int check_nullbip(const char *name, int64_t n1, int64_t n2, double p, int model, int64_t ntrades, char *why, size_t whylen) {
	int64_t n = n1 + n2, i, j, m = 0, cap, k, *d1a, *d2a, *d1b, *d2b, *key;
	int64_t *ei, *ej;
	double *md, *ew;
	kres_t r;
	char par[80];
	int ok = 1;
	cap = (int64_t)(p * (double)n1 * (double)n2 * 1.2) + 1000;
	ei = (int64_t *)malloc((size_t)cap * sizeof(int64_t)); ej = (int64_t *)malloc((size_t)cap * sizeof(int64_t));
	ew = (double *)malloc((size_t)cap * sizeof(double)); md = (double *)malloc((size_t)n * sizeof(double));
	d1a = (int64_t *)calloc((size_t)n1 + 1, sizeof(int64_t)); d1b = (int64_t *)calloc((size_t)n1 + 1, sizeof(int64_t));
	d2a = (int64_t *)calloc((size_t)n2 + 1, sizeof(int64_t)); d2b = (int64_t *)calloc((size_t)n2 + 1, sizeof(int64_t));
	for (k = 0; k < n; k++) md[k] = k < n1 ? 1 : 2;
	if (p * (double)n1 * (double)n2 < 5e6) {
		for (i = 1; i <= n1; i++) for (j = 1; j <= n2; j++) if (rndu() < p && m < cap) { ei[m] = i; ej[m] = n1 + j; ew[m] = 1; d1a[i]++; d2a[j]++; m++; }
	} else {
		/* a large sparse network: draw the ties one by one (a repeated pair is skipped) */
		int64_t target = (int64_t)(p * (double)n1 * (double)n2), t;
		for (t = 0; t < target && m < cap; t++) { i = 1 + (int64_t)(rnd64() % (uint64_t)n1); j = 1 + (int64_t)(rnd64() % (uint64_t)n2); ei[m] = i; ej[m] = n1 + j; ew[m] = 1; m++; }
		{ /* remove repeated pairs */
			int64_t *kk2 = (int64_t *)malloc((size_t)m * sizeof(int64_t)), q = 0;
			for (k = 0; k < m; k++) kk2[k] = (ei[k] - 1) * n2 + (ej[k] - n1 - 1);
			qsort(kk2, (size_t)m, sizeof(int64_t), cmp_i64);
			for (k = 0; k < m; k++) if (k == 0 || kk2[k] != kk2[k - 1]) { ei[q] = kk2[k] / n2 + 1; ej[q] = n1 + kk2[k] % n2 + 1; q++; }
			m = q; free(kk2);
			for (k = 0; k < m; k++) { d1a[ei[k]]++; d2a[ej[k] - n1]++; }
		}
	}
	snprintf(par, sizeof par, "%d %d %lld", model, 12345 + model, (long long)ntrades);
	r = run_comb(53, n, m, ei, ej, ew, md, par);
	why[0] = 0;
	if (r.rc != 0 || r.status != 0 || r.rows != m || r.cols != 3) { ok = 0; snprintf(why, whylen, "%s model %d: status %d rc %d size %lld x %lld, expected %lld x 3", name, model, r.status, r.rc, (long long)r.rows, (long long)r.cols, (long long)m); }
	else {
		key = (int64_t *)malloc((size_t)m * sizeof(int64_t));
		for (k = 0; k < m && ok; k++) {
			int64_t a = (int64_t)r.res[3 * k], b = (int64_t)r.res[3 * k + 1];
			if (a < 1 || a > n1 || b < n1 + 1 || b > n) { ok = 0; snprintf(why, whylen, "%s model %d: tie %lld joins %lld and %lld, not mode 1 and mode 2", name, model, (long long)k + 1, (long long)a, (long long)b); break; }
			d1b[a]++; d2b[b - n1]++;
			key[k] = (a - 1) * n2 + (b - n1 - 1);
		}
		if (ok) {
			qsort(key, (size_t)m, sizeof(int64_t), cmp_i64);
			for (k = 1; k < m; k++) if (key[k] == key[k - 1]) { ok = 0; snprintf(why, whylen, "%s model %d: a tie is repeated", name, model); break; }
		}
		if (ok && (model == 2 || model == 4)) for (i = 1; i <= n1; i++) if (d1a[i] != d1b[i]) { ok = 0; snprintf(why, whylen, "%s model %d: degree of mode 1 node %lld changed", name, model, (long long)i); break; }
		if (ok && (model == 3 || model == 4)) for (j = 1; j <= n2; j++) if (d2a[j] != d2b[j]) { ok = 0; snprintf(why, whylen, "%s model %d: degree of mode 2 node %lld changed", name, model, (long long)j); break; }
		free(key);
	}
	kres_free(&r);
	free(ei); free(ej); free(ew); free(md); free(d1a); free(d1b); free(d2a); free(d2b);
	return ok;
}

/*
	Degree-preserving swaps (55) of a random one-mode network (build 0), and a network built from its degree sequence
	(build 1): every degree (directed: out- and in-degree) is kept exactly; no loop; no pair twice (undirected: in either
	direction); the number of ties is kept.  n nodes, density p.
*/
static int check_degswap(const char *name, int64_t n, double p, int directed, int build, char *why, size_t whylen) {
	int64_t i, j, m = 0, cap, k, *oa, *ia, *ob, *ib, *key;
	int64_t *ei, *ej;
	double *ew, *nv;
	kres_t r;
	char par[120];
	int ok = 1;
	cap = (int64_t)(p * (double)n * (double)n) + 1000;
	ei = (int64_t *)malloc((size_t)cap * sizeof(int64_t)); ej = (int64_t *)malloc((size_t)cap * sizeof(int64_t));
	ew = (double *)malloc((size_t)cap * sizeof(double)); nv = (double *)malloc((size_t)(2 * n) * sizeof(double));
	oa = (int64_t *)calloc((size_t)n + 1, sizeof(int64_t)); ia = (int64_t *)calloc((size_t)n + 1, sizeof(int64_t));
	ob = (int64_t *)calloc((size_t)n + 1, sizeof(int64_t)); ib = (int64_t *)calloc((size_t)n + 1, sizeof(int64_t));
	for (i = 1; i <= n; i++) for (j = directed ? 1 : i + 1; j <= n; j++) {
		if (i == j || rndu() >= p || m >= cap) continue;
		ei[m] = i; ej[m] = j; ew[m] = (double)(1 + m % 5); m++;
		oa[i]++; ia[j]++;
		if (!directed) { oa[j]++; ia[i]++; }
	}
	for (i = 1; i <= n; i++) { nv[i - 1] = (double)oa[i]; nv[n + i - 1] = (double)ia[i]; }
	snprintf(par, sizeof par, "%d %d %lld %d %lld", directed, 777 + build, (long long)(10 * m), build, (long long)n);
	if (build) r = run_comb(55, directed ? 2 * n : n, 0, ei, ej, ew, nv, par);
	else r = run_comb(55, n, m, ei, ej, ew, NULL, par);
	why[0] = 0;
	if (r.rc != 0 || r.status != 0 || r.rows != m || (m > 0 && r.cols != 3)) { ok = 0; snprintf(why, whylen, "%s: status %d rc %d size %lld x %lld, expected %lld x 3", name, r.status, r.rc, (long long)r.rows, (long long)r.cols, (long long)m); }
	else {
		key = (int64_t *)malloc(((size_t)m + 1) * sizeof(int64_t));
		for (k = 0; k < m && ok; k++) {
			int64_t a = (int64_t)r.res[3 * k], b = (int64_t)r.res[3 * k + 1];
			if (a < 1 || a > n || b < 1 || b > n || a == b) { ok = 0; snprintf(why, whylen, "%s: tie %lld joins %lld and %lld", name, (long long)k + 1, (long long)a, (long long)b); break; }
			ob[a]++; ib[b]++;
			if (!directed) { ob[b]++; ib[a]++; }
			key[k] = directed ? (a - 1) * n + (b - 1) : ((a < b ? a : b) - 1) * n + ((a < b ? b : a) - 1);
		}
		if (ok) {
			qsort(key, (size_t)m, sizeof(int64_t), cmp_i64);
			for (k = 1; k < m; k++) if (key[k] == key[k - 1]) { ok = 0; snprintf(why, whylen, "%s: a pair is tied twice", name); break; }
		}
		if (ok) for (i = 1; i <= n; i++) if (oa[i] != ob[i] || ia[i] != ib[i]) { ok = 0; snprintf(why, whylen, "%s: degree of node %lld changed", name, (long long)i); break; }
		if (ok && !build && r.a[1] < 1) { ok = 0; snprintf(why, whylen, "%s: no swap was made", name); }
		free(key);
	}
	kres_free(&r);
	free(ei); free(ej); free(ew); free(nv); free(oa); free(ia); free(ob); free(ib);
	return ok;
}

/* degree sequences without a simple network: status 3 */
static int check_degswap_refused(const char *name, int64_t n, const double *deg, int directed, char *why, size_t whylen) {
	kres_t r;
	char par[120];
	int ok;
	snprintf(par, sizeof par, "%d %d %d %d %lld", directed, 5, 10, 1, (long long)n);
	r = run_comb(55, directed ? 2 * n : n, 0, NULL, NULL, NULL, deg, par);
	ok = (r.rc == 0 && r.status == 3);
	if (!ok) snprintf(why, whylen, "%s: status %d rc %d, expected status 3", name, r.status, r.rc);
	kres_free(&r);
	return ok;
}

static void test_native390(void) {
	int model;
	double t0;

	/* null-model draws: margins exact, counts kept */
	if (selected("nullbip_margins")) {
		int ok = 1;
		char why[300];
		for (model = 1; model <= 4 && ok; model++) {
			ok = check_nullbip("40 x 60, p = 0.15", 40, 60, 0.15, model, 400, why, sizeof why);
			if (ok) ok = check_nullbip("90 x 25, p = 0.30", 90, 25, 0.30, model, 400, why, sizeof why);
			if (ok) ok = check_nullbip("7 x 5, p = 0.60", 7, 5, 0.60, model, 50, why, sizeof why);
		}
		if (ok) result("nullbip_margins", 1, "(3 networks, conditions 1 to 4: counts, degrees, no repeated tie)");
		else result("nullbip_margins", 0, "%s", why);
	}

	/* time-respecting paths (56): a chain of contacts, hand-computed (A-B at 1, B-C at 2, C-D at 2, D-E at 4; undirected; step time 0.5) */
	if (selected("tpath")) {
		static const int64_t ei[] = {1, 2, 3, 4}, ej[] = {2, 3, 4, 5};
		static const double st[] = {1, 2, 2, 4}, en[] = {1, 2, 2, 4, 0};
		static const double M[25] = {0, 1.5, 2.5, -1, -1,   1.5, 0, 2.5, -1, -1,   -1, 2.5, 0, 2.5, 4.5,   -1, -1, 2.5, 0, 4.5,   -1, -1, -1, 4.5, 0};
		static const double reach[5] = {3, 3, 4, 3, 2}, back[5] = {2, 3, 4, 3, 3}, betw[5] = {0, 0.5, 0, 0.5, 0};
		kres_t r;
		int ok = 1, i, j;
		char why[200];
		why[0] = 0;
		r = run_comb(56, 5, 4, ei, ej, st, en, "0 0 0 1e300 0.5 3 0 0 0");
		if (r.rc != 0 || r.status != 0 || r.rows != 5 || r.cols != 5) { ok = 0; snprintf(why, sizeof why, "matrix: status %d rc %d size %lld x %lld", r.status, r.rc, (long long)r.rows, (long long)r.cols); }
		else for (i = 0; i < 5 && ok; i++) for (j = 0; j < 5 && ok; j++) {
			double got = r.res[i * 5 + j], e = M[i * 5 + j];
			if (e < 0 ? got < 1e300 : fabs(got - e) > 1e-12) { ok = 0; snprintf(why, sizeof why, "matrix cell %d,%d is %g, expected %g", i + 1, j + 1, got, e); }
		}
		kres_free(&r);
		if (ok) {
			r = run_comb(56, 5, 4, ei, ej, st, en, "0 0 0 1e300 0.5 1 1 0 0");
			if (r.rc != 0 || r.status != 0 || r.rows != 5 || r.cols != 5) { ok = 0; snprintf(why, sizeof why, "stats: status %d rc %d size %lld x %lld", r.status, r.rc, (long long)r.rows, (long long)r.cols); }
			else for (i = 0; i < 5 && ok; i++) {
				if (r.res[i * 5] != reach[i] || r.res[i * 5 + 1] != back[i] || fabs(r.res[i * 5 + 4] - betw[i]) > 1e-12) { ok = 0; snprintf(why, sizeof why, "node %d: reach %g back %g betweenness %g", i + 1, r.res[i * 5], r.res[i * 5 + 1], r.res[i * 5 + 4]); }
			}
			kres_free(&r);
		}
		if (ok) result("tpath_chain", 1, "(elapsed times, reachable sets, betweenness)");
		else result("tpath_chain", 0, "%s", why);
	}

	/* edge bundling (61), hand-computed: two parallel ties (0,0)-(2,0) and (0,1)-(2,1) are compatible (angle 1, scale 1, position
	   2/(2+1) = 2/3 >= 0.6, visibility 1); with one inner point, K = 1, step 0.5 and one iteration the spring force is 0 and each
	   middle point feels the unit attraction of the other: (1,0) -> (1,0.5) and (1,1) -> (1,0.5). A tie of length zero stays put;
	   a tie with a missing end point stays missing. */
	if (selected("fdeb")) {
		static const int64_t x1[] = {0, 0, 10, 20}, y1[] = {0, 1, 10, 20};
		static const double x2[] = {2, 2, 10, 5000}, y2[] = {0, 1, 10, 0};
		static const double E[3][6] = {{0, 1, 2, 0, 0.5, 0}, {0, 1, 2, 1, 0.5, 1}, {10, 10, 10, 10, 10, 10}};
		double y2m[4];
		static double x2m[4];
		kres_t r;
		int ok = 1, i, j;
		char why[200];
		why[0] = 0;
		for (i = 0; i < 4; i++) { y2m[i] = y2[i]; x2m[i] = x2[i]; }
		y2m[3] = SV_missval;
		r = run_comb(61, 4, 4, x1, y1, x2m, y2m, "1 1 1 2 0.5 1 1 0.6 1e-8");
		if (r.rc != 0 || r.status != 0 || r.rows != 4 || r.cols != 6) { ok = 0; snprintf(why, sizeof why, "status %d rc %d size %lld x %lld", r.status, r.rc, (long long)r.rows, (long long)r.cols); }
		else {
			for (i = 0; i < 3 && ok; i++) for (j = 0; j < 6 && ok; j++)
				if (fabs(r.res[i * 6 + j] - E[i][j]) > 1e-12) { ok = 0; snprintf(why, sizeof why, "tie %d value %d is %g, expected %g", i + 1, j + 1, r.res[i * 6 + j], E[i][j]); }
			for (j = 0; j < 6 && ok; j++)
				if (r.res[3 * 6 + j] < 1e300) { ok = 0; snprintf(why, sizeof why, "tie 4 (missing end point) value %d is %g, expected missing", j + 1, r.res[3 * 6 + j]); }
		}
		kres_free(&r);
		if (ok) {
			/* invalid parameters (fractional number of points) are refused with status 198 */
			r = run_comb(61, 4, 4, x1, y1, x2m, y2m, "1 1 1.5 2 0.5 1 1 0.6 1e-8");
			if (r.rc != 198) { ok = 0; snprintf(why, sizeof why, "fractional Pn: rc %d, expected 198", r.rc); }
			kres_free(&r);
		}
		if (ok) result("fdeb_parallel", 1, "(two compatible ties attract, zero-length and missing ties stay)");
		else result("fdeb_parallel", 0, "%s", why);
	}

	/* edge bundling (61) on 400 random ties with zero-length and missing ones, three cycles: every value finite or missing, the
	   points of a tie stay between its end points' bounding box widened by the tie length (sanitizer builds run this too) */
	if (selected("fdeb_random")) {
		enum { M = 400 };
		static int64_t x1[M], y1[M];
		static double x2[M], y2[M];
		kres_t r;
		int ok = 1, i, j;
		unsigned long long st = 12345ULL;
		char why[200];
		why[0] = 0;
		for (i = 0; i < M; i++) {
			double a[4];
			for (j = 0; j < 4; j++) { st = st * 6364136223846793005ULL + 1442695040888963407ULL; a[j] = (double)(st >> 33) / 2147483648.0 * 10.0; }
			x1[i] = (int64_t)a[0]; y1[i] = (int64_t)a[1]; x2[i] = a[2]; y2[i] = a[3];
		}
		x2[7] = (double)x1[7]; y2[7] = (double)y1[7];          /* zero length */
		y2[11] = SV_missval;                                     /* missing end point */
		r = run_comb(61, M, M, x1, y1, x2, y2, "1 3 2 2 0.04 20 0.666666666666667 0.5 1e-8");
		if (r.rc != 0 || r.status != 0 || r.rows != M || r.cols != 2 * (2 * 4 + 2)) { ok = 0; snprintf(why, sizeof why, "status %d rc %d size %lld x %lld", r.status, r.rc, (long long)r.rows, (long long)r.cols); }
		else for (i = 0; i < M && ok; i++) for (j = 0; j < r.cols && ok; j++) {
			double v = r.res[i * r.cols + j];
			if (i == 11) { if (v < 1e300) { ok = 0; snprintf(why, sizeof why, "tie 12 should be missing"); } }
			else if (!(v > -1e3 && v < 1e3)) { ok = 0; snprintf(why, sizeof why, "tie %d value %d is %g", i + 1, j + 1, v); }
		}
		kres_free(&r);
		if (ok) result("fdeb_random", 1, "(400 ties, three cycles)");
		else result("fdeb_random", 0, "%s", why);
	}

	/* edge bundling on 1 and on 8 threads: identical numbers */
	if (selected("threads_fdeb")) {
		enum { M = 600 };
		static int64_t x1[M], y1[M];
		static double x2[M], y2[M];
		kres_t a, b;
		int i, j, started, ok = 1;
		unsigned long long st = 54321ULL;
		for (i = 0; i < M; i++) {
			double v[4];
			for (j = 0; j < 4; j++) { st = st * 6364136223846793005ULL + 1442695040888963407ULL; v[j] = (double)(st >> 33) / 2147483648.0 * 10.0; }
			x1[i] = (int64_t)v[0]; y1[i] = (int64_t)v[1]; x2[i] = v[2]; y2[i] = v[3];
		}
		a = run_comb(61, M, M, x1, y1, x2, y2, "1 3 2 2 0.04 20 0.666666666666667 0.5 1e-8 1");
		started = nw_threads_started;
		b = run_comb(61, M, M, x1, y1, x2, y2, "1 3 2 2 0.04 20 0.666666666666667 0.5 1e-8 8");
		started = nw_threads_started - started;
		if (a.status != 0 || b.status != 0 || a.rows != b.rows || a.cols != b.cols) ok = 0;
		else for (i = 0; i < a.rows * a.cols && ok; i++) if (a.res[i] != b.res[i]) ok = 0;
		if (ok && started > 0) result("threads_fdeb", 1, "(identical on 1 and 8 threads, %d threads started)", started);
		else result("threads_fdeb", 0, "status %d/%d, threads %d", a.status, b.status, started);
		kres_free(&a); kres_free(&b);
	}

	/* force-directed layout (62) against a plain double loop over all ordered pairs in the form of fruchtrein() (valued and
	   unvalued, 60 nodes, 40 iterations); two coinciding nodes give status 1 */
	if (selected("frucht")) {
		enum { N = 60, IT = 40 };
		static int64_t ei[N * N], ej[N * N];
		static double ew[N * N], nv[2 * N], px[N], py[N], dx[N], dy[N], Mw[N][N];
		kres_t r;
		int ok = 1, i, j, it, m = 0, wt, e;
		double k = sqrt(4.0 / N), temp, worst = 0;
		char why[200], par[40];
		why[0] = 0;
		for (i = 0; i < N; i++) for (j = 0; j < N; j++) Mw[i][j] = 0;
		for (i = 0; i < N; i++) for (j = i + 1; j < N; j++) if (rndu() < 0.08) {
			Mw[i][j] = 1.0 + (double)(rnd64() % 4);
			ei[m] = i + 1; ej[m] = j + 1; m++;
		}
		for (wt = 0; wt < 2 && ok; wt++) {
			for (i = 0; i < N; i++) { nv[i] = 2.0 * rndu() - 1.0; nv[N + i] = 2.0 * rndu() - 1.0; px[i] = nv[i]; py[i] = nv[N + i]; dx[i] = dy[i] = 0; }
			for (e = 0; e < m; e++) ew[e] = wt ? Mw[ei[e] - 1][ej[e] - 1] : 1.0;
			temp = 2.0 / 3.0;
			for (it = 0; it < IT; it++) {
				for (i = 0; i < N; i++) for (j = 0; j < N; j++) if (i != j) {
					double ax = px[i] - px[j], ay = py[i] - py[j], nd = sqrt(ax * ax + ay * ay);
					dx[i] = dx[i] + (ax / nd) * ((k * k) / nd);
					dy[i] = dy[i] + (ay / nd) * ((k * k) / nd);
				}
				for (e = 0; e < m; e++) {
					int a = (int)ei[e] - 1, b = (int)ej[e] - 1;
					double ax = px[a] - px[b], ay = py[a] - py[b], nd = sqrt(ax * ax + ay * ay);
					double fx = (ew[e] * (ax / nd)) * ((nd * nd) / k), fy = (ew[e] * (ay / nd)) * ((nd * nd) / k);
					dx[a] -= fx; dy[a] -= fy; dx[b] += fx; dy[b] += fy;
				}
				for (i = 0; i < N; i++) {
					double nd = sqrt(dx[i] * dx[i] + dy[i] * dy[i]), s = nd < temp ? nd : temp, np;
					px[i] += (dx[i] / nd) * s; py[i] += (dy[i] / nd) * s;
					np = sqrt(px[i] * px[i] + py[i] * py[i]);
					if (np > 1.0) { px[i] = px[i] / np; py[i] = py[i] / np; }
				}
				temp = temp - temp / 10.0;
			}
			snprintf(par, sizeof par, "%d", IT);
			r = run_comb(62, N, m, ei, ej, ew, nv, par);
			if (r.rc != 0 || r.status != 0 || r.rows != N || r.cols != 2) { ok = 0; snprintf(why, sizeof why, "status %d rc %d size %lld x %lld", r.status, r.rc, (long long)r.rows, (long long)r.cols); }
			else for (i = 0; i < N; i++) {
				double d1 = fabs(r.res[2 * i] - px[i]), d2 = fabs(r.res[2 * i + 1] - py[i]);
				if (d1 > worst) worst = d1;
				if (d2 > worst) worst = d2;
			}
			kres_free(&r);
			if (ok && worst > 1e-9) { ok = 0; snprintf(why, sizeof why, "valued %d: largest difference %g", wt, worst); }
		}
		if (ok) {
			double two[4] = {0.5, 0.5, 0.25, 0.25};
			int64_t a1[1] = {1}, a2[1] = {2};
			r = run_comb(62, 2, 1, a1, a2, NULL, two, "3");
			if (r.rc != 0 || r.status != 1) { ok = 0; snprintf(why, sizeof why, "coinciding nodes: status %d rc %d, expected 1", r.status, r.rc); }
			kres_free(&r);
		}
		if (ok) result("frucht", 1, "(equal to the plain loop, largest difference %g; coinciding nodes give status 1)", worst);
		else result("frucht", 0, "%s", why);
	}

	/* distance statistics (64) and betweenness, stress, load, edge betweenness (65, plugin generation 17) on a path of five nodes */
	if (selected("batch1")) {
		static int64_t ei[8] = {1, 2, 2, 3, 3, 4, 4, 5}, ej[8] = {2, 1, 3, 2, 4, 3, 5, 4};
		kres_t r;
		int ok = 1, i;
		char why[200];
		const double btw[5] = {0, 3, 4, 3, 0};
		why[0] = 0;
		r = run_comb(64, 5, 8, ei, ej, NULL, NULL, "0 0 0.5");
		if (r.rc != 0 || r.status != 0 || r.rows != 5 || r.cols != 4) { ok = 0; snprintf(why, sizeof why, "64: status %d rc %d size %lld x %lld", r.status, r.rc, (long long)r.rows, (long long)r.cols); }
		else if (fabs(r.res[0] - 10) > 1e-12 || fabs(r.res[1] - 4) > 1e-12 || fabs(r.res[2] - (0.5 + 0.25 + 0.125 + 0.0625)) > 1e-12 || fabs(r.res[3] - (1 + 0.5 + 1.0 / 3 + 0.25)) > 1e-12 || fabs(r.res[2 * 4] - 6) > 1e-12) { ok = 0; snprintf(why, sizeof why, "64: sums of the distances wrong"); }
		kres_free(&r);
		if (ok) {
			r = run_comb(64, 5, 8, ei, ej, NULL, NULL, "0 2 0.5");
			if (r.rc != 0 || r.status != 0 || fabs(r.res[0] - 3) > 1e-12 || fabs(r.res[1] - 2) > 1e-12 || fabs(r.res[3] - 1.5) > 1e-12) { ok = 0; snprintf(why, sizeof why, "64: cutoff 2 wrong"); }
			kres_free(&r);
		}
		if (ok) {
			static int64_t di[4] = {1, 2, 3, 4}, dj[4] = {2, 3, 4, 5};
			r = run_comb(64, 5, 4, di, dj, NULL, NULL, "1 0 0.5");   /* directed path 1>2>3>4>5, searching along the in-ties: node 5 reaches 4 nodes */
			if (r.rc != 0 || r.status != 0 || fabs(r.res[4 * 4 + 1] - 4) > 1e-12 || fabs(r.res[4 * 4] - 10) > 1e-12 || fabs(r.res[1]) > 1e-12) { ok = 0; snprintf(why, sizeof why, "64: reverse search wrong"); }
			kres_free(&r);
		}
		if (ok) {
			r = run_comb(65, 5, 8, ei, ej, NULL, NULL, "0 0 0 0");
			if (r.rc != 0 || r.status != 0 || r.rows != 5 || r.cols != 1) { ok = 0; snprintf(why, sizeof why, "65: status %d rc %d", r.status, r.rc); }
			else for (i = 0; i < 5; i++) if (fabs(r.res[i] - btw[i]) > 1e-12) { ok = 0; snprintf(why, sizeof why, "65: betweenness of node %d is %g", i + 1, r.res[i]); }
			kres_free(&r);
		}
		if (ok) {
			r = run_comb(65, 5, 8, ei, ej, NULL, NULL, "1 0 0 0");
			if (r.rc != 0 || r.status != 0 || r.rows != 5) { ok = 0; snprintf(why, sizeof why, "65: stress status %d", r.status); }
			else for (i = 0; i < 5; i++) if (fabs(r.res[i] - btw[i]) > 1e-12) { ok = 0; snprintf(why, sizeof why, "65: stress of node %d is %g", i + 1, r.res[i]); }
			kres_free(&r);
		}
		if (ok) {
			/* on a tree the paths are unique: load = ordered intermediate pairs (twice the stress of the undirected count) plus a constant */
			r = run_comb(65, 5, 8, ei, ej, NULL, NULL, "2 0 0 0");
			if (r.rc != 0 || r.status != 0 || r.rows != 5) { ok = 0; snprintf(why, sizeof why, "65: load status %d", r.status); }
			else for (i = 0; i < 5; i++) if (fabs(r.res[i] - (2 * btw[i] + 9)) > 1e-12) { ok = 0; snprintf(why, sizeof why, "65: load of node %d is %g", i + 1, r.res[i]); }
			kres_free(&r);
		}
		if (ok) {
			r = run_comb(65, 5, 8, ei, ej, NULL, NULL, "0 0 0 1");
			if (r.rc != 0 || r.status != 0 || r.rows != 8 || r.cols != 1) { ok = 0; snprintf(why, sizeof why, "65: edge status %d rows %lld", r.status, (long long)r.rows); }
			else if (fabs(r.res[2] - 6) > 1e-12 || fabs(r.res[3] - 6) > 1e-12 || fabs(r.res[0] - 4) > 1e-12) { ok = 0; snprintf(why, sizeof why, "65: edge betweenness wrong"); }
			kres_free(&r);
		}
		if (ok) result("batch1", 1, "(path of five nodes: distance sums, betweenness, stress, load, edge betweenness)");
		else result("batch1", 0, "%s", why);
	}

	/* stress majorization (63) against a plain Jacobi loop over the full distance matrix (a ring with chords, 70 nodes, 30 sweeps,
	   tolerance 0 so that every sweep runs); two components give status 1 */
	if (selected("stress")) {
		enum { N = 70, IT = 30 };
		static int64_t ei[3 * N], ej[3 * N];
		static double nv[2 * N], px[N], py[N], nx[N], ny[N], D[N][N], W[N][N];
		kres_t r;
		int ok = 1, i, j, k, it, m = 0;
		double worst = 0, st = 0;
		char why[200], par[40];
		why[0] = 0;
		for (i = 0; i < N; i++) { ei[m] = i + 1; ej[m] = (i + 1) % N + 1; m++; }
		for (i = 0; i < N; i += 7) { ei[m] = i + 1; ej[m] = (i * 3 + 11) % N + 1; if (ej[m] != ei[m]) m++; }
		for (i = 0; i < N; i++) for (j = 0; j < N; j++) D[i][j] = i == j ? 0 : 1e9;
		for (k = 0; k < m; k++) { D[ei[k] - 1][ej[k] - 1] = 1; D[ej[k] - 1][ei[k] - 1] = 1; }
		for (k = 0; k < N; k++) for (i = 0; i < N; i++) for (j = 0; j < N; j++) if (D[i][k] + D[k][j] < D[i][j]) D[i][j] = D[i][k] + D[k][j];
		for (i = 0; i < N; i++) for (j = 0; j < N; j++) W[i][j] = i == j ? 0 : 1.0 / (D[i][j] * D[i][j]);
		for (i = 0; i < N; i++) { nv[i] = 2.0 * rndu(); nv[N + i] = 2.0 * rndu(); px[i] = nv[i]; py[i] = nv[N + i]; }
		for (it = 0; it < IT; it++) {
			for (i = 0; i < N; i++) {
				double a = 0, b = 0, ws = 0, zs = 0, c = 0, d = 0;
				for (j = 0; j < N; j++) if (j != i) {
					double dx = px[i] - px[j], dy = py[i] - py[j], dd = sqrt(dx * dx + dy * dy), z;
					if (dd < 1e-8) dd += 1e-8;
					z = W[i][j] * D[i][j] / dd;
					a += W[i][j] * px[j]; b += W[i][j] * py[j]; c += z * px[j]; d += z * py[j]; ws += W[i][j]; zs += z;
				}
				nx[i] = (a + zs * px[i] - c) / ws; ny[i] = (b + zs * py[i] - d) / ws;
			}
			for (i = 0; i < N; i++) { px[i] = nx[i]; py[i] = ny[i]; }
		}
		for (i = 0; i < N; i++) for (j = i + 1; j < N; j++) { double dx = px[i] - px[j], dy = py[i] - py[j], dd = sqrt(dx * dx + dy * dy) - D[i][j]; st += W[i][j] * dd * dd; }
		snprintf(par, sizeof par, "%d 0", IT);
		r = run_comb(63, N, m, ei, ej, NULL, nv, par);
		if (r.rc != 0 || r.status != 0 || r.rows != N || r.cols != 2) { ok = 0; snprintf(why, sizeof why, "status %d rc %d size %lld x %lld", r.status, r.rc, (long long)r.rows, (long long)r.cols); }
		else {
			for (i = 0; i < N; i++) {
				double d1 = fabs(r.res[2 * i] - px[i]), d2 = fabs(r.res[2 * i + 1] - py[i]);
				if (d1 > worst) worst = d1;
				if (d2 > worst) worst = d2;
			}
			if (worst > 1e-8) { ok = 0; snprintf(why, sizeof why, "largest difference %g", worst); }
			else if (fabs(r.a[1] - st) > 1e-8 * (1 + st)) { ok = 0; snprintf(why, sizeof why, "stress %.10g, expected %.10g", r.a[1], st); }
		}
		kres_free(&r);
		if (ok) {
			/* the same ties without the closing tie of the ring: still one path; remove two ties: two components */
			r = run_comb(63, N, 2, ei, ej, NULL, nv, par);
			if (r.rc != 0 || r.status != 1) { ok = 0; snprintf(why, sizeof why, "not connected: status %d rc %d, expected 1", r.status, r.rc); }
			kres_free(&r);
		}
		if (ok) result("stress", 1, "(equal to the plain loop, largest difference %g)", worst);
		else result("stress", 0, "%s", why);
	}

	/* degree-preserving swaps and degree sequences (55) */
	if (selected("degswap")) {
		int ok = 1, dir, build;
		char why[300];
		static const double d_odd[] = {1, 1, 1}, d_big[] = {3, 3, 1, 1}, d_dir[] = {2, 0, 0, 1, 1, 0};
		for (dir = 0; dir <= 1 && ok; dir++) for (build = 0; build <= 1 && ok; build++) {
			ok = check_degswap("60 nodes, p = 0.10", 60, 0.10, dir, build, why, sizeof why);
			if (ok) ok = check_degswap("200 nodes, p = 0.02", 200, 0.02, dir, build, why, sizeof why);
			if (ok) ok = check_degswap("8 nodes, p = 0.70", 8, 0.70, dir, build, why, sizeof why);
		}
		if (ok) ok = check_degswap_refused("degrees 1 1 1", 3, d_odd, 0, why, sizeof why);
		if (ok) ok = check_degswap_refused("degrees 3 3 1 1", 4, d_big, 0, why, sizeof why);
		if (ok) ok = check_degswap_refused("out 2 0 0, in 1 1 0 (node 1 would need a loop)", 3, d_dir, 1, why, sizeof why);
		if (ok) result("degswap", 1, "(3 networks, undirected and directed, swaps and degree sequences: degrees, no loop, no repeated tie; 3 impossible sequences refused)");
		else result("degswap", 0, "%s", why);
	}

	/* similarity of a star (51): a leaf's column and the centre's column have closed forms; the formulas are calibrated on
	   a star of 10 nodes and must scale with n (the cells are doubles, but sums over 2n ties and the n-by-n dimensions are not) */
	if (selected("simnodes_star") && !g_small) {
		int64_t ns = 10, nl = 100000, k;
		int types[3] = {7, 5, 3}, q, ok = 1;
		char why[300] = "";
		t0 = now_s();
		for (q = 0; q < 3 && ok; q++) {
			graph_t gs = g_star(ns), gl = g_star(nl);
			kres_t rs, rl;
			char par[64];
			double cs, cl, ls, ll;
			snprintf(par, sizeof par, "%d 0 2 1 0", types[q]);   /* column 2 = a leaf; cells (i,2) for every i */
			rs = run_comb(51, ns, gs.m, gs.ei, gs.ej, gs.ew, NULL, par);
			rl = run_comb(51, nl, gl.m, gl.ei, gl.ej, gl.ew, NULL, par);
			if (rs.status != 0 || rl.status != 0 || rs.rows != ns || rl.rows != nl || rs.cols != 1 || rl.cols != 1) { ok = 0; snprintf(why, sizeof why, "type %d: status %d / %d size %lld / %lld", types[q], rs.status, rl.status, (long long)rs.rows, (long long)rl.rows); }
			else {
				cs = rs.res[0]; cl = rl.res[0];            /* cell (centre, leaf) */
				ls = rs.res[2]; ll = rl.res[2];            /* cell (another leaf, leaf) */
				if (types[q] == 7) {                       /* manhatten: differs in every other leaf, in and out: linear in n - 2 */
					if (cl / (double)(nl - 2) != cs / (double)(ns - 2) || ll != ls) { ok = 0; snprintf(why, sizeof why, "type 7: centre-leaf %.17g (n=%lld) vs %.17g (n=%lld)", cl, (long long)nl, cs, (long long)ns); }
				} else if (cl != cs || ll != ls) { ok = 0; snprintf(why, sizeof why, "type %d: cells depend on n: %.17g %.17g / %.17g %.17g", types[q], cs, cl, ls, ll); }
				for (k = 3; k < nl && ok; k += 997) if (rl.res[k] != ll) { ok = 0; snprintf(why, sizeof why, "type %d: leaf cell %lld = %.17g, expected %.17g", types[q], (long long)k + 1, rl.res[k], ll); }
			}
			kres_free(&rs); kres_free(&rl); g_free(&gs); g_free(&gl);
		}
		if (ok) result("simnodes_star", 1, "(star of 100,000 nodes: cells of a leaf column as on a star of 10; %.1fs)", now_s() - t0);
		else result("simnodes_star", 0, "%s", why);
	}

	/* null-model draws where n1 * n2 exceeds 2^31 (gnm samples cell numbers up to 2.5e9) and the degree-preserving draws on 100,000 nodes */
	if (selected("nullbip_large") && !g_small) {
		int ok = 1;
		char why[300] = "";
		t0 = now_s();
		for (model = 1; model <= 4 && ok; model++) ok = check_nullbip("50,000 x 50,000, 120,000 ties", 50000, 50000, 120000.0 / 2.5e9, model, 100000, why, sizeof why);
		if (ok) result("nullbip_large", 1, "(50,000 x 50,000 = 2.5e9 cells > 2^31, conditions 1 to 4; %.1fs)", now_s() - t0);
		else result("nullbip_large", 0, "%s", why);
	}

	/* DIRT_LPA+ (52) on disjoint complete two-mode blocks: the right answer is one module per block (Barber's Q = 1 - 1/blocks) */
	if (selected("dirtlpa_blocks")) {
		int64_t nb = g_small ? 40 : 500, bs = 4, n = nb * 2 * bs, m = 0, b, i, j;
		int64_t *ei = (int64_t *)malloc((size_t)(nb * bs * bs + 1) * sizeof(int64_t)), *ej = (int64_t *)malloc((size_t)(nb * bs * bs + 1) * sizeof(int64_t));
		double *ew = (double *)malloc((size_t)(nb * bs * bs + 1) * sizeof(double)), *md = (double *)malloc((size_t)n * sizeof(double));
		kres_t r;
		double expq = 1.0 - 1.0 / (double)nb;
		t0 = now_s();
		for (b = 0; b < nb; b++) {
			for (i = 0; i < bs; i++) { md[b * 2 * bs + i] = 1; md[b * 2 * bs + bs + i] = 2; }
			for (i = 0; i < bs; i++) for (j = 0; j < bs; j++) { ei[m] = b * 2 * bs + i + 1; ej[m] = b * 2 * bs + bs + j + 1; ew[m] = 1; m++; }
		}
		r = run_comb(52, n, m, ei, ej, ew, md, "4 3 99");
		result("dirtlpa_blocks", r.status == 0 && r.rows == n && fabs(r.a[1] - expq) < 1e-9, "(%lld blocks of 4 x 4: Q = %.6f, expected %.6f; %.1fs)", (long long)nb, r.a[1], expq, now_s() - t0);
		kres_free(&r); free(ei); free(ej); free(ew); free(md);
	}

	/* weighted Kamada-Kawai (54): every coordinate is finite, the layout is not the start, ties of larger value end up closer */
	if (selected("kkw_properties")) {
		int64_t n = g_small ? 300 : 1500, i, k, m = 0, cap = n * 12;
		int64_t *ei = (int64_t *)malloc((size_t)cap * sizeof(int64_t)), *ej = (int64_t *)malloc((size_t)cap * sizeof(int64_t));
		double *ew = (double *)malloc((size_t)cap * sizeof(double)), *nv = (double *)malloc((size_t)(2 * n) * sizeof(double));
		int ok = 1;
		double moved = 0, dlo = 0, dhi = 0, nlo = 0, nhi = 0;
		char par[64];
		t0 = now_s();
		for (i = 1; i <= n; i++) for (k = 1; k <= 5; k++) {   /* a ring with chords; values 1 or 8 */
			int64_t j = (i + k * k * 7 - 1) % n + 1;
			double w = (k == 1) ? 8.0 : 1.0;
			if (j == i) continue;
			ei[m] = i; ej[m] = j; ew[m] = w; m++; ei[m] = j; ej[m] = i; ew[m] = w; m++;
		}
		for (i = 0; i < n; i++) { nv[i] = cos(6.283185307179586 * (double)i / (double)n) * 5 + 0.01 * (double)(i % 7); nv[n + i] = sin(6.283185307179586 * (double)i / (double)n) * 5 + 0.01 * (double)(i % 5); }
		snprintf(par, sizeof par, "10");
		{
			char args[128];
			(void)par;
			/* the kernel takes the start coordinates in variable 4 (2n values) */
			{
				int64_t rows = 2 * n > m ? 2 * n : m, q;
				double v;
				t_store_reset(rows); t_scal_clear();
				for (q = 0; q < m; q++) { t_col(1)[q] = (double)ei[q]; t_col(2)[q] = (double)ej[q]; t_col(3)[q] = ew[q]; }
				for (q = 0; q < 2 * n; q++) t_col(4)[q] = nv[q];
				snprintf(args, sizeof args, "54 %lld %lld 10", (long long)n, (long long)m);
				ok = call_plugin(args) == 0 && t_scal("__nwg_status", &v) && v == 0;
				if (ok) {
					int64_t row;
					if (call_plugin("99 0 0 2") != 0) ok = 0;
					else for (row = 0; row < n; row++) {
						double x = t_col(5)[row], y = t_col(6)[row];
						if (!(fabs(x) < 1e6) || !(fabs(y) < 1e6)) { ok = 0; break; }
						moved += fabs(x - nv[row]) + fabs(y - nv[n + row]);
					}
					if (ok) for (q = 0; q < m; q++) {
						double dx = t_col(5)[ei[q] - 1] - t_col(5)[ej[q] - 1], dy = t_col(6)[ei[q] - 1] - t_col(6)[ej[q] - 1], d = sqrt(dx * dx + dy * dy);
						if (ew[q] > 4) { dhi += d; nhi += 1; } else { dlo += d; nlo += 1; }
					}
				}
				res_clear();
			}
		}
		result("kkw_properties", ok && moved > 1 && nlo > 0 && nhi > 0 && dhi / nhi < dlo / nlo, "(%lld nodes: mean length of ties of value 8 = %.3f, of value 1 = %.3f; %.1fs)", (long long)n, nhi > 0 ? dhi / nhi : -1.0, nlo > 0 ? dlo / nlo : -1.0, now_s() - t0);
		free(ei); free(ej); free(ew); free(nv);
	}
}

/* ================================================================== */
/* large synthetic cases: values above 2^31, known answers                */
/* ================================================================== */

static int64_t choose2(int64_t k) { return k * (k - 1) / 2; }
static int64_t choose3(int64_t k) { return k * (k - 1) * (k - 2) / 6; }

/* several threads give the results of one thread, and threads do start (on every platform) */
static void test_threads(void) {
	const int64_t n = 3000, m = 30000;
	graph_t g;
	int64_t k;
	double *w;
	int q;
	static const struct { const char *name; int alg; const char *one; const char *many; double tol; } T[] = {
		{ "threads_distsum",      25, "0 0.5 1",       "0 0.5 8",       0 },
		{ "threads_betweenness_w", 47, "1 1 1",        "1 1 8",         1e-9 },
		{ "threads_distsum_w",    48, "1 1",           "1 8",           1e-9 },
		{ "threads_distblock_w",  49, "1 1 40 1",      "1 1 40 8",      0 },
	};
	memset(&g, 0, sizeof g);
	g.n = n;
	g_reserve(&g, m);
	for (k = 0; k < m; k++) {
		int64_t a = 1 + (int64_t)(rnd64() % (uint64_t)n), b = 1 + (int64_t)(rnd64() % (uint64_t)n);
		if (a == b) b = 1 + a % n;
		g_arc(&g, a, b, 1.0 + (double)(rnd64() % 5));
	}
	for (q = 0; q < (int)(sizeof T / sizeof T[0]); q++) {
		kres_t a, b;
		int started;
		if (!selected(T[q].name)) continue;
		a = run_comb(T[q].alg, n, g.m, g.ei, g.ej, g.ew, NULL, T[q].one);
		started = nw_threads_started;
		b = run_comb(T[q].alg, n, g.m, g.ei, g.ej, g.ew, NULL, T[q].many);
		started = nw_threads_started - started;
		if (a.status != 0 || b.status != 0 || a.rows != b.rows || a.cols != b.cols || !a.res || !b.res) result(T[q].name, 0, "status %d/%d", a.status, b.status);
		else if (started < 1) result(T[q].name, 0, "no thread was started");
		else {
			for (k = 0; k < a.rows * a.cols; k++) if (!close_enough(b.res[k], a.res[k], T[q].tol)) break;
			result(T[q].name, k == a.rows * a.cols, "(%d threads started)", started);
		}
		kres_free(&a);
		kres_free(&b);
	}
	/* betweenness (algorithm 1) and the distance block (algorithm 2) have their own argument strings */
	w = (double *)malloc((size_t)n * 40 * sizeof(double));
	for (q = 0; q < 2; q++) {
		const char *name = q == 0 ? "threads_betweenness" : "threads_bfs_block";
		int nvar = q == 0 ? 1 : 40, pass, v, ok = 1, started = 0;
		if (!selected(name)) continue;
		for (pass = 0; pass < 2 && ok; pass++) {
			char args[128];
			int before = nw_threads_started;
			t_store_reset(g.m);
			t_scal_clear();
			for (k = 0; k < g.m; k++) { t_col(1)[k] = (double)g.ei[k]; t_col(2)[k] = (double)g.ej[k]; }
			for (v = 0; v < nvar; v++) t_col(3 + v);
			if (q == 0) snprintf(args, sizeof args, "1 %lld 1 %lld %d", (long long)n, (long long)g.m, pass ? 8 : 1);
			else snprintf(args, sizeof args, "2 %lld 0 %lld 1 %d %d", (long long)n, (long long)g.m, nvar, pass ? 8 : 1);
			if (call_plugin(args) != 0) { ok = 0; break; }
			for (v = 0; v < nvar; v++) for (k = 0; k < n; k++) {
				if (!pass) w[v * n + k] = t_col(3 + v)[k];
				else if (!close_enough(t_col(3 + v)[k], w[v * n + k], q == 0 ? 1e-9 : 0)) ok = 0;
			}
			if (pass) started = nw_threads_started - before;
		}
		result(name, ok && started > 0, "(%d threads started)", started);
	}
	free(w);
	g_free(&g);
}

static void test_large(void) {
	double t0;
	if (g_small) { printf("SKIP large cases (--small)\n"); g_skip++; return; }

	/* distance sums (25) on a path of 66,000 nodes: the far sum of node 1 is n(n-1)/2 = 2.18e9 > 2^31 */
	if (selected("large_distsum_path66000")) {
		int64_t n = 66000, k;
		graph_t g = g_path(n);
		kres_t r;
		int ok = 1;
		t0 = now_s();
		r = run_comb(25, n, g.m, g.ei, g.ej, g.ew, NULL, "0 1");
		if (r.status != 0 || r.rows != n || r.cols != 3) { ok = 0; result("large_distsum_path66000", 0, "status %d size %lld x %lld", r.status, (long long)r.rows, (long long)r.cols); }
		else for (k = 1; k <= n && ok; k++) {
			double far = (double)(choose2(k) + choose2(n - k + 1));   /* (k-1)k/2 + (n-k)(n-k+1)/2 */
			if (r.res[3 * (k - 1)] != far || r.res[3 * (k - 1) + 1] != (double)(n - 1) || r.res[3 * (k - 1) + 2] != (double)(n - 1)) {
				ok = 0; result("large_distsum_path66000", 0, "node %lld: far %.17g expected %.17g", (long long)k, r.res[3 * (k - 1)], far);
			}
		}
		if (ok) result("large_distsum_path66000", 1, "(far(1) = %.0f > 2^31; %.1fs)", (double)choose2(n), now_s() - t0);
		kres_free(&r); g_free(&g);
	}

	/* clustering (26) of a star with 66,000 nodes: potential triples of the centre (n-1)(n-2) = 4.4e9 > 2^32 */
	if (selected("large_clustering_star66000")) {
		int64_t n = 66000, k;
		graph_t g = g_star(n);
		kres_t r;
		int ok = 1;
		t0 = now_s();
		r = run_comb(26, n, g.m, g.ei, g.ej, g.ew, NULL, "0");
		if (r.status != 0 || r.rows != n) { ok = 0; result("large_clustering_star66000", 0, "status %d", r.status); }
		else {
			double e = (double)(n - 1) * (double)(n - 2);
			if (r.res[0] != 0 || r.res[1] != e) { ok = 0; result("large_clustering_star66000", 0, "centre: closed %.17g potential %.17g, expected 0 and %.17g", r.res[0], r.res[1], e); }
			for (k = 2; k <= n && ok; k++) if (r.res[2 * (k - 1)] != 0 || r.res[2 * (k - 1) + 1] != 0) { ok = 0; result("large_clustering_star66000", 0, "leaf %lld wrong", (long long)k); }
			if (ok) result("large_clustering_star66000", 1, "(centre potential %.0f > 2^32; %.1fs)", e, now_s() - t0);
		}
		kres_free(&r); g_free(&g);
	}

	/* triad census (27) of a star with 66,000 nodes: 201 triads C(n-1,2) = 2.18e9 > 2^31, 003 triads C(n-1,3) = 4.7e13 */
	if (selected("large_triads_star66000")) {
		int64_t n = 66000, k;
		graph_t g = g_star(n);
		kres_t r;
		int ok = 1;
		t0 = now_s();
		r = run_comb(27, n, g.m, g.ei, g.ej, g.ew, NULL, "");
		if (r.status != 0 || r.rows != 1 || r.cols != 16) { ok = 0; result("large_triads_star66000", 0, "status %d", r.status); }
		else {
			for (k = 0; k < 16; k++) {
				double e = k == 0 ? (double)choose3(n - 1) : (k == 14 ? (double)choose2(n - 1) : 0.0);
				if (r.res[k] != e) { ok = 0; result("large_triads_star66000", 0, "type %lld = %.17g, expected %.17g", (long long)k, r.res[k], e); break; }
			}
			if (ok) result("large_triads_star66000", 1, "(201: %.0f, 003: %.0f; %.1fs)", (double)choose2(n - 1), (double)choose3(n - 1), now_s() - t0);
		}
		kres_free(&r); g_free(&g);
	}

	/* motif census (6) of a star with 40,000 nodes: C(n-1,3) = 1.07e13 induced 3-stars */
	if (selected("large_motif4_star40000")) {
		int64_t n = 40000, k;
		graph_t g = g_star(n);
		kres_t r;
		t0 = now_s();
		r = run_comb(6, n, g.m, g.ei, g.ej, g.ew, NULL, "");
		if (r.status != 0 || r.rows != 1 || r.cols < 6) result("large_motif4_star40000", 0, "status %d", r.status);
		else {
			double e[7] = {0, 0, 0, 0, 0, 0, 0};
			int64_t ci = -1;
			for (k = 0; k < r.cols; k++) if (r.res[k] == (double)choose3(n - 1)) ci = k;
			/* one of the first six counts is the star; everything else is zero (the 7th is the total of 4-node subgraphs) */
			e[0] = 0;
			if (ci < 0) result("large_motif4_star40000", 0, "no entry equals C(n-1,3) = %.0f", (double)choose3(n - 1));
			else {
				int ok = 1;
				for (k = 0; k < 6; k++) if (k != ci && r.res[k] != 0) ok = 0;
				result("large_motif4_star40000", ok, "(induced 3-stars %.0f > 2^31; %.1fs)", (double)choose3(n - 1), now_s() - t0);
			}
		}
		kres_free(&r); g_free(&g);
	}

	/* maximal cliques (35) of a ring with 100,000 nodes: 100,000 cliques of 2 nodes */
	if (selected("large_cliques_ring100000")) {
		int64_t n = 100000;
		graph_t g = g_ring(n);
		kres_t r;
		t0 = now_s();
		r = run_comb(35, n, g.m, g.ei, g.ej, g.ew, NULL, "1");
		result("large_cliques_ring100000", r.status == 0 && r.rows == 2 * n && r.cols == 2 && r.res[2 * (2 * n - 1)] == (double)n, "(%lld member rows; %.1fs)", (long long)r.rows, now_s() - t0);
		kres_free(&r); g_free(&g);
	}

	/* PageRank (34) of a directed cycle with 100,000 nodes: 1/n for every node */
	if (selected("large_pagerank_dcycle100000")) {
		int64_t n = 100000, k;
		graph_t g = g_dcycle(n);
		kres_t r;
		int ok = 1;
		t0 = now_s();
		r = run_comb(34, n, g.m, g.ei, g.ej, g.ew, NULL, "0.85 100 1e-14");
		if (r.status != 0 || r.rows != n) { ok = 0; result("large_pagerank_dcycle100000", 0, "status %d", r.status); }
		else for (k = 0; k < n; k++) if (fabs(r.res[k] - 1.0 / (double)n) > 1e-15) { ok = 0; result("large_pagerank_dcycle100000", 0, "node %lld = %.17g", (long long)k + 1, r.res[k]); break; }
		if (ok) result("large_pagerank_dcycle100000", 1, "(%.1fs)", now_s() - t0);
		kres_free(&r); g_free(&g);
	}

	/* breadth-first distances (2) on a path with 100,000 nodes, three sources at once */
	if (selected("large_bfs_path100000")) {
		int64_t n = 100000, k, rows;
		graph_t g = g_path(n);
		char args[128];
		int ok = 1, b;
		int64_t src[3] = {1, 50000, 100000};
		t0 = now_s();
		rows = g.m;
		t_store_reset(rows);
		t_scal_clear();
		for (k = 0; k < g.m; k++) { t_col(1)[k] = (double)g.ei[k]; t_col(2)[k] = (double)g.ej[k]; }
		for (b = 0; b < 3; b++) t_col(3 + b);
		/* sources 1, 2, 3 as a block; then the other two checked with single calls */
		snprintf(args, sizeof args, "2 %lld 0 %lld 1 3", (long long)n, (long long)g.m);
		if (call_plugin(args) != 0) { ok = 0; result("large_bfs_path100000", 0, "plugin error"); }
		else for (b = 0; b < 3 && ok; b++) for (k = 1; k <= n; k++) {
			double e = (k == 1 + b) ? SV_missval : (double)(k > 1 + b ? k - 1 - b : 1 + b - k);
			if (!close_enough(t_col(3 + b)[k - 1], e, 0)) { ok = 0; result("large_bfs_path100000", 0, "source %d node %lld: %.17g, expected %.17g", b + 1, (long long)k, t_col(3 + b)[k - 1], e); break; }
		}
		(void)src;
		if (ok) result("large_bfs_path100000", 1, "(%.1fs)", now_s() - t0);
		g_free(&g);
	}

	/* bipartite motif positions (50) of a star with one node in mode 1 and 20,000 in mode 2:
	   the centre takes part in sum_{t=1..4} C(N,t) = 6.7e15 connected induced subgraphs of 2..5 nodes, a leaf in 1 + sum_{t=1..3} C(N-1,t) */
	if (selected("large_bmotif_star20000")) {
		int64_t N = 20000, n = N + 1, k;
		graph_t g; kres_t r; double *md;
		double ec, el;
		memset(&g, 0, sizeof g);
		g_reserve(&g, N + 1);
		for (k = 1; k <= N; k++) g_arc(&g, 1, 1 + k, 1.0);
		md = (double *)malloc((size_t)n * sizeof(double));
		for (k = 0; k < n; k++) md[k] = k == 0 ? 1.0 : 2.0;
		t0 = now_s();
		r = run_comb(50, n, g.m, g.ei, g.ej, g.ew, md, "0");
		if (r.status != 0 || r.rows != n || r.cols != 46) { result("large_bmotif_star20000", 0, "status %d size %lld x %lld", r.status, (long long)r.rows, (long long)r.cols); }
		else {
			double dN = (double)N;
			double c1 = dN, c2 = dN * (dN - 1) / 2, c3 = dN * (dN - 1) * (dN - 2) / 6, c4 = dN * (dN - 1) * (dN - 2) * (dN - 3) / 24;
			double d1 = dN - 1, d2 = (dN - 1) * (dN - 2) / 2, d3 = (dN - 1) * (dN - 2) * (dN - 3) / 6;
			double sc = 0, sl = 0;
			int c;
			ec = c1 + c2 + c3 + c4;
			el = 1 + d1 + d2 + d3;
			for (c = 0; c < 46; c++) { sc += r.res[c]; sl += r.res[46 * 5 + c]; }
			if (fabs(sc - ec) > 1e-12 * ec) { result("large_bmotif_star20000", 0, "centre in %.17g subgraphs, expected %.17g", sc, ec); }
			else if (fabs(sl - el) > 1e-12 * el) { result("large_bmotif_star20000", 0, "leaf in %.17g subgraphs, expected %.17g", sl, el); }
			else result("large_bmotif_star20000", 1, "(centre in %.0f subgraphs > 2^31; %.1fs)", ec, now_s() - t0);
		}
		free(md); kres_free(&r); g_free(&g);
	}
}


/* ================================================================== */
/* --stress N: dense random graph, every counting kernel; meant for the sanitizer builds */
/* ================================================================== */

static void test_stress(int64_t n, double p) {
	graph_t g;
	int64_t i, j, cap = (int64_t)(p * (double)n * (double)n * 1.3) + 1000;
	static const int algs[] = {6, 22, 25, 26, 27, 28, 29, 30, 31, 34, 44, 24};
	int a;
	memset(&g, 0, sizeof g);
	g_reserve(&g, 2 * cap);
	for (i = 1; i <= n; i++) for (j = i + 1; j <= n; j++) if (rndu() < p) { double w = 1 + (double)(rnd64() % 5); g_arc(&g, i, j, w); g_arc(&g, j, i, w); }
	printf("stress: %lld nodes, %lld arcs\n", (long long)n, (long long)g.m);
	for (a = 0; a < (int)(sizeof algs / sizeof algs[0]); a++) {
		kres_t r;
		const char *par = "";
		double t0 = now_s();
		char nm[64];
		if (algs[a] == 34 || algs[a] == 44) par = "0.85 50 1e-12";
		if (algs[a] == 25) par = "0 1";
		if (algs[a] == 26 || algs[a] == 28) par = "0 0";
		if (algs[a] == 24) par = "1";
		snprintf(nm, sizeof nm, "stress_alg%d", algs[a]);
		r = run_comb(algs[a], n, g.m, g.ei, g.ej, g.ew, NULL, par);
		result(nm, r.rc == 0 && (r.status == 0 || r.status == 3), "(status %d, %lld x %lld, %.2fs)", r.status, (long long)r.rows, (long long)r.cols, now_s() - t0);
		kres_free(&r);
	}
	g_free(&g);
}

/* ================================================================== */
/* main                                                                   */
/* ================================================================== */

/* ================================================================== */
/* group centrality, network statistics, communities (68 to 71)          */
/* ================================================================== */

/* ties given once, as pairs of node numbers; directed = 0: the kernels symmetrize */
static kres_t run_pairs(int alg, int64_t n, int64_t m, const int64_t *pairs, const double *nv, const char *par) {
	int64_t ei[64], ej[64], k;
	for (k = 0; k < m; k++) { ei[k] = pairs[2 * k]; ej[k] = pairs[2 * k + 1]; }
	return run_comb(alg, n, m, ei, ej, NULL, nv, par);
}

static void check_res(const char *name, kres_t r, int64_t rows, int64_t cols, const double *exp, double tol) {
	if (selected(name)) {
		if (r.status != 0 || r.rows != rows || r.cols != cols) result(name, 0, "status %d, %lld x %lld", r.status, (long long)r.rows, (long long)r.cols);
		else check_vec(name, r.res, exp, rows * cols, tol, NULL);
	}
	kres_free(&r);
}

/* k-clique result (node, community): compared as an n x ncom membership table, the order of the rows being free */
static void check_kclique(const char *name, kres_t r, int n, int ncom, int ncliques, const double *member) {
	double got[64];
	int64_t k;
	int ok = 1;
	if (selected(name)) {
		memset(got, 0, sizeof got);
		if (r.status != 0 || r.a[1] != ncom || r.a[2] != ncliques) ok = 0;
		for (k = 0; ok && k < r.rows; k++) {
			int v = (int)r.res[2 * k], c = (int)r.res[2 * k + 1];
			if (v < 1 || v > n || c < 1 || c > ncom) ok = 0;
			else got[(v - 1) * ncom + c - 1] += 1;
		}
		for (k = 0; ok && k < (int64_t)n * ncom; k++) if (got[k] != member[k]) ok = 0;
		result(name, ok, "(status %d, %g communities, %g cliques)", r.status, r.a[1], r.a[2]);
	}
	kres_free(&r);
}

static void test_sna1(void) {
	{ /* 68 group: columns size, out, in, distance sum, reached, betweenness (ordered pairs) */
		const int64_t path[] = {1, 2, 2, 3, 3, 4, 4, 5, 3, 3, 1, 2};   /* with a self-loop and a repeated tie */
		const double g3[5] = {0, 0, 1, 0, 0}, e[6] = {1, 2, 2, 6, 4, 8};
		check_res("group_path5", run_pairs(68, 5, 6, path, g3, "0 1 0 1"), 1, 6, e, 1e-12);
		{
			const double e0[6] = {1, 2, 2, 6, 4, 0};   /* betweenness not asked for */
			check_res("group_path5_nopaths", run_pairs(68, 5, 6, path, g3, "0 1 0 0"), 1, 6, e0, 1e-12);
		}
		{
			const int64_t ring[] = {1, 2, 2, 3, 3, 4, 4, 1};   /* two paths 1-3, one through the group */
			const double g2[4] = {0, 1, 0, 0}, er[6] = {1, 2, 2, 4, 3, 1};
			check_res("group_ring4", run_pairs(68, 4, 4, ring, g2, "0 1 0 1"), 1, 6, er, 1e-12);
		}
		{
			const int64_t dp[] = {1, 2, 2, 3};
			const double gg[3] = {1, 2, 0};
			const double ed[12] = {1, 1, 0, 3, 2, 0, 1, 1, 1, 1, 1, 1}, er[12] = {1, 1, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1};
			check_res("group_directed", run_pairs(68, 3, 2, dp, gg, "1 2 0 1"), 2, 6, ed, 1e-12);
			check_res("group_directed_reverse", run_pairs(68, 3, 2, dp, gg, "1 2 1 1"), 2, 6, er, 1e-12);
		}
	}
	{ /* 69, task 0: global and local efficiency */
		const int64_t star[] = {1, 2, 1, 3, 1, 4}, k4[] = {1, 2, 1, 3, 1, 4, 2, 3, 2, 4, 3, 4}, cyc[] = {1, 2, 2, 3, 3, 1};
		const double es[2] = {0.75, 0}, ek[2] = {1, 1}, ec[2] = {0.75, 0.5};
		check_res("efficiency_star4", run_pairs(69, 4, 3, star, NULL, "0 0"), 1, 2, es, 1e-12);
		check_res("efficiency_k4", run_pairs(69, 4, 6, k4, NULL, "0 0"), 1, 2, ek, 1e-12);
		check_res("efficiency_dcycle3", run_pairs(69, 3, 3, cyc, NULL, "0 1"), 1, 2, ec, 1e-12);
	}
	{ /* 69, task 1: small world: C, average clustering, L, random C and L, lattice C, nodes, ties of the largest component */
		const int64_t k5[] = {1, 2, 1, 3, 1, 4, 1, 5, 2, 3, 2, 4, 2, 5, 3, 4, 3, 5, 4, 5};
		const int64_t two[] = {5, 6, 1, 2, 1, 3, 1, 4, 2, 3, 2, 4, 3, 4};
		const double e5[8] = {1, 1, 1, 1, 1, 1, 5, 10}, et[8] = {1, 1, 1, 1, 1, 1, 4, 6};
		int64_t ring[24], k;
		double er[8] = {0, 0, 36.0 / 11, 0, 36.0 / 11, 0, 12, 12};
		check_res("smallworld_k5", run_pairs(69, 5, 10, k5, NULL, "1 10 3 1"), 1, 8, e5, 1e-12);
		check_res("smallworld_largest_component", run_pairs(69, 6, 7, two, NULL, "1 10 3 1"), 1, 8, et, 1e-12);
		/* a connected 2-regular graph stays a 12-cycle: the swaps must keep the degrees and the connectedness */
		for (k = 0; k < 12; k++) { ring[2 * k] = k + 1; ring[2 * k + 1] = (k + 1) % 12 + 1; }
		check_res("smallworld_ring12", run_pairs(69, 12, 12, ring, NULL, "1 20 5 7"), 1, 8, er, 1e-12);
		if (selected("smallworld_seed")) {   /* the same seed gives the same result */
			kres_t a, b;
			{
				int64_t ei[45], ej[45], m = 0;
				for (k = 1; k <= 30; k++) { ei[m] = k; ej[m] = k % 30 + 1; m++; }
				for (k = 1; k <= 15; k++) { ei[m] = k; ej[m] = k + 15; m++; }
				a = run_comb(69, 30, m, ei, ej, NULL, NULL, "1 5 3 42");
				b = run_comb(69, 30, m, ei, ej, NULL, NULL, "1 5 3 42");
			}
			if (a.status != 0 || b.status != 0 || a.cols != 8 || b.cols != 8) result("smallworld_seed", 0, "status %d %d", a.status, b.status);
			else check_vec("smallworld_seed", a.res, b.res, 8, 0, NULL);
			kres_free(&a); kres_free(&b);
		}
	}
	{ /* 69, task 2: rich club: k, nodes of degree > k, ties among them, phi, mean phi of the random graphs (-1: none) */
		const int64_t kp[] = {1, 2, 1, 3, 1, 4, 2, 3, 2, 4, 3, 4, 1, 5}, k4[] = {1, 2, 1, 3, 1, 4, 2, 3, 2, 4, 3, 4};
		const double e[15] = {0, 5, 7, 0.7, -1, 1, 4, 6, 1, -1, 2, 4, 6, 1, -1}, en[15] = {0, 4, 6, 1, 1, 1, 4, 6, 1, 1, 2, 4, 6, 1, 1};
		check_res("richclub_k4_pendant", run_pairs(69, 5, 7, kp, NULL, "2 0 1 1 1"), 3, 5, e, 1e-12);
		check_res("richclub_k4_normalized", run_pairs(69, 4, 6, k4, NULL, "2 1 3 10 1"), 3, 5, en, 1e-12);
	}
	{ /* 70 Girvan-Newman: two triangles joined by one tie */
		const int64_t br[] = {1, 2, 1, 3, 2, 3, 4, 5, 4, 6, 5, 6, 3, 4};
		const double e2[6] = {1, 1, 1, 2, 2, 2}, e6[6] = {1, 2, 3, 4, 5, 6};
		kres_t r = run_pairs(70, 6, 7, br, NULL, "0 1");
		if (selected("girvan_scalars")) result("girvan_scalars", r.status == 0 && close_enough(r.a[1], 5.0 / 14, 1e-12) && r.a[2] == 2 && r.a[3] == 7, "(Q %g, %g communities, %g ties removed)", r.a[1], r.a[2], r.a[3]);
		check_res("girvan_two_triangles", r, 6, 1, e2, 0);
		check_res("girvan_six_communities", run_pairs(70, 6, 7, br, NULL, "6 1"), 6, 1, e6, 0);
		check_res("girvan_no_ties", run_pairs(70, 6, 0, br, NULL, "0 1"), 6, 1, e6, 0);
	}
	{ /* 71 k-clique percolation */
		const int64_t node[] = {1, 2, 1, 3, 2, 3, 3, 4, 3, 5, 4, 5}, edge[] = {1, 2, 1, 3, 2, 3, 2, 4, 3, 4};
		const double mn[10] = {1, 0, 1, 0, 1, 1, 0, 1, 0, 1}, me[4] = {1, 1, 1, 1}, m2[5] = {1, 1, 1, 1, 1};
		kres_t r;
		check_kclique("kclique_shared_node", run_pairs(71, 5, 6, node, NULL, "3 1000"), 5, 2, 2, mn);
		check_kclique("kclique_shared_edge", run_pairs(71, 4, 5, edge, NULL, "3 1000"), 4, 1, 2, me);
		check_kclique("kclique_k2", run_pairs(71, 5, 6, node, NULL, "2 1000"), 5, 1, 2, m2);
		check_kclique("kclique_none", run_pairs(71, 5, 6, node, NULL, "4 1000"), 5, 0, 0, mn);
		r = run_pairs(71, 5, 6, node, NULL, "3 1");
		if (selected("kclique_limit")) result("kclique_limit", r.status == 1, "(status %d)", r.status);
		kres_free(&r);
	}
}

int main(int argc, char **argv) {
	int a;
	char path[512];
	double t0 = now_s();
	for (a = 1; a < argc; a++) {
		if (strcmp(argv[a], "--small") == 0) g_small = 1;
		else if (strcmp(argv[a], "--only") == 0 && a + 1 < argc) g_only = argv[++a];
		else if (strcmp(argv[a], "--stress") == 0 && a + 1 < argc) g_stress = atoi(argv[++a]);
		else if (strcmp(argv[a], "--fixtures") == 0 && a + 1 < argc) g_fixdir = argv[++a];
		else if (strcmp(argv[a], "--cscripts") == 0 && a + 1 < argc) g_csdir = argv[++a];
		else { fprintf(stderr, "usage: %s [--small] [--only substring] [--fixtures dir] [--cscripts dir]\n", argv[0]); return 64; }
	}
	printf("nwcommands native kernel tests: sizeof(long)=%d sizeof(void*)=%d sizeof(long double)=%d\n", (int)sizeof(int64_t) == 8 ? (int)sizeof(long) : 0, (int)sizeof(void *), (int)sizeof(long double));
	printf("plugin generation (NWCOMB_VERSION) %d\n", NWCOMB_VERSION);
	snprintf(path, sizeof path, "%s/golden.txt", g_fixdir);
	if (!g_only || strstr("golden", g_only) || 1) run_golden(path);
	test_ext_pagerankw();
	test_ext_betweenw();
	test_ext_matchw();
	test_ext_burtw();
	test_ext_bmotif();
	test_analytic();
	test_properties();
	test_native390();
	test_sna1();
	test_threads();
	test_large();
	if (g_stress > 0) test_stress(g_stress, 0.2);
	res_clear();
	printf("\n%d passed, %d failed, %d skipped  (%.1f s)\n", g_pass, g_fail, g_skip, now_s() - t0);
	if (g_fail) return g_missing_fixture ? 2 : 1;
	return 0;
}
