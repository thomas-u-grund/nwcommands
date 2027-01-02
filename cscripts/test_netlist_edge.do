// netlists of the centrality commands: repeated networks, and no variables left when one network fails
clear all
adopath ++ "`c(pwd)'"
adopath ++ "`c(pwd)'/lib"

qui nwrandom 8, prob(.5) name(g) undirected

// a network named twice is run once
nwevcent g g, generate(d)
confirm variable d_g, exact
nwevcent g g, generate(d) replace

// the second network has no ties: nothing stays behind from the first, other variables stay
qui nwrandom 8, prob(0) name(none) undirected
gen keepme = 1
capture noisily nwhits g none, generate(q)
assert _rc == 459
foreach v in q_g_hub q_g_aut q_none_hub q_none_aut {
	capture confirm variable `v', exact
	assert _rc
}
confirm variable keepme d_g

// also inside a caller's preserve
preserve
nwevcent g, generate(inside)
nwkatz g g, generate(k)
confirm variable k_g, exact
restore
di "PASS netlist edge cases"
