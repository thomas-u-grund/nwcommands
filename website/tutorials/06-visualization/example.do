* Tutorial 5: Visualization
* Run from a directory with nwcommands net-installed (not a dev checkout).

* A basic plot of the current network - no styling, just structure
nwwebuse florentine, nwclear
nwplot flomarriage, scheme(s1network) export("plot_basic.svg") replace

* Layout algorithms position the same nodes differently
nwplot flomarriage, layout(circle) scheme(s1network) export("plot_circle.svg") replace
nwplot flomarriage, layout(kk) scheme(s1network) export("plot_kk.svg") replace

* Color, symbol, and size can each be driven by a variable
nwwebuse glasgow, nwclear
nwplot glasgow1, color(smoke1) symbol(sport1) size(alcohol1) scheme(s1network) export("plot_styled.svg") replace

* nwcommands ships three schemes purpose-built for network plots
nwplot glasgow1, color(smoke1) symbol(sport1) size(alcohol1) scheme(s2network) export("plot_scheme2.svg") replace
nwplot glasgow1, color(smoke1) symbol(sport1) size(alcohol1) scheme(s3network) export("plot_scheme3.svg") replace

* Highlight a shortest path between two nodes
nwwebuse florentine, nwclear
nwpath flomarriage, ego(medici) alter(peruzzi) generate(sp)
nwplot flomarriage, edgecolor(sp_1, legendoff) scheme(s1network) export("plot_path.svg") replace

* interactive opens an editable, browser-based version of the same plot:
* drag nodes to reposition them, edit the color/shape legend directly
nwwebuse glasgow, nwclear
nwplot glasgow1, color(smoke1) symbol(sport1) scheme(s1network) interactive noopen fname(interactive_plot)
display "`r(fname)'"

* Pictograms: color and symbol by gender, then choose man and woman in the
* two drop-downs of the page (pictograms exist in the browser view only)
nwwebuse lazega, nwclear
quietly nwdegree lazega_adv, generate(outdeg indeg)
set seed 42
nwplot lazega_adv, color(gender) symbol(gender) size(indeg) edgefactor(0.4) interactive noopen fname(lazega_pictograms)

* The interactive workflow in four steps, with the advice network of the
* 71 lawyers of the Lazega law firm (colour = office, shape = practice,
* size = indegree).  1. Build the page; fname() names the file and noopen
* writes it without opening the viewer window.  generate(x y) keeps the layout.
nwwebuse lazega, nwclear
quietly nwdegree lazega_adv, generate(outdeg indeg)
set seed 42
nwplot lazega_adv, color(office, colorpalette(navy dkorange gs12)) symbol(practice) size(indeg) label(_nwnode) edgefactor(0.4) generate(x y) interactive noopen fname(lazega_advice_interactive)
display "`r(fname)'"

* 2. (In the browser: drag, recolour, move the sliders, Save nodes, Save edges.
* The two files below were saved in such a session.)
* This downloads them unless they are already in the working directory.
foreach f in lazega_saved_nodes.csv lazega_saved_edges.csv {
	capture confirm file "`f'"
	if _rc copy "https://nwcommands.org/tutorials/05-visualization/`f'" "`f'"
}
* 3. Bring the edits back.  nodefactor() sets the size of the symbols; without
* it, nwplot uses the slider value saved in the node file.
nwplot lazega_adv, nodexy(x y) importcoords("lazega_saved_nodes.csv") edgeimport("lazega_saved_edges.csv") color(office, colorpalette(navy dkorange gs12)) symbol(practice) size(indeg) label(_nwnode) scheme(s1mono) labelopt(mlabsize(tiny)) nodefactor(0.37) export("plot_lazega_bringback.svg") replace

nwwebuse glasgow, nwclear

* nwmovie builds an interactive, browser-based timeline player directly
* from a sequence of waves - drag the slider, watch nodes and ties change
nwmovie glasgow1 glasgow2 glasgow3, noopen fname(friendship_movie)

* ---------------------------------------------------------------------
* Ribbon diagrams of flows and the block-coloured sociomatrix (nwcommands 3.49.0)
* ---------------------------------------------------------------------

* The valued, directed network of flows: the airline routes of the United States
* (usair_full_bts, 549 airports with their state), added up to the number of routes from
* every state to every other state; the census regions are the groups.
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
tabulate region
nwsummarize flows

* Ribbons with the states in their regions; outertrack adds the rings for the flows out and in
nwplot flows, layout(chord, ribbons group(region) outertrack sortflow) label(_nwnode) export("plot_ribbons_states.png") replace exportopt(width(1400))

* Only routes of at least 8 between two states, coloured by the origin region, with arrowheads
nwplot flows, layout(chord, ribbons group(region) minflow(8) ribboncolor(group) direction(arrows) ribbonalpha(0.55) palette(set1)) label(_nwnode) export("plot_ribbons_thin.png") replace exportopt(width(1400))
display r(ribbons)

* Block-coloured sociomatrix: the monks of Sampson, three factions
nwclear
nwwebuse sampson, nwclear
nwsymmetrize samplike, mode(max) generate(sym)
local pal "102,194,165 252,141,98 141,160,203"
nwplot sym, color(faction, colorpalette(`pal')) nodefactor(2.2) edgecolorpalette(gs12) edgefactor(0.4) layout(stress) legendopt(off) name(tut_net, replace)
nwplotmatrix sym, blockcolor(faction) lab grid colorpalette(`pal') name(tut_mat, replace)
graph combine tut_net tut_mat, cols(2) xsize(11) ysize(5) graphregion(color(white)) name(tut_panel, replace)
graph export "plot_blockmatrix.svg", replace
