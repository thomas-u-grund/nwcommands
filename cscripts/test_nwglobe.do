* nwglobe: a small network with coordinates; the page, the counts and the errors
clear all
set more off
capture program drop chk
program chk
	args what got want
	if `"`got'"' != `"`want'"' di as err "FAILED: `what': got [`got'], expected [`want']"
	else di as txt "ok: `what'"
end
input u v w
1 2 1
1 3 2
2 3 3
3 4 1
end
nwfromedge u v w, name(g4) undirected
clear
input lat lon str12 nm byte grp
 52.5 13.4 "Berlin" 1
 40.7 -74.0 "New York" 2
 -33.9 151.2 "Sydney" 3
 35.7 139.7 "Tokyo" 3
end
local f "`c(tmpdir)'/nwglobe_test.html"
nwglobe g4, latitude(lat) longitude(lon) label(nm) color(grp) saving("`f'") replace noopen
chk "nodes" "`r(nodes)'" 4
chk "edges" "`r(edges)'" 4
nwglobe g4, lat(lat) lon(lon) minweight(2) saving("`f'") replace noopen
chk "minweight edges" "`r(edges)'" 2
* the page has the data and no left-over placeholder
tempname fh
file open `fh' using "`f'", read text
local found 0
local left 0
file read `fh' line
while r(eof) == 0 {
	if strpos(`"`line'"', "1 (2 ties)") local found 1
	if strpos(`"`line'"', "NWGLOBE_DATA") local left 1
	file read `fh' line
}
file close `fh'
chk "node 1 in the page" "`found'" 1
chk "no placeholder left" "`left'" 0
capture nwglobe g4, lat(lat) lon(lon) saving("`f'") noopen
chk "refuses to overwrite" "`=_rc'" 602
replace lat = . in 2
capture nwglobe g4, lat(lat) lon(lon) saving("`f'") replace noopen
chk "missing coordinates" "`=_rc'" 416
replace lat = 95 in 2
capture nwglobe g4, lat(lat) lon(lon) saving("`f'") replace noopen
chk "latitude out of range" "`=_rc'" 198
capture nwglobe g4, lat(lat) lon(lon) edgeopacity(120) saving("`f'") replace noopen
chk "edgeopacity range" "`=_rc'" 198
capture nwglobe g4, lat(lat) lon(lon) strength(foo) saving("`f'") replace noopen
chk "strength values" "`=_rc'" 198
replace lat = 40.7 in 2
nwglobe g4, lat(lat) lon(lon) strength(none) edgewidth(2) saving("`f'") replace noopen
chk "strength none runs" "`r(edges)'" 4
* defaults: no latitude()/longitude() -> lat and lon are found; without them an error
nwglobe g4, saving("`f'") replace noopen
chk "default lat/lon found" "`r(edges)'" 4
rename lat Lat
rename lon Long
nwglobe g4, saving("`f'") replace noopen
chk "Lat and Long found" "`r(edges)'" 4
rename Lat y1
capture nwglobe g4, saving("`f'") replace noopen
chk "no coordinates found" "`=_rc'" 111
rename y1 lat
rename Long lon
replace lat = 40.7 in 2
nwglobe g4, lat(lat) lon(lon) borders saving("`f'") replace noopen
chk "borders runs" "`r(edges)'" 4
tempname fhb
file open `fhb' using "`f'", read text
file read `fhb' line
local hasb 0
while r(eof) == 0 {
	if strpos(`"`macval(line)'"', "const BORD=[[") local hasb 1
	file read `fhb' line
}
file close `fhb'
chk "borders in page" "`hasb'" 1
capture nwglobe g4, lat(lat) lon(lon) flow(sideways) saving("`f'") replace noopen
chk "flow values" "`=_rc'" 198
nwglobe g4, lat(lat) lon(lon) flow(off) saving("`f'") replace noopen
chk "flow off runs" "`r(edges)'" 4
capture erase "`f'"
di as txt "=== nwglobe REGRESSION VERIFIED ==="
