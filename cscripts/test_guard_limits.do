cscript

clear mata
do unw_core.do
set more off

* nwhomophily and nwdyadprob density() draw the ties from all n*n dyads (about 86 bytes per dyad): refused above 100,000,000 dyads
* (10,000 nodes), at once and before any matrix is built. nwbetween's time guard lowers its rate above 20,000 nodes (cache): the
* estimate for 100,000 nodes with 1,000,000 arcs on 8 processors is about 6 minutes (measured: 5.7 minutes on 8 processors).
set obs 10001
gen hom = ceil(runiform() * 3)
capture nwhomophily hom, homophily(.8) density(.0001) nodes(10001) name(toobig)
assert _rc == 484

local r100 = 2.2e8 / max(1, (100000 / 20000)^.45)
capture _nwtimeguard, command(nwbetween) nodes(100000) model(bfs) ties(1000000) rate(`r100') threads(8)
assert _rc == 484
* 20,000 nodes with 200,000 arcs keeps the rate 2.2e8: 36 s on one processor, 7 s on 8
capture _nwtimeguard, command(nwbetween) nodes(20000) model(bfs) ties(200000) rate(2.2e8) threads(8)
assert _rc == 0
di "=== guard limits: nwhomophily above 10,000 nodes refused; nwbetween estimate for 100,000 nodes refused REGRESSION VERIFIED ==="

* nwinstall without an option does nothing, so it says what to type instead of reporting success (and sends no install count)
capture nwinstall
assert _rc == 198
di "=== nwinstall without an option is an error REGRESSION VERIFIED ==="
