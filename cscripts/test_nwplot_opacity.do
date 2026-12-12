cscript

do unw_core.do

* nwplot, edgeopacity(): semi-transparent ties, every tie drawn once
local f `"`c(tmpdir)'/nwplot_opacity_test_`=clock(c(current_time), "hms")'"'
program countstrokes, rclass
	args file op
	mata: s = ""
	mata: fh = fopen(st_local("file"), "r")
	mata: while ((c = fread(fh, 1000000)) != J(0, 0, "")) s = s + c
	mata: fclose(fh)
	mata: st_local("n", strofreal((strlen(s) - strlen(subinstr(s, "stroke-opacity:" + st_local("op"), ""))) / strlen("stroke-opacity:" + st_local("op"))))
	return scalar n = `n'
end

* 20 undirected ties, 20 strokes
nwwebuse florentine, nwclear
nwplot flomarriage, edgeopacity(25) export("`f'.svg", replace)
countstrokes "`f'.svg" 0.25
assert r(n) == 20
* without the option nothing is transparent
nwplot flomarriage, export("`f'.svg", replace)
countstrokes "`f'.svg" 0
assert r(n) == 0
* an opacity written in the colour is replaced
nwplot flomarriage, edgecolorpalette("black%90") edgeopacity(40) export("`f'.svg", replace)
countstrokes "`f'.svg" 0.40
assert r(n) == 20

* the ends of the range, other ways of drawing, together with the border options
nwplot flomarriage, edgeopacity(0)
nwplot flomarriage, edgeopacity(100) arrows
nwplot flomarriage, edgeopacity(30) arcstyle(curved)
nwplot flomarriage, edgeopacity(30) arcstyle(bundle)
nwplot flomarriage, edgeopacity(30) layout(arc)
nwplot flomarriage, edgeopacity(30) layout(chord)
nwplot flomarriage, edgeopacity(30) layers(flobusiness)
nwplot flomarriage, edgeopacity(30) color(seat) bordercolor(seat) nofast
nwclear
nwset, mat((0,1,-1\1,0,2\-1,2,0)) name(sig) undirected
nwplot sig, edgeopacity(30)

* errors
nwwebuse florentine, nwclear
rcof "nwplot flomarriage, edgeopacity(101)" == 198
rcof "nwplot flomarriage, edgeopacity(-1)" == 198
rcof "nwplot flomarriage, edgeopacity(abc)" == 198
rcof "nwplot flomarriage, layout(chord, ribbons) edgeopacity(30)" == 198

* the interactive page
nwplot flomarriage, edgeopacity(25) interactive noopen fname("`f'.html")
mata: s = ""
mata: fh = fopen(st_local("f") + ".html", "r")
mata: while ((c = fread(fh, 1000000)) != J(0, 0, "")) s = s + c
mata: fclose(fh)
mata: st_local("found", strofreal(strpos(s, `""edge_opacity":.25"') > 0))
assert `found' == 1

display "PASS test_nwplot_opacity"
