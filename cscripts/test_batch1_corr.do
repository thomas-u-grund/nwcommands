cscript

* nwcorrelate (node mode) and nwsimilar type(pearson): a pair in which the profile of one node, with the cells of the pair removed,
* is constant has no correlation (missing), as in R's cor(). Reference: cscripts/ref/batch1_ref.R (cor() of the profiles excluding
* the cells (i,j) and (j,i)), 1e-9. Run from the repository root.
do unw_core.do

capture mata: mata drop tb1_csv()
capture mata: mata drop tb1_cmp()
mata:
real matrix tb1_csv(string scalar f)
{
	string colvector L
	real matrix M
	real scalar i
	L = cat(f)
	M = J(rows(L), cols(strtoreal(tokens(subinstr(L[1], ",", " ")))), .)
	for (i = 1; i <= rows(L); i++) M[i, .] = strtoreal(tokens(subinstr(L[i], ",", " ")))
	return(M)
}
// off-diagonal agreement of two matrices, missing = missing
real scalar tb1_cmp(real matrix A, real matrix B, real scalar tol)
{
	real matrix off
	off = J(rows(A), cols(A), 1) - I(rows(A))
	return(sum((((A :>= .) :!= (B :>= .)) :| ((A :< .) :& (B :< .) :& (abs(A :- B) :> tol))) :& off))
}
end

local fx cscripts/batch1_fixture
foreach m in AC AU AD {
	mata: M_`m' = tb1_csv("`fx'/`m'.csv")
}

capture program drop _tb1_chk
program _tb1_chk
	args netname ref label tol
	tempname T
	nwtomata `netname', mat(`T')
	mata: st_numscalar("__bad", tb1_cmp(`T', tb1_csv("cscripts/batch1_fixture/`ref'.csv"), `tol'))
	mata: st_numscalar("__nmiss", sum(tb1_csv("cscripts/batch1_fixture/`ref'.csv") :>= .))
	if scalar(__bad) != 0 {
		di as err "FAIL: `label' (" scalar(__bad) " cells differ from R)"
		exit 9
	}
	di as txt "PASS: `label' (" scalar(__nmiss) " missing cells in R, same in ours)"
end

nwclear
nwset, mat(M_AC) undirected name(AC) nooutput
nwset, mat(M_AU) undirected name(AU) nooutput
nwset, mat(M_AD) directed name(AD) nooutput

nwcorrelate AC, name(cAC) 
_tb1_chk cAC ref_corr_AC_out "nwcorrelate AC outgoing = R" 1e-9
nwcorrelate AU, name(cAU)
_tb1_chk cAU ref_corr_AU_out "nwcorrelate AU outgoing = R" 1e-9
nwcorrelate AD, name(cADi) context(incoming)
_tb1_chk cADi ref_corr_AD_inc "nwcorrelate AD incoming = R" 1e-9
nwcorrelate AD, name(cADb) context(both)
_tb1_chk cADb ref_corr_AD_both "nwcorrelate AD both = R" 1e-9

* the same with the Mata code (no native kernel)
global NW_NOFASTKERNELS 1
nwcorrelate AC, name(mAC)
_tb1_chk mAC ref_corr_AC_out "Mata path, AC outgoing = R" 1e-9
nwcorrelate AD, name(mADb) context(both)
_tb1_chk mADb ref_corr_AD_both "Mata path, AD both = R" 1e-9
global NW_NOFASTKERNELS

* nwsimilar pearson goes through nwcorrelate
nwsimilar AC, name(sAC)
_tb1_chk sAC ref_corr_AC_out "nwsimilar pearson AC = R" 1e-9

* nwsimilar type(pearson) of a network of more than 7,000 nodes says why it stops
qui nwrandom 7500, prob(0.001) undirected name(big)
capture noisily nwsimilar big, name(sbig)
if _rc != 484 {
	di as err "FAIL: nwsimilar at 7,500 nodes returned " _rc " instead of 484"
	exit 9
}
di as txt "PASS: nwsimilar pearson above 7,000 nodes stops with r(484) and a message"
