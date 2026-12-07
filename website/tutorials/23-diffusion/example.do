* nwcommands tutorial 23: diffusion and contagion
* Requires the core nwcommands.

* 1. A small network: who hears the news, and when?
clear
input from to
 1  2
 1  3
 1  4
 1  5
 2  6
 6  7
 7  8
 7  9
 8  9
 8 10
10 11
10 12
12 13
end
nwfromedge from to, name(festival) undirected
local names Ava Ben Cleo Dan Eva Nia Maya Leo Imani Kai Omar Pia Ruth
generate name = word("`names'", _n)
generate seed = inlist(name, "Ava", "Kai")
nwdiffuse simulate festival, model(threshold) threshold(1) seedvar(seed) generate(t_simple) steps(10)
list name t_simple, noobs sep(0)

* 2. Complex contagion: two adopting friends are needed
nwdiffuse simulate festival, model(threshold) threshold(2) seedvar(seed) generate(t_complex) steps(10)
replace seed = inlist(name, "Maya", "Leo")
nwdiffuse simulate festival, model(threshold) threshold(2) seedvar(seed) generate(t_triangle) steps(10) replace
list name t_complex t_triangle if !missing(t_triangle), noobs sep(0)

* 3. Observed adoption: smoking among the Glasgow girls
nwwebuse glasgow, nwclear
generate toa = cond(smoke1 > 1, 1, cond(smoke2 > 1, 2, cond(smoke3 > 1, 3, .)))
tabulate toa, missing
nwdiffuse curve, toa(toa)

* 4. Exposure and thresholds
nwdiffuse exposure glasgow1, toa(toa) generate(expo) count(nexp) lag(1)
summarize expo2 expo3 nexp2 nexp3
nwdiffuse threshold glasgow1, toa(toa) generate(thresh) lag(1)
summarize thresh

* 5. Does exposure predict adoption? A discrete-time hazard model
preserve
nwdiffuse long glasgow1, toa(toa) clear
list in 1/4, noobs
logit adopt exposure i.period
restore

* 6. Simulating a cascade on the friendship network
nwdiffuse simulate glasgow1, model(cascade) prob(0.2) nseeds(5) seed(23) generate(t_ic) steps(10)
nwdiffuse curve, toa(t_ic)
