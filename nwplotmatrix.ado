capture program drop nwplotmatrix
program nwplotmatrix
	syntax [anything(name=netname)],[ * sortby(varlist) group(string) lab label(varname) ylabel(string) xlabel(string) BAckground(string) labelopt(string) legendopt(string asis) COlorpalette(string) LColor(string) legend(string asis) tievalue tievalueopt(string) NOGROUPLabels NAME(string) SAVing(string asis) EXPort(string asis) blockcolor(string) mixedcolor(string) levels(integer 20) minintensity(real 0.12) grid gridopt(string) xangle(string) labsize(string) ]
	// name(), saving(), export(): the graph stays unnamed unless one of them is given (name() already worked through the twoway options)
	local __uname `"`name'"'
	_nw_gfinish check, always name(`name') saving(`saving') export(`export') default(plotmatrix) cmd(nwplotmatrix)
	local __gn `"`r(name)'"'
	local __sv `"`r(saving)'"'
	local __ex `"`r(export)'"'
	local __nopt ""
	if `"`__uname'`__sv'`__ex'"' != "" local __nopt `"name(`__gn', replace)"'

	unw_defs
	_nwsyntax `netname'

	// blockcolor(): cells coloured by the group of both nodes (see _nwpm_block below)
	if "`blockcolor'" == "" & ("`mixedcolor'`grid'`gridopt'`xangle'`labsize'" != "" | `levels' != 20 | `minintensity' != 0.12) {
		di "{err}{p 0 0 2}Options mixedcolor(), levels(), minintensity(), grid, gridopt(), xangle() and labsize() need {bf:blockcolor(}{it:varname}{bf:)}.{p_end}"
		exit 198
	}
	if "`blockcolor'" != "" {
		if "`group'" != "" {
			di "{err}{p 0 0 2}Options {bf:blockcolor()} and {bf:group()} cannot be combined; blockcolor() orders the nodes by its variable and colours the blocks.{p_end}"
			exit 198
		}
		if `levels' < 2 | `levels' > 60 {
			di "{err}{p 0 0 2}levels() must be between 2 and 60.{p_end}"
			exit 198
		}
		if `minintensity' < 0 | `minintensity' > 1 {
			di "{err}{p 0 0 2}minintensity() must be between 0 and 1.{p_end}"
			exit 198
		}
	}

	// BUGFIX: a single-node network used to crash deep inside this
	// program with a generic, uninformative "invalid syntax" (r198) -
	// first from an undefined local (`cbak', only ever assigned inside
	// a now-empty `foreach' loop over color levels, itself now fixed
	// separately below) and, once past that, a second, genuinely
	// unrenderable case (a matrix plot has nothing meaningful to show
	// for a single node/no possible ties) inside Stata's own `graph
	// twoway' engine. Rather than chase that second, structural issue
	// through a complex plotting pipeline, fail fast here with a clear
	// message instead - matching the fix already applied to nwplot's
	// own analogous single-node case in an earlier unit, which DOES
	// still render (a node-layout plot can trivially place one dot,
	// unlike a matrix plot of a 1x1 adjacency matrix).
	if `nodes' <= 1 {
		di "{err}nwplotmatrix requires a network with at least 2 nodes."
		exit 198
	}

	// one box (five points) per dyad: memory and drawing time grow with the
	// square of the number of nodes (about 2.6 GB and 20 s for 2,000 nodes,
	// 1 GB and 5 s for 1,000); beyond 2,500 nodes a box per dyad is also
	// finer than a screen or a page can show
	if `nodes' > 2500 {
		di "{err}nwplotmatrix draws one box for every pair of nodes: " ///
			"`nodes' nodes would need about " round(`nodes'^2 * 5 * 130 / 1024^3, 0.1) " GB."
		di "{err}Plot a part of the network (for example nwinduced) or use {bf:nwplot}."
		exit `errDenseTooLarge'
	}

	preserve
	gettoken temp ylabel : ylabel, parse(",")
	gettoken temp xlabel : xlabel, parse(",")
	if substr(`"`ylabel'"',1,1) == "," {
		local ylabel = substr(`"`ylabel'"', 2,.)
	}
	if substr(`"`xlabel'"',1,1) == "," {
		local xlabel = substr(`"`xlabel'"', 2,.)
	}
	
	local usersort "`sortby'"
	local oldoptions "`options'"
	local oldlcolor "`lcolor'"
    qui if "`group'" != "" {
		local 0 "`group'"
		syntax varlist(min=1 max=1) [, lcolor(string) *]
		local groupvar "`varlist'"
		local groupopt "`options'"
		local sortby "`groupvar' `sortby'"
		if "`lcolor'" == "" {
			local lcolor `""scheme p2line""'
		}
	}
	
	if "`tievalue'" != "" {
		local freq = "freq"
	}

	_nwdatasync `netname'
	qui replace `nw_included' = . if `nw_included' == 0
	
	tempvar _sorting _group
	tempname tempmat
	gen `_sorting' = _n
	if "`sortby'" == "" {
		local sortby `_sorting'
		// two-mode network: the nodes of one mode next to each other (rows keep their order inside a mode)
		if "`is2mode'" == "true" {
			tempvar _mode
			qui gen byte `_mode' = .
			mata: st_store((1::`nodes'), "`_mode'", strtoreal(`netobj'->get_modes()'))
			local sortby `_mode'
		}
	}
	
	qui if "`group'" != "" {
		local 0 "`group'"
		syntax varlist(min=1 max=1) [, lcolor(string) *]
		local groupvar "`varlist'"
		local groupopt "`options'"
		if "`lcolor'" == "" {
			local lcolor `""scheme p2line""'
		}
		egen `_group' = group(`groupvar')
		local sortby `_group' `usersort'
	}
	
	// blockcolor(): the nodes in blocks of the group variable (the order inside a block follows sortby(), else the node order)
	tempvar _bgrp
	if "`blockcolor'" != "" {
		qui egen `_bgrp' = group(`blockcolor') if _n <= `nodes'
		qui count if !missing(`_bgrp')
		if r(N) == 0 {
			di "{err}{p 0 0 2}{bf:blockcolor()}: {bf:`blockcolor'} is missing for every node.{p_end}"
			exit 2000
		}
		local sortby "`_bgrp' `sortby'"
	}
	qui sort `nw_included' `sortby' `_sorting'
	mata: st_matrix("`tempmat'",(*`netobj'->get_matrix())[st_data((1,`nodes'), ("`_sorting'")), st_data((1,`nodes'), ("`_sorting'"))])
	
	if "`blockcolor'" != "" {
		local __nwpm_lb ""
		if "`lab'" != "" local __nwpm_lb "`nw_nodename'"
		if "`label'" != "" local __nwpm_lb "`label'"
		_nwpm_block, mat(`tempmat') grp(`_bgrp') bvar(`blockcolor') nodes(`nodes') label(`__nwpm_lb') ///
			palette(`"`colorpalette'"') mixedcolor(`"`mixedcolor'"') levels(`levels') minint(`minintensity') `grid' gridopt(`"`gridopt'"') ///
			xangle(`"`xangle'"') labsize(`"`labsize'"') labelopt(`"`labelopt'"') background(`"`background'"') twowayopt(`"`options' `__nopt'"') ///
			ylabel(`"`ylabel'"') xlabel(`"`xlabel'"')
		_nw_gfinish save, name(`__gn') saving(`"`__sv'"') export(`"`__ex'"')
		restore
		exit
	}

	local xlines ""

	qui if "`group'" != "" {
		local groupopt "`options'"
		forvalues i = 2/`nodes' {
			if (`_group'[`i'] != `_group'[`=`i'-1']) {
				local xlines "`xlines' `=`i'-0.5'"
				local ylines "`ylines' `=2 - `i' - 0.5'"
			}
		}
		// heavier lines than the cell borders, unless the group() sub-options set a width
		local __nwpm_lw "lwidth(medthick)"
		if strpos(`"`groupopt'"', "lw") local __nwpm_lw ""
		// one group only: there is no line to draw
		if "`xlines'" != "" {
			local xlinecmd `"xline(`xlines', `__nwpm_lw' `groupopt' lcolor(`lcolor'))"'
			local ylinecmd `"yline(`ylines', `__nwpm_lw' `groupopt' lcolor(`lcolor'))"'
		}
		// the name of each group beside its block (at the top and at the left), unless node labels are shown
		// a numeric group variable without a value label has no names to show (the picture stays as before)
		capture confirm string variable `groupvar'
		local __nwpm_isstr = (_rc == 0)
		local __nwpm_haslab = `__nwpm_isstr' | ("`: value label `groupvar''" != "")
		if "`lab'" == "" & "`label'" == "" & "`nogrouplabels'" == "" & `__nwpm_haslab' {
			local __nwpm_start = 1
			forvalues i = 1/`nodes' {
				if `i' == `nodes' | `_group'[`=`i'+1'] != `_group'[`i'] {
					local __nwpm_mid = (`__nwpm_start' + `i') / 2
					if `__nwpm_isstr' local __nwpm_nm = `groupvar'[`__nwpm_start']
					else {
						local __nwpm_v = `groupvar'[`__nwpm_start']
						local __nwpm_nm : label (`groupvar') `__nwpm_v'
					}
					if `"`__nwpm_nm'"' == "" local __nwpm_nm " "
					local __nwpm_gx `"`__nwpm_gx' `__nwpm_mid' `"`__nwpm_nm'"'"'
					local __nwpm_gy `"`__nwpm_gy' `=1 - `__nwpm_mid'' `"`__nwpm_nm'"'"'
					local __nwpm_start = `i' + 1
				}
			}
			local __nwpm_glab `"gxlab(`__nwpm_gx') gylab(`__nwpm_gy')"'
		}
	}
	local options "`oldoptions'"
	local lcolor `"`oldlcolor'"'
	
	// two-mode network: a line between the two modes (when the nodes of one mode are next to each other)
	if "`is2mode'" == "true" {
		mata: st_local("__nwpm_md", invtokens(`netobj'->get_modes()))
		local __nwpm_xl ""
		local __nwpm_yl ""
		forvalues i = 2/`nodes' {
			local __nwpm_a = `_sorting'[`i']
			local __nwpm_b = `_sorting'[`=`i'-1']
			if word("`__nwpm_md'", `__nwpm_a') != word("`__nwpm_md'", `__nwpm_b') {
				local __nwpm_xl "`__nwpm_xl' `=`i'-0.5'"
				local __nwpm_yl "`__nwpm_yl' `=2 - `i' - 0.5'"
			}
		}
		if "`__nwpm_xl'" != "" {
			local xlinecmd `"`xlinecmd' xline(`__nwpm_xl', lcolor(black) lwidth(medium))"'
			local ylinecmd `"`ylinecmd' yline(`__nwpm_yl', lcolor(black) lwidth(medium))"'
		}
	}
	local lgd "auto"
	if `"`legend'"' != "" local lgd `"`legend'"'
	if "`lab'" != "" {
		local label `nw_nodename'
	}
	
	if "`label'" != "" {
		local l label(`label')
	}
	//nwsociomatrix_noif `netname', `xlinecmd' `ylinecmd' `lab' label(`label') `nodichotomize' background(`background') ylabel(`labelopt' `ylabel') xlabel(`labelopt' `xlabel') legendopt(`legendopt') color(`colorpalette') lcolor(`lcolor') legend(`legend') `tievalue' tievalueopt(`tievalueopt') `options'
	local __nwpm_xang "angle(90)"
	if `"`__nwpm_glab'"' != "" local __nwpm_xang "angle(45) noticks labsize(small)"
	local __nwpm_yang "angle(0)"
	if `"`__nwpm_glab'"' != "" local __nwpm_yang "angle(0) noticks labsize(small)"
	qui plotmatrix, `xlinecmd' `ylinecmd' `l' `__nwpm_glab' legend(`lgd') `freq' tievalueopt(`tievalueopt') ylabel(, `__nwpm_yang' `labelopt' `ylabel') xlabel(, `__nwpm_xang' `labelopt' `xlabel') legendopt(`legendopt') aspect(1) mat(`tempmat') background(`background') color(`colorpalette') lcolor(`lcolor') `__nopt' `options'  
	_nw_gfinish save, name(`__gn') saving(`"`__sv'"') export(`"`__ex'"')
	restore
end

// The following code cas been modified....


*! Date        : 24 Apr 2014
*! Version     : 1.20
*! Author      : Adrian Mander
*! Email       : adrian.mander@mrc-bsu.cam.ac.uk
*! Description : Plot matrices/Heat maps

/*
v 1.15 24Nov2008  Bug -- had to specify a cmiss(n) option on the boxes and moved it to version 10.1 (not sure 
> if this is necessary)
v 1.16 20Oct2009  Bug - there is a problem with people using set dp comma added a check to stop the program
v 1.17  6May2011  Add - allow frequencies to be plotted on screen
v 1.18 21May2012  Add option to allow all colours to be specified using the allcolors() option.
v 1.19  8Mar2013  Add a formatcells() option to alter the printing style of the matrix values
v 1.20 24Apr2014  Bug? -- skipping allcolors if the graph is null is now removed
*/

capture program drop plotmatrix
prog def  plotmatrix
version 10.1
syntax , Mat(name) [,ifvar(varname) gap(real 0.05) originalnodes(integer 0) legend(string asis) Split(numlist) lab label(varname) tievalueopt(string) background(string) Color(string) LColor(string) Upper Lower MAXTicks(integer 8) FREQ FORMATCELLS(string) gxlab(string asis) gylab(string asis) legendopt(string asis) *]
local twoway_opt "`options'"
set more off

local nodes = rowsof(`mat')
local xnames = ""
if "`label'" != "" {
	forvalues i = 1/ `nodes' {
		local onelab = `label'[`i']
		// an empty name stays empty on the axis (an empty label would show the position number)
		if `"`onelab'"' == "" local onelab " "
		local xnames `"`xnames' "`onelab'""'
	}
}
local ynames `"`xnames'"'
drop _all

