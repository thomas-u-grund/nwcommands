cscript
* nwunab, and the commands that use it or _all, say what is wrong: no network in memory, a name that is not a network,
* too few or too many networks. Up to 3.43.0: a Mata type mismatch (r(3000)), "variable zz not found" (r(111)) and
* "Network _all not found".
do unw_core.do

nwclear
capture nwunab x : c1a c1b, min(2)
assert _rc == 482
capture nwds
assert _rc == 482
capture nwsummarize _all
assert _rc == 482

nwrandom 10, prob(.3) name(a1)
nwrandom 10, prob(.3) name(a2)
capture nwunab x : a1 zz, min(2)
assert _rc == 482
capture nwunab x : zz
assert _rc == 482
nwunab x : a1 a2, min(2)
assert "`x'" == "a1 a2"
nwunab x : a*
assert "`x'" == "a1 a2"
assert "`r(networks)'" == "2"
nwunab x : a1-a2
assert "`x'" == "a1 a2"
capture nwunab x : a1, min(2)
assert _rc == 102
capture nwunab x : a*, max(1)
assert _rc == 103
nwds
assert "`r(netlist)'" == "a1 a2"

di "test_nwunab_messages: PASS"
