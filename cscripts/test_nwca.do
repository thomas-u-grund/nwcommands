cscript

* nwca: correspondence analysis of the matrix of a network (principal coordinates on both margins).
* Reference values: R package xucinet, xcorrespondence(); regenerate them with
* Rscript cscripts/ref/xucinet_nwca.R (the tables below are the ones in that script).
* Run from the repository folder with the repository on the adopath.

capture mata: mata drop nwt_sgn()
capture mata: mata drop nwt_dif()
mata:
// sign of each dimension of the row coordinates relative to the reference (the sign of a dimension is arbitrary)
real rowvector nwt_sgn(real matrix x, real matrix ref)
{
	real scalar j
	real rowvector s
	s = J(1, cols(ref), 1)
	for (j = 1; j <= cols(ref); j++) if (quadcross(x[., j], ref[., j]) < 0) s[j] = -1
	return(s)
}
// largest absolute difference between x and ref
real scalar nwt_dif(real matrix x, real matrix ref)
{
	return(max(abs(x - ref)))
}
end

* --- inc54: two-mode, 5 x 4 incidence, 2 dimensions
nwclear
clear
input mode1 mode2
1 1
1 2
2 1
2 3
3 2
3 3
3 4
4 3
4 4
5 1
5 4
end
nwset mode1 mode2, twomode name(inc54)
nwca inc54, generate(_c) dimensions(2) replace silent
assert _rc == 0
assert r(dimensions) == 2
mata: assert(st_matrix("r(rowkept)") == (1::5))
mata: assert(st_matrix("r(colkept)") == (6::9))
mata: refr = (-1.09544511501033,0.302765035409749)\(-0.091287092917528,-0.605530070819498)\(0.243432247780074,0.605530070819498)\(0.912870929175277,-2.29177041876345e-16)\(-0.0912870929175279,-0.605530070819498)
mata: refc = (-0.683130051063973,-0.605530070819498)\(-0.683130051063973,0.908295106229247)\(0.569275042553311,-6.5971475534968e-17)\(0.569275042553311,-2.78562999421239e-16)
mata: xr = st_matrix("r(rowcoord)"); xc = st_matrix("r(colcoord)")
mata: s = nwt_sgn(xr, refr)
mata: printf("  max abs difference to xucinet, row coordinates: %g, column coordinates: %g\n", nwt_dif(xr :* s, refr), nwt_dif(xc :* s, refc))
mata: assert(nwt_dif(xr :* s, refr) < 1E-6)
mata: assert(nwt_dif(xc :* s, refc) < 1E-6)
mata: sing = (0.623609564462324,0.388888888888889,48.2758620689655,48.2758620689655)\(0.5,0.25,31.0344827586207,79.3103448275862)\(0.408248290463863,0.166666666666667,20.6896551724138,100)
mata: x = st_matrix("r(singular)")
mata: printf("  singular values, inertia, percent: %g\n", nwt_dif(x[1::rows(x), .], sing))
mata: assert(rows(x) == rows(sing))
mata: assert(nwt_dif(x, sing) < 1E-6)
mata: rcon = (56.1038961038961,6.66666666666667)\(0.389610389610392,26.6666666666667)\(4.15584415584417,40)\(38.961038961039,3.81979029259579e-30)\(0.389610389610392,26.6666666666667)
mata: ccon = (32.7272727272727,40)\(21.8181818181818,60)\(22.7272727272727,4.74789336464823e-31)\(22.7272727272728,8.46516487053354e-30)
mata: assert(nwt_dif(st_matrix("r(rowcontrib)"), rcon) < 1E-6)
mata: assert(nwt_dif(st_matrix("r(colcontrib)"), ccon) < 1E-6)
assert abs(r(inertia) - 0.805555555555555) < 1E-6
assert abs(r(chi2) - 8.86111111111111) < 1E-5
assert r(df) == 12
assert abs(r(p) - 0.714745402458837) < 1E-6
mata: mata drop refr refc xr xc s sing x rcon ccon