/* Find matrix dimensions */
local ny = rowsof(`mat')
local nx = colsof(`mat')

/* the data of the boxes, built directly (no svmat/stack: Stata/BE holds at most
   2,048 variables, and a variable per column was a second copy of the matrix) */
local __nwpm_splitgiven = ("`split'" != "")
_mkdata, mat(`mat') split(`split')
if "`split'" == "" local split "`r(split)'"


/*Go through the colour cutoffs to create the legend list?*/
local count 1
foreach num of numlist `split' {
  if `count' > 1 local lablist `"`lablist' "`prev'-`num'" "'
  local `count++'
  local prev `num'
}
local lablist `"`lablist' "`prev'" "' 
// a binary matrix (cells 0 and 1 only) and no split(): name the two classes instead of "0-1" and "1-1.001"
if !`__nwpm_splitgiven' {
	qui count if col1 < . & col1 != 0 & col1 != 1
	local __nwpm_other = r(N)
	qui count if col1 == 0
	local __nwpm_n0 = r(N)
	qui count if col1 == 1
	local __nwpm_n1 = r(N)
	if `__nwpm_other' == 0 & `__nwpm_n0' > 0 & `__nwpm_n1' > 0 {
		// the colour class (cb) of the cells 0 and 1; the other classes stay empty
		qui sum cb if col1 == 0, meanonly
		local __nwpm_c0 = r(min)
		qui sum cb if col1 == 1, meanonly
		local __nwpm_c1 = r(min)
		local lablist ""
		forvalues __nwpm_i = 1/`=max(`__nwpm_c0', `__nwpm_c1')' {
			local __nwpm_l "-"
			if `__nwpm_i' == `__nwpm_c0' local __nwpm_l "no tie"
			if `__nwpm_i' == `__nwpm_c1' local __nwpm_l "tie"
			local lablist `"`lablist' "`__nwpm_l'" "'
		}
	}
}

