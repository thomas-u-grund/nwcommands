* Step 2 of 2 for data/chesapeake.nwdta; step 1 is tools/build_chesapeake.R, which documents source and changes.
* Run from the repository root with Stata 17, with this copy of nwcommands first on the adopath.
version 17
clear all
nwclear
tempfile nodes
import delimited using "data/chesapeake_nodes.csv", clear varnames(1) case(preserve) asdouble stringcols(1)
rename name _nwnode
quietly save `nodes'

import delimited using "data/chesapeake_edges.csv", clear varnames(1) case(preserve) asdouble stringcols(1 2)
nwset from to weight, edgelist directed name(chesapeake)

clear
quietly nwload chesapeake, labelonly
quietly merge 1:1 _nwnode using `nodes', assert(match) nogenerate
nwsync chesapeake, label
label define ecolab 1 "Living" 2 "Nonliving pool" 3 "Input" 4 "Output" 5 "Respiration"
label values ECO ecolab
recast long ECO
recast double Biomass
keep _nwnode ECO Biomass
nwsave "data/chesapeake", replace

nwuse "data/chesapeake.nwdta", nwclear
nwsummarize chesapeake
list _nwnode ECO Biomass, clean
