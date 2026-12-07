cscript

* nwmds: classical (Torgerson) multidimensional scaling of a one-mode network's matrix.
* Reference values: R package xucinet, xmds(method = "classical"); regenerate them with
* Rscript cscripts/ref/xucinet_nwmds.R (the matrices below are the ones in that script).
* Run from the repository folder with the repository on the adopath.

capture mata: mata drop nwt_cmp()
mata:
// largest absolute difference between the coordinates and the reference, each dimension up to its sign
real scalar nwt_cmp(real matrix x, real matrix ref)
{
	real scalar j, s, d, dmax
	dmax = 0
	for (j = 1; j <= cols(ref); j++) {
		s = (quadcross(x[., j], ref[., j]) < 0 ? -1 : 1)
		d = max(abs(s * x[., j] - ref[., j]))
		if (d > dmax) dmax = d
	}
	return(dmax)
}
end

* --- dis_sym: dissimilarities, undirected, 2 dimensions
nwclear
nwset, mat((0,3,4,5,7,6)\(3,0,2,4,6,5)\(4,2,0,3,5,6)\(5,4,3,0,2,4)\(7,6,5,2,0,3)\(6,5,6,4,3,0)) undirected labs(a,b,c,d,e,f) name(dis_sym)
nwmds dis_sym, generate(_x) type(d) dimensions(2) replace silent
assert _rc == 0
assert r(dimensions) == 2
mata: ref = (-3.17582453482726,1.37241847537518)\(-2.21584208215257,0.297587950002643)\(-1.64220174333328,-1.98652032839219)\(1.0899346759045,-1.21870063967577)\(3.43895701944238,-0.815511260300217)\(2.50497666496622,2.35072580299035)
mata: x = st_data((1::6), ("_x1","_x2"))
mata: printf("  max abs difference to xucinet, coordinates: %g\n", nwt_cmp(x, ref))
mata: assert(nwt_cmp(x, ref) < 1E-6)
mata: ev = st_matrix("r(eigenvalues)")
mata: refev = (36.9819352461922,13.5945557403205,4.69102105000471)
mata: printf("  eigenvalues: %g\n", max(abs(ev[1, 1..cols(refev)] - refev)))
mata: assert(max(abs(ev[1, 1..cols(refev)] - refev)) < 1E-6)
assert abs(r(stress) - 0.101616320893072) < 1E-6
assert abs(r(gof1) - 0.871482209137435) < 1E-6
assert abs(r(gof2) - 0.986023536472133) < 1E-6
mata: mata drop ref x ev refev

* --- dis_asym: dissimilarities, directed, 2 dimensions
nwclear
nwset, mat((0,3,4,5,7)\(4,0,2,4,6)\(4,3,0,3,5)\(5,5,3,0,2)\(8,6,5,3,0)) directed labs(a,b,c,d,e) name(dis_asym)
nwmds dis_asym, generate(_x) type(d) dimensions(2) replace silent
assert _rc == 0
assert r(dimensions) == 2
mata: ref = (-3.32852561816427,1.52030607045857)\(-1.80207082687779,-1.63307645225869)\(-0.56068082604644,-0.883130379959179)\(1.68352485783359,1.01927183352772)\(4.0077524132549,-0.023371071768422)
mata: x = st_data((1::5), ("_x1","_x2"))
mata: printf("  max abs difference to xucinet, coordinates: %g\n", nwt_cmp(x, ref))
mata: assert(nwt_cmp(x, ref) < 1E-6)
mata: ev = st_matrix("r(eigenvalues)")
mata: refev = (33.5372403974501,6.79764979242041,2.79391158915834)
mata: printf("  eigenvalues: %g\n", max(abs(ev[1, 1..cols(refev)] - refev)))
mata: assert(max(abs(ev[1, 1..cols(refev)] - refev)) < 1E-6)
assert abs(r(stress) - 0.0800243629765621) < 1E-6
assert abs(r(gof1) - 0.92072806804908) < 1E-6
assert abs(r(gof2) - 0.993377838744374) < 1E-6
mata: mata drop ref x ev refev

