*! nwglobe: a network on a rotating globe (a self-contained web page you can turn with the mouse)
*! Nodes need a latitude and a longitude (variables in the data, one row per node, as in nwplot, nodexy()).

capture program drop nwglobe
program nwglobe, rclass
	version 14.0
	_nwlibcheck
	syntax [anything(name=netname)] [ , LATitude(varname numeric) LONgitude(varname numeric) ///
		SIZe(varname numeric) COLor(varname numeric) LABel(varname string) TOOLtip(varname string) ///
		MINWeight(real 0) EDGEOPacity(real 60) EDGEWidth(real 1) STRength(string) TITle(string) SAVing(string) BORDers LIGHT FLOW(string) VIDeo(string) VIDSeconds(integer 10) VIDFps(integer 24) VIDSize(integer 1080) NOOpen replace ]

	_nwsyntax `netname', max(1)
	// no latitude() or longitude(): look for the usual names (lat, latitude, lon, long, lng, longitude; any case)
	if "`latitude'`longitude'" == "" local auto 1
	if "`latitude'" == "" {
		foreach v in lat Lat LAT latitude Latitude LATITUDE {
			capture confirm numeric variable `v'
			if !_rc & "`latitude'" == "" local latitude `v'
		}
	}
	if "`longitude'" == "" {
		foreach v in lon Lon LON long Long LONG lng Lng longitude Longitude LONGITUDE {
			capture confirm numeric variable `v'
			if !_rc & "`longitude'" == "" local longitude `v'
		}
	}
	if "`latitude'" == "" | "`longitude'" == "" {
		di as err "{p 0 0 2}No latitude and longitude found. Name the variables with {bf:latitude()} and {bf:longitude()}, or call them {bf:lat} and {bf:lon}.{p_end}"
		exit 111
	}
	if "`auto'" != "" di as txt "Using {bf:`latitude'} as latitude and {bf:`longitude'} as longitude (set them with {bf:latitude()} and {bf:longitude()})."
	// no label(): use the node names kept in _nwnode (as saved with the network), if there are any
	if "`label'" == "" {
		capture confirm string variable _nwnode
		if !_rc local label _nwnode
	}
	if `nodes' > _N {
		di as err "{p 0 0 2}The data have " _N " rows but network {bf:`netname'} has `nodes' nodes: nwglobe reads one row per node (the same rows as {bf:nwplot, nodexy()}).{p_end}"
		exit 198
	}
	// the rows of the data may have been sorted: put a copy of them in node order (the data themselves stay as they are)
	preserve
	capture confirm string variable _nwnode, exact
	if !_rc | `"`: char _dta[nwnamed]'"' != "" _nwsyncrows `netname'
	quietly count if missing(`latitude', `longitude') in 1/`nodes'
	if r(N) > 0 {
		di as err "{p 0 0 2}`r(N)' of the `nodes' nodes have no latitude or longitude. Fill them in, or make a smaller network with {bf:nwsubset} first.{p_end}"
		exit 416
	}
	quietly summarize `latitude' in 1/`nodes'
	local bad = (r(min) < -90 | r(max) > 90)
	quietly summarize `longitude' in 1/`nodes'
	if `bad' | r(min) < -180 | r(max) > 360 {
		di as err "{p 0 0 2}Latitudes run from -90 to 90 and longitudes from -180 to 180 (degrees). Check {bf:latitude()} and {bf:longitude()}.{p_end}"
		exit 198
	}
	// the page in the temporary folder is nwglobe's own and is written again; a file named in saving() needs replace
	local own = (`"`saving'"' == "")
	if `own' local saving `"`c(tmpdir)'/nwglobe_`netname'.html"'
	local saving = subinstr(`"`saving'"', "\", "/", .)
	capture confirm file `"`saving'"'
	if !_rc & "`replace'" == "" & !`own' {
		di as err "{p 0 0 2}File `saving' exists already; use {bf:replace}.{p_end}"
		exit 602
	}
	if "`flow'" == "" local flow "on"
	if !inlist("`flow'", "on", "off", "slow", "fast") {
		di as err "flow() is one of: on, off, slow, fast."
		exit 198
	}
	local flowspeed = cond("`flow'" == "off", 0, cond("`flow'" == "slow", .4, cond("`flow'" == "fast", 2.5, 1)))
	if "`strength'" == "" local strength "both"
	if !inlist("`strength'", "both", "width", "opacity", "none") {
		di as err "strength() is one of: both, width, opacity, none."
		exit 198
	}
	local sw = inlist("`strength'", "both", "width")
	local so = inlist("`strength'", "both", "opacity")
	if `edgewidth' <= 0 {
		di as err "edgewidth() must be positive: 1 is the usual width, 2 twice as wide."
		exit 198
	}
	if `edgeopacity' < 0 | `edgeopacity' > 100 {
		di as err "edgeopacity() is a percentage from 0 to 100."
		exit 198
	}
	if `"`title'"' == "" local title "`netname'"
	local files nwglobe_template.html nwglobe_coast.txt
	if "`borders'" != "" local files `files' nwglobe_borders.txt
	if `"`video'"' != "" local files `files' nwglobe_video.sh
	foreach f in `files' {
		capture findfile `f'
		if _rc {
			di as err "{p 0 0 2}`f' not found; reinstall the package with {bf:nwinstall, all}.{p_end}"
			exit 601
		}
		local p_`=subinstr("`f'", ".", "_", .)' `"`r(fn)'"'
	}

	// the ties: written straight to a file by Mata; the degrees come back in a variable
	tempvar deg
	quietly gen double `deg' = .
	tempfile fedges fnodes
	quietly nwtomata `netname', mat(__nwglobe_m)
	mata: _nwglobe_edges(`"`fedges'"', `minweight', "`deg'", `nodes', ("`directed'" == "true"))
	local nedges = r(nedges)
	local nmiss = r(nmiss)
	capture mata: mata drop __nwglobe_m
	if `nmiss' > 0 di as txt "(note: `nmiss' ties with a missing value are not drawn)"

	// size: 0 to 1 (the square root of it is the radius)
	tempvar sz
	if "`size'" == "" quietly gen double `sz' = `deg'
	else quietly gen double `sz' = `size'
	quietly summarize `sz' in 1/`nodes'
	local smin = r(min)
	local smax = r(max)
	if r(N) == 0 {
		di as err "{p 0 0 2}{bf:size()}: {bf:`size'} is missing for every node.{p_end}"
		exit 2000
	}
	// a missing size: the smallest size, as in nwplot
	quietly count if missing(`sz') in 1/`nodes'
	if r(N) > 0 di as txt "(note: " r(N) " nodes have no value of {bf:`size'}; drawn with the smallest size)"
	quietly replace `sz' = `smin' if missing(`sz')
	quietly replace `sz' = cond(`smax' > `smin', (`sz' - `smin') / (`smax' - `smin'), .5)

	// colour: one colour per value of color(), eight in turn
	tempvar cg
	if "`color'" != "" quietly egen `cg' = group(`color') in 1/`nodes'
	else quietly gen byte `cg' = 0
	local pal0 "#e8fff7"
	if "`light'" != "" {
		local pal1 "#6f42c1"
		local pal2 "#d9730d"
		local pal3 "#1f8a70"
		local pal4 "#c2255c"
		local pal5 "#1c7ed6"
		local pal6 "#e8590c"
		local pal7 "#5c940d"
		local pal8 "#495057"
	}
	else {
	local pal1 "#7fe3c3"
	local pal2 "#ffd166"
	local pal3 "#ff7a90"
	local pal4 "#8ab4ff"
	local pal5 "#c59bff"
	local pal6 "#9be564"
	local pal7 "#ffa75e"
	local pal8 "#d9d9d9"
	}
	if "`light'" != "" local pal0 "#5b3aa8"

	// the nodes: label, tooltip, latitude, longitude, size, colour
	tempname fh
	quietly file open `fh' using `"`fnodes'"', write text replace
	forvalues i = 1/`nodes' {
		local lab "`i'"
		if "`label'" != "" local lab = `label'[`i']
		local tip "`lab'"
		if "`tooltip'" != "" local tip = `tooltip'[`i']
		else local tip "`lab' (`=`deg'[`i']' ties)"
		foreach v in lab tip {
			local `v' = subinstr(subinstr(subinstr(`"``v''"', "\", "", .), `"""', "", .), char(10), " ", .)
			local `v' = subinstr(`"``v''"', "</", "< /", .)
		}
		local c = `cg'[`i']
		if `c' == . local c 0
		else if "`color'" != "" local c = mod(`c' - 1, 8) + 1
		file write `fh' `"["`lab'","`tip'",`=string(`latitude'[`i'], "%9.4f")',`=string(`longitude'[`i'], "%9.4f")',`=string(`sz'[`i'], "%6.4f")',"`pal`c''"],"' _n
	}
	file close `fh'

	local note ""
	if `minweight' > 0 local note "ties of at least `minweight'"
	local title = subinstr(subinstr(`"`title'"', "\", "", .), `"""', "", .)
	mata: _nwglobe_build(`"`p_nwglobe_template_html'"', `"`p_nwglobe_coast_txt'"', `"`p_nwglobe_borders_txt'"', `"`fnodes'"', `"`fedges'"', `"`saving'"', `"`title'"', `nodes', `nedges', `"`note'"', `edgeopacity' / 100, `edgewidth', `sw', `so', ("`light'" != ""), `flowspeed')
	di as txt "Globe written to {bf:`saving'}"
	return local file `"`saving'"'
	return scalar nodes = `nodes'
	return scalar edges = `nedges'
	if `"`video'"' != "" {
		local video = subinstr(`"`video'"', "\", "/", .)
		if !regexm(lower(`"`video'"'), "\.mp4$") local video `"`video'.mp4"'
		capture confirm file `"`video'"'
		if !_rc & "`replace'" == "" {
			di as err "{p 0 0 2}File `video' exists already; use {bf:replace}.{p_end}"
			exit 602
		}
		di as txt "Drawing `=`vidseconds'*`vidfps'' frames and joining them into a video (a minute or two)..."
		quietly shell bash "`p_nwglobe_video_sh'" "`saving'" "`video'" `vidseconds' `vidfps' `vidsize'
		capture confirm file `"`video'"'
		if _rc {
			di as err "{p 0 0 2}The video was not made. It needs Google Chrome (or Chromium) and {bf:ffmpeg} on the computer (macOS or Linux).{p_end}"
			exit 601
		}
		di as txt "Video written to {bf:`video'}"
		return local video `"`video'"'
	}
	if "`noopen'" == "" {
		di as txt "Opening the globe: drag to turn it, scroll to zoom, hover over a node."
		_nwopenviewer `"`saving'"'
	}
end

capture mata: mata drop _nwglobe_edges()
capture mata: mata drop _nwglobe_build()
capture mata: mata drop _nwglobe_slurp()
mata:
// ties of the network (matrix __nwglobe_m) as [from,to,weight] lines; degrees into a variable
void _nwglobe_edges(string scalar fn, real scalar minw, string scalar degvar, real scalar n, real scalar directed)
{
	external real matrix __nwglobe_m
	real matrix M
	real scalar i, j, fh, ne
	real colvector d
	M = __nwglobe_m
	for (i = 1; i <= rows(M); i++) M[i, i] = 0
	// ties with a missing value: not drawn and not counted
	st_numscalar("r(nmiss)", sum(M :>= .) / (directed ? 1 : 2))
	_editmissing(M, 0)
	d = rowsum(M :!= 0)
	st_store((1::n), degvar, d[|1 \ n|])
	if (fileexists(fn)) unlink(fn)
	fh = fopen(fn, "w")
	ne = 0
	for (i = 1; i <= rows(M); i++) {
		for (j = (directed ? 1 : i + 1); j <= cols(M); j++) {
			if (M[i, j] != 0 & abs(M[i, j]) >= minw & i != j) {
				fwrite(fh, "[" + strofreal(i - 1) + "," + strofreal(j - 1) + "," + strofreal(abs(M[i, j]), "%12.6g") + "],")
				ne++
			}
		}
	}
	fclose(fh)
	st_numscalar("r(nedges)", ne)
}

string scalar _nwglobe_slurp(string scalar fn)
{
	// bytes, not lines: fget() cuts a line off silently after 32,768 characters
	real scalar fh
	string scalar s, chunk
	fh = fopen(fn, "r")
	s = ""
	chunk = fread(fh, 1000000)
	while (chunk != J(0, 0, "")) {
		s = s + chunk
		chunk = fread(fh, 1000000)
	}
	fclose(fh)
	return(s)
}

void _nwglobe_build(string scalar tplfn, string scalar coastfn, string scalar bordfn, string scalar nodesfn, string scalar edgesfn,
	string scalar outfn, string scalar title, real scalar nn, real scalar ne, string scalar note, real scalar alpha, real scalar wmul, real scalar sw, real scalar so, real scalar light, real scalar flow)
{
	string scalar tpl, data, q
	real scalar fh
	q = char(34)
	data = "const META={title:" + q + title + q + ",nodes:" + strofreal(nn) + ",edges:" + strofreal(ne) + ",note:" + q + note + q + ",alpha:" + strofreal(alpha) + ",wmul:" + strofreal(wmul) + ",sw:" + strofreal(sw) + ",so:" + strofreal(so) + ",light:" + strofreal(light) + ",flow:" + strofreal(flow) + "};" + char(10) +
		"const NODES=[" + subinstr(subinstr(_nwglobe_slurp(nodesfn), char(10), ""), "</", "< /") + "];" + char(10) +
		"const EDGES=[" + _nwglobe_slurp(edgesfn) + "];" + char(10) +
		"const COAST=" + _nwglobe_slurp(coastfn) + ";" + char(10) +
		"const BORD=" + (bordfn == "" ? "[]" : _nwglobe_slurp(bordfn)) + ";" + char(10)
	tpl = subinstr(_nwglobe_slurp(tplfn), "/*NWGLOBE_DATA*/", data)
	if (fileexists(outfn)) unlink(outfn)
	fh = fopen(outfn, "w")
	fwrite(fh, tpl)
	fclose(fh)
}
end