/*************************************************************************************** 
 * The colour list...get the levels and produce the colours 
 *  ncolleg is the number of columns in legend
 *  size is the number of colors
 *  colorlist is the list of colours
 *
 *  cb is created in the _mkdata command and it is _n per color level according to split
 *  BUT clevels will only see the observed values and groupings not used will be missed
 *
 * work out the number of specified colours and change intensities around them.. 
 * OR if you specify a colorlist
 * then you make the intensity of 1 
 ***************************************************************************************/

qui levelsof cb, local(clevels)

local colorlist ""
local ccc 1
// BUGFIX: a single-node network (nothing to tabulate) leaves `clevels'
// empty, so the `foreach' loop below - the only place that ever
// assigns `cbak' - runs zero times, leaving `cbak' entirely undefined.
// `local ncolleg = int(sqrt(`cbak')+1)' further down then expands to
// the malformed `int(sqrt()+1)' and crashes with a generic "invalid
// syntax" (r198). Defaulting `cbak' to 0 here is a no-op for every
// non-empty `clevels' case (the loop always overwrites it from its own
// final iteration) and gives a sensible ncolleg==1 for this edge case.
local cbak = 0
local size:list sizeof clevels
local no_spec_cols: list sizeof color
local new_size = int(`size'/`no_spec_cols'+0.999)
local spcol 1

/*****************************************************
 * Work out the color levels 
 * this is where the set dp is problematic
 *****************************************************/

foreach temp of local clevels {
  if `spcol'>`no_spec_cols' local spcol 1
  local cind`temp' `ccc'
  local cbak = `ccc++'-1
  local fact = int(255 -  200/`new_size'*`cbak')
  local fact2 = int( (255 -  200/`new_size'*`cbak')/2 )
  local fact3 = int( (255 -  200/`new_size'*`cbak')/3 )  
  if `spcol'==1 & `new_size'~=1 local intensity : di %4.2f (255/`new_size'*`cbak')/175+0.15
  if `spcol'==1 & `new_size'==1 local intensity : di %4.2f 1
  if `size'==1 local intensity "1"
  if "`color'"=="" local colorlist `" `colorlist' "`fact3' `fact2' `fact'" "'
  if "`color'"~="" {
    local scolor: word `spcol' of `color'
    local colorlist `" `colorlist' `scolor'*`intensity' "'
    local `spcol++'
  }
}

local ncolleg = int(sqrt(`cbak')+1)
local txt ""
local i 1

//local colorlist "scheme p5"
/*************** This next part is OK if allcolors is empty*****************/
    if "`lcolor'" == "" {
		local blc = `"scheme pline"'
	}
	else {
		local blc = `"`lcolor'"'
	}
	
	local i = 1

	foreach c of local clevels {
		qui count if  cb==`c'
		if r(N)>0 {
			if "`done`c''" == "" {
				local clab: word `c' of `lablist'
				local clab : subinstr local clab `"""' "", all
				local clegord "`clegord' `i'"
				local cleg `" `cleg' label(`i' "`clab'")"'
				local numb`c' `i'
			}
			
			capture local bcolor : word `=`i'-1' of `color'
			if "`bcolor'" == "" {
				local bc `""scheme p`=`i'-1'color""'
			}
			else {
				local bc `"`bcolor'"'
			}
	  
			if `i' == 1 {
				if "`background'" != "" {
					local bc = "`background'"
				}
				else {
					local bc `""scheme background""'
				}
			}
			
			if "`upper'"~="" local xtraif " & y<=_stack"
			if "`lower'"~="" local xtraif " & y>=_stack"
 
			local txt`c' `"area yy xx if cb==`c' & col1~=. `xtraif',  cmiss(n) bfintensity(100) blc("`blc'") blw(vvthin) bc(`bc') nodropb"'
			
			if `"`txt'"'=="" local txt `"(`txt`c'')"'
			else {
				local txt `"`txt'||(`txt`c'')"'
			}
			local gsty "`gsty' p1area"
		}
		local `i++'
   }
   

  /***** this if if allcolors is specified then we make sure missing graphs still abide by the allcolors list 
> */
  
  /* Reconstruct the order of the legend */
foreach cord of local clevels {
  local corder "`corder'`numb`cord'' "
}


