* Figures of two picture styles of nwplot and nwplotmatrix. Run from this folder with Stata 17: do make_figures.do
* Requires nwcommands with layout(chord, ribbons) for nwplot and blockcolor() for nwplotmatrix.
*
* 1. Ribbon diagram of flows (the style of maps of migration flows, R: circlize::chordDiagram, migest::mig_chord).
*    No migration data come with the package. The picture uses the airline routes between the states of the United States
*    (usair_full_bts: 549 airports with their state), added up to the number of routes from every state to every other state,
*    and the four census regions as the groups. It shows the style, not a finding about migration.
*    A second picture uses a small made-up table of flows between six places in three groups.
* 2. Network plot with the nodes coloured by group next to the sociomatrix in the block colours.
*    Data: the monks of Sampson (18 monks, 3 factions; liking ties 0 to 3, symmetrized by the larger value).

* ---------------------------------------------------------------- 1. flows between the states
nwclear
nwwebuse usair_full_bts, nwclear
nwtomata, mat(A)
mata: _editmissing(A, 0)
mata: st = st_sdata((1, rows(A)), "state"); us = uniqrows(st)
mata: S = J(rows(st), rows(us), 0); for (j = 1; j <= rows(us); j++) S[., j] = (st :== us[j])
mata: st_matrix("MS", cross(S, A) * S)
mata: st_local("labs", invtokens(us'))
local labs : subinstr local labs " " ",", all
nwclear
nwset, mat(MS) name(flows) labs(`labs') directed
generate str12 region = "Territories"
foreach s in CT ME MA NH RI VT NJ NY PA {
	replace region = "Northeast" if _nwnode == "`s'"
}
foreach s in IL IN MI OH WI IA KS MN MO NE ND SD {
	replace region = "Midwest" if _nwnode == "`s'"
}
foreach s in DE MD VA WV NC SC GA FL KY TN AL MS AR LA OK TX {
	replace region = "South" if _nwnode == "`s'"
}
foreach s in AZ CO ID MT NV NM UT WY AK CA HI OR WA {
	replace region = "West" if _nwnode == "`s'"
}

nwplot flows, layout(chord, ribbons group(region) outertrack sortflow) lab export("fs_flows_ribbons.png") replace exportopt(width(1800))
* thinned out: only routes of at least 8 between two states, coloured by the region of the origin, with arrowheads
nwplot flows, layout(chord, ribbons group(region) minflow(8) ribboncolor(group) direction(arrows) ribbonalpha(0.55) palette(set1)) lab ///
	export("fs_flows_thin.png") replace exportopt(width(1800))

* a small made-up table of flows
nwclear
matrix FM = (0,10,5,2,0,0 \ 8,0,3,1,4,0 \ 4,6,0,9,0,2 \ 1,2,7,0,5,3 \ 0,5,0,6,0,8 \ 2,0,1,4,7,0)
nwset, mat(FM) name(mig) labs(Ayres,Brent,Cadiz,Dover,Elm,Fife) directed
generate str8 area = cond(_n <= 3, "North", cond(_n <= 5, "Centre", "South"))
nwplot mig, layout(chord, ribbons group(area) outertrack) lab export("fs_small_ribbons.png") replace exportopt(width(1200))

* The two flow pictures are reduced for the web (1400 px wide, 256 colours; about 270 and 215 KB) after this do-file ran:
*   magick fs_flows_ribbons.png -resize 1400x -colors 256 -dither None -define png:compression-level=9 PNG8:fs_flows_ribbons.png
*   magick fs_flows_thin.png    -resize 1400x -colors 256 -dither None -define png:compression-level=9 PNG8:fs_flows_thin.png
* (no SVG of the flow pictures: the ribbons are thousands of polygons, about 4 MB)

* ---------------------------------------------------------------- 2. network plot and block-coloured sociomatrix
nwclear
nwwebuse sampson, nwclear
nwsymmetrize samplike, mode(max) generate(sym)
local pal "102,194,165 252,141,98 141,160,203"
nwplot sym, color(faction, colorpalette(`pal')) nodefactor(2.2) edgecolorpalette(gs12) edgefactor(0.4) layout(stress) legendopt(off) ///
	name(fs_net, replace)
nwplotmatrix sym, blockcolor(faction) lab grid colorpalette(`pal') name(fs_mat, replace)
graph combine fs_net fs_mat, cols(2) xsize(11) ysize(5) graphregion(color(white)) name(fs_panel, replace)
graph export "fs_blocks_panel.png", width(2000) replace
graph export "fs_blocks_panel.svg", replace