* --- sim_sym: similarities, undirected, 2 dimensions
nwclear
nwset, mat((6,3,1,0,2,1)\(3,6,2,1,0,2)\(1,2,6,4,1,0)\(0,1,4,6,3,2)\(2,0,1,3,6,5)\(1,2,0,2,5,6)) undirected labs(a,b,c,d,e,f) name(sim_sym)
nwmds sim_sym, generate(_x) type(s) dimensions(2) replace silent
assert _rc == 0
assert r(dimensions) == 2
mata: ref = (-1.97735949399445,-1.37966975657243)\(-2.33418890033858,-0.0102909554229293)\(-0.513358385484869,2.62003117238854)\(1.7044538302736,1.66855740438992)\(1.94743581097917,-1.09882170797656)\(1.17301713856512,-1.79980615680655)
mata: x = st_data((1::6), ("_x1","_x2"))
mata: printf("  max abs difference to xucinet, coordinates: %g\n", nwt_cmp(x, ref))
mata: assert(nwt_cmp(x, ref) < 1E-6)
mata: ev = st_matrix("r(eigenvalues)")
mata: refev = (17.6955635276875,15.9989530449955,6.9151227206162)
mata: printf("  eigenvalues: %g\n", max(abs(ev[1, 1..cols(refev)] - refev)))
mata: assert(max(abs(ev[1, 1..cols(refev)] - refev)) < 1E-6)
assert abs(r(stress) - 0.203769004043731) < 1E-6
assert abs(r(gof1) - 0.666523752047677) < 1E-6
assert abs(r(gof2) - 0.922487442314091) < 1E-6
mata: mata drop ref x ev refev

* --- sim_asym: similarities, directed, 3 dimensions
nwclear
nwset, mat((0,4,1,0,2,1)\(2,0,3,1,0,3)\(1,2,0,5,1,0)\(0,1,3,0,4,2)\(3,0,0,2,0,5)\(1,2,1,0,4,0)) directed labs(a,b,c,d,e,f) name(sim_asym)
nwmds sim_asym, generate(_x) type(s) dimensions(3) replace silent
assert _rc == 0
assert r(dimensions) == 3
mata: ref = (-0.928672369571189,-1.74867434006845,1.43140308129802)\(0.885738158435585,-1.95594184759505,-0.771587288530286)\(2.27129295051147,0.192489466350214,0.308270696871361)\(1.12987040056815,2.0819438582337,0.0405852903194647)\(-1.87401128885356,1.43234065055906,0.591054191614319)\(-1.48421785109046,-0.00215778747947353,-1.59972597157287)
mata: x = st_data((1::6), ("_x1","_x2","_x3"))
mata: printf("  max abs difference to xucinet, coordinates: %g\n", nwt_cmp(x, ref))
mata: assert(nwt_cmp(x, ref) < 1E-6)
mata: ev = st_matrix("r(eigenvalues)")
mata: refev = (13.7971641846831,13.306717277571,5.64940795486048)
mata: printf("  eigenvalues: %g\n", max(abs(ev[1, 1..cols(refev)] - refev)))
mata: assert(max(abs(ev[1, 1..cols(refev)] - refev)) < 1E-6)
assert abs(r(stress) - 0.37331738815329) < 1E-6
assert abs(r(gof1) - 0.771302417578853) < 1E-6
assert abs(r(gof2) - 1) < 1E-6
mata: mata drop ref x ev refev

* --- r() results and variables
nwclear
nwset, mat((0,3,4,5\3,0,2,4\4,2,0,3\5,4,3,0)) undirected labs(a,b,c,d) name(d4)
nwmds d4, generate(_y) type(dissimilarities) silent
assert r(symmetrized) == 0
assert missing(r(max))
assert r(dimensions) == 2
confirm variable _y1 _y2
* a second call needs replace
capture nwmds d4, generate(_y) type(dissimilarities) silent
assert _rc == 110
nwmds d4, generate(_y) type(d) replace silent

* --- refused input
capture nwmds d4, type(dissimilarities)
assert _rc == 198
capture nwmds d4, generate(_z)
assert _rc == 198
capture nwmds d4, generate(_z) type(whatever)
assert _rc == 198
capture nwmds d4, generate(_z) type(d) dimensions(4)
assert _rc == 198
capture nwmds d4, generate(_z) type(d) dimensions(0)
assert _rc == 198
nwset, mat((0,1,.,2\1,0,1,2\.,1,0,3\2,2,3,0)) undirected labs(a,b,c,d) name(miss)
capture nwmds miss, generate(_z) type(d) silent
assert _rc != 0
clear
input str8 person str8 org
"Thomas" "Oxford"
"Peter" "Oxford"
"Tim" "LiU"
end
nwset person org, twomode name(tm)
capture nwmds tm, generate(_z) type(d) silent
assert _rc == 6088
display "test_nwmds: all assertions passed"
