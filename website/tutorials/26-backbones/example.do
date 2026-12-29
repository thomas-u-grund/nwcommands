* nwcommands tutorial 26: backbones
* Requires the core nwcommands. nwwebuse downloads the data (internet connection needed).
nwwebuse usair_full_bts, nwclear

* 1. Passengers in both directions, as one undirected network
nwsymmetrize usair_full_passengers, mode(sum) generate(flights)
nwsummarize flights

* 2. One cutoff for all
nwbackbone flights, method(global) threshold(100000) name(cut)

* 3. Rules about structure
nwbackbone flights, method(mst) name(tree)
nwbackbone flights, method(strongest) top(1) name(best)
nwbackbone flights, method(metric) name(metric)
nwbackbone flights, method(salience) name(salient)

* 4. Statistical tests
nwbackbone flights, method(disparity) name(disparity)
nwbackbone flights, method(disparity) alpha(.01) name(strict)
nwbackbone flights, method(noisecorrected) name(noise)

* 5. Maps (continental United States)
local map nodexy(lon lat) basemap(usmap if !inlist(state, "AK", "HI"), lcolor(gs12)) arcstyle(straight)
local look nodefactor(.2) edgefactor(.4) edgeopacity(40) scheme(s1color)
foreach net in flights metric tree disparity {
	nwplot `net' if lat<50 & lat>24 & lon>-126 & lon<-66, `map' `look' export("map_`net'.png") replace
}

* 6. A two-mode network: which ties of the projection are more than chance?
nwwebuse davis, nwclear
nwbackbone davis, method(sdsm) project(1) alpha(0.2) name(sigwomen)
