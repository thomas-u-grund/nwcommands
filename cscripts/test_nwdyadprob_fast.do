cscript
* nwdyadprob, density(): the ties are drawn from the weight matrix (Mata); the way through a dataset of all dyads
* (global NW_DYADPROB_SLOW) draws the same ties for the same seed, for both kinds of sampling (no dyad needs a probability
* above one: random order and systematic sampling; otherwise the keys ln(u)/weight), directed and undirected
do unw_core.do
local nfail 0
local ncase 0
local nkeys 0
forvalues c = 1/60 {
	local n = 5 + floor(runiform()*30)
	local und = (runiform() < .5)
	local heavy = (runiform() < .3)
	local dens = .05 + runiform()*.4
	clear
	set obs `n'
	gen g = 1 + floor(runiform()*3)
	mata: x = st_data(., "g")
	mata: W = exp(1.5 :* ((x * J(1, `n', 1)) :== (J(`n', 1, 1) * x'))) :* (runiform(`n', `n') :< .7)
	if `und' mata: W = (W + W') / 2
	if `heavy' mata: W[1,2] = 400 * sum(W); W[2,1] = W[1,2]
	local u = cond(`und', "undirected", "")
	local sd = 1000 + `c'
	set seed `sd'
	capture nwdyadprob, mat(W) density(`dens') name(fastn) `u'
	local rc1 = _rc
	set seed `sd'
	global NW_DYADPROB_SLOW 1
	capture nwdyadprob, mat(W) density(`dens') name(slown) `u'
	local rc2 = _rc
	global NW_DYADPROB_SLOW
	if `rc1' != `rc2' {
		di as err "case `c': fast rc `rc1', slow rc `rc2' (n `n', und `und', heavy `heavy', density `dens')"
		local ++nfail
		capture nwdrop fastn slown
		continue
	}
	if `rc1' {
		capture nwdrop fastn slown
		continue
	}
	local ++ncase
	local nkeys = `nkeys' + `heavy'
	quietly _nwtomata fastn, mat(MF)
	quietly _nwtomata slown, mat(MS)
	mata: st_local("same", strofreal(MF == MS))
	if `same' != 1 {
		di as err "case `c': the networks differ (n `n', und `und', heavy `heavy', density `dens')"
		local ++nfail
	}
	mata: mata drop MF MS
	nwdrop fastn slown
}
di "cases compared: `ncase', failures: `nfail', with a very heavy dyad: `nkeys'"
assert `ncase' > 40
assert `nfail' == 0
