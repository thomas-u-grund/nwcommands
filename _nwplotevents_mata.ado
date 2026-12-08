* version 1.0.0 _nwplotevents_mata - Mata function of nwplotevents (selection and ordering of the actors of an event plot)
* Copyright (C) 2026 Thomas U. Grund
* This file is part of nwcommands (GPL-3, see the file LICENSE).
* The Mata code lives here (not in the nwcommands library). nwplotevents runs this file whenever nwpe_prep() is not in memory.
mata:

void nwpe_prep(real scalar code, real scalar topk, real scalar maxlab, string colvector nm)
{
	real matrix E
	real colvector act, first, ok, ids, o, pos, inset, ev1, ev2
	real scalar n, N, i, K, stride, j
	string scalar lab, q
	n = rows(nm)
	E = st_data(., ("_s", "_r", "_t"))
	N = rows(E)
	ok = J(N, 1, 1)
	if (topk < .) {
		act = J(n, 1, 0)
		for (i = 1; i <= N; i++) {
			act[E[i, 1]] = act[E[i, 1]] + 1
			act[E[i, 2]] = act[E[i, 2]] + 1
		}
		ids = select(1::n, act :> 0)
		if (rows(ids) > topk) {
			o = order((-act[ids], ids), (1, 2))
			ids = ids[o[1::topk]]
			inset = J(n, 1, 0)
			inset[ids] = J(rows(ids), 1, 1)
			ok = inset[E[., 1]] :* inset[E[., 2]]
		}
	}
	act = J(n, 1, 0)
	first = J(n, 1, .)
	for (i = 1; i <= N; i++) {
		if (ok[i]) {
			for (j = 1; j <= 2; j++) {
				act[E[i, j]] = act[E[i, j]] + 1
				if (first[E[i, j]] >= . | E[i, 3] < first[E[i, j]]) first[E[i, j]] = E[i, 3]
			}
		}
	}
	ids = select(1::n, act :> 0)
	K = rows(ids)
	st_local("nnodes", strofreal(n))
	st_local("nact", strofreal(K))
	st_store(., st_addvar("byte", "_ok"), ok)
	if (K == 0) return
	if (code == 1) o = order((-act[ids], ids), (1, 2))
	else if (code == 2) o = order((first[ids], ids), (1, 2))
	else if (code == 3) o = order((nm[ids], strofreal(ids, "%12.0f")), (1, 2))
	else o = 1::K
	ids = ids[o]
	pos = J(n, 1, .)
	pos[ids] = 1::K
	st_store(., st_addvar("double", ("_ps", "_pr")), (pos[E[., 1]], pos[E[., 2]]))
	q = char(34)
	stride = ceil(K / max((maxlab, 1)))
	lab = ""
	if (maxlab > 0) {
		for (j = 1; j <= K; j = j + stride) lab = lab + strofreal(j) + " " + q + nm[ids[j]] + q + " "
	}
	st_local("ylab", lab)
	st_local("alist", invtokens((nm[ids])'))
}
end
