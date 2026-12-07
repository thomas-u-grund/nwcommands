* Figures of the What's new page. Run from this folder with Stata 17: do make_whatsnew_figures.do
* Requires nwcommands 3.48.0 or later (the native plugin of generation 15 for edge bundling).
* Data: florentine (16 families), karate (34 members) from the networkdata collection (David Schoch).
nwwebuse florentine, nwclear
gen wg = 1 + (wealth > 20) + (wealth > 50)
label define wgl 1 "poor" 2 "middle" 3 "rich"
label values wg wgl

nwplot flomarriage, layout(stress) size(wealth) label(_nwnode) scheme(s1network) export("wn_stress.svg") replace
nwplot flomarriage, layout(arc, sort(wealth)) label(_nwnode) scheme(s1network) export("wn_arc.svg") replace
nwplot flomarriage, layout(chord, sort(wealth)) label(_nwnode) scheme(s1network) export("wn_chord.svg") replace
nwplot flomarriage, layout(hive, axes(wg) sort(seat)) color(wg) scheme(s1network) export("wn_hive.svg") replace

nwwebuse karate, nwclear
nwplot karate, layout(chord) arcstyle(bundle) scheme(s1network)
graph export "wn_bundle.png", width(960) replace

set seed 7
nwdiffuse simulate karate, model(sir) beta(.12) gamma(.15) nseeds(1) reps(200) steps(30) plot(counts) ///
    generate(sir_t) scheme(s1mono) export("wn_sir.svg", replace)

* The temporal path figure is made by the example of tutorial 18 (plot_tpath_scatter.svg) and copied here:
* copy "../../../tutorials/18-networks-over-time/plot_tpath_scatter.svg" "wn_tpath.svg", replace
