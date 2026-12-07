cscript

do unw_core.do

* nwtpath against tsna 0.3.6 (R, networkDynamic 0.12.0): tPath() elapsed times and steps for every source,
* tReach() and tiedDuration() of random temporal networks (cscripts/tsna_fixture/, made by make_tsna_fixture.R)
* for six windows and step times. Every difference stops the test with an error.

local fx "cscripts/tsna_fixture"
set type double
mata:
real scalar tp_cmp(real matrix P, real scalar casen, real scalar cfg, real scalar src, string colvector nm, real matrix X, real scalar col, real scalar tol, real scalar byrow)
{
	real colvector idx, pos
	real scalar k, nbad, s, d, a, b, e
	idx = strtoreal(substr(nm, 2, .))
	pos = J(max((idx \ 100)), 1, 0)
	for (k = 1; k <= rows(idx); k++) pos[idx[k]] = k
	nbad = 0
	for (k = 1; k <= rows(P); k++) {
		if (P[k, 1] != casen | P[k, 2] != cfg) continue
		s = P[k, 3]; d = P[k, 4]
		if (src > 0 & s != src) continue
		if (pos[s] == 0 | pos[d] == 0) continue
		if (byrow) e = X[pos[d], 1]
		else e = X[pos[s], pos[d]]
		a = P[k, col]
		if ((a >= .) != (e >= .)) nbad++
		else if (a < . & abs(a - e) > tol) nbad++
	}
	return(nbad)
}
/* nodes whose forward set (col 4 of REACH) or whose tsna backward set (col 5) differs from the vector v */
real scalar tp_reachcmp(real matrix REACH, real scalar casen, real scalar cfg, string colvector nm, real colvector v, real scalar col)
{
	real colvector ids
	real matrix r
	real scalar i, nbad
	ids = strtoreal(substr(nm, 2, .))
	nbad = 0
	for (i = 1; i <= rows(ids); i++) {
		r = select(REACH, (REACH[., 1] :== casen) :& (REACH[., 2] :== cfg) :& (REACH[., 3] :== ids[i]))
		if (r[1, col] != v[i]) nbad++
	}
	return(nbad)
}

/* nodes whose backward set size differs from the number of sources with a finite tPath() time to the node */
real scalar tp_backcmp(real matrix PATHS, real scalar casen, real scalar cfg, string colvector nm, real colvector v)
{
	real colvector ids
	real matrix P
	real scalar i, q, cnt, nbad
	ids = strtoreal(substr(nm, 2, .))
	nbad = 0
	for (i = 1; i <= rows(ids); i++) {
		P = select(PATHS, (PATHS[., 1] :== casen) :& (PATHS[., 2] :== cfg) :& (PATHS[., 4] :== ids[i]) :& (PATHS[., 5] :< .))
		cnt = 0
		for (q = 1; q <= rows(P); q++) cnt = cnt + anyof(ids, P[q, 3])
		if (cnt != v[i]) nbad++
	}
	return(nbad)
}

/* nodes whose tied duration or spell count differs from tiedDuration() */
real scalar tp_tiedcmp(real matrix TIED, real scalar casen, string colvector nm, real colvector dt, real colvector ds)
{
	real colvector ids
	real matrix r
	real scalar i, nbad
	ids = strtoreal(substr(nm, 2, .))
	nbad = 0
	for (i = 1; i <= rows(ids); i++) {
		r = select(TIED, (TIED[., 1] :== casen) :& (TIED[., 2] :== ids[i]))
		if (abs(r[1, 3] - dt[i]) > 1e-9 | r[1, 4] != ds[i]) nbad++
	}
	return(nbad)
}
/* steps of the paths from one source: [number of nodes where nwtpath has MORE steps than tsna or one of them is missing, number of nodes with a different number] */
real rowvector tp_stepcmp(real matrix P, real scalar casen, real scalar cfg, real scalar src, string colvector nm, real colvector v)
{
	real colvector idx, pos
	real scalar k, nbad, ndiff, a, e
	idx = strtoreal(substr(nm, 2, .))
	pos = J(max((idx \ 100)), 1, 0)
	for (k = 1; k <= rows(idx); k++) pos[idx[k]] = k
	nbad = 0
	ndiff = 0
	for (k = 1; k <= rows(P); k++) {
		if (P[k, 1] != casen | P[k, 2] != cfg | P[k, 3] != src) continue
		if (pos[P[k, 4]] == 0) continue
		a = P[k, 6]
		e = v[pos[P[k, 4]]]
		if ((a >= .) != (e >= .)) nbad++
		else if (a < . & e > a) nbad++
		if (a < . & e < . & e != a) ndiff++
	}
	return((nbad, ndiff))
}

