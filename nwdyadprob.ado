capture program drop nwdyadprob
program nwdyadprob
	syntax [anything(name=weightnet)],  [ weights(string) density(string) mat(string) name(string) labs(passthru) xvars undirected ntimes(integer 1) REPlace defaultstem]
	local __replace `replace'
	
	unw_defs

	if "`density'" != "" & "`weightnet'" == "" & "`mat'" == "" {
		di "{err}{p 0 0 2}Option {bf:density()} needs a weight network or {bf:mat()}: {bf:nwdyadprob} {it:weightnet}{bf:, density(}{it:#}{bf:)} places the ties with probabilities proportional to the tie values of the weight network (or of the matrix in {bf:mat()}). Without either use {help nwrandom}.{p_end}"
		exit 198
	}
	
	// BUGFIX: an unspecified name() has always been documented/expected
	// to auto-rename on collision ("dyadprob", "dyadprob_1", ...) rather
	// than require replace() - see nwrandom.ado's/nwpref.ado's own
	// identical fix (harmonisation unit 126/129/130) for the full root
	// cause. Resolved the same way: only when the caller did NOT supply
	// name(), pre-resolve the actual (possibly auto-incremented) target
	// name via nwvalidate before nwset ever sees it.
	local name_was_given = ("`name'" != "")
	if "`name'" == "" {
		local name "dyadprob"
	}
	if !`name_was_given' {
		nwvalidate `name'
		local name = r(validname)
	}
	
	// ntimes(): that many networks, named name_1, name_2, ... (as nwrandom, nwsmall, nwring and nwpref); r(netlist) lists them
	if `ntimes' < 1 {
		di "{err}{p 0 0 2}Option {bf:ntimes()} must be 1 or larger.{p_end}"
		exit 198
	}
	if `ntimes' != 1 {
		qui nwset
		local oldnetlist `r(nets)'
		local __stem "`name'"
		if !`name_was_given' {
			local __stem "dyadprob"
		}
		// nwhomophily passes its own default name on
		if "`defaultstem'" != "" {
			local __stem "`name'"
			local name_was_given 0
		}
		_nwtimesnames, stem(`__stem') times(`ntimes') given(`name_was_given') `__replace'
		forvalues i = 1/`ntimes' {
			if mod(`i', 25) == 0 {
				di in smcl as txt "...`i'"
			}
			nwdyadprob `weightnet', weights(`weights') density(`density') mat(`mat') name(`: word `i' of `__ntnames'') `labs' `xvars' `undirected' `__replace'
		}
		qui nwset
		local newnetlist `r(nets)'
		local netlist "`__ntnames'"
		mata: st_rclear()
		mata: st_global("r(netlist)", "`netlist'")
		exit
	}

	tempname m
	if "`mat'" == "" {
		local mat = "`m'"
	}
	else {
		// BUGFIX: a caller-supplied mat() used to be referenced directly
		// by its raw text everywhere below, including two in-place
		// mutation attempts (`mat' = lowertriangle(`mat')' further down,
		// and `mat' = transformIntoProbs(...)' above when combined with
		// weightnet). That only works when mat() is an actual, existing
		// Mata variable NAME - it crashes ("invalid lval", r3000) the
		// moment mat() is instead a literal expression (e.g.
		// mat(J(5,5,.5)), exactly as shown working in this command's own
		// .sthlp examples) combined with `undirected'. Copying into a
		// private tempname up front - the same pattern already used just
		// above for the "mat() unspecified" case - makes every later
		// reference (read or write) operate on a real, assignable
		// variable regardless of what kind of Mata argument the caller
		// passed.
		tempname __matcopy
		mata: `__matcopy' = (`mat')
		local mat = "`__matcopy'"
	}


	if "`weightnet'" != "" {
		_nwsyntax `weightnet', other(_wn)
		if "`density'" != "" {
			// density(): the tie values are relative weights of the dyads, used as they are (an invlogit would flatten weights above 1)
			mata: `mat' = (*`_wnnetobj'->get_matrix())
		}
		else {
			mata: `mat' = transformIntoProbs((*`_wnnetobj'->get_matrix()))
		}
	}
	if "`density'" != "" {
		capture mata: st_local("__dp_neg", strofreal(min(`mat') < 0))
		if "`__dp_neg'" == "1" {
			di "{err}{p 0 0 2}with {bf:density()} the tie values (or the values in {bf:mat()}) are relative weights of the dyads and cannot be negative.{p_end}"
			capture mata: mata drop `m'
			capture mata: mata drop `__matcopy'
			error 198
		}
	}
	
	tempname __nwnew
	mata: `__nwnew' = getNetFromProbs(`mat')
	mata: st_numscalar("r(nodes)", rows(`__nwnew' ))
	local nodes = `r(nodes)'
	
	if  "`density'" == ""{
		capture mata: `mat'
		if _rc != 0 {
			di "{err}Mata matrix `mat' not found.{txt}"
			exit _rc
		}
		else {
			mata: st_numscalar("r(matrows)", rows(`mat'))
			mata: st_numscalar("r(matcols)", cols(`mat'))
			if (`r(matrows)' != `r(matcols)') {
				// Error-code coherence pass: a malformed input matrix
				// shape, not a "network already exists" collision (the
				// `6099' this line had drifted onto by coincidence) -
				// `errMatrixShape' (6082, unw_defs.ado) already names
				// this exact situation for nwreplacemat.ado's own
				// identical check.
				di "{err}Mata matrix `mat' not square.{txt}"
				exit `errMatrixShape'
			}
			// BUGFIX: `undirected' used to apply lowertriangle() to the
			// probability matrix AFTER `__nwnew' had already been drawn
			// from the full matrix, so i->j and j->i were both drawn
			// and the final nwsym OR-ed them: each undirected tie
			// appeared with probability 1-(1-p)^2 (~2p) instead of p
			// (p=.1 on 200 nodes gave density .188). Keep only one draw
			// per unordered pair (the lower triangle) and mirror it.
			// Directed draws are untouched (same random numbers).
			if "`undirected'" != "" {
				mata: `__nwnew' = lowertriangle(`__nwnew', 0)
				mata: `__nwnew' = `__nwnew' + `__nwnew''
			}
			// BUGFIX: `weights()' is documented ("the command generates
			// a weighted network") but was accepted by `syntax' and
			// then never referenced anywhere else in this program - a
			// complete no-op; the network always came back plain
			// binary 0/1 regardless of what weights() requested.
			// Implemented using the exact same sampling pattern this
			// package's own generator siblings (nwrandom.ado/
			// nwpref.ado) already use and have had cross-validated:
			// rdiscrete() over the (standardized) requested weight
			// probabilities, one draw per potential dyad, applied as
			// an elementwise multiplier onto the realized 0/1 tie
			// matrix (so a non-tie, 0, stays 0 regardless of the
			// sampled weight).
			if "`weights'" != "" {
				tempname w
				// weights() are probabilities of the tie values 1, 2, ...; they are normalised to sum to one first (as nwrandom)
				capture mata: `w' = (`weights') :/ sum((`weights'))
				capture mata: `w' = rdiscrete(`nodes', `nodes', `w')
				if _rc != 0 {
					// BUGFIX: see nwrandom.ado's own header comment on
					// this identical block (nwrandom/nwring/nwsmall/
					// nwpref all share it too) for the full explanation -
					// this used to print the message and fall through,
					// silently producing an unweighted network while
					// claiming success.
					di "{err}Could not sample tie weights, check option {bf:weights()}.{txt}"
					exit 198
				}
				if "`undirected'" != "" {
					mata: `w' = lowertriangle(`w',0)
					mata: `w' = `w' + `w''
				}
				capture mata: `__nwnew' = `__nwnew' :* `w'
				capture mata: mata drop `w'
			}
			if "`__replace'" != "" {
				_nwdropexact `name'
			}
			nwset, mat(`__nwnew') name(`name') `labs' `xvars' nwgenerated

			if "`undirected'" != "" {
				nwsym `dyadname'
			}
		}

	}
	if "`density'" != "" & "`weights'" != "" {
		// BUGFIX: `weights()' was silently ignored here too when
		// density() is also given (a separate code path - see the
		// `density'=="" branch above for the case that's now properly
		// implemented) - implementing weighted sampling for the
		// gsample()-based path is a larger, separate undertaking (it
		// depends on an external SSC package installed at runtime, and
		// needs its own dedicated validation) not attempted in this
		// pass. An honest, clear error is a real improvement over
		// silently producing an unweighted network while claiming
		// weights() was honored.
		di "{err}{p 0 0 2}Option {bf:weights()} combined with {bf:density()} is not yet supported; specify {bf:mat()} instead of {bf:density()} to use weights().{txt}{p_end}"
		exit 198
	}
	if "`density'" != "" {
		// Generate network from weight network
		// density() draws the ties with weights from a list of ALL dyads: n*n rows. nwtoedge refuses above
		// 100,000,000 rows (10,000 nodes: about 86 bytes per dyad, 8.6 GB); stop here with the reason instead of after the dense work
		if `nodes' * `nodes' > 1e8 {
			di "{err}{p 0 0 2}density() weights all `=`nodes'*(`nodes'-1)' dyads of the `nodes' nodes (more than 100,000,000 rows; the matrices need about 86 bytes per dyad, 8.6 GB at 10,000 nodes). Above 10,000 nodes use nwrandom or nwset with ties you generate yourself.{p_end}"
			exit `errDenseTooLarge'
		}
		preserve
		// the helper network _tempdyad must not outlive this call on ANY
		// exit path: a failed call used to leave it behind, so the next
		// call stopped with r(483) (network already exists). Remove a
		// leftover of an earlier failure, run the body under capture, drop
		// the helper in every case and then pass the error on.
		// the helper network has a temporary name: a network of the user is never dropped
		tempname __nwdptmp
		_nwdropexact `__nwdptmp'
		capture noisily {
		nwset, mat(`mat') name(`__nwdptmp')
		nwreplace `__nwdptmp' = `__nwdptmp' * 10
		// The ties are drawn from the weight matrix itself (nwdp_draw: the same draws as below, in the same order, so
		// the same seed gives the same network), not from a Stata dataset with one row for each of the n*(n-1) dyads.
		// The way through the dataset (global NW_DYADPROB_SLOW, or a weight that is missing) is kept below.
		local __nwdp_fb = ("$NW_DYADPROB_SLOW" != "")
		if !`__nwdp_fb' {
			tempname __densemat
			_nwsyntax `__nwdptmp', max(1) other(td)
			local ties = `nodes' * (`nodes' -1) * `density'
			if "`undirected'" != "" {
				local ties = `ties' / 2
			}
			local __nwdp_status 0
			mata: `__densemat' = nwdp_draw((*`tdnetobj'->get_matrix()), `tdnetobj'->get_nodenames(), ("`undirected'" != ""), `ties')
			if `__nwdp_status' == 1 {
				noi di "{err}Not enough non-zero weights to generate `ties' ties"
				mata: mata drop `__densemat'
				nwdrop `__nwdptmp'
				error 198
			}
			if `__nwdp_status' == 2 {
				mata: mata drop `__densemat'
				nwdrop `__nwdptmp'
				error 198
			}
			if `__nwdp_status' == 3 {
				capture mata: mata drop `__densemat'
				local __nwdp_fb 1
			}
			else {
				if `__nwdp_status' == 5 {
					noi di "{txt}{p 0 0 2}(some dyads have so much weight that the ties are drawn one after the other, each with probability proportional to the weight){p_end}"
				}
				if "`undirected'" != "" {
					mata: `__densemat' = `__densemat' :+ `__densemat''
					mata: `__densemat' = (`__densemat' :> 0)
				}
			}
		}
		if `__nwdp_fb' {
			nwtoedge `__nwdptmp', full aggregate

			if "`undirected'" != "" {
				replace `__nwdptmp' = 0 if `nw_alter' <= `nw_ego'
			}

			local ties = `nodes' * (`nodes' -1) * `density'
			if "`undirected'" != "" {
				local ties = `ties' / 2
			}
			qui gen _nonzero = (`__nwdptmp' > 0)
			qui sum _nonzero
			if `r(sum)' < `ties' {
				// BUGFIX: was a bare `exit' (no return code) after dropping
				// the never-completed target network - the message printed
				// but the command returned rc==0 as if nothing were wrong,
				// with no network actually created (same disguised-silent-
				// failure class already fixed elsewhere in this package,
				// see nwrandom.ado's own header comment on its sibling
				// "Could not sample tie weights" bug).
				noi di "{err}Not enough non-zero weights to generate `ties' ties"
				nwdrop `__nwdptmp'
				error 198
			}
			qui drop if `nw_ego' == `nw_alter'
			// a draw of all ties at once with probabilities proportional to the weights exists only when no dyad would
			// need a probability above one; otherwise the ties are drawn one after the other, each with probability
			// proportional to the weight among the dyads not yet drawn (the keys ln(u)/weight, the largest first)
			tempvar __w __key __order
			qui gen double `__w' = `__nwdptmp'
			qui sum `__w'
			if r(max) * `ties' <= r(sum) {
				_nwgsample `ties' [aweight=`__nwdptmp'], generate(link)
			}
			else {
				noi di "{txt}{p 0 0 2}(some dyads have so much weight that the ties are drawn one after the other, each with probability proportional to the weight){p_end}"
				qui gen long `__order' = _n
				qui gen double `__key' = ln(runiform()) / `__w' if `__w' > 0
				sort `__key'
				qui count if `__key' < .
				local __npos = r(N)
				qui gen byte link = `__key' < . & _n > `__npos' - floor(`ties')
				sort `__order'
			}
			// REAL BUG FOUND AND FIXED (docs/ROADMAP.md's own tracked
			// nwhomophily investigation - "homophily(2) and homophily(-2)
			// produce identical output"): this used to hand the selected
			// dyads (`link'==1) to `nwfromedge `nw_ego' `nw_alter' link,
			// name(...)' to build the final network - but `nw_ego'/`nw_alter'
			// here are plain NUMERIC node identifiers (this branch's own
			// `_tempdyad' network was built with no explicit labs(), so
			// nwtoedge's own output carries bare numeric labels), and
			// nwfromedge's own node-ordering assigns each DISTINCT label a
			// position by STRING sort, not numeric sort - confirmed directly
			// (a 20-node network came back node-ordered "n1 n10 n11 ... n19
			// n2 n20 n3 ..."). The weighted sampling above (gsample) was
			// ALSO independently confirmed correct on its own terms (the
			// selected dyads' own mean weight is several times the
			// unselected dyads' mean, exactly as intended) - the bug was
			// entirely in this final reconstruction step silently scrambling
			// which node ends up at which position, decoupling the result
			// from the caller's own original attribute data (nwhomophily's
			// `grp' variable, in observation order) even though the
			// underlying tie-selection mechanism worked correctly the whole
			// time. Fixed by reconstructing the result as a plain matrix
			// directly (Mata `M[ego,alter]=1' per selected row, undirected
			// mirrored) and `nwset, mat()' - matching this SAME program's
			// own already-correct sibling branch just above (the
			// `"`density'"==""' / `mat()'-only path), which already builds
			// its own result this way rather than through nwfromedge, for
			// exactly this reason.
			tempname __densemat
			mata: `__densemat' = J(`nodes', `nodes', 0)
			// `_tempdyad' (just above, `nwset, mat(`mat') name(_tempdyad)'
			// with no explicit labs()) gets nwset's own default node labels
			// - confirmed directly this is "n" + position (e.g. "n1".."n20"
			// for a 20-node network), never bare numeric strings - so the
			// leading "n" is stripped before strtoreal() converts the
			// remainder back to the position it always encodes.
			// (2026-10-01) Labels are mapped back to positions through
			// `_tempdyad''s own node names rather than by stripping the
			// leading "n": nwset now gives an unlabelled network the labels
			// of the rows in the data when the sizes match (e.g. glasgow's
			// n1, n10, n11, ...), so a label no longer encodes a position.
			_nwsyntax `__nwdptmp', max(1) other(td)
			mata: __nwdp_ego = _nwdp_index(st_sdata(., "`nw_ego'"), `tdnetobj'->get_nodenames())
			mata: __nwdp_alt = _nwdp_index(st_sdata(., "`nw_alter'"), `tdnetobj'->get_nodenames())
			mata: __nwdp_link = st_data(., "link")
			mata: __nwdp_sel = selectindex(__nwdp_link :== 1)
			mata: for (__nwdp_i=1; __nwdp_i<=rows(__nwdp_sel); __nwdp_i++) `__densemat'[__nwdp_ego[__nwdp_sel[__nwdp_i]], __nwdp_alt[__nwdp_sel[__nwdp_i]]] = 1
			if "`undirected'" != "" {
				mata: `__densemat' = `__densemat' :+ `__densemat''
				mata: `__densemat' = (`__densemat' :> 0)
			}
			mata: mata drop __nwdp_ego __nwdp_alt __nwdp_link __nwdp_sel __nwdp_i
		}
		nwdrop `__nwdptmp'
		// the network is declared on the node data, not on the edge list
		// held while preserved, so that it gets the same node labels as
		// `_tempdyad' did and the rows are not re-sorted on restore
		restore
		if "`__replace'" != "" {
			_nwdropexact `name'
		}
		nwset, mat(`__densemat') name(`name') `labs' `xvars' nwgenerated
		mata: mata drop `__densemat'
		}
		local __nwdp_rc = _rc
		_nwdropexact `__nwdptmp'
		capture mata: mata drop `__densemat'
		if `__nwdp_rc' != 0 {
			exit `__nwdp_rc'
		}
	}
	
	if "`undirected'" != "" {
		nwsym 
	}
	if "`xvars'" == "" {
		nwload, xvars
	}
	else {
		nwload, keepuser
	}

	capture mata: mata drop `__nwnew'
	capture mata: mata drop `__matcopy'
	capture mata: mata drop `m'
	capture confirm number 0
end

capture mata: mata drop getNetFromProbs()
capture mata: mata drop transformIntoProbs()
capture mata: mata drop _nwdp_index()

mata:
real matrix getNetFromProbs(real matrix probs) {
	real matrix net
	real scalar nodes
	
	net = J(rows(probs), rows(probs), 0)
	if (rows(probs) == cols(probs)) {
		nodes = rows(probs)
		// a missing probability is no tie (to Mata a missing value is larger than every number)
		net = (runiform(rows(probs), cols(probs)):<= editmissing(probs, 0))	
		_diag(net, 0)
	}
	return(net)
}

real colvector _nwdp_index(string colvector lab, string rowvector names) {
	transmorphic A
	real colvector idx
	real scalar i

	A = asarray_create()
	for (i = 1; i <= cols(names); i++) asarray(A, names[i], i)
	idx = J(rows(lab), 1, .)
	for (i = 1; i <= rows(lab); i++) idx[i] = asarray(A, lab[i])
	return(idx)
}

real matrix transformIntoProbs(real matrix net) {
	if (max(net) > 1 | min(net) < 0) {
		net = invlogit(net)
		_diag(net,0)
	}
	return(net)
}
end

capture mata: mata drop nwdp_draw()
mata:
// The dyads of a weight matrix drawn as nwdyadprob, density() has always drawn them: the list of all dyads sorted by the
// names of the two nodes (as text), without the diagonal (undirected: only the dyads whose second name comes after the
// first), the random order and the systematic sampling of _nwgsample when no dyad needs a probability above one, the
// keys ln(u)/weight otherwise. Returns the matrix with a 1 for each drawn dyad. __nwdp_status: 0 drawn, 1 not enough
// weights above zero, 2 an error of the sampling (message shown), 3 not done here (a missing weight: use the dataset),
// 5 drawn with the keys.
real matrix nwdp_draw(real matrix W0, string rowvector names, real scalar und, real scalar ties)
{
	real scalar n, N, a, b, k, nz, z, m, wmax, wsum, nn, npos, u
	real colvector p, w, P, UB, R, f, o, sel, key, idx, link, ea, ra, rowv, cnt, pts
	real scalar lo, hi, mid
	real matrix Wp, res

	n = rows(W0)
	st_local("__nwdp_status", "0")
	if (n < 3) {
		st_local("__nwdp_status", "3")
		return(J(0, 0, .))
	}
	p = order(names', 1)
	Wp = W0[p, p] * 10
	// the diagonal of the list of all dyads is missing (it counts as above zero); undirected: only dyads with the
	// second name after the first have a weight
	nz = 0
	N = n * (n - 1)
	w = J(N, 1, 0)
	for (a = 1; a <= n; a++) {
		// the row of the first node: the weights to the others, in the order of the names
		if (a == 1) rowv = Wp[|1, 2 \ 1, n|]'
		else if (a == n) rowv = Wp[|n, 1 \ n, n - 1|]'
		else rowv = (Wp[|a, 1 \ a, a - 1|], Wp[|a, a + 1 \ a, n|])'
		if (und) {
			if (a > 1) rowv[|1 \ a - 1|] = J(a - 1, 1, 0)
			if (a < n) nz = nz + sum(missing(rowv[|a \ n - 1|]) :| rowv[|a \ n - 1|] :> 0)
		}
		else nz = nz + 1 + sum(missing(rowv) :| rowv :> 0)
		w[|(a - 1) * (n - 1) + 1 \ a * (n - 1)|] = rowv
	}
	if (nz < ties) {
		st_local("__nwdp_status", "1")
		return(J(0, 0, .))
	}
	Wp = J(0, 0, .)
	if (hasmissing(w)) {
		st_local("__nwdp_status", "3")
		return(J(0, 0, .))
	}
	wmax = max(w)
	wsum = sum(w)
	res = J(n, n, 0)
	if (wmax * ties <= wsum) {
		nn = round(ties)
		if (wsum == 0) {
			errprintf("weights all zero\n")
			st_local("__nwdp_status", "2")
			return(J(0, 0, .))
		}
		if (nn > N) {
			errprintf("n may not be larger than rows(w)\n")
			st_local("__nwdp_status", "2")
			return(J(0, 0, .))
		}
		P = order(uniform(N, 2), (1, 2))
		UB = w[P] / colsum(w) * nn
		z = colsum(UB :> 1)
		if (z == 1) {
			errprintf("1 case has w_i*n/sum(w)>1\n")
			st_local("__nwdp_status", "2")
			return(J(0, 0, .))
		}
		if (z > 1) {
			errprintf("%g cases have w_i*n/sum(w)>1\n", z)
			st_local("__nwdp_status", "2")
			return(J(0, 0, .))
		}
		UB = runningsum(UB)
		u = uniform(1, 1)
		// the points u, u+1, ..., u+nn-1 fall in the bins of the cumulated weights: a point is in the first bin whose
		// bound is not below it (points beyond the last bound are in no bin)
		pts = (nn > 0 ? runningsum((u \ J(max((nn - 1, 0)), 1, 1))) : J(0, 1, 0))
		cnt = J(N, 1, 0)
		for (k = 1; k <= rows(pts); k++) {
			if (pts[k] > UB[N]) continue
			lo = 1; hi = N
			while (lo < hi) {
				mid = floor((lo + hi) / 2)
				if (UB[mid] >= pts[k]) hi = mid
				else lo = mid + 1
			}
			cnt[lo] = cnt[lo] + 1
		}
		link = J(N, 1, 0)
		link[P] = cnt
		sel = selectindex(link :== 1)
	}
	else {
		st_local("__nwdp_status", "5")
		idx = selectindex(w :> 0)
		key = ln(uniform(rows(idx), 1)) :/ w[idx]
		npos = rows(idx)
		o = order(key, 1)
		m = floor(ties)
		if (npos == 0 | m <= 0) sel = J(0, 1, .)
		else sel = idx[o[|max((npos - m, 0)) + 1 \ npos|]]
	}
	for (k = 1; k <= rows(sel); k++) {
		a = ceil(sel[k] / (n - 1))
		b = sel[k] - (a - 1) * (n - 1)
		if (b >= a) b = b + 1
		res[p[a], p[b]] = 1
	}
	return(res)
}
end
