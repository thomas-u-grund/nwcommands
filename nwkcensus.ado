capture program drop nwkcensus
program nwkcensus, rclass
	version 12
	syntax [anything(name=netname)] , GENerate(string) [Type(string) MAXlen(integer 3) replace silent force]

	// generate() is required (suite-wide style: a command whose whole purpose is producing variables has no default name)
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	capture confirm name `generate'
	if _rc {
		di "{err}generate() must be a valid variable-name stub."
		exit 198
	}
	if "`type'" == "" local type "path"
	local type = lower("`type'")
	if "`type'" != "path" & "`type'" != "cycle" {
		di "{err}type() must be {bf:path} or {bf:cycle}."
		exit 198
	}
	local __cyc = ("`type'" == "cycle")
	local __min = cond(`__cyc', 2, 1)
	if `maxlen' < `__min' {
		di "{err}maxlen() must be at least `__min' for type(`type')."
		exit 198
	}
	if `maxlen' > 100 {
		di "{err}maxlen() is limited to 100."
		exit 198
	}
	local __vars ""
	forvalues k = `__min'/`maxlen' {
		local v "`generate'_`k'"
		if length("`v'") > 32 {
			di "{err}The variable name {bf:`v'} is longer than 32 characters; use a shorter {bf:generate()} stub."
			exit 198
		}
		local __vars "`__vars' `v'"
	}

	_nwsyntax `netname', max(1)
	_nw2guard `netname', cmd(nwkcensus)
	_nwsyntax `netname', max(1)
	local __net "`netname'"
	local __isdir = ("`directed'" == "true")
	_nwmissnote `__net', quiet
	local __nmiss = r(nmissing)
	// a dense matrix, the adjacency lists and the count matrix
	_nwdenseguard, command(nwkcensus) nodes(`nodes') copies(3)

	foreach v of local __vars {
		capture confirm variable `v', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`v'} already exists; specify {bf:replace}"
			exit 110
		}
	}

	// the search lists the paths one by one (about 1.7 million walks per second): the number of walks of the lengths up to
	// maxlen (1' A^k 1, an upper bound of the number of paths) gives the time; a long maxlen on a dense network takes hours
	if "`force'" == "" {
		unw_defs
		mata: st_local("__est", strofreal(nwx_kc_est(`netobj', `__cyc', `maxlen')))
		if `__est' > `nw_max_seconds' {
			if `__est' < 5400 local __estt "`=round(`__est'/60)' minutes"
			else if `__est' < 1e7 local __estt "`=round(`__est'/360)/10' hours"
			else local __estt "very many hours"
			di "{err}{p 0 0 2}{bf:nwkcensus} with {bf:maxlen(`maxlen')} on this network would take up to about `__estt' (estimated from the number of walks) and is refused above `=round(`nw_max_seconds'/60, .1)' minutes.{p_end}"
			di "{err}{p 0 0 2}Try a smaller {bf:maxlen()}.{p_end}"
			di "{err}Option {bf:force} runs it anyway."
			exit 484
		}
	}

	_nwsetobs `__net'
	_nwsyncrows `__net'
	_nwsyntax `__net', max(1)

	tempname __nw_kc __nw_agg
	mata: `__nw_kc' = nwx_kcensus(`netobj', `__cyc', `maxlen')
	foreach v of local __vars {
		capture drop `v'
		qui gen double `v' = .
	}
	local __cols ""
	local __j = 0
	foreach v of local __vars {
		local __j = `__j' + 1
		local __cols "`__cols' `=`__j' + 1'"
		label variable `v' "Number of `type's of length `=`__min' + `__j' - 1' through the node (`__net')"
	}
	// the matrix has one row per node plus a first row with the totals; columns are the lengths
	mata: st_store((1::`nodes'), tokens("`__vars'"), `__nw_kc'[|2, 1 \ `=`nodes' + 1', .|])
	mata: st_matrix("`__nw_agg'", `__nw_kc'[1, .]')
	mata: mata drop `__nw_kc'
	local __rn ""
	forvalues k = `__min'/`maxlen' {
		local __rn "`__rn' L`k'"
	}
	matrix rownames `__nw_agg' = `__rn'
	matrix colnames `__nw_agg' = count

	return scalar N = `nodes'
	return scalar maxlen = `maxlen'
	return local network "`__net'"
	return local type "`type'"
	return local generate "`generate'"
	tempname __cp
	matrix `__cp' = `__nw_agg'
	return matrix count = `__nw_agg'

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name: {res}`__net'"
		di "{hline 40}"
		di "{txt}    Census of `type's up to length `maxlen'"
		if !`__isdir' {
			di "{txt}{p 3 3 2}(undirected network: each `type' is counted once, whichever way it is traversed){p_end}"
		}
		if `__nmiss' > 0 {
			di "{txt}{p 3 3 2}(`__nmiss' missing ties treated as 0; tie values are ignored){p_end}"
		}
		di "{txt}    Length {col 16}Number{col 30}Variable"
		local __j = 0
		foreach v of local __vars {
			local __j = `__j' + 1
			di "{res}    `=`__min' + `__j' - 1' {col 16}" %-12.0g el(`__cp', `__j', 1) "{txt}{col 30}`v'"
		}
	}
end

capture mata: mata drop nwx_kcensus()
capture mata: mata drop nwx_kc_est()
mata:
// Estimated seconds of nwx_kcensus: the number of walks of the lengths 1 to maxlen (paths) or 1 to maxlen - 1 (cycles), at
// 1.7 million walks per second (measured on 60 nodes with 18 ties per node).
real scalar nwx_kc_est(pointer(class nw_def scalar) scalar p, real scalar cycle, real scalar maxlen)
{
	real matrix A
	real colvector x
	real scalar n, i, k, tot

	A = editmissing(*(p->get_matrix()), 0)
	n = rows(A)
	A = (A :!= 0)
	for (i = 1; i <= n; i++) A[i, i] = 0
	if (st_local("directed") == "false") A = (A :| A')
	x = J(n, 1, 1)
	tot = 0
	for (k = 1; k <= maxlen - cycle; k++) {
		x = A * x
		tot = tot + sum(x)
		if (tot > 1e15) break
	}
	return(tot / 1.7e6)
}
end

capture mata: mata drop nwx_kc_dfs()
mata:
// Census of the simple paths (cycle = 0, lengths 1..maxlen) or cycles (cycle = 1, lengths 2..maxlen) of a network.
// Returns a (1 + n) x K matrix: the first row the number of paths (cycles) of each length, the other rows the number
// through each node. A directed network counts each directed path or cycle once; an undirected network counts each
// path (cycle of length 3 or more) once, whichever way it is traversed. Ties are present or absent; loops are ignored.
real matrix nwx_kcensus(pointer(class nw_def scalar) scalar p, real scalar cycle, real scalar maxlen)
{
	real matrix A, cnt, nbm
	real scalar n, i, lo, K, s, undir
	real colvector onpath, path, deg

	A = editmissing(*(p->get_matrix()), 0)
	n = rows(A)
	A = (A :!= 0)
	for (i = 1; i <= n; i++) A[i, i] = 0
	undir = (st_local("directed") == "false")
	if (undir) A = (A :| A')
	lo = cycle ? 2 : 1
	K = maxlen - lo + 1
	deg = rowsum(A)
	nbm = J(n, max((max(deg), 1)), 0)
	for (i = 1; i <= n; i++) if (deg[i] > 0) nbm[i, 1..deg[i]] = select((1..n), A[i, .])
	cnt = J(1 + n, K, 0)
	onpath = J(n, 1, 0)
	path = J(maxlen + 1, 1, 0)
	for (s = 1; s <= n; s++) {
		onpath[s] = 1
		path[1] = s
		nwx_kc_dfs(nbm, deg, onpath, path, 1, maxlen, cycle, lo, s, undir, cnt)
		onpath[s] = 0
	}
	// an undirected network finds every path (cycle) twice, once from each end
	if (undir) {
		if (!cycle) cnt = cnt / 2
		else if (K >= 2) cnt[., 2..K] = cnt[., 2..K] / 2
	}
	return(cnt)
}

// Depth-first search; m = number of nodes on the path so far; path[1..m]
void nwx_kc_dfs(real matrix nbm, real colvector deg, real colvector onpath, real colvector path, real scalar m,
	real scalar maxlen, real scalar cycle, real scalar lo, real scalar s, real scalar undir, real matrix cnt)
{
	real scalar u, v, k, idx

	u = path[m]
	for (k = 1; k <= deg[u]; k++) {
		v = nbm[u, k]
		if (cycle) {
			if (v == s) {
				// closes a cycle of length m (m >= 2); in an undirected network the way back along the same tie is no cycle
				if (m >= 2 & !(m == 2 & undir)) {
					idx = m - lo + 1
					cnt[1, idx] = cnt[1, idx] + 1
					cnt[1 :+ path[|1 \ m|], idx] = cnt[1 :+ path[|1 \ m|], idx] :+ 1
				}
				continue
			}
			if (v < s | onpath[v]) continue
			if (m + 1 <= maxlen) {
				onpath[v] = 1
				path[m + 1] = v
				nwx_kc_dfs(nbm, deg, onpath, path, m + 1, maxlen, cycle, lo, s, undir, cnt)
				onpath[v] = 0
			}
		}
		else {
			if (onpath[v]) continue
			// a path with m arcs ends at v
			path[m + 1] = v
			cnt[1, m] = cnt[1, m] + 1
			cnt[1 :+ path[|1 \ m + 1|], m] = cnt[1 :+ path[|1 \ m + 1|], m] :+ 1
			if (m + 1 <= maxlen) {
				onpath[v] = 1
				nwx_kc_dfs(nbm, deg, onpath, path, m + 1, maxlen, cycle, lo, s, undir, cnt)
				onpath[v] = 0
			}
		}
	}
}
end