// Create labels
local xlab ""
forvalues i = 1 / `nodes'{
	local onelab " "
	if `"`xnames'"' != "" {
		local onelab : word `i' of `xnames'
	}
	local onelab `"`i' "`onelab'""'
	local xlab `"`xlab'  `onelab'"'
}


local ylab ""
forvalues i = 1 / `nodes'{
	local onelab " "
	local j = 1 - `i'
	if `"`ynames'"' != "" {
		local onelab : word `i' of `ynames'
	}
	local onelab `"`j' "`onelab'""'
	local ylab `"`ylab'  `onelab'"'
}

if "`lab'" == "" & "`label'" == "" {
	local scaleOff = "yscale(off) xscale(off)"
}
// group names (nwplotmatrix, group()): one label at the middle of each block, the column names at the top
if `"`gxlab'"' != "" {
	local xlab `"`gxlab'"'
	local ylab `"`gylab'"'
	local scaleOff "xscale(alt noline) yscale(noline)"
}




/********************************************************
 * The Freq option
 *  Want to display the values of the cells as the text 
 *  within each box
 *  ALSO the user can alter these formats
 ********************************************************/
if "`freq'"~="" {
  gen newy = -1*y+1
  if "`formatcells'"~="" format col1 `formatcells'
  local txt "`txt'||(scatter newy _stack, mlab(col1) mlabcolor(black) mlabposition(0) ms(i) `tievalueopt')"
} 