* --- cnt45: two-mode, 4 x 5 counts, 3 dimensions
nwclear
clear
input mode1 mode2 v
1 1 5
1 2 2
1 4 1
1 5 3
2 1 1
2 2 4
2 3 2
2 5 2
3 2 1
3 3 6
3 4 3
3 5 1
4 1 2
4 3 1
4 4 5
4 5 4
end
nwset mode1 mode2 v, twomode name(cnt45)
nwca cnt45, generate(_c) dimensions(3) replace silent
assert _rc == 0
assert r(dimensions) == 3
mata: assert(st_matrix("r(rowkept)") == (1::4))
mata: assert(st_matrix("r(colkept)") == (5::9))
mata: refr = (0.784797419999594,-0.0240405065270583,0.237576069518702)\(0.0829344637780492,-0.815567461192523,-0.236682948441859)\(-0.911856526175381,-0.0379759200522141,0.173895410480578)\(0.0542699994942675,0.668523986925392,-0.199669978667947)
mata: refc = (0.842852313251727,0.0975388268227478,0.325093683086896)\(0.23159555465961,-0.930147840484371,-0.200414630978561)\(-0.955921980937214,-0.257215324258163,0.193921394323062)\(-0.305731572787451,0.692405496943885,-0.125194757594925)\(0.299089459489091,0.18140127146371,-0.181638677839849)
mata: xr = st_matrix("r(rowcoord)"); xc = st_matrix("r(colcoord)")
mata: s = nwt_sgn(xr, refr)
mata: printf("  max abs difference to xucinet, row coordinates: %g, column coordinates: %g\n", nwt_dif(xr :* s, refr), nwt_dif(xc :* s, refc))
mata: assert(nwt_dif(xr :* s, refr) < 1E-6)
mata: assert(nwt_dif(xc :* s, refc) < 1E-6)
mata: sing = (0.610347373148787,0.372523915909624,54.6217485710198,54.6217485710198)\(0.514254160489584,0.264457341580847,38.7763625439118,93.3981111149316)\(0.212191696780929,0.0450253161827695,6.60188888506841,100)
mata: x = st_matrix("r(singular)")
mata: printf("  singular values, inertia, percent: %g\n", nwt_dif(x[1::rows(x), .], sing))
mata: assert(rows(x) == rows(sing))
mata: assert(nwt_dif(x, sing) < 1E-6)
mata: rcon = (42.2946273987141,0.0559056664985739,32.0680715859501)\(0.386447032180338,52.6427061616286,26.0406142480516)\(57.0982886086195,0.139503534286161,17.1808125082571)\(0.220636960485985,47.1618846375867,24.7105016577413)
mata: ccon = (35.4789156616068,0.669300206249801,43.6698622197537)\(2.34388264367031,53.257149851913,14.5221747999167)\(51.341055217697,5.23615030231378,17.4810990214849)\(5.25170684359552,37.9436792126696,7.28600675945172)\(5.58443963343049,2.89372042685388,17.0408571993931)
mata: assert(nwt_dif(st_matrix("r(rowcontrib)"), rcon) < 1E-6)
mata: assert(nwt_dif(st_matrix("r(colcontrib)"), ccon) < 1E-6)
assert abs(r(inertia) - 0.68200657367324) < 1E-6
assert abs(r(chi2) - 29.3262826679493) < 1E-5
assert r(df) == 12
assert abs(r(p) - 0.00352321165893967) < 1E-6
mata: mata drop refr refc xr xc s sing x rcon ccon

* --- one5: one-mode directed 5 x 5, 2 dimensions
nwclear
nwset, mat((0,4,1,0,2)\(2,0,3,1,0)\(1,2,0,5,1)\(0,1,3,0,4)\(3,0,0,2,0)) directed labs(a,b,c,d,e) name(one5)
nwca one5, generate(_c) dimensions(2) replace silent
assert _rc == 0
assert r(dimensions) == 2
mata: refr = (-0.830569287156304,0.483932670242473)\(0.367841134963064,-0.859180522986532)\(0.454164403836368,0.640892012177473)\(-0.842578175391523,-0.423641335757263)\(1.25201679378412,-0.122268595463453)
mata: refc = (1.06382338957741,-0.424092947423106)\(-0.600388397827893,0.703187495185371)\(-0.415701819126542,-0.846816284661208)\(0.82961508575277,0.462642220815357)\(-0.843889929257939,-0.0215969365219099)
mata: xr = st_matrix("r(rowcoord)"); xc = st_matrix("r(colcoord)")
mata: s = nwt_sgn(xr, refr)
mata: printf("  max abs difference to xucinet, row coordinates: %g, column coordinates: %g\n", nwt_dif(xr :* s, refr), nwt_dif(xc :* s, refc))
mata: assert(nwt_dif(xr :* s, refr) < 1E-6)
mata: assert(nwt_dif(xc :* s, refc) < 1E-6)
mata: sing = (0.774861865163471,0.600410910084613,55.3785942809696,55.3785942809696)\(0.567593664298405,0.322162567751691,29.7145002403804,85.09309452135)\(0.321088786769507,0.103098008989114,9.50919231327641,94.6022868346264)\(0.241912452899193,0.0585216348677044,5.39771316537358,100)
mata: x = st_matrix("r(singular)")
mata: printf("  singular values, inertia, percent: %g\n", nwt_dif(x[1::rows(x), .], sing))
mata: assert(rows(x) == rows(sing))
mata: assert(nwt_dif(x, sing) < 1E-6)
mata: rcon = (22.9791074472685,14.5386741211049)\(3.86327139720782,39.2804970429913)\(8.83389178134106,32.7845407566784)\(27.0267471720491,12.7333747849069)\(37.2969822021334,0.662913294318454)
mata: ccon = (32.312733597324,9.57040305861847)\(12.0073177283053,30.697089164387)\(5.75632452783923,44.5177616364246)\(26.2015298027558,15.185790097018)\(23.7220943437757,0.0289560435519565)
mata: assert(nwt_dif(st_matrix("r(rowcontrib)"), rcon) < 1E-6)
mata: assert(nwt_dif(st_matrix("r(colcontrib)"), ccon) < 1E-6)
assert abs(r(inertia) - 1.08419312169312) < 1E-6
assert abs(r(chi2) - 37.9467592592593) < 1E-5
assert r(df) == 16
assert abs(r(p) - 0.00154001848351944) < 1E-6
mata: mata drop refr refc xr xc s sing x rcon ccon