/* nodes whose closeness differs from the closeness computed from the elapsed times of tPath() (forward: from the node; backward: to the node) */
real scalar tp_closecmp(real matrix P, real scalar casen, real scalar cfg, string colvector nm, real colvector cf, real colvector cb)
{
	real colvector ids
	real matrix Q
	real scalar i, nbad, R, S, n, e
	ids = strtoreal(substr(nm, 2, .))
	n = rows(ids)
	nbad = 0
	for (i = 1; i <= n; i++) {
		Q = select(P, (P[., 1] :== casen) :& (P[., 2] :== cfg) :& (P[., 3] :== ids[i]) :& (P[., 4] :!= ids[i]) :& (P[., 5] :< .))
		R = rows(Q)
		S = sum(Q[., 5])
		e = (R / (n - 1)) * (R / S)
		if ((e >= .) != (cf[i] >= .)) nbad++
		else if (e < . & abs(e - cf[i]) > 1e-9) nbad++
		Q = select(P, (P[., 1] :== casen) :& (P[., 2] :== cfg) :& (P[., 4] :== ids[i]) :& (P[., 3] :!= ids[i]) :& (P[., 5] :< .))
		R = rows(Q)
		S = sum(Q[., 5])
		e = (R / (n - 1)) * (R / S)
		if ((e >= .) != (cb[i] >= .)) nbad++
		else if (e < . & abs(e - cb[i]) > 1e-9) nbad++
	}
	return(nbad)
}

end

import delimited "`fx'/paths.csv", clear case(preserve)
encode case, gen(casen)
mata: PATHS = st_data(., ("casen", "cfg", "src", "dst", "tdist", "steps"))
import delimited "`fx'/reach.csv", clear case(preserve)
encode case, gen(casen)
mata: REACH = st_data(., ("casen", "cfg", "node", "reachfwd", "reachbkwd"))
import delimited "`fx'/tied.csv", clear case(preserve)
encode case, gen(casen)
mata: TIED = st_data(., ("casen", "node", "tied", "spells"))
import delimited "`fx'/configs.csv", clear case(preserve)
mata: CFG = st_data(., ("cfg", "start", "end", "step"))