gen temp = mod(_n,5)
replace xx = xx - `gap' if temp == 1 | temp == 4
replace xx = xx + `gap' if temp == 2 | temp == 3

replace yy = yy + `gap' if (temp == 1 | temp == 2) 
replace yy = yy - `gap' if (temp == 3 | temp == 4) 

// legendopt(): options added to the legend; for the automatic legend they replace the defaults rows(1),
// position(6) and size(small) when given
local __lgdr "rows(1)"
local __lgdp "position(6)"
local __lgds "size(small)"
if regexm(`" `legendopt'"', "[ ,](r|ro|row|rows|c|co|col|cols)\(") local __lgdr ""
if regexm(`" `legendopt'"', "[ ,](pos|posi|posit|positi|positio|position|ring)\(") local __lgdp ""
if regexm(`" `legendopt'"', "[ ,](si|siz|size)\(") local __lgds ""
if `"`legend'"' == "auto" {
	local legend `"order(`clegord') `cleg' `__lgdr' `__lgdp' `__lgds' `legendopt'"'
}
else if `"`legendopt'"' != "" & `"`legend'"' != "off" {
	local legend `"`legend' `legendopt'"'
}
twoway `txt', `scaleOff' legend(`legend') xlabel(`xlab', nogrid) ylabel(`ylab', nogrid) xtitle("") ytitle("") graphregion( c(white) lp(blank)) `twoway_opt' 
end

/************************************************ 
 *
 * Make the dataset that will create the boxes 
 *
 *************************************************/

// puts one more cut into an ascending list of cuts
capture program drop _nwpm_addcut
prog def _nwpm_addcut, rclass
syntax anything(name=cut), split(string)
local new ""
local done 0
foreach s of local split {
  if !`done' & `s' > `cut' {
    local new "`new' `cut'"
    local done 1
  }
  local new "`new' `s'"
}
if !`done' local new "`new' `cut'"
return local split "`new'"
end

capture program drop _mkdata
prog def _mkdata, rclass
syntax , Mat(name) [Split(numlist)]

/*
Create percentiles if split is not specified.  The cells of the matrix are
stacked column by column into col1 (with the column number in _stack and the
row number in y); every cell then becomes the five corners of its box, in the
order the boxes are drawn (see nw_pm_boxes() in unw_core.do).
*/

local ny = rowsof(`mat')
local nx = colsof(`mat')
qui set obs `=`ny'*`nx''
mata: nw_pm_cells("`mat'")

qui su col1
local min: di %5.3f (`r(min)'-0.001)
local max: di %5.3f (`r(max)'+0.001)
if "`split'"=="" {
  //di as text "Percentiles are used to create legend"
  qui _pctile col1, p( 1 5(10)95 99)
  local i 1
  local split "`min' "
  while r(r`i')~=. {
    local entry:di %5.3f `r(r`i++')'
    local split "`split'`entry' "
  }
  local split "`split' `max'"
  // with many equal values the percentiles can leave "no tie" and the smallest tie in one colour class:
  // add a cut between zero and the smallest positive value, and one between the negative values and zero
  qui count if col1 == 0
  if r(N) > 0 {
    qui su col1 if col1 > 0 & col1 < ., meanonly
    if r(N) > 0 {
      local x = r(min)
      local found 0
      foreach s of local split {
        if `s' > 0 & `s' <= `x' local found 1
      }
      if !`found' {
        local cut = strtrim(string(`x', "%9.0g"))
        if `cut' > `x' {
          local q = 10^(floor(log10(`x')) - 2)
          local cut = strtrim(string(floor(`x' * (1 - 1e-6) / `q') * `q', "%9.0g"))
        }
        _nwpm_addcut `cut', split(`split')
        local split "`r(split)'"
      }
    }
    qui su col1 if col1 < 0, meanonly
    if r(N) > 0 {
      local x = r(max)
      local found 0
      foreach s of local split {
        if `s' > `x' & `s' <= 0 local found 1
      }
      if !`found' {
        _nwpm_addcut 0, split(`split')
        local split "`r(split)'"
      }
    }
  }
}
return local split = "`split'"  

local diff 0.5
mata: nw_pm_boxes(strtoreal(tokens(st_local("split"))), `diff')
end


// ---------------------------------------------------------------------------------------------------------------
// nwplotmatrix, blockcolor(): the sociomatrix with nodes in blocks, a cell inside a block in the colour of the block and a
// cell between two blocks in a mixed colour, the intensity of the colour growing with the tie value (levels() steps between
// minintensity() and 1 at the largest value); cells without a tie and the diagonal stay empty.
capture program drop _nwpm_block
program _nwpm_block
	version 14
	syntax , MAT(name) GRP(varname) BVAR(varname) NODES(integer) [ LABel(varname) PALette(string) MIXEDcolor(string) LEVels(integer 20) MININT(real 0.12) GRID GRIDOPT(string) ///
		XANGle(string) LABSize(string) LABELOPT(string) BACKground(string) TWOWAYOPT(string) YLABel(string) XLABel(string) ]
	local G = 0
	qui summarize `grp' in 1/`nodes', meanonly
	local G = r(max)
	if "`palette'" == "" local palette `""102 194 165" "252 141 98" "141 160 203" "231 138 195" "166 216 84" "255 217 47" "229 196 148" "179 179 179""'
	if `"`mixedcolor'"' == "" local mixedcolor "gs8"
	if "`xangle'" == "" local xangle "270"
	if "`labsize'" == "" local labsize = cond(`nodes' > 30, "tiny", cond(`nodes' > 14, "vsmall", "small"))
	if `"`background'"' == "" local background "white"
	// the names of the blocks and of the nodes
	capture confirm string variable `bvar'
	local isstr = (_rc == 0)
	// the cells
	mata: __nwpm_A = st_matrix("`mat'")
	mata: __nwpm_g = st_data((1, `nodes'), "`grp'")
	mata: nwp_pm_build(__nwpm_A, __nwpm_g, `levels', `minint')
	// the labels (read before the data are replaced)
	local xl ""
	local yl ""
	if "`label'" != "" {
		forvalues i = 1/`nodes' {
			capture confirm string variable `label'
			if _rc == 0 local nm = `label'[`i']
			else local nm : label (`label') `=`label'[`i']'
			local nm = subinstr(`"`nm'"', char(34), "", .)
			if `"`nm'"' == "" local nm " "
			local xl `"`xl' `i' "`nm'""'
			local yl `"`yl' `=1 - `i'' "`nm'""'
		}
	}
	qui drop _all
	mata: st_local("N", strofreal(max((rows(__nwpm_PX), 1))))
	qui set obs `N'
	qui gen double px = .
	qui gen double py = .
	qui gen int pc = .
	mata: st_store((1::rows(__nwpm_PX)), ("px", "py", "pc"), __nwpm_PX)
	// grid lines at all cell boundaries (under the cells)
	local gcmd ""
	if "`grid'" != "" {
		local gopt `"`gridopt'"'
		if !regexm(`"`gopt'"', "lc") local gopt `"lcolor(gs14) `gopt'"'
		if !regexm(`"`gopt'"', "lw") local gopt `"lwidth(medium) `gopt'"'
		qui gen double gy1 = .
		qui gen double gx1 = .
		qui gen double gy2 = .
		qui gen double gx2 = .
		local ng = `nodes' + 1
		if _N < 2 * `ng' qui set obs `=2 * `ng''
		forvalues k = 1/`ng' {
			qui replace gx1 = `k' - 0.5 in `k'
			qui replace gx2 = `k' - 0.5 in `k'
			qui replace gy1 = 0.5 in `k'
			qui replace gy2 = 0.5 - `nodes' in `k'
			qui replace gy1 = 0.5 - (`k' - 1) in `=`ng' + `k''
			qui replace gy2 = 0.5 - (`k' - 1) in `=`ng' + `k''
			qui replace gx1 = 0.5 in `=`ng' + `k''
			qui replace gx2 = `nodes' + 0.5 in `=`ng' + `k''
		}
		local gcmd `"(pcspike gy1 gx1 gy2 gx2 in 1/`=2 * `ng'', `gopt') "'
	}
	// one plot per colour class (block, intensity step)
	mata: st_local("nc", strofreal(rows(__nwpm_CL)))
	local cmd ""
	forvalues c = 1/`nc' {
		mata: st_local("gc", strofreal(__nwpm_CL[`c', 1]))
		mata: st_local("it", strofreal(__nwpm_CL[`c', 2], "%6.4f"))
		if `gc' == 0 local col `"`mixedcolor'"'
		else {
			local col : word `=mod(`gc' - 1, `: word count `palette'') + 1' of `palette'
		}
		// a colour written as 102,194,165 (the form nwplot's colorpalette() takes) is an RGB colour
		if regexm(`"`col'"', "^([0-9]+),([0-9]+),([0-9]+)$") {
			local col `"`=regexs(1)' `=regexs(2)' `=regexs(3)'"'
		}
		local cmd `"`cmd' (area py px if pc == `c', cmissing(n) nodropbase fcolor("`col'*`it'") lwidth(thin) lcolor(white))"'
	}
	local xr = `nodes' + 0.5
	local yr = 0.5 - `nodes'
	local xax ""
	local yax ""
	if `"`xl'"' != "" {
		local xax `"xlabel(`xl', angle(`xangle') labsize(`labsize') tlength(*0.5) nogrid `labelopt' `xlabel')"'
		local yax `"ylabel(`yl', angle(0) labsize(`labsize') tlength(*0.5) nogrid `labelopt' `ylabel')"'
	}
	else {
		local xax "xlabel(none) xscale(off)"
		local yax "ylabel(none) yscale(off)"
	}
	twoway `gcmd'`cmd', aspectratio(1) xscale(range(0.5 `xr')) yscale(range(`yr' 0.5)) `xax' `yax' xtitle("") ytitle("") legend(off) ///
		graphregion(color(`background') lpattern(blank)) plotregion(color(`background') margin(zero)) `twowayopt'
	capture mata: mata drop __nwpm_A __nwpm_g __nwpm_PX __nwpm_CL
end

capture mata: mata drop nwp_pm_build()
mata:
// polygons of the cells with a tie (class: block of both nodes or 0 if the nodes are in different blocks, and intensity step)
void nwp_pm_build(real matrix A, real colvector g, real scalar K, real scalar minint)
{
	external real matrix __nwpm_PX, __nwpm_CL
	real scalar n, i, j, v, vmax, a, b, gc, cap, used, k, top
	real matrix PX, KEY, seen
	real colvector cl
	n = rows(A)
	vmax = 0
	for (i = 1; i <= n; i++) {
		for (j = 1; j <= n; j++) {
			if (i != j & A[i, j] < . & A[i, j] > vmax) vmax = A[i, j]
		}
	}
	// the classes in use: (block code, step)
	KEY = J(0, 2, .)
	cap = 5000
	PX = J(cap, 3, .)
	used = 0
	// a first pass collects the classes so that the class numbers are in order
	// nodes without a group belong to no block
	top = max((0 \ select(g, g :< .)))
	seen = J(top + 1, K, 0)
	for (i = 1; i <= n; i++) {
		for (j = 1; j <= n; j++) {
			if (i == j | A[i, j] >= . | A[i, j] <= 0) continue
			a = max((minint, min((1, A[i, j] / vmax))))
			b = ceil(a * K)
			gc = (g[i] == g[j] & g[i] < .) ? g[i] : 0
			seen[gc + 1, b] = 1
		}
	}
	cl = J(0, 2, .)
	for (gc = 0; gc <= top; gc++) {
		for (b = 1; b <= K; b++) {
			if (seen[gc + 1, b]) cl = cl \ (gc, minint + (1 - minint) * (b - 0.5) / K)
		}
	}
	__nwpm_CL = cl
	for (i = 1; i <= n; i++) {
		for (j = 1; j <= n; j++) {
			if (i == j | A[i, j] >= . | A[i, j] <= 0) continue
			a = max((minint, min((1, A[i, j] / vmax))))
			b = ceil(a * K)
			gc = (g[i] == g[j] & g[i] < .) ? g[i] : 0
			k = selectindex((cl[., 1] :== gc) :& (abs(cl[., 2] :- (minint + (1 - minint) * (b - 0.5) / K)) :< 1e-12))
			if (used + 7 > cap) {
				cap = 2 * cap
				PX = PX \ J(cap - rows(PX), 3, .)
			}
			PX[used + 1..used + 6, .] = (j - 0.5, 1 - i - 0.5, k \ j + 0.5, 1 - i - 0.5, k \ j + 0.5, 1 - i + 0.5, k \ j - 0.5, 1 - i + 0.5, k \ j - 0.5, 1 - i - 0.5, k \ ., ., k)
			used = used + 6
		}
	}
	__nwpm_PX = (used > 0 ? PX[1..used, .] : J(0, 3, .))
}
end