* --- zero6: one-mode directed 5 x 5, 2 dimensions, all-zero row and column left out
nwclear
nwset, mat((0,4,1,0,2)\(2,0,3,0,0)\(1,2,0,0,1)\(0,0,0,0,0)\(3,0,0,0,0)) directed labs(a,b,c,d,e) name(zero6)
nwca zero6, generate(_c) dimensions(2) replace silent
assert _rc == 0
assert r(dimensions) == 2
mata: refr = (-0.798673071640862,-0.10040173459269)\(0.833170944915088,-0.722836664272065)\(-0.494376091075152,0.375511580700142)\(1.13412038040373,0.938316380236196)
mata: refc = (0.929859972365512,0.52236044240774)\(-0.850402170444674,0.104609428972593)\(0.518614924952249,-1.01891187879994)\(-0.850402170444674,0.104609428972592)
mata: xr = st_matrix("r(rowcoord)"); xc = st_matrix("r(colcoord)")
mata: s = nwt_sgn(xr, refr)
mata: printf("  max abs difference to xucinet, row coordinates: %g, column coordinates: %g\n", nwt_dif(xr :* s, refr), nwt_dif(xc :* s, refc))
mata: assert(nwt_dif(xr :* s, refr) < 1E-6)
mata: assert(nwt_dif(xc :* s, refc) < 1E-6)
mata: sing = (0.819895302502625,0.672228307065872,68.4450639921615,68.4450639921615)\(0.556699694698125,0.309914550076986,31.5549360078385,100)\(9.25162721885252e-17,8.55926061966128e-33,8.71488354001876e-31,100)
mata: x = st_matrix("r(singular)")
mata: printf("  singular values, inertia, percent: %g\n", nwt_dif(x[1::rows(x), .], sing))
mata: assert(rows(x) == rows(sing))
mata: assert(nwt_dif(x, sing) < 1E-6)
mata: rcon = (34.9595413580085,1.19835337883362)\(27.1748928214667,44.366460561992)\(7.65428295425508,9.57879975251182)\(30.2112828662697,44.8563863066626)
mata: ccon = (40.6177590709614,27.8032935606176)\(33.972661585461,1.11505771278467)\(8.42324855084724,70.5241198702054)\(16.9863307927305,0.557528856392333)
mata: assert(nwt_dif(st_matrix("r(rowcontrib)"), rcon) < 1E-6)
mata: assert(nwt_dif(st_matrix("r(colcontrib)"), ccon) < 1E-6)
assert abs(r(inertia) - 0.982142857142857) < 1E-6
assert abs(r(chi2) - 18.6607142857143) < 1E-5
assert r(df) == 9
assert abs(r(p) - 0.0282373962878428) < 1E-6
mata: mata drop refr refc xr xc s sing x rcon ccon
mata: assert(st_matrix("r(rowkept)") == (1\2\3\5))
mata: assert(st_matrix("r(colkept)") == (1\2\3\5))
assert missing(_c1[4]) & missing(_cc1[4])
assert !missing(_c1[5]) & !missing(_cc1[5])

