cscript

do unw_core.do

* nwplotevents: timeline and arc diagram of the events of an event network.
* Checks the returned counts, the elements of exported SVG files (arcs are one path each, a filled marker is two circles, a hollow
* one circle, an arrowhead one path, a connecting line one line), the window, top(), type, ties, undirected, two-mode and the errors.
* Prints "nwplotevents: all passed" on success.

set graphics off

capture program drop _tpe_events
program _tpe_events
	args dir
	clear
	nwclear
	set obs 6
	generate str1 s = substr("AABCDA", _n, 1)
	generate str1 r = substr("BBCAAD", _n, 1)
	generate t = real(substr("122456", _n, 1))
	nwset s r, `dir' eventtime(t) name(e6)
end

* count of an element in an svg file (non-overlapping)
capture program drop _tpe_cnt
program _tpe_cnt, rclass
	args file tag
	tempname fh
	local n 0
	file open `fh' using `"`file'"', read text
	file read `fh' line
	while r(eof) == 0 {
		local rest `"`line'"'
		while strpos(`"`rest'"', "<`tag' ") | strpos(`"`rest'"', "<`tag'>") {
			local p = min(cond(strpos(`"`rest'"', "<`tag' ") > 0, strpos(`"`rest'"', "<`tag' "), 1e9), ///
				cond(strpos(`"`rest'"', "<`tag'>") > 0, strpos(`"`rest'"', "<`tag'>"), 1e9))
			local ++n
			local rest = substr(`"`rest'"', `p' + 1, .)
		}
		file read `fh' line
	}
	file close `fh'
	return scalar n = `n'
end

forvalues i = 1/6 {
	local f`i' "`c(tmpdir)'/tpe_f`i'.svg"
}
local gph "`c(tmpdir)'/tpe_g"

* ---------------------------------------------------------------- 1. directed timeline
_tpe_events directed
nwplotevents e6, export(`f1')
assert r(N) == 6 & r(N_total) == 6 & r(N_window) == 6 & r(N_actors) == 4 & r(N_nodes) == 4
assert r(tmin) == 1 & r(tmax) == 6 & r(directed) == 1
assert r(N_tied) == 2          // the two events at time 2
assert "`r(layout)'" == "timeline" & "`r(order)'" == "activity" & "`r(netname)'" == "e6" & "`r(graph)'" == "nwplotevents"
* A: 5 events (sent 3, received 2); activity order puts A first
assert word("`r(actors)'", 1) == "A"
assert `: word count `r(actors)'' == 4
_tpe_cnt `f1' circle
assert r(n) == 3 * 6          // filled sender marker (2 circles) + hollow receiver ring (1)
_tpe_cnt `f1' path
assert r(n) == 6              // one arrowhead per event
_tpe_cnt `f1' line
local l_arrow = r(n)

* no arrow heads: no paths; dotsonly: the six connecting lines are gone
nwplotevents e6, noarrows export(`f2')
_tpe_cnt `f2' path
assert r(n) == 0
_tpe_cnt `f2' line
assert r(n) == `l_arrow'
nwplotevents e6, dotsonly export(`f3')
_tpe_cnt `f3' line
assert r(n) == `l_arrow' - 6
_tpe_cnt `f3' circle
assert r(n) == 18
confirm file `f1'

* ---------------------------------------------------------------- 2. arc diagram
nwplotevents e6, arc export(`f4')
assert r(N) == 6 & r(N_loops) == 0 & "`r(layout)'" == "arc"
_tpe_cnt `f4' path
assert r(n) == 6              // one polyline per event (the arcs of a colour class are one path each)
_tpe_cnt `f4' circle
assert r(n) == 2 * 4          // the four actors

* ---------------------------------------------------------------- 3. window, top, order
nwplotevents e6, from(2) to(5) export(`f5')
assert r(N) == 4 & r(N_window) == 4 & r(N_total) == 6 & r(tmin) == 2 & r(tmax) == 5
_tpe_cnt `f5' circle
assert r(n) == 3 * 4
nwplotevents e6, from(2)
assert r(N) == 5
nwplotevents e6, to(1)
assert r(N) == 1 & r(N_actors) == 2
nwplotevents e6, top(2)
* A is in every event but one; the second most active is B or C or D (3 events each: B 3, C 2, D 2): A and B -> events A-B twice
assert r(N) == 2 & r(N_actors) == 2 & r(N_window) == 6 & "`r(actors)'" == "A B"
nwplotevents e6, top(10)
assert r(N) == 6
nwplotevents e6, order(name)
assert "`r(actors)'" == "A B C D"
nwplotevents e6, order(first)
assert "`r(actors)'" == "A B C D"
nwplotevents e6, order(id) maxlabels(0)
assert "`r(actors)'" == "A B C D"
nwplotevents e6, order(first) from(4)
assert "`r(actors)'" == "A C D"
nwplotevents e6, eventorder
assert r(tmin) == 1 & r(N) == 6
nwplotevents e6, arc top(3) from(2) to(5)
* events among A, B, C in 2..5: A-B(2), B-C(2), C-A(4)
assert r(N) == 3 & r(N_actors) == 3

* ---------------------------------------------------------------- 4. undirected, loops, name, saving
_tpe_events undirected
nwplotevents e6, export(`f6')
assert r(directed) == 0
_tpe_cnt `f6' circle
assert r(n) == 4 * 6          // both ends filled
nwplotevents e6, name(mygraph)
assert "`r(graph)'" == "mygraph"
graph describe mygraph
nwplotevents e6, arc saving(`gph')
confirm file `gph'.gph

clear
input str1 s str1 r t
A A 1
A B 2
B A 3
B B 3
end
nwset s r, directed eventtime(t) name(lp)
nwplotevents lp
assert r(N) == 4
nwplotevents lp, arc
assert r(N) == 2 & r(N_loops) == 2

* ---------------------------------------------------------------- 5. typed events
clear
input str1 s str1 r t v
A B 1 1
A B 2 2
B C 2 2
C A 4 3
D A 5 1
A D 6 3
end
nwset s r v, directed eventtime(t) name(ty)
nwplotevents ty, type
assert "`r(types)'" == "1 2 3" & r(N) == 6
nwplotevents ty, type arc
assert "`r(types)'" == "1 2 3"
nwplotevents ty
assert "`r(types)'" == ""

* more than 12 values
clear
set obs 40
generate s = mod(_n, 5) + 1
generate r = mod(_n, 5) + 2
generate t = _n
generate v = _n
tostring s r, replace
nwset s r v, directed eventtime(t) name(many)
capture nwplotevents many, type
assert _rc == 198
nwplotevents many
assert r(N) == 40

* ---------------------------------------------------------------- 6. two-mode and a larger log; the data in memory are unchanged
clear
input str2 s str2 r t
a1 b1 1
a2 b1 2
a1 b2 3
a3 b2 3
end
nwset s r, twomode eventtime(t) name(tm)
clear
set obs 7
generate x = _n
nwplotevents tm
assert r(N) == 4 & r(N_actors) == 5
assert _N == 7
summarize x
assert r(sum) == 28

clear
set seed 11
set obs 3000
generate s = ceil(30*runiform()^2)
generate r = ceil(30*runiform()^2)
replace r = mod(s, 30) + 1 if r == s
generate t = floor(100*runiform())
nwset s r, directed eventtime(t) name(big)
nwplotevents big
assert r(N) == 3000 & r(N_actors) == 30
nwplotevents big, arc
assert r(N) == 3000
nwplotevents big, lines
assert r(N) == 3000
nwplotevents big, top(10) from(20) to(40)
assert r(N) < r(N_window) & r(N_actors) == 10 & r(tmin) >= 20 & r(tmax) <= 40

* ---------------------------------------------------------------- 7. errors
* a network that is not an event network
nwclear
nwset, mat((0,1\1,0)) name(stat) undirected
capture nwplotevents stat
assert _rc == 198
clear
input str1 s str1 r t
A B 1
B A 2
end
nwset s r, directed time(t) name(snap)
capture nwplotevents snap
assert _rc == 198
clear
input str1 s str1 r t
A B 1
B A 2
end
nwset s r, directed eventtime(t) name(ev)
capture nwplotevents nosuchnet
assert _rc != 0
capture nwplotevents ev, order(zzz)
assert _rc == 198
capture nwplotevents ev, top(0)
assert _rc == 198
capture nwplotevents ev, top(1.5)
assert _rc == 198
capture nwplotevents ev, from(abc)
assert _rc == 198
capture nwplotevents ev, from(5) to(2)
assert _rc == 198
capture nwplotevents ev, from(10)
assert _rc == 2000
capture nwplotevents ev, arc eventorder
assert _rc == 198
capture nwplotevents ev, lines dotsonly
assert _rc == 198
capture nwplotevents ev, maxlabels(-1)
assert _rc == 198
capture nwplotevents ev, name(1bad name)
assert _rc != 0
capture nwplotevents ev, saving(x)
assert _rc == 0
capture erase x.gph

* no Mata variable is left behind
nwplotevents ev
capture mata: __nwpe_nm
assert _rc != 0
capture mata: __nwpe_E
assert _rc != 0

forvalues i = 1/6 {
	erase `f`i''
}
capture erase `gph'.gph
di "nwplotevents: all passed"