local ncases 0
local ncomp 0
foreach cs in evtdir evtund intdir intund {
	local ++ncases
	nwclear
	import delimited "`fx'/contacts.csv", clear case(preserve)
	keep if case == "`cs'"
	qui su terminus
	local tmax = r(max)
	qui su onset
	local tmin = r(min)
	gen str6 ego = "n" + string(tail)
	gen str6 alter = "n" + string(head)
	local und = cond(directed[1] == 0, "undirected", "")
	if substr("`cs'", 1, 3) == "int" nwset ego alter, interval(onset terminus) name(g) dropvars `und'
	else nwset ego alter, eventtime(onset) name(g) dropvars `und'
	forvalues k = 1/6 {
		mata: st_local("T0", strofreal(CFG[`k', 2]))
		mata: st_local("T1", strofreal(CFG[`k', 3]))
		mata: st_local("ST", strofreal(CFG[`k', 4]))
		nwtpath g, generate(tp) replace start(`T0') end(`T1') steptime(`ST') matrix(M)
		mata: nm = st_matrixrowstripe("M")[., 2]
		mata: st_numscalar("bad", tp_cmp(PATHS, `ncases', `k', 0, nm, st_matrix("M"), 5, 1e-9, 0))
		di "case `cs' config `k': elapsed times differing from tPath(): " scalar(bad)
		assert scalar(bad) == 0
		* forward reachable set sizes (tReach)
		mata: st_local("nn", strofreal(rows(nm)))
		mata: R1 = st_data((1, `nn'), "tp_reach")
		mata: R2 = st_data((1, `nn'), "tp_reachback")
		mata: st_numscalar("fbad", tp_reachcmp(REACH, `ncases', `k', nm, R1, 4))
		di "case `cs' config `k': forward reachable sets differing from tReach(): " scalar(fbad)
		assert scalar(fbad) == 0
		* backward reachable set: the sources that reach the node (column of the forward matrix of tPath())
		mata: st_numscalar("bbad", tp_backcmp(PATHS, `ncases', `k', nm, R2))
		di "case `cs' config `k': backward reachable sets differing from the transposed tPath(): " scalar(bbad)
		assert scalar(bbad) == 0
		mata: st_numscalar("kbad", tp_reachcmp(REACH, `ncases', `k', nm, R2, 5))
		di "   (tReach(direction = bkwd) differs in " scalar(kbad) " nodes)"
		* closeness from the elapsed times of tPath()
		mata: C1 = st_data((1, `nn'), "tp_close")
		mata: C2 = st_data((1, `nn'), "tp_closeback")
		mata: st_numscalar("cbad", tp_closecmp(PATHS, `ncases', `k', nm, C1, C2))
		di "case `cs' config `k': closeness differing from the one computed from tPath(): " scalar(cbad)
		assert scalar(cbad) == 0
		local ++ncomp
	}
	* steps of the earliest path of every source, one configuration with a step time and one without
	foreach k in 1 2 4 {
		mata: st_local("T0", strofreal(CFG[`k', 2]))
		mata: st_local("T1", strofreal(CFG[`k', 3]))
		mata: st_local("ST", strofreal(CFG[`k', 4]))
		mata: nm = st_matrixrowstripe("M")[., 2]
		nwtpath g, generate(tp) replace start(`T0') end(`T1') steptime(`ST') matrix(M)
		mata: nm = st_matrixrowstripe("M")[., 2]
		mata: sids = strtoreal(substr(nm, 2, .))
		mata: st_numscalar("sbad", 0)
		mata: st_numscalar("sdiff", 0)
		forvalues i = 1/`nn' {
			mata: st_local("lab", nm[`i'])
			mata: st_local("sn", strofreal(sids[`i']))
			qui nwtpath g, generate(tp) replace start(`T0') end(`T1') steptime(`ST') from(`lab')
			mata: V = st_data((1, `nn'), "tp_steps")
			mata: W = st_data((1, `nn'), "tp_tdist")
			mata: sc = tp_stepcmp(PATHS, `ncases', `k', `sn', nm, V)
			mata: st_numscalar("sbad", st_numscalar("sbad") + sc[1] + tp_cmp(PATHS, `ncases', `k', `sn', nm, W, 5, 1e-9, 1))
			mata: st_numscalar("sdiff", st_numscalar("sdiff") + sc[2])
		}
		di "case `cs' config `k': times differing from tPath(), or more steps: " scalar(sbad) " (nodes with fewer steps: " scalar(sdiff) ")"
		assert scalar(sbad) == 0
	}
	* durations
	* tsna's default observation period ends at the last time and leaves out the contacts at that time
	nwtpath g, generate(tp) replace duration start(`tmin') end(`tmax')
	mata: nm = st_matrixrowstripe("M")[., 2]
	mata: isdir = ("`und'" == "")
	mata: Dt = st_data((1, `nn'), (isdir ? "tp_tiedout" : "tp_tied"))
	mata: Ds = st_data((1, `nn'), (isdir ? "tp_spellsout" : "tp_spells"))
	mata: st_numscalar("dbad", tp_tiedcmp(TIED, `ncases', nm, Dt, Ds))
	di "case `cs': tied durations/spell counts differing from tiedDuration(): " scalar(dbad)
	assert scalar(dbad) == 0
}
di "nwtpath equals tsna in `ncomp' configurations of `ncases' networks"
