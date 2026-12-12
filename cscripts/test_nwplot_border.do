cscript

do unw_core.do

* nwplot, bordercolor() and borderwidth(): a ring around every node
nwwebuse florentine, nwclear
generate str8 grp = cond(priorates > 25, "many", "few")
nwplot flomarriage, bordercolor(grp)
nwplot flomarriage, color(seat) size(wealth) lab bordercolor(grp) borderwidth(priorates)
nwplot flomarriage, bordercolor(seat, colorpalette(red 0,128,0) width(1) legendoff)
nwplot flomarriage, borderwidth(wealth, range(2 .2) color(gold)) symbol(seat) nodefactor(2)
nwplot flomarriage if seat == 1, bordercolor(grp) borderwidth(wealth)
* one value only, and missing values
generate one = 1
nwplot flomarriage, borderwidth(one)
replace priorates = . in 1/3
replace grp = "" in 2/4
nwplot flomarriage, borderwidth(priorates) bordercolor(grp) arrows
nwplot flomarriage, borderwidth(priorates) layout(circle)

* errors
rcof "nwplot flomarriage, color(seat, mlcolor(red)) bordercolor(grp)" == 198
rcof "nwplot flomarriage, size(wealth, mlwidth(thick)) borderwidth(wealth)" == 198
rcof "nwplot flomarriage, borderwidth(grp)" == 109
rcof "nwplot flomarriage, borderwidth(wealth, color(red)) bordercolor(grp)" == 198
rcof "nwplot flomarriage, bordercolor(grp, width(0))" == 198
rcof "nwplot flomarriage, bordercolor(nothere)" == 111
rcof "nwplot flomarriage, layout(chord, ribbons) bordercolor(grp)" == 198

* the dialog: the Nodes tab has the fields, and the option text its programs emit is accepted
tempname dh
local seen ""
file open `dh' using "nwplot.dlg", read text
file read `dh' line
while r(eof) == 0 {
	foreach c in vr_bcolor ed_bpal ed_bwid cx_bclegend vr_bwidth ed_brange ed_brcol cx_bwlegend nodes_outputBorderColor nodes_outputBorderWidth {
		if strpos(`"`macval(line)'"', "`c'") local seen `seen' `c'
	}
	file read `dh' line
}
file close `dh'
local seen : list uniq seen
assert `: word count `seen'' == 10
nwwebuse florentine, nwclear
nwplot flomarriage, bordercolor(seat,)
nwplot flomarriage, borderwidth(wealth,)
nwplot flomarriage, bordercolor(seat, colorpalette(red blue) width(1) legendoff)
nwplot flomarriage, borderwidth(wealth, range(.2 2) color(gold) legendoff)

* the interactive page carries the rings and their legend keys
tempfile page
nwplot flomarriage, bordercolor(seat) borderwidth(wealth) interactive noopen fname("`page'.html")
// the page holds lines too long for file read
mata: s = ""
mata: fh = fopen(st_local("page") + ".html", "r")
mata: while ((c = fread(fh, 1000000)) != J(0, 0, "")) s = s + c
mata: fclose(fh)
mata: st_local("found", strofreal(strpos(s, `""border_legend":[{"label":"seat = 0","color":"0 0 0""') > 0))
assert `found' == 1

display "PASS test_nwplot_border"
