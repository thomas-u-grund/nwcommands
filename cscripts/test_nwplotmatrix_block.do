cscript

do unw_core.do

* nwplotmatrix, blockcolor(): the sociomatrix with cells coloured by the blocks of a node variable, intensity by tie value.
* The cells are checked on the polygons that the command draws (the Mata function nwp_pm_build); the options on the
* graphs they make. Prints "blockcolor: all passed" on success.

set graphics off

findfile nwplotmatrix.ado
mata: mata set matastrict off
run "`r(fn)'"

* ---------------------------------------------------------------- the cells (5 nodes: blocks 1 1 2 2 3; values 1 to 4)
matrix A = (0,4,2,0,1 \ 4,0,0,3,0 \ 2,0,0,1,0 \ 0,3,1,0,2 \ 1,0,0,2,0)
mata: A = st_matrix("A"); g = (1\1\2\2\3)
mata: nwp_pm_build(A, g, 4, 0.25)
mata: st_numscalar("nrow", rows(__nwpm_PX)); st_numscalar("ncl", rows(__nwpm_CL))
* 12 ties (a cell per ordered pair with a value), 6 rows per cell
assert nrow == 12 * 6
* the classes: cells of block 1 (cells 1-2 and 2-1, value 4, intensity step 4), block 2 (3-4 and 4-3, values 1 and 1),
* mixed cells (code 0) of values 1, 2, 3, 4
mata: st_matrix("CL", __nwpm_CL)
* intensity of a class: minint + (1 - minint) * (step - 0.5) / K; the largest value has the last step
mata: st_numscalar("maxint", max(__nwpm_CL[., 2]))
assert abs(maxint - (0.25 + 0.75 * 3.5 / 4)) < 1e-12
mata:
real scalar cellclass(real matrix P, real scalar i, real scalar j)
{
	real scalar r
	for (r = 1; r <= rows(P); r = r + 6) {
		if (P[r, 1] == j - 0.5 & P[r, 2] == 1 - i - 0.5) return(P[r, 3])
	}
	return(.)
}
end
mata: P = __nwpm_PX; CL = __nwpm_CL
* the diagonal and the cells without a tie are not drawn
mata: assert(cellclass(P, 1, 1) == .); assert(cellclass(P, 1, 4) == .); assert(cellclass(P, 2, 3) == .)
* the corners of cell (1,2): j -/+ 0.5 and 1 - i -/+ 0.5
mata: r = 1; while (!(P[r, 1] == 1.5 & P[r, 2] == -0.5)) r = r + 6; assert(P[r + 1, 1] == 2.5 & P[r + 1, 2] == -0.5 & P[r + 2, 1] == 2.5 & P[r + 2, 2] == 0.5 & P[r + 3, 1] == 1.5 & P[r + 3, 2] == 0.5 & P[r + 4, 1] == P[r, 1] & P[r + 4, 2] == P[r, 2] & P[r + 5, 1] == . & P[r + 5, 3] == P[r, 3])
* a cell inside block 1 (value 4) has the code 1 and the highest intensity; inside block 2 (cell 3,4, value 1) the code 2
mata: assert(CL[cellclass(P, 1, 2), 1] == 1); assert(CL[cellclass(P, 1, 2), 2] == max(CL[., 2]))
mata: assert(CL[cellclass(P, 3, 4), 1] == 2)
* a cell between two blocks (1,3 value 2; 4,5 value 2; 1,5 value 1) has the code 0
mata: assert(CL[cellclass(P, 1, 3), 1] == 0); assert(CL[cellclass(P, 4, 5), 1] == 0); assert(CL[cellclass(P, 1, 5), 1] == 0)
* the intensity grows with the value: mixed cells of the values 1 < 2 < 3 (cells 1,5; 1,3; 2,4)
mata: assert(CL[cellclass(P, 1, 5), 2] < CL[cellclass(P, 1, 3), 2]); assert(CL[cellclass(P, 1, 3), 2] < CL[cellclass(P, 2, 4), 2])
* the same value in a mixed cell and in a block cell has the same intensity (cells 3,4 and 1,5: value 1)
mata: assert(CL[cellclass(P, 3, 4), 2] == CL[cellclass(P, 1, 5), 2])
* the symmetric cells have the same class
mata: assert(cellclass(P, 1, 2) == cellclass(P, 2, 1)); assert(cellclass(P, 1, 3) == cellclass(P, 3, 1))
mata: mata drop A g P CL r
di "cells ok"

* ---------------------------------------------------------------- the command
nwclear
nwwebuse sampson
nwsymmetrize samplike, mode(max) generate(sym)

* the picture, with every option; the graph is drawn (set graphics off keeps it unseen)
nwplotmatrix sym, blockcolor(faction) name(bm1, replace)
nwplotmatrix sym, blockcolor(faction) lab grid name(bm2, replace)
nwplotmatrix sym, blockcolor(faction) lab grid gridopt(lcolor(red) lwidth(thin)) mixedcolor(cranberry) levels(5) minintensity(0.3) xangle(90) labsize(tiny) name(bm3, replace)
nwplotmatrix sym, blockcolor(faction) lab colorpalette(102,194,165 252,141,98 141,160,203) mixedcolor(120,120,120) name(bm4, replace)
nwplotmatrix sym, blockcolor(faction) label(_nwnode) sortby(cloisterville) title("Sampson") name(bm5, replace)
nwplotmatrix sym, blockcolor(faction) lab export(bm_test.svg)
confirm file bm_test.svg
* the SVG holds the three block colours (Set2 default) with their blends
tempname fh
file open `fh' using bm_test.svg, read text
local svg ""
file read `fh' line
local n = 0
while r(eof) == 0 {
	if strpos(`"`macval(line)'"', "fill") local ++n
	file read `fh' line
}
file close `fh'
assert `n' > 20
erase bm_test.svg
graph drop _all

* a network without values (all ties 1) and a two-block split
nwclear
nwset, mat((0,1,1,0 \ 1,0,0,0 \ 1,0,0,1 \ 0,0,1,0)) name(bin) undirected labs(a,b,c,d)
gen byte blk = 1 + (_n > 2)
nwplotmatrix bin, blockcolor(blk) lab name(bm6, replace)
graph drop _all

* errors
capture nwplotmatrix bin, blockcolor(blk) group(blk)
assert _rc == 198
capture nwplotmatrix bin, grid
assert _rc == 198
capture nwplotmatrix bin, labsize(tiny)
assert _rc == 198
capture nwplotmatrix bin, blockcolor(blk) levels(1)
assert _rc == 198
capture nwplotmatrix bin, blockcolor(blk) minintensity(2)
assert _rc == 198
capture nwplotmatrix bin, blockcolor(nosuchvar)
assert _rc != 0

* the other pictures of the command are as before (the existing options still work)
nwplotmatrix bin, lab name(bm7, replace)
nwplotmatrix bin, group(blk) name(bm8, replace)
graph drop _all

di "blockcolor: all passed"
