* cross-check of link prediction, current-flow betweenness, VoteRank, trophic levels, onion layers, truss numbers,
* resistance distance, Kirchhoff and Wiener index and the Kemeny constant with NetworkX 3.7 values
* (cscripts/sna2_fixture; VoteRank in exact arithmetic: NetworkX breaks exact ties by rounding noise)
cscript
do unw_core.do
run cscripts/sna2_compare.ado
sna2_run cscripts/sna2_fixture 3
di "PASS test_sna2_networkx"