* --- miss4: one-mode directed 4 x 4, 2 dimensions, one missing cell
nwclear
nwset, mat((0,3,1,2)\(2,0,.,1)\(1,4,0,3)\(3,1,2,0)) directed labs(a,b,c,d) name(miss4)
nwca miss4, generate(_c) dimensions(2) replace silent
assert _rc == 0
assert r(dimensions) == 2
mata: refr = (-0.545417603384495,-0.173233701153796)\(0.717120404103494,-0.235693750968436)\(-0.606249310417471,0.133280715655546)\(0.811925711951817,0.173605803233664)
mata: refc = (0.811925711951817,0.173605803233667)\(-0.606249310417471,0.133280715655544)\(0.717120404103494,-0.23569375096844)\(-0.545417603384495,-0.173233701153793)
mata: xr = st_matrix("r(rowcoord)"); xc = st_matrix("r(colcoord)")
mata: s = nwt_sgn(xr, refr)
mata: printf("  max abs difference to xucinet, row coordinates: %g, column coordinates: %g\n", nwt_dif(xr :* s, refr), nwt_dif(xc :* s, refc))
mata: assert(nwt_dif(xr :* s, refr) < 1E-6)
mata: assert(nwt_dif(xc :* s, refc) < 1E-6)
mata: sing = (0.669964543471816,0.448852489509398,88.0399924750112,88.0399924750112)\(0.175407561283868,0.0307678125555538,6.03494031819732,94.0749327932085)\(0.173803477304703,0.0302076487232063,5.92506720679151,100)
mata: x = st_matrix("r(singular)")
mata: printf("  singular values, inertia, percent: %g\n", nwt_dif(x[1::rows(x), .], sing))
mata: assert(rows(x) == rows(sing))
mata: assert(nwt_dif(x, sing) < 1E-6)
mata: rcon = (16.2087436568909,23.8540891566716)\(21.1710118338367,33.362655353657)\(26.7012937317536,18.8265801846816)\(35.9189507775188,23.9566753049897)
mata: ccon = (35.9189507775188,23.9566753049904)\(26.7012937317536,18.8265801846809)\(21.1710118338367,33.3626553536581)\(16.2087436568909,23.8540891566706)
mata: assert(nwt_dif(st_matrix("r(rowcontrib)"), rcon) < 1E-6)
mata: assert(nwt_dif(st_matrix("r(colcontrib)"), ccon) < 1E-6)
assert abs(r(inertia) - 0.509827950788158) < 1E-6
assert abs(r(chi2) - 12.5077790593362) < 1E-5
assert r(df) == 9
assert abs(r(p) - 0.186172315377766) < 1E-6
mata: mata drop refr refc xr xc s sing x rcon ccon
assert r(nmissing) == 1

* --- variables: one-mode senders in _c#, receivers in _cc#; two-mode nodes carry the score of their own mode
nwclear
nwset, mat((0,4,1,0,2\2,0,3,1,0\1,2,0,5,1\0,1,3,0,4\3,0,0,2,0)) directed labs(a,b,c,d,e) name(one5)
nwca one5, generate(_c) replace silent
mata: assert(nwt_dif(st_data((1::5), ("_c1","_c2")), st_matrix("r(rowcoord)")) < 1E-12)
mata: assert(nwt_dif(st_data((1::5), ("_cc1","_cc2")), st_matrix("r(colcoord)")) < 1E-12)
clear
input mode1 mode2
1 1
1 2
2 2
2 3
3 1
3 3
end
nwset mode1 mode2, twomode name(tm)
nwca tm, generate(_t) replace silent
mata: assert(nwt_dif(st_data((1::3), ("_t1","_t2")), st_matrix("r(rowcoord)")) < 1E-12)
mata: assert(nwt_dif(st_data((4::6), ("_t1","_t2")), st_matrix("r(colcoord)")) < 1E-12)
* dimensions() larger than the rank is reduced to the rank (3 x 3 table: rank 2)
nwca tm, generate(_u) dimensions(5) replace silent
assert r(dimensions) == 2

* --- refused input
capture nwca tm, replace
assert _rc == 198
capture nwca tm, generate(_t)
assert _rc == 110
capture nwca tm, generate(_z) dimensions(0)
assert _rc == 198
nwclear
nwset, mat((0,1,-1\1,0,1\-1,1,0)) undirected labs(a,b,c) name(neg)
capture nwca neg, generate(_z) silent
assert _rc == 411
nwset, mat((0,1,0\0,0,0\0,0,0)) directed labs(a,b,c) name(thin)
capture nwca thin, generate(_z) silent
assert _rc == 198
display "test_nwca: all assertions passed"
