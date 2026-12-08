cscript

* nw2level (network-level indices of a two-mode network) against R bipartite 2.24 (bipartite::networklevel, index = "ALLBUTDD" plus the
* group-level indices of grouplevel()).  The numbers were computed once with Rscript (see the data sets below) and are fixed here:
*   safariland (Safariland, 9 x 27, counts), vazarr (10 x 29, counts), tiefree (a 9 x 12 Poisson web with no tied degrees, so that the
*   extinction sequence of method "degree" is the same in every run), safarifrac (Safariland / 1.7: non-integer weights), davis (Southern
*   women, 18 x 14, binary, taken from data/davis).
* All indices except Fisher alpha (R solves with uniroot, 1e-4), extinction slope and robustness (R: nls with convergence 1e-5 and
* integrate() with tolerance 1e-4) agree to 1e-6.  The random extinction sequences cannot agree number for number; they are compared with an
* R run of 1500 repetitions at 0.15 (slope) and 0.03 (robustness).  H2' of vazarr takes one of two values in R (random tie breaking).
* Run from the repository root.  Prints "test_nw2level: all passed" or the failing checks and exits with an error.
clear all
set more off
qui do unw_core.do

capture program drop _chk
program _chk
	args ok label
	if `ok' {
		di "  ok:   `label'"
	}
	else {
		di as err "  FAIL: `label'"
		global NL_FAILS = $NL_FAILS + 1
	}
end
global NL_FAILS 0

* both missing, or equal within tol
capture program drop _near
program _near
	args a b tol label
	if missing(`b') {
		_chk `=missing(`a')' "`label' (`a' against missing)"
	}
	else {
		_chk `=(abs(`a' - `b') < `tol')' "`label' (`a' against `b')"
	}
end

capture program drop _mk
program _mk
	args nm
	nw2set, mat(X) name(`nm')
end


