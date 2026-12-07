#define main tk_main
/* Fuzz of the nwtpath kernel (56) for sanitizer runs: random sizes 0..40, invalid nodes, missing times, huge and tiny times, all tasks.
   cc -g -O1 -fsanitize=address,undefined -I native/test/stub -I native -I native/test native/test/tpath_fuzz.c -o tpath_fuzz -lm
   ./tpath_fuzz [iterations] [seed]        (needs no fixtures; exit status 1 on an out-of-range access or a failed call) */
#include "test_kernels.c"
#undef main
static kres_t run_tp(int alg, int64_t n, int64_t m, const int64_t *ei, const int64_t *ej, const double *ew,
		const double *nv, const char *par) {
	kres_t r;
	char args[512];
	int64_t k, rows;
	double v;
	int c;

	memset(&r, 0, sizeof r);
	for (c = 0; c < 5; c++) r.a[c] = SV_missval;
	rows = n > m ? n : m;
	if (rows < 3) rows = 3;
	t_store_reset(rows);
	t_scal_clear();
	for (k = 0; k < m; k++) {
		t_col(1)[k] = (double)ei[k];
		t_col(2)[k] = (double)ej[k];
		t_col(3)[k] = ew ? ew[k] : 1.0;
	}
	if (nv) for (k = 0; k < m; k++) t_col(4)[k] = nv[k];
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

static double rnd(void){ return (double)rand()/RAND_MAX; }
int main(int argc,char**argv){
  int iters = argc>1?atoi(argv[1]):2000; int seed = argc>2?atoi(argv[2]):1;
  int64_t sizes[]={0,1,2,3,5,10,40};
  srand(seed);
  int bad=0; long calls=0;
  for(int it=0;it<iters;it++){
    int64_t n=sizes[rand()%7]; int64_t m = rand()%4==0?0: (int64_t)(rand()% (n*4+3));
    int interval=rand()%2, directed=rand()%2;
    int64_t *ei=malloc((m+1)*8),*ej=malloc((m+1)*8); double *st=malloc((m+1)*8),*en=malloc((m+1)*8);
    int style=rand()%6;
    for(int64_t k=0;k<m;k++){
      ei[k]= rand()%10==0 ? (rand()%2? 0: n+1+rand()%3) : 1+(n>0?rand()%n:0);   /* includes invalid nodes */
      ej[k]= rand()%10==0 ? -1+rand()%2*(n+2) : 1+(n>0?rand()%n:0);
      double t = style==0? rand()%8 : style==1? rnd()*8 : style==2? -5+rand()%8 : style==3? 1e15+rand()%5 : style==4? 5 : 1e-9*(rand()%5);
      if(rand()%15==0) t=SV_missval;
      st[k]=t; en[k]= rand()%6==0? SV_missval : (rand()%8==0? t-1 : t+ (rand()%4)*0.5);
    }
    double T0 = rand()%3==0? -1e300 : (style==3? 1e15 : rand()%4 - 1), T1 = rand()%2? 1e300 : T0+ (rand()%5)*(style==5?1e-9:1);
    double delta = rand()%2? 0 : (rand()%3)*0.5;
    for(int task=1;task<=4;task++){
      char par[300]; int wb = (task==1 && !interval && delta>0 && rand()%2);
      int src = n>0? 1+rand()%(n+2) : 0;
      snprintf(par,sizeof par,"%d %d %.17g %.17g %.17g %d %d %d %d",interval,directed,T0,T1,delta,task,wb,src,rand()%2);
      T_oob=0;
      kres_t r=run_tp(56,n,m,ei,ej,st,en,par);
      calls++;
      if(T_oob){ printf("OOB it %d task %d n %lld m %lld\n",it,task,(long long)n,(long long)m); bad++; }
      if(r.rc!=0 && r.rc!=-2){ printf("rc %d it %d task %d\n",r.rc,it,task); bad++; }
      if(r.status!=0){ printf("status %d it %d task %d n %lld\n",r.status,it,task,(long long)n); bad++; }
      kres_free(&r);
    }
    free(ei);free(ej);free(st);free(en);
  }
  printf("calls %ld problems %d\n",calls,bad);
  return bad!=0;
}
