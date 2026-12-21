cscript
* _nwtimeguard: the estimate is divided by 1 + 0.6*(threads-1) (at most 8 threads count), so a search that would be refused on one
* processor can run on several. 100,000 nodes with 2,000,000 ties at the rate 6.6e8 is 606 seconds on one processor (limit 120).
do unw_core.do
capture _nwtimeguard, command(nwx) nodes(100000) model(bfs) ties(2000000) rate(6.6e8)
assert _rc == 484
capture _nwtimeguard, command(nwx) nodes(100000) model(bfs) ties(2000000) rate(6.6e8) threads(2)
assert _rc == 484
* 4 processors: 606 / 2.8 = 216 s, still refused; 8 processors: 606 / 5.2 = 117 s, allowed
capture _nwtimeguard, command(nwx) nodes(100000) model(bfs) ties(2000000) rate(6.6e8) threads(4)
assert _rc == 484
capture _nwtimeguard, command(nwx) nodes(100000) model(bfs) ties(2000000) rate(6.6e8) threads(8)
assert _rc == 0
* more than 8 processors count as 8
capture _nwtimeguard, command(nwx) nodes(100000) model(bfs) ties(2000000) rate(6.6e8) threads(64)
assert _rc == 0
capture _nwtimeguard, command(nwx) nodes(100000) model(bfs) ties(4000000) rate(6.6e8) threads(64)
assert _rc == 484
* the message names the processors
quietly log using "`c(tmpdir)'/nwtg.log", text replace name(tgl)
capture noisily _nwtimeguard, command(nwx) nodes(100000) model(bfs) ties(2000000) rate(6.6e8) threads(2)
quietly log close tgl
tempname fh
file open `fh' using "`c(tmpdir)'/nwtg.log", read text
local seen 0
file read `fh' line
while r(eof) == 0 {
	if strpos(`"`macval(line)'"', "and 2 processors") > 0 local seen 1
	file read `fh' line
}
file close `fh'
assert `seen' == 1
* below 5,000 nodes nothing is tested; force skips the test
_nwtimeguard, command(nwx) nodes(4000) model(bfs) ties(2000000) rate(1e3) threads(1)
_nwtimeguard, command(nwx) nodes(100000) model(bfs) ties(2000000) rate(6.6e8) force