* ---- safariland
nwclear
mata: X = J(9, 27, 0)
mata: X[1, .] = (673,0,110,0,0,0,0,0,0,4,0,0,0,0,1,0,0,0,0,0,0,0,0,1,0,0,1)
mata: X[2, .] = (0,154,0,0,5,7,1,3,8,1,1,0,0,4,0,0,0,4,0,1,6,1,1,3,4,4,0)
mata: X[3, .] = (0,0,0,0,0,0,0,0,0,0,0,0,0,0,15,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[4, .] = (0,67,0,0,5,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[5, .] = (0,0,6,0,4,0,2,0,0,0,0,0,0,3,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[6, .] = (0,0,0,0,0,0,0,0,0,0,0,8,1,0,0,2,0,0,9,0,0,0,0,0,0,0,0)
mata: X[7, .] = (0,0,0,2,0,0,3,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[8, .] = (0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[9, .] = (0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,3,0,0,0,0,0,0,0,0,0,0)
_mk safariland
nw2level safariland, higher(1) seed(11) reps(1500) silent
_near r(connectance) 0.160493827160494 1e-6 "safariland connectance"
_near r(webasym) 0.5 1e-6 "safariland webasym"
_near r(linksper) 1.08333333333333 1e-6 "safariland linksper"
_near r(ncompart) 2 1e-6 "safariland ncompart"
_near r(compdiv) 1.49621914760852 1e-6 "safariland compdiv"
_near r(clustcoef) 0.111111111111111 1e-6 "safariland clustcoef"
_near r(clustcoef_hl) 0.153097345132743 1e-6 "safariland clustcoef_hl"
_near r(clustcoef_ll) 0.281678138315306 1e-6 "safariland clustcoef_ll"
_near r(nodf) 24.5478036175711 1e-6 "safariland nodf"
_near r(wnodf) 11.6063738156761 1e-6 "safariland wnodf"
_near r(specrad) 681.944966550322 1e-6 "safariland specrad"
_near r(isa) 0.3907265681614 1e-6 "safariland isa"
_near r(sa) -0.163313837944084 1e-6 "safariland sa"
_near r(linkdens) 1.60253735766974 1e-6 "safariland linkdens"
_near r(wconn) 0.0445149266019373 1e-6 "safariland wconn"
_near r(fisher) 7.83381271204088 1e-4 "safariland fisher"
_near r(shannon) 1.58249026735495 1e-6 "safariland shannon"
_near r(interevenness) 0.288088943420334 1e-6 "safariland interevenness"
_near r(alatalo) 0.409819466996989 1e-6 "safariland alatalo"
_near r(h2) 0.853730724291418 1e-6 "safariland h2"
_near r(nspecies_hl) 27 1e-6 "safariland nspecies_hl"
_near r(nspecies_ll) 9 1e-6 "safariland nspecies_ll"
_near r(shared_hl) 0.472934472934473 1e-6 "safariland shared_hl"
_near r(shared_ll) 0.444444444444444 1e-6 "safariland shared_ll"
_near r(wclustcoef_hl) 0.381096720859741 1e-6 "safariland wclustcoef_hl"
_near r(wclustcoef_ll) 0.0606598171828418 1e-6 "safariland wclustcoef_ll"
_near r(nicheoverlap_hl) 0.327764606960948 1e-6 "safariland nicheoverlap_hl"
_near r(nicheoverlap_ll) 0.0479450383203223 1e-6 "safariland nicheoverlap_ll"
_near r(togetherness_hl) 0.160683760683761 1e-6 "safariland togetherness_hl"
_near r(togetherness_ll) 0.0352941176470588 1e-6 "safariland togetherness_ll"
_near r(cscore_hl) 0.561609686609687 1e-6 "safariland cscore_hl"
_near r(cscore_ll) 0.770424836601307 1e-6 "safariland cscore_ll"
_near r(vratio_hl) 0.580645161290323 1e-6 "safariland vratio_hl"
_near r(vratio_ll) 6.49285714285714 1e-6 "safariland vratio_ll"
_near r(discrepancy_hl) 21 1e-6 "safariland discrepancy_hl"
_near r(discrepancy_ll) 16 1e-6 "safariland discrepancy_ll"
_near r(partnerdiv_hl) 0.176867492542788 1e-6 "safariland partnerdiv_hl"
_near r(partnerdiv_ll) 0.608961980933582 1e-6 "safariland partnerdiv_ll"
_near r(generality_hl) 1.24808505943718 1e-6 "safariland generality_hl"
_near r(generality_ll) 1.95698965590231 1e-6 "safariland generality_ll"
_near r(fc_hl) 1683.80420724767 1e-6 "safariland fc_hl"
_near r(fc_ll) 1627.11857339565 1e-6 "safariland fc_ll"
_near r(extslope_hl) 2.64238185227306 0.15 "safariland extslope_hl"
_near r(extslope_ll) 1.3300112721817 0.15 "safariland extslope_ll"
_near r(robustness_hl) 0.682714087730917 0.03 "safariland robustness_hl"
_near r(robustness_ll) 0.463429518170898 0.03 "safariland robustness_ll"

* ---- vazarr
nwclear
mata: X = J(10, 29, 0)
mata: X[1, .] = (85,0,26,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[2, .] = (0,4,1,30,0,2,4,4,2,15,1,12,0,0,5,0,1,0,3,1,2,3,1,0,0,0,1,1,0)
mata: X[3, .] = (94,0,79,0,0,0,23,0,0,0,9,0,0,27,0,0,0,0,0,0,0,0,0,0,3,3,0,0,1)
mata: X[4, .] = (0,15,0,0,13,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[5, .] = (0,7,0,10,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[6, .] = (0,8,0,0,0,1,0,0,0,1,1,0,1,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,0)
mata: X[7, .] = (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,0,0,0,0,0,0,0,0,0,0,0)
mata: X[8, .] = (0,0,0,0,5,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[9, .] = (0,0,0,0,0,0,0,0,2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[10, .] = (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,5,0,0,0,0,0,0,0,0,0,0,0,0,0)
_mk vazarr
nw2level vazarr, higher(1) seed(11) reps(1500) silent
_near r(connectance) 0.148275862068966 1e-6 "vazarr connectance"
_near r(webasym) 0.487179487179487 1e-6 "vazarr webasym"
_near r(linksper) 1.1025641025641 1e-6 "vazarr linksper"
_near r(ncompart) 3 1e-6 "vazarr ncompart"
_near r(compdiv) 1.49447152497856 1e-6 "vazarr compdiv"
_near r(clustcoef) 0.1 1e-6 "vazarr clustcoef"
_near r(clustcoef_hl) 0.220970873786408 1e-6 "vazarr clustcoef_hl"
_near r(clustcoef_ll) 0.273384666889856 1e-6 "vazarr clustcoef_ll"
_near r(nodf) 29.5362158167036 1e-6 "vazarr nodf"
_near r(wnodf) 15.8536585365854 1e-6 "vazarr wnodf"
_near r(specrad) 151.927779650444 1e-6 "vazarr specrad"
_near r(isa) 0.292710540233753 1e-6 "vazarr isa"
_near r(sa) -0.177179329380542 1e-6 "vazarr sa"
_near r(linkdens) 3.15098603999101 1e-6 "vazarr linkdens"
_near r(wconn) 0.0807945138459232 1e-6 "vazarr wconn"
_near r(fisher) 11.159157741936 1e-4 "vazarr fisher"
_near r(shannon) 2.7954557089419 1e-6 "vazarr shannon"
_near r(interevenness) 0.49303605259357 1e-6 "vazarr interevenness"
_near r(alatalo) 0.588943505283746 1e-6 "vazarr alatalo"
_chk `=(abs(r(h2) - 0.609006) < 1e-6 | abs(r(h2) - 0.6089175) < 1e-6)' "vazarr h2: r(h2) is one of the two values of R"
_near r(nspecies_hl) 29 1e-6 "vazarr nspecies_hl"
_near r(nspecies_ll) 10 1e-6 "vazarr nspecies_ll"
_near r(shared_hl) 0.534482758620689 1e-6 "vazarr shared_hl"
_near r(shared_ll) 0.422222222222222 1e-6 "vazarr shared_ll"
_near r(wclustcoef_hl) 0.36120322122217 1e-6 "vazarr wclustcoef_hl"
_near r(wclustcoef_ll) 0.0527836263036772 1e-6 "vazarr wclustcoef_ll"
_near r(nicheoverlap_hl) 0.330066043083522 1e-6 "vazarr nicheoverlap_hl"
_near r(nicheoverlap_ll) 0.0901508697401021 1e-6 "vazarr nicheoverlap_ll"
_near r(togetherness_hl) 0.171490147783251 1e-6 "vazarr togetherness_hl"
_near r(togetherness_ll) 0.0292397660818713 1e-6 "vazarr togetherness_ll"
_near r(cscore_hl) 0.509202244116037 1e-6 "vazarr cscore_hl"
_near r(cscore_ll) 0.812207602339181 1e-6 "vazarr cscore_ll"
_near r(vratio_hl) 0.649350649350649 1e-6 "vazarr vratio_hl"
_near r(vratio_ll) 8.36962750716333 1e-6 "vazarr vratio_ll"
_near r(discrepancy_hl) 21 1e-6 "vazarr discrepancy_hl"
_near r(discrepancy_ll) 18 1e-6 "vazarr discrepancy_ll"
_near r(partnerdiv_hl) 0.565489926819686 1e-6 "vazarr partnerdiv_hl"
_near r(partnerdiv_ll) 1.30243843303156 1e-6 "vazarr partnerdiv_ll"
_near r(generality_hl) 1.84275027755078 1e-6 "vazarr generality_hl"
_near r(generality_ll) 4.45922180243123 1e-6 "vazarr generality_ll"
_near r(fc_hl) 407.444889539884 1e-6 "vazarr fc_hl"
_near r(fc_ll) 375.009261778046 1e-6 "vazarr fc_ll"
_near r(extslope_hl) 2.09209833639388 0.15 "vazarr extslope_hl"
_near r(extslope_ll) 1.32873011540955 0.15 "vazarr extslope_ll"
_near r(robustness_hl) 0.6397219999718 0.03 "vazarr robustness_hl"
_near r(robustness_ll) 0.47435500493178 0.03 "vazarr robustness_ll"

* ---- tiefree
nwclear
mata: X = J(9, 12, 0)
mata: X[1, .] = (0,0,2,1,1,0,2,1,1,0,0,1)
mata: X[2, .] = (1,2,1,1,1,0,0,1,1,1,0,0)
mata: X[3, .] = (3,0,0,0,2,0,0,0,0,1,0,0)
mata: X[4, .] = (1,1,1,2,1,1,2,1,1,1,2,3)
mata: X[5, .] = (3,2,1,0,0,1,0,2,2,2,1,1)
mata: X[6, .] = (1,2,1,3,3,0,1,1,1,1,2,0)
mata: X[7, .] = (2,1,1,1,1,0,0,1,1,0,1,0)
mata: X[8, .] = (1,0,1,3,1,2,1,0,1,0,0,0)
mata: X[9, .] = (1,1,0,0,1,0,0,1,0,0,1,0)
_mk tiefree
nw2level tiefree, higher(1) extinct(degree) seed(11) reps(1500) silent
_near r(connectance) 0.638888888888889 1e-6 "tiefree connectance"
_near r(webasym) 0.142857142857143 1e-6 "tiefree webasym"
_near r(linksper) 3.28571428571429 1e-6 "tiefree linksper"
_near r(ncompart) 1 1e-6 "tiefree ncompart"
_near r(compdiv) . 1e-6 "tiefree compdiv"
_near r(clustcoef) 0.666666666666667 1e-6 "tiefree clustcoef"
_near r(clustcoef_hl) 0.689814814814815 1e-6 "tiefree clustcoef_hl"
_near r(clustcoef_ll) 0.7109375 1e-6 "tiefree clustcoef_ll"
_near r(nodf) 74.1518829754124 1e-6 "tiefree nodf"
_near r(wnodf) 17.9400093370682 1e-6 "tiefree wnodf"
_near r(specrad) 10.2314082438213 1e-6 "tiefree specrad"
_near r(isa) 0.0175724637681159 1e-6 "tiefree isa"
_near r(sa) -0.0500144824242371 1e-6 "tiefree sa"
_near r(linkdens) 6.80401558510388 1e-6 "tiefree linkdens"
_near r(wconn) 0.324000742147804 1e-6 "tiefree wconn"
_near r(fisher) 109.916175034327 1e-4 "tiefree fisher"
_near r(shannon) 4.14174989341759 1e-6 "tiefree shannon"
_near r(interevenness) 0.884586461272992 1e-6 "tiefree interevenness"
_near r(alatalo) 0.902703068380798 1e-6 "tiefree alatalo"
_near r(h2) 0.132596083387895 1e-6 "tiefree h2"
_near r(nspecies_hl) 12 1e-6 "tiefree nspecies_hl"
_near r(nspecies_ll) 9 1e-6 "tiefree nspecies_ll"
_near r(shared_hl) 3.90909090909091 1e-6 "tiefree shared_hl"
_near r(shared_ll) 5.02777777777778 1e-6 "tiefree shared_ll"
_near r(wclustcoef_hl) 0.984292069335788 1e-6 "tiefree wclustcoef_hl"
_near r(wclustcoef_ll) 0.971144710207791 1e-6 "tiefree wclustcoef_ll"
_near r(nicheoverlap_hl) 0.583844216076471 1e-6 "tiefree nicheoverlap_hl"
_near r(nicheoverlap_ll) 0.547320938043253 1e-6 "tiefree nicheoverlap_ll"
_near r(togetherness_hl) 0.237878787878788 1e-6 "tiefree togetherness_hl"
_near r(togetherness_ll) 0.191269841269841 1e-6 "tiefree togetherness_ll"
_near r(cscore_hl) 0.368476430976431 1e-6 "tiefree cscore_hl"
_near r(cscore_ll) 0.320692082388511 1e-6 "tiefree cscore_ll"
_near r(vratio_hl) 1.69135802469136 1e-6 "tiefree vratio_hl"
_near r(vratio_ll) 2.65263157894737 1e-6 "tiefree vratio_ll"
_near r(discrepancy_hl) 10 1e-6 "tiefree discrepancy_hl"
_near r(discrepancy_ll) 11 1e-6 "tiefree discrepancy_ll"
_near r(partnerdiv_hl) 1.70755282200891 1e-6 "tiefree partnerdiv_hl"
_near r(partnerdiv_ll) 2.01797941358394 1e-6 "tiefree partnerdiv_ll"
_near r(generality_hl) 5.73001516960448 1e-6 "tiefree generality_hl"
_near r(generality_ll) 7.87801600060328 1e-6 "tiefree generality_ll"
_near r(fc_hl) 34.1305135973511 1e-6 "tiefree fc_hl"
_near r(fc_ll) 32.1939236551677 1e-6 "tiefree fc_ll"
_near r(extslope_hl) 3.82192280026062 1e-4 "tiefree extslope_hl"
_near r(extslope_ll) 3.817934917103 1e-4 "tiefree extslope_ll"
_near r(robustness_hl) 0.721205727782882 1e-4 "tiefree robustness_hl"
_near r(robustness_ll) 0.688246618640321 1e-4 "tiefree robustness_ll"

* ---- safarifrac
nwclear
mata: X = J(9, 27, 0)
mata: X[1, .] = (395.882352941176,0,64.7058823529412,0,0,0,0,0,0,2.35294117647059,0,0,0,0,0.588235294117647,0,0,0,0,0,0,0,0,0.588235294117647,0,0,0.588235294117647)
mata: X[2, .] = (0,90.5882352941177,0,0,2.94117647058824,4.11764705882353,0.588235294117647,1.76470588235294,4.70588235294118,0.588235294117647,0.588235294117647,0,0,2.35294117647059,0,0,0,2.35294117647059,0,0.588235294117647,3.52941176470588,0.588235294117647,0.588235294117647,1.76470588235294,2.35294117647059,2.35294117647059,0)
mata: X[3, .] = (0,0,0,0,0,0,0,0,0,0,0,0,0,0,8.82352941176471,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[4, .] = (0,39.4117647058824,0,0,2.94117647058824,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[5, .] = (0,0,3.52941176470588,0,2.35294117647059,0,1.17647058823529,0,0,0,0,0,0,1.76470588235294,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[6, .] = (0,0,0,0,0,0,0,0,0,0,0,4.70588235294118,0.588235294117647,0,0,1.17647058823529,0,0,5.29411764705882,0,0,0,0,0,0,0,0)
mata: X[7, .] = (0,0,0,1.17647058823529,0,0,1.76470588235294,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[8, .] = (0,0,0,0,0,0,0,0,0.588235294117647,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[9, .] = (0,0,0,0,0,0,0.588235294117647,0,0,0,0,0,0,0,0,0,1.76470588235294,0,0,0,0,0,0,0,0,0,0)
_mk safarifrac
nw2level safarifrac, higher(1) seed(11) reps(1500) silent
_near r(connectance) 0.160493827160494 1e-6 "safarifrac connectance"
_near r(webasym) 0.5 1e-6 "safarifrac webasym"
_near r(linksper) 1.08333333333333 1e-6 "safarifrac linksper"
_near r(ncompart) 2 1e-6 "safarifrac ncompart"
_near r(compdiv) 1.49621914760852 1e-6 "safarifrac compdiv"
_near r(clustcoef) 0.111111111111111 1e-6 "safarifrac clustcoef"
_near r(clustcoef_hl) 0.153097345132743 1e-6 "safarifrac clustcoef_hl"
_near r(clustcoef_ll) 0.281678138315306 1e-6 "safarifrac clustcoef_ll"
_near r(nodf) 24.5478036175711 1e-6 "safarifrac nodf"
_near r(wnodf) 11.6063738156761 1e-6 "safarifrac wnodf"
_near r(specrad) 401.144097970778 1e-6 "safarifrac specrad"
_near r(isa) 0.433208569942854 1e-6 "safarifrac isa"
_near r(sa) -0.163668755990132 1e-6 "safarifrac sa"
_near r(linkdens) 1.60253735766974 1e-6 "safarifrac linkdens"
_near r(wconn) 0.0445149266019373 1e-6 "safarifrac wconn"
_chk `=r(fisher) < .' "safarifrac fisher: defined where R fails (non-integer weights)"
_near r(shannon) 1.58249026735495 1e-6 "safarifrac shannon"
_near r(interevenness) 0.288088943420334 1e-6 "safarifrac interevenness"
_near r(alatalo) 0.409819466996991 1e-6 "safarifrac alatalo"
_near r(h2) 0.857964257608657 1e-6 "safarifrac h2"
_near r(nspecies_hl) 27 1e-6 "safarifrac nspecies_hl"
_near r(nspecies_ll) 9 1e-6 "safarifrac nspecies_ll"
_near r(shared_hl) 0.472934472934473 1e-6 "safarifrac shared_hl"
_near r(shared_ll) 0.444444444444444 1e-6 "safarifrac shared_ll"
_near r(wclustcoef_hl) 0.381096720859741 1e-6 "safarifrac wclustcoef_hl"
_near r(wclustcoef_ll) 0.0606598171828417 1e-6 "safarifrac wclustcoef_ll"
_near r(nicheoverlap_hl) 0.327764606960948 1e-6 "safarifrac nicheoverlap_hl"
_near r(nicheoverlap_ll) 0.0479450383203223 1e-6 "safarifrac nicheoverlap_ll"
_near r(togetherness_hl) 0.160683760683761 1e-6 "safarifrac togetherness_hl"
_near r(togetherness_ll) 0.0352941176470588 1e-6 "safarifrac togetherness_ll"
_near r(cscore_hl) 0.561609686609687 1e-6 "safarifrac cscore_hl"
_near r(cscore_ll) 0.770424836601307 1e-6 "safarifrac cscore_ll"
_near r(vratio_hl) 0.580645161290323 1e-6 "safarifrac vratio_hl"
_near r(vratio_ll) 6.49285714285714 1e-6 "safarifrac vratio_ll"
_near r(discrepancy_hl) 21 1e-6 "safarifrac discrepancy_hl"
_near r(discrepancy_ll) 16 1e-6 "safarifrac discrepancy_ll"
_near r(partnerdiv_hl) 0.176867492542788 1e-6 "safarifrac partnerdiv_hl"
_near r(partnerdiv_ll) 0.608961980933582 1e-6 "safarifrac partnerdiv_ll"
_near r(generality_hl) 1.24808505943718 1e-6 "safarifrac generality_hl"
_near r(generality_ll) 1.95698965590231 1e-6 "safarifrac generality_ll"
_near r(fc_hl) 990.412149327693 1e-6 "safarifrac fc_hl"
_near r(fc_ll) 957.128572585679 1e-6 "safarifrac fc_ll"
_near r(extslope_hl) 2.65192429809309 0.15 "safarifrac extslope_hl"
_near r(extslope_ll) 1.337998457203 0.15 "safarifrac extslope_ll"
_near r(robustness_hl) 0.682630295073003 0.03 "safarifrac robustness_hl"
_near r(robustness_ll) 0.465275605657932 0.03 "safarifrac robustness_ll"

* ---- davis (default higher(2): the events, mode 2, are the columns)
nwclear
nwuse data/davis, nwclear
nw2level davis, seed(11) reps(1500) silent
_near r(connectance) 0.353174603174603 1e-6 "davis connectance"
_near r(webasym) -0.125 1e-6 "davis webasym"
_near r(linksper) 2.78125 1e-6 "davis linksper"
_near r(ncompart) 1 1e-6 "davis ncompart"
_near r(compdiv) . 1e-6 "davis compdiv"
_near r(clustcoef) 0.305555555555556 1e-6 "davis clustcoef"
_near r(clustcoef_hl) 0.457553058676654 1e-6 "davis clustcoef_hl"
_near r(clustcoef_ll) 0.414927768860353 1e-6 "davis clustcoef_ll"
_near r(nodf) 48.5811865729898 1e-6 "davis nodf"
_near r(wnodf) 0 1e-6 "davis wnodf"
_near r(specrad) 6.74190812491031 1e-6 "davis specrad"
_near r(isa) 0 1e-6 "davis isa"
_near r(sa) -0.0235379274573046 1e-6 "davis sa"
_near r(linkdens) 7.02247191011236 1e-6 "davis linkdens"
_near r(wconn) 0.219452247191011 1e-6 "davis wconn"
_chk `=missing(r(fisher))' "davis fisher: every non-zero cell is a singleton, no finite alpha"
_near r(shannon) 4.48863636973214 1e-6 "davis shannon"
_near r(interevenness) 0.811772119452625 1e-6 "davis interevenness"
_near r(alatalo) 0.999999999999997 1e-6 "davis alatalo"
_near r(h2) 0 1e-6 "davis h2"
_near r(nspecies_hl) 14 1e-6 "davis nspecies_hl"
_near r(nspecies_ll) 18 1e-6 "davis nspecies_ll"
_near r(shared_hl) 2.35164835164835 1e-6 "davis shared_hl"
_near r(shared_ll) 2.10457516339869 1e-6 "davis shared_ll"
_near r(wclustcoef_hl) 0.771896799911416 1e-6 "davis wclustcoef_hl"
_near r(wclustcoef_ll) 0.818736235812299 1e-6 "davis wclustcoef_ll"
_near r(nicheoverlap_hl) 0.341394858010209 1e-6 "davis nicheoverlap_hl"
_near r(nicheoverlap_ll) 0.412777454934318 1e-6 "davis nicheoverlap_ll"
_near r(togetherness_hl) 0.192857142857143 1e-6 "davis togetherness_hl"
_near r(togetherness_ll) 0.260370814992664 1e-6 "davis togetherness_ll"
_near r(cscore_hl) 0.449379536824592 1e-6 "davis cscore_hl"
_near r(cscore_ll) 0.347756139492834 1e-6 "davis cscore_ll"
_near r(vratio_hl) 3.21124828532236 1e-6 "davis vratio_hl"
_near r(vratio_ll) 1.59378596087457 1e-6 "davis vratio_ll"
_near r(discrepancy_hl) 32 1e-6 "davis discrepancy_hl"
_near r(discrepancy_ll) 38 1e-6 "davis discrepancy_ll"
_near r(partnerdiv_hl) 1.98746745567158 1e-6 "davis partnerdiv_hl"
_near r(partnerdiv_ll) 1.68869933847481 1e-6 "davis partnerdiv_ll"
_near r(generality_hl) 8.23595505617978 1e-6 "davis generality_hl"
_near r(generality_ll) 5.80898876404494 1e-6 "davis generality_ll"
_near r(fc_hl) 28.7453056383112 1e-6 "davis fc_hl"
_near r(fc_ll) 30.1535258158817 1e-6 "davis fc_ll"
_near r(extslope_hl) 5.11575610392223 0.15 "davis extslope_hl"
_near r(extslope_ll) 6.14340683330664 0.15 "davis extslope_ll"
_near r(robustness_hl) 0.758910026745161 0.03 "davis robustness_hl"
_near r(robustness_ll) 0.798948808708866 0.03 "davis robustness_ll"

* ---- option binary (R: weighted = FALSE / normalise = FALSE) on Safariland
nwclear
mata: X = J(9, 27, 0)
mata: X[1, .] = (673,0,110,0,0,0,0,0,0,4,0,0,0,0,1,0,0,0,0,0,0,0,0,1,0,0,1)
mata: X[2, .] = (0,154,0,0,5,7,1,3,8,1,1,0,0,4,0,0,0,4,0,1,6,1,1,3,4,4,0)
mata: X[3, .] = (0,0,0,0,0,0,0,0,0,0,0,0,0,0,15,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[4, .] = (0,67,0,0,5,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[5, .] = (0,0,6,0,4,0,2,0,0,0,0,0,0,3,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[6, .] = (0,0,0,0,0,0,0,0,0,0,0,8,1,0,0,2,0,0,9,0,0,0,0,0,0,0,0)
mata: X[7, .] = (0,0,0,2,0,0,3,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[8, .] = (0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[9, .] = (0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,3,0,0,0,0,0,0,0,0,0,0)
_mk safariland
nw2level safariland, higher(1) binary silent
_near r(clustcoef) 0.111111111111111 1e-6 "binary clustcoef"
_near r(clustcoef_hl) 0.160493827160494 1e-6 "binary clustcoef_hl"
_near r(clustcoef_ll) 0.160493827160494 1e-6 "binary clustcoef_ll"
_near r(partnerdiv_hl) 0.204287537859432 1e-6 "binary partnerdiv_hl"
_near r(partnerdiv_ll) 0.622246482885583 1e-6 "binary partnerdiv_ll"
_near r(generality_hl) 1.32250277457474 1e-6 "binary generality_hl"
_near r(generality_ll) 2.08360254358793 1e-6 "binary generality_ll"
_near r(togetherness_hl) 0.160683760683761 1e-6 "binary togetherness_hl"
_near r(togetherness_ll) 0.0352941176470588 1e-6 "binary togetherness_ll"
_near r(cscore_hl) 0.561609686609687 1e-6 "binary cscore_hl"
_near r(cscore_ll) 0.770424836601307 1e-6 "binary cscore_ll"
_near r(nspecies_hl) 27 1e-6 "binary nspecies_hl"
_near r(nspecies_ll) 9 1e-6 "binary nspecies_ll"
_near r(shared_hl) 0.472934472934473 1e-6 "binary shared_hl"
_near r(shared_ll) 0.444444444444444 1e-6 "binary shared_ll"

* ---- option nonormalise (R: weighted = FALSE / normalise = FALSE) on Safariland
nwclear
mata: X = J(9, 27, 0)
mata: X[1, .] = (673,0,110,0,0,0,0,0,0,4,0,0,0,0,1,0,0,0,0,0,0,0,0,1,0,0,1)
mata: X[2, .] = (0,154,0,0,5,7,1,3,8,1,1,0,0,4,0,0,0,4,0,1,6,1,1,3,4,4,0)
mata: X[3, .] = (0,0,0,0,0,0,0,0,0,0,0,0,0,0,15,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[4, .] = (0,67,0,0,5,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[5, .] = (0,0,6,0,4,0,2,0,0,0,0,0,0,3,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[6, .] = (0,0,0,0,0,0,0,0,0,0,0,8,1,0,0,2,0,0,9,0,0,0,0,0,0,0,0)
mata: X[7, .] = (0,0,0,2,0,0,3,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[8, .] = (0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
mata: X[9, .] = (0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,3,0,0,0,0,0,0,0,0,0,0)
_mk safariland
nw2level safariland, higher(1) nonormalise silent
_near r(clustcoef) 0.111111111111111 1e-6 "nonormalise clustcoef"
_near r(clustcoef_hl) 0.153097345132743 1e-6 "nonormalise clustcoef_hl"
_near r(clustcoef_ll) 0.281678138315306 1e-6 "nonormalise clustcoef_ll"
_near r(partnerdiv_hl) 0.176867492542788 1e-6 "nonormalise partnerdiv_hl"
_near r(partnerdiv_ll) 0.608961980933582 1e-6 "nonormalise partnerdiv_ll"
_near r(generality_hl) 1.24808505943718 1e-6 "nonormalise generality_hl"
_near r(generality_ll) 1.95698965590231 1e-6 "nonormalise generality_ll"
_near r(togetherness_hl) 3.21367521367521 1e-6 "nonormalise togetherness_hl"
_near r(togetherness_ll) 6 1e-6 "nonormalise togetherness_ll"
_near r(cscore_hl) 1.02279202279202 1e-6 "nonormalise cscore_hl"
_near r(cscore_ll) 9.97222222222222 1e-6 "nonormalise cscore_ll"
_near r(nspecies_hl) 27 1e-6 "nonormalise nspecies_hl"
_near r(nspecies_ll) 9 1e-6 "nonormalise nspecies_ll"
_near r(shared_hl) 0.472934472934473 1e-6 "nonormalise shared_hl"
_near r(shared_ll) 0.444444444444444 1e-6 "nonormalise shared_ll"

* ---- index(), return values, errors
nwclear
mata: X = (1,1,0 \ 0,1,1 \ 1,0,1 \ 1,1,1)
nw2set, mat(X) name(small)
nw2level small, index(connectance linksper) silent
_chk `=abs(r(connectance) - 9/12) < 1e-12' "small: connectance 9/12"
_chk `=abs(r(linksper) - 9/7) < 1e-12' "small: links per species 9/7"
_chk `=missing(r(h2)) | 1' "small: only the requested indices are returned"
capture noisily nw2level small, index(nonsense) silent
_chk `=_rc == 198' "unknown index is r(198)"
capture noisily nw2level small, higher(3) silent
_chk `=_rc == 198' "higher(3) is r(198)"
capture noisily nw2level small, extinct(foo) silent
_chk `=_rc == 6556' "extinct(foo) is r(6556)"
nwclear
nwuse data/florentine, nwclear
capture noisily nw2level, silent
_chk `=_rc == 198' "one-mode network is r(198)"
* the display runs
nwuse data/davis, nwclear
nw2level davis, index(connectance webasym cscore)

* the indices that other commands also report are the same numbers (one definition in the package)
nwuse data/davis, nwclear
qui nw2level davis, index(connectance nodf cscore) silent
local conn = r(connectance)
local nodf = r(nodf)
local csc = r(cscore_hl)
qui nwsummarize davis
_chk `=abs(`conn' - r(density)) < 1e-9' "connectance equals the density of nwsummarize"
qui nw2nested davis, silent
_chk `=abs(`nodf' - r(nodf)) < 1e-9' "NODF equals nw2nested"
_chk `=abs(`csc' - r(cscore_norm)) < 1e-9' "C score (higher level) equals nw2nested, normalised"

if $NL_FAILS > 0 {
	di as err "test_nw2level: $NL_FAILS check(s) failed"
	exit 9
}
di "test_nw2level: all passed"
