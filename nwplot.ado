capture program drop nwplot
program nwplot, rclass
	version 9.0
	unw_defs
	
	set more off
	// autosize / noautosize are taken out of the command line here (a syntax declaration of both would share one macro)
	local __nwp_autoopt ""
	if regexm(`"`0'"', "(^|[ ,])noautosize([ ,]|$)") {
		local __nwp_autoopt "noautosize"
		local 0 = subinstr(subinstr(`"`0'"', " noautosize", " ", 1), ",noautosize", ",", 1)
	}
	if regexm(`"`0'"', "(^|[ ,])autosize([ ,]|$)") {
		if "`__nwp_autoopt'" != "" {
			di "{err}{p 0 0 2}options {bf:autosize} and {bf:noautosize} cannot be combined.{p_end}"
			exit 198
		}
		local __nwp_autoopt "autosize"
		local 0 = subinstr(subinstr(`"`0'"', " autosize", " ", 1), ",autosize", ",", 1)
	}
	local 0_original = `"`0'"'
	local layout = ""
	syntax [anything(name=netname)][if/] [in/], [ ignorelgc lab  labelopt(string) _layoutfunction(string) arrows edgesize(string) EDGESIZERAW ASPECTratio(string) components(string) arcstyle(string) arcbend(string) arcsplines(integer 10) BUNDLEopt(string) nodexy(varlist numeric min=2 max=2) edgeforeground(string) GENerate(string) colorpalette(string) edgecolorpalette(string) edgepatternpalette(string) symbolpalette(string) lineopt(string) scatteropt(string) legendopt(string) size(string) color(string) symbol(string) edgecolor(string) label(varname) nodefactor(string) sizebin(string) edgefactor(string) arrowfactor(string) arrowgap(string) arrowbarbfactor(string) layout(string) iterations(integer 1000) scheme(string) EXPORT(string) replace EXPORTOPT(string) interactive PICTOgrams(string) IMPORTCOORDS(string) EDGEIMPORT(string) movieexport(string) fname(string) NOOpen force binary nosign NOFast BASEmap(string asis) selfloops LAYers(string) BORDERColor(string) BORDERWidth(string) EDGEOPacity(string) TIEVALue TIEVALUEOPT(string) * ]
	// interactive/importcoords()/edgeimport() must ALSO be declared here
	// (not just in the real parse at line ~449) even though this parse is
	// otherwise a throwaway used only to extract layout() for re-parsing
	// below - this pass's own catchall `options' becomes `twowayopt',
	// which gets spliced verbatim into the final `graph twoway ...' call;
	// confirmed directly that omitting them here made `interactive' leak
	// into `twowayopt' and crash the final plot with "option interactive
	// not allowed" straight from `graph twoway' itself.
	local twowayopt `"`options'"'

	// the nwplot call for the interactive page's Save do-file button, without the options of the page
	// itself; split here, while the data in memory are the user's (the if condition refers to them)
	// pictograms(): the names are checked before anything is done
	if `"`pictograms'"' != "" {
		if "`interactive'" == "" {
			di "{err}{p 0 0 2}option {bf:pictograms()} needs option {bf:interactive}: pictograms exist only in the interactive view (Stata graphs have no such markers).{p_end}"
			exit 198
		}
		_nwedit_pictonames `pictograms'
		local pictograms `"`r(names)'"'
	}

	if "`interactive'" != "" {
		_nwedit_cmdline `0_original'
		local _nwedit_cmd_net `"`r(net)'"'
		local _nwedit_cmd_ifin `"`r(ifin)'"'
		local _nwedit_cmd_opt `"`r(opt)'"'
	}

	_nwdatasync `netname'
	
	// filter out lgc and nodeclash
	local 0 "`layout'"
	syntax [anything(name=something)], [ lgc nodeclash(string) *]
	local nodeproximity : word 2 of `nodeclash'
	capture confirm number `nodeproximity'
	if _rc != 0 {
		local nodeproximity = 0.01
	}
	local nodeclashchange : word 1 of `nodeclash'
	capture confirm number `nodeclashchange'
	if _rc != 0 {
		local nodeclashchange= 1
	}

	tempvar lgc_var

	if "`ignorelgc'" != "" {
		local lgc = ""
	}
	local ignorelgc = ""
	
	if "`lgc'" != "" {
		// was "nwgen `lgc_var' = lgc(`netname')" - same broken-shortcut
		// bug as the mdsclassical block's own "components(")/"lgc("
		// calls further down this file (see that fix's own comment for
		// the full explanation); this is a second, independent call
		// site hitting the identical issue, fixed the same way.
		qui nwcomponents `netname', lgc weak generate(`lgc_var')
		local if_lgc = " `lgc_var' == 1"
	}
	
	local 0 = `"`0_original'"'
	syntax [anything(name=netname)][if/] [in/], [ lab  labelopt(string) _layoutfunction(string) arrows edgesize(string) EDGESIZERAW ASPECTratio(string) components(string) arcstyle(string) arcbend(string) arcsplines(integer 10) BUNDLEopt(string) nodexy(varlist numeric min=2 max=2) edgeforeground(string) GENerate(string) colorpalette(string) edgecolorpalette(string) edgepatternpalette(string) symbolpalette(string) lineopt(string) scatteropt(string) legendopt(string) size(string) color(string) symbol(string) edgecolor(string) label(varname) nodefactor(string) sizebin(string) edgefactor(string) arrowfactor(string) arrowgap(string) arrowbarbfactor(string) layout(string) iterations(integer -1) scheme(string) EXPORT(string) replace EXPORTOPT(string) interactive PICTOgrams(string) IMPORTCOORDS(string) EDGEIMPORT(string) movieexport(string) fname(string) NOOpen force binary nosign NOFast BASEmap(string asis) selfloops LAYers(string) BORDERColor(string) BORDERWidth(string) EDGEOPacity(string) TIEVALue TIEVALUEOPT(string) * ]
	// iterations() given to nwplot itself; layout(..., iterations()) takes precedence, the default is 1000
	local __nwp_top_iter = `iterations'
	// selfloops: _nwsyntax overwrites the macro of that name, so keep the choice under another name
	local __nwp_loops "`selfloops'"
	local __nwp_layers `"`layers'"'
	local __nwp_nlayers : word count `__nwp_layers'
	if `__nwp_nlayers' > 0 {
		if "`interactive'" != "" {
			di "{err}{p 0 0 2}option {bf:layers()} cannot be combined with option {bf:interactive}: the interactive view draws one network.{p_end}"
			exit 198
		}
		if `"`edgecolor'"' != "" {
			di "{err}{p 0 0 2}option {bf:layers()} cannot be combined with {bf:edgecolor()}: every layer has a colour of its own.{p_end}"
			exit 198
		}
	}
	if "`__nwp_loops'" != "" & "`interactive'" != "" {
		di "{err}{p 0 0 2}option {bf:selfloops} cannot be combined with option {bf:interactive}: the interactive view draws no self-loops.{p_end}"
		exit 198
	}

	// edgeopacity(#): opacity of the ties in percent. Every tie is then drawn once, so that the value is what
	// is seen; the faster drawing of large networks, which overlaps lines in the arrowheads, is not used
	local __nwp_eop ""
	if `"`edgeopacity'"' != "" {
		capture confirm number `edgeopacity'
		if !_rc capture assert `edgeopacity' >= 0 & `edgeopacity' <= 100
		if _rc {
			di "{err}{p 0 0 2}{bf:edgeopacity()} needs a number from 0 (invisible) to 100 (solid).{p_end}"
			exit 198
		}
		local __nwp_eop = round(`edgeopacity')
	}

	// syntax names the macro of an option noXXX XXX
	local nosign "`nosign'`sign'"

	// Default node fill color and edge line color are both resolved as
	// "scheme p<n>" / "scheme p<n>line" further down (_getcolorstyle) -
	// left at "" here, `scheme' previously fell through to whatever
	// graph scheme happened to be ambient (c(scheme), Stata's own
	// ordinary default being "stcolor"). Confirmed directly (rendered a
	// tiny two-point scatter+line graph with mfcolor("scheme p1") and
	// lcolor("scheme p1line") under stcolor and inspected the actual
	// pixels) that stcolor defines p1 and p1line as the identical blue -
	// reasonable for an ordinary statistical graph (a single series'
	// marker and connecting line usually SHOULD match), but wrong for a
	// network plot, where nodes and edges need to read as visually
	// distinct by default. Default to one of the package's own
	// network-oriented schemes instead, which deliberately give p1/
	// p1line different colors (see scheme-s1network.scheme) - already
	// packaged in _pkg_ado.txt, just never actually used unless a caller
	// remembered to pass scheme() explicitly.
	if "`scheme'" == "" {
		local scheme "s1network"
	}

	// importcoords() merges its x/y columns straight into nodexy()'s own
	// variables (see the merge right after the nodexy() block below), so
	// it has nothing to merge into without nodexy() also being given.
	if "`importcoords'" != "" & "`nodexy'" == "" {
		di "{err}{p 0 0 2}Option {bf:importcoords()} requires {bf:nodexy(xvar yvar)} - it merges the imported x/y coordinates into those variables before they are read as the plot's layout.{p_end}"
		exit 198
	}

	_nwsyntax `netname', max(1)
	// generate(newxvar newyvar): two names; existing variables are overwritten only with replace
	if "`generate'" != "" {
		if wordcount("`generate'") != 2 {
			di "{err}Option {bf:generate()} needs two names (x and y coordinates)."
			exit 198
		}
		foreach __gv in `generate' {
			capture confirm variable `__gv', exact
			if _rc == 0 & "`replace'" == "" {
				di "{err}Variable {bf:`__gv'} already exists; use {bf:replace}"
				exit 110
			}
		}
	}
	_nwdenseguard, command(nwplot) nodes(`nodes') copies(10) alternative(A picture of that many nodes is unreadable and slow: plot a part of the network (nwsubset, nwego, nwkcore) or export it with nwexport for a dedicated program.) `force'
	qui nwsummarize `netname'
	local __nwp_minval = r(minval)
	if `r(density)' == 0 {
		di "{txt}Network has no ties; only the nodes are plotted.{txt}"
	}
	
	local masternetname "`netname'"
	
	if "`if_lgc'" != "" {
		local if = "`if_lgc'"
	}
	
	gettoken edgecolor_original edgecolor_options : edgecolor, parse(",")
	gettoken edgesize_original edgesize_options : edgesize, parse(",")
	local edgecolor `edgecolor_original'
	local edgesize `edgesize_original'
	
	// 3.20.1: mlabvposition(varname) in labelopt() places each node's label by a variable of the node data
	// (clock positions, e.g. 9 for left, 3 for right); the plot is drawn from nwplot's own data, so the values
	// are carried over as for label()
	local labposvar ""
	if regexm(`"`labelopt'"', "mlabvp[a-z]*\(([^)]*)\)") {
		local labposvar = trim(regexs(1))
		capture confirm numeric variable `labposvar'
		if _rc {
			di "{err}labelopt(mlabvposition()): {bf:`labposvar'} is not a numeric variable"
			exit 198
		}
		local labelopt = regexr(`"`labelopt'"', "mlabvp[a-z]*\(([^)]*)\)", "mlabvposition(nlabpos)")
	}
	if "`labelopt'" != "" {
		local scatteropt "`scatteropt' `labelopt'"
	}

	// the helper networks of this call carry a prefix of their own (a tempname), so that cleaning them up
	// cannot remove a network of the user's (it used to drop every network whose name began with __temp)
	tempname __nwptmp
    if "`in'" != "" {
		capture nwdrop `__nwptmp'_in
		nwduplicate `netname', name(`__nwptmp'_in)
		nwkeep `__nwptmp'_in in `in'
		if "`edgecolor'" != "" {
			capture nwdrop `__nwptmp'_edgecolor_in
			nwgen `__nwptmp'_edgecolor_in = `edgecolor'
			local edgecolor "`__nwptmp'_edgecolor_in"
			if "`edgecolor'" != "`netname'" {
				nwkeep `__nwptmp'_edgecolor_in in `in'
			}
		}
		if "`edgesize'" != "" {
			nwgen `__nwptmp'_edgesize_in = `edgesize'
			local edgesize "`__nwptmp'_edgesize_in"
			if "`edgesize'" != "`netname'" & "`edgesize'" != "`edgecolor'"{
				nwkeep `__nwptmp'_edgesize_in in `in'
			}
		}
		local netname "`__nwptmp'_in"
		_nwsyntax `netname', max(1)
	}

     if "`if'"!="" {
		local ifmaster "if `if'"
		capture nwdrop `__nwptmp'_if
		nwduplicate `netname', name(`__nwptmp'_if)
		capture nwdrop `__nwptmp'_if if (!(`if'))
		if _rc {
			qui count if `if'
			if r(N) == 0 {
				capture nwdrop `__nwptmp'*
				di "{err}{p 0 0 2}No node of network {bf:`netname'} meets the condition; there is nothing to plot.{p_end}"
				exit 198
			}
			nwdrop `__nwptmp'_if if (!(`if'))
		}
		if "`edgecolor'" != "" {
			capture nwdrop `__nwptmp'_edgecolor_if
			nwduplicate `edgecolor', name(`__nwptmp'_edgecolor_if)
			local edgecolor "`__nwptmp'_edgecolor_if"
			nwdrop `__nwptmp'_edgecolor_if if (!(`if'))
		}
		if "`edgesize'" != "" {
			capture nwdrop `__nwptmp'_edgesize_if
			nwduplicate `edgesize', name(`__nwptmp'_edgesize_if)
			local edgesize "`__nwptmp'_edgesize_if"
			nwdrop `__nwptmp'_edgesize_if if (!(`if'))
		}
		
		local netname "`__nwptmp'_if"
	}
	_nwsyntax `netname', max(1)

	// layers(): the other networks drawn on the layout of the first; checked here, cut to the same nodes as the first
	local __nwp_layernames ""
	local __nwp_layerorig ""
	if `__nwp_nlayers' > 0 {
		local __nwp_k = 0
		foreach __nwp_l of local __nwp_layers {
			local ++__nwp_k
			_nwsyntax `__nwp_l', max(1) nocurrent other(other)
			if `othernodes' != `nodes' & "`in'`ifmaster'" == "" {
				di "{err}{it:network} {bf:`__nwp_l'} needs to be of the same size as {it:network} {bf:`netname'}"
				exit 6056
			}
			if "`otherlabs'" != "`labs'" & "`force'" == "" & "`in'`ifmaster'" == "" {
				di "{err}{p 0 0 2}{it:network} {bf:`__nwp_l'} has different labels than {it:network} {bf:`netname'}; use option {bf:force}{p_end}"
				exit 6056
			}
			local __nwp_layerorig "`__nwp_layerorig' `othernetname'"
			local __nwp_ldir_`__nwp_k' "`otherdirected'"
			local __nwp_lname = trim("`othernetname'")
			if "`in'" != "" | "`ifmaster'" != "" {
				capture nwdrop `__nwptmp'_layer`__nwp_k'
				nwduplicate `__nwp_lname', name(`__nwptmp'_layer`__nwp_k')
				if "`in'" != "" nwkeep `__nwptmp'_layer`__nwp_k' in `in'
				if "`ifmaster'" != "" nwdrop `__nwptmp'_layer`__nwp_k' if (!(`if'))
				local __nwp_lname "`__nwptmp'_layer`__nwp_k'"
				_nwsyntax `__nwp_lname', max(1) nocurrent other(other)
				if `othernodes' != `nodes' {
					di "{err}{it:network} {bf:`othernetname'} needs to be of the same size as {it:network} {bf:`netname'}"
					exit 6056
				}
			}
			local __nwp_layernames "`__nwp_layernames' `__nwp_lname'"
		}
		_nwsyntax `netname', max(1)
	}

	// interactive/importcoords() companion (nwplot_template.html). The
	// node-edit CSV importcoords() reads back is validated and captured
	// into Mata here -- before nodefactor()/edgefactor() get their
	// defaults below and before the NODE ATTRIBUTES preserve block (which
	// computes ncolor/nsymbol) further down. Mata objects created here
	// survive every later preserve/restore in this program exactly like
	// ncolor/nsize/nlabel already do (same idiom, not a new one).
	if "`importcoords'" != "" {
		preserve
		import delimited "`importcoords'", clear varnames(1) case(preserve)
		if _N != `nodes' {
			di "{err}{p 0 0 2}importcoords() file `importcoords' has `=_N' rows but network `netname' has `nodes' nodes; re-export from the interactive view, or check if/in - importcoords() must be run against a network of the same size as the interactive export it came from.{p_end}"
			exit 6056
		}
		capture assert node_row == _n
		if _rc {
			di "{err}{p 0 0 2}importcoords() file `importcoords' is not in row order (node_row must read 1, 2, 3, ... in order) - re-export from the interactive view rather than hand-editing the file.{p_end}"
			exit 6056
		}
		// color_group/shape_group columns are exported for possible future
		// diagnostic use but not consumed here - the actual join is by
		// physical row order against THIS call's own freshly-computed
		// ncolor/nsymbol (see _nwedit_buildgroupmap calls below), matching
		// how nodexy()/label() already key off row order with no separate
		// node-ID concept anywhere else in this file.
		mata: _nwedit_x = st_data(., "x")
		mata: _nwedit_y = st_data(., "y")
		mata: _nwedit_color = st_sdata(., "color")
		mata: _nwedit_shape = st_sdata(., "shape")
		local _nwedit_nodefactor = nodefactor[1]
		local _nwedit_edgefactor = edgefactor[1]
		restore
	}

	qui if "`lab'" != ""{
		local label "`nw_nodename'"
	}
	
		
	local _nwp_aspectgiven = ("`aspectratio'" != "")
	if "`aspectratio'" == "" {
		local aspectratio = 1
	}
	local aspectratio = `aspectratio'*  0.67
	
	if "`sizebin'" == "" {
		local sizebin = 1
	}
	// BUGFIX: the top-level sizebin() option declared in this program's
	// own main `syntax' line was dead code - `size()'s own content is
	// re-parsed via a SECOND `syntax' call further down (which also
	// declares its own sizebin(integer 1) sub-option, for
	// `size(varname, sizebin(#))'-style calls), and that second call
	// unconditionally resets `sizebin' to its own default whenever
	// size()'s own text doesn't itself contain a sizebin() sub-option -
	// silently discarding whatever the caller passed to the separate
	// top-level option on every single call. Preserved here so it can
	// be restored afterward when size() didn't specify its own.
	local __sizebin_toplevel "`sizebin'"

	if "`arrowbarbfactor'" == "" {
		local arrowbarbfactor = 1
	}
	local arrowbarbfactor = `arrowbarbfactor' * 0.7
	
	// explicit nodefactor()/edgefactor() always wins if given; otherwise
	// fall back to the interactive view's own size/width-factor sliders
	// when importcoords()/edgeimport() supplied one - same "sub-option's
	// own value wins, else fall back to the top-level default" precedence
	// this file already uses for sizebin() (see the __sizebin_toplevel
	// comment above).
	// The slider in the interactive view is a multiplier on the size that
	// the nwplot call which wrote the page drew (3.20.1: was 0.2 times the
	// slider, which made a page saved at slider 1 come back with tiny
	// nodes). Slider value s therefore gives nodefactor(s), so a page whose
	// slider was not touched comes back with nwplot's default sizes, as
	// the edge-width slider already does for edgefactor().
	// automatic rescaling (autosize): only what the user did not set is rescaled
	local __nwp_nfgiven = ("`nodefactor'" != "" | "`_nwedit_nodefactor'" != "")
	local __nwp_efgiven = ("`edgefactor'" != "" | "`_nwedit_edgefactor'" != "")
	local __nwp_afgiven = ("`arrowfactor'" != "")
	if "`nodefactor'" == "" & "`_nwedit_nodefactor'" != "" {
		local nodefactor = `_nwedit_nodefactor'
	}
	if "`nodefactor'" == "" {
		local nodefactor = 1
	}
	// bordercolor() / borderwidth(): the rings scale with nodefactor()
	local __nwp_bscale = `nodefactor'
	local nodefactor = `nodefactor' / 50
	/*if `nodes' > 20 {
		local nodefactor = `nodefactor' / 1.5
	}*/

	if "`edgefactor'" == "" & "`_nwedit_edgefactor'" != "" {
		local edgefactor = `_nwedit_edgefactor'
	}
	if "`edgefactor'" == "" {
		local edgefactor = 1
	}
	if "`arrowfactor'" == "" {
		local arrowfactor = 1
	}
	
	// negative sizes would only fail inside twoway, without a message
	foreach __o in nodefactor edgefactor arrowfactor {
		capture confirm number ``__o''
		if !_rc {
			if ``__o'' < 0 {
				di "{err}`__o'() must not be negative."
				exit 198
			}
		}
	}
	
	if "`arrowgap'" == "" {
		local arrowgap = 0
	}
	local arrowgap = `arrowgap' + 0.5

	if "`arcstyle'" == "" {
		local arcstyle = "automatic"
	}
	_opts_oneof "automatic curved straight bundle" "arcstyle" "`arcstyle'" 6556

	if "`arcbend'" == "" {
		local arcbend = 1
	}
	local arcbend = `arcbend' * 2
	
	_nwsyntax `netname'
	
	local gridcols = ceil(sqrt(`nodes'))
	local 0 = "`layout'"
	syntax [anything][, nodeclash(string) lgc norescale iterations(integer -1) columns(integer `gridcols') vertical AXes(string) SORT(string) TOL(real 0.0001) SAMEaxis PACKing(string) ALLLabels RIBbons CENTer(string) GRoup(string) GAP(real 6) SGAP(real 1) MINFlow(real 0) RIBBONColor(string) RIBBONAlpha(real 0.6) DIRection(string) RINGwidth(real 0.07) START(real 0) NOGROUPLabels OUTERtrack SORTFlow NOSHades PALette(string) ]
	if `iterations' == -1 local iterations = `__nwp_top_iter'
	if `iterations' == -1 local iterations = 1000
	if `iterations' < 1 {
		di "{err}option {bf:iterations()} must be a positive integer"
		exit 198
	}
	
	if("`anything'"=="") {
		// kk (Kamada-Kawai) is the default layout - previously mds
		// (<50 nodes) or mdsclassical (>=50), chosen by node count.
		// kk's own cost scales with both node count and iterations()
		// (see layout(kk)'s own dispatch below for the adaptive
		// iteration-count scaling this relies on to stay fast on large
		// networks), so it no longer needs a node-count-based default
		// layout CHOICE the way mds/mdsclassical did.
		local anything "kk"
	}
	
	local layout_norescale "`rescale'"
	local layout_gridcols = "`columns'"
	local layout_components = "`components'"
	local layout_bipartite_vertical "`vertical'"
	local layout = "`anything'"
	_opts_oneof "mds mdsclassical frucht kk stress hierarchy bipartite grid circle star shell spiral random spectral arc chord hive nodexy _layoutfunction" "layout" "`layout'" 6556
	foreach __nwp_o in axes sort {
		if `"``__nwp_o''"' != "" {
			local __nwp_ov `"``__nwp_o''"'
			if `: word count `__nwp_ov'' != 1 {
				di "{err}{p 0 0 2}layout(, `__nwp_o'()) takes one variable.{p_end}"
				exit 198
			}
			capture unab __nwp_ou : `__nwp_ov'
			if _rc {
				di "{err}{p 0 0 2}layout(, `__nwp_o'()): variable `__nwp_ov' not found.{p_end}"
				exit 111
			}
			local `__nwp_o' "`__nwp_ou'"
		}
	}
	local layout_axes "`axes'"
	local layout_sort "`sort'"
	local layout_tol = `tol'
	local layout_sameaxis "`sameaxis'"
	local layout_packing "`packing'"
	local layout_alllabels "`alllabels'"
	// layout(chord, ribbons) and its sub-options (kept in locals of their own: `group' etc. are not used elsewhere in this file)
	local __nwr_ribbons "`ribbons'"
	local __nwr_opts ""
	if "`ribbons'" != "" {
		if "`layout'" != "chord" {
			di "{err}{p 0 0 2}layout(, ribbons) is only for layout(chord).{p_end}"
			exit 198
		}
		if "`group'" != "" {
			capture unab __nwp_ou : `group'
			if _rc | `: word count `group'' != 1 {
				di "{err}{p 0 0 2}layout(, group()): needs one node variable.{p_end}"
				exit 111
			}
			local group "`__nwp_ou'"
		}
		local __nwr_opts `"gap(`gap') sgap(`sgap') minflow(`minflow') ribbonalpha(`ribbonalpha') ringwidth(`ringwidth') start(`start') `nogrouplabels' `outertrack' `sortflow' `noshades'"'
		foreach __nwp_o in group ribboncolor direction palette {
			if `"``__nwp_o''"' != "" local __nwr_opts `"`__nwr_opts' `__nwp_o'(``__nwp_o'')"'
		}
	}
	else if "`group'`ribboncolor'`direction'`palette'`nogrouplabels'`outertrack'`sortflow'`noshades'" != "" | `minflow' != 0 | `ribbonalpha' != 0.6 | `ringwidth' != 0.07 | `start' != 0 | `gap' != 6 | `sgap' != 1 {
		di "{err}{p 0 0 2}layout(, group(), gap(), sgap(), minflow(), ribboncolor(), ribbonalpha(), direction(), ringwidth(), start(), nogrouplabels, outertrack, sortflow, noshades, palette()) need layout(chord, ribbons).{p_end}"
		exit 198
	}
	if "`packing'" != "" & "`layout'" != "stress" {
		di "{err}{p 0 0 2}layout(, packing()) is only for layout(stress).{p_end}"
		exit 198
	}
	if "`packing'" != "" & !inlist("`packing'", "default", "square") {
		di "{err}{p 0 0 2}layout(, packing()) must be default or square.{p_end}"
		exit 198
	}
	if "`alllabels'" != "" & "`layout'" != "hive" {
		di "{err}{p 0 0 2}layout(, alllabels) is only for layout(hive).{p_end}"
		exit 198
	}
	if "`sameaxis'" != "" & "`layout'" != "hive" {
		di "{err}{p 0 0 2}layout(, sameaxis) is only for layout(hive).{p_end}"
		exit 198
	}
	if `layout_tol' <= 0 | missing(`layout_tol') {
		di "{err}{p 0 0 2}layout(, tol()) must be positive.{p_end}"
		exit 198
	}
	if "`axes'" != "" & "`layout'" != "hive" {
		di "{err}{p 0 0 2}layout(, axes()) is only for layout(hive).{p_end}"
		exit 198
	}
	if "`layout'" == "hive" & "`axes'" == "" {
		di "{err}{p 0 0 2}layout(hive) needs layout(hive, axes({it:varname})): the node variable that assigns the nodes to the axes.{p_end}"
		exit 198
	}
	if "`sort'" != "" & !inlist("`layout'", "arc", "chord", "hive", "spiral") {
		di "{err}{p 0 0 2}layout(, sort()) is only for layout(arc), layout(chord) and layout(hive).{p_end}"
		exit 198
	}
	// layouts whose ties are drawn as curves (ggraph: geom_edge_arc, geom_edge_hive); arcstyle(straight) turns it off
	local __nwp_geom ""
	// arc diagram: the nodes are close together on a line, so the labels stand upright below the line unless labelopt() sets them
	if "`layout'" == "arc" & "`label'" != "" {
		if !regexm(`"`labelopt'"', "mlaba") local scatteropt `"`scatteropt' mlabangle(90)"'
		if !regexm(`"`labelopt'"', "mlabp") & !regexm(`"`labelopt'"', "mlabvp") local scatteropt `"`scatteropt' mlabposition(7)"'
		if !regexm(`"`labelopt'"', "mlabg") local scatteropt `"`scatteropt' mlabgap(1)"'
	}
	local __nwp_bundle = ("`arcstyle'" == "bundle")
	if `__nwp_bundle' & "`interactive'" != "" {
		di "{err}{p 0 0 2}arcstyle(bundle) cannot be combined with option {bf:interactive}: the interactive view draws straight ties.{p_end}"
		exit 198
	}
	if `"`bundleopt'"' != "" & !`__nwp_bundle' {
		di "{err}{p 0 0 2}option {bf:bundleopt()} needs {bf:arcstyle(bundle)}.{p_end}"
		exit 198
	}
	if `__nwp_bundle' {
		_nwp_bundleopt, `bundleopt'
		local __nwp_bpar "`r(par)'"
		local __nwp_bscale = r(scale)
		local __nwp_bsave `"`r(save)'"'
		if "`layout'" == "arc" di "{txt}{p 0 0 2}(note: with layout(arc) all nodes stand on one line, so the bundled ties run along the line and cannot be seen; leave out arcstyle(bundle) for arcs, or bundle on layout(stress), layout(circle) or layout(chord)){p_end}"
	}
	if inlist("`layout'", "arc", "chord", "hive") & !inlist("`arcstyle'", "straight", "bundle") local __nwp_geom "`layout'"
	if `__nwp_nlayers' > 0 & (`__nwp_bundle' | inlist("`layout'", "arc", "chord", "hive")) {
		di "{err}{p 0 0 2}option {bf:layers()} cannot be combined with {bf:arcstyle(bundle)} or layout(arc), layout(chord) and layout(hive).{p_end}"
		exit 198
	}
	if "`__nwp_loops'" != "" & (`__nwp_bundle' | inlist("`layout'", "arc", "chord", "hive")) {
		di "{err}{p 0 0 2}option {bf:selfloops} cannot be combined with {bf:arcstyle(bundle)} or layout(arc), layout(chord) and layout(hive).{p_end}"
		exit 198
	}
	if `__nwp_nlayers' > 0 & "`__nwp_loops'" != "" {
		di "{err}{p 0 0 2}options {bf:layers()} and {bf:selfloops} cannot be combined.{p_end}"
		exit 198
	}


	// Automatic rescaling of the marks for many nodes (on by default for stress, arc, chord and hive, off for the other layouts;
	// autosize / noautosize switch it): factor f = max(fmin, min(1, (50 / nodes)^p)), p = 1 and fmin = 0.05 for arc and chord (the nodes
	// share a line or a circle), p = 0.75 and fmin = 0.07 for stress and hive. Nothing changes up to
	// 50 nodes. f multiplies the node size (unless size() or nodefactor() is given) and the arrow size (unless arrowfactor()); the line
	// width is multiplied by max(0.3, sqrt(f)) (unless edgesize(), edgefactor()) and the label size by max(0.4, sqrt(f)) (unless labelopt() or
	// scatteropt() give mlabsize()).
	local __nwp_auto = inlist("`layout'", "stress", "arc", "chord", "hive")
	if "`__nwp_autoopt'" == "autosize" local __nwp_auto = 1
	if "`__nwp_autoopt'" == "noautosize" local __nwp_auto = 0
	local __nwp_autof = 1
	if `__nwp_auto' & `nodes' > 50 {
		local __nwp_autop = cond(inlist("`layout'", "arc", "chord"), 1, 0.75)
		local __nwp_autof = max(cond(inlist("`layout'", "arc", "chord"), 0.05, 0.07), min(1, (50 / `nodes')^`__nwp_autop'))
		if !`__nwp_nfgiven' & `"`size'"' == "" local nodefactor = `nodefactor' * `__nwp_autof'
		if !`__nwp_afgiven' local arrowfactor = `arrowfactor' * `__nwp_autof'
		if !`__nwp_efgiven' & `"`edgesize'"' == "" local edgefactor = `edgefactor' * max(0.3, sqrt(`__nwp_autof'))
		if "`label'" != "" | "`lab'" != "" {
			if !regexm(`"`labelopt'"', "mlabs") & !regexm(`"`scatteropt'"', "mlabs") local scatteropt `"`scatteropt' mlabsize(*`=max(0.4, sqrt(`__nwp_autof'))')"'
		}
	}

	// Check matsize (because mds requires STATA matrix)
	if (c(matsize) <`nodes'& "`layout'" == "mds") {
		if "`c(flavor)'" == "Small" {
			di "{err}{p 0 0 2}STATA Small can only use {it:layout(mds)} with networks with max. {bf:100} nodes; {it:layout(circle)} selected instead.{p_end}"
			local layout = "circle"
		}
		else {
			if (c(SE) == 0 & c(MP) == 0 & `nodes' > 800){
				di "{err}{p 0 0 2}STATA/IC can only use {it:layout(mds)} with networks with max. {bf:800} nodes; {it:layout(circle)} selected instead.{p_end}"
				local layout = "circle"
			}
			else{ 
				if (`nodes' > 11000) {
					di "{err}{p 0 0 2}Unfortunately, STATA can only use {it:layout(mds)} with networks with max. {bf:1100} nodes; {it:layout(circle)} selected instead.{p_end}"
					local layout = "circle"
				}
				else {
					set matsize `nodes'
				}
			}
		}
	}
	
	local dolabel  = ("`label'" !="")

	// tievalue: the labels sit on straight lines, so that is how the ties are drawn
	if "`tievalue'`tievalueopt'" != "" {
		if !inlist("`arcstyle'", "automatic", "straight") | "`__nwp_geom'" != "" | `__nwp_nlayers' > 0 | "`interactive'" != "" {
			di "{err}{p 0 0 2}{bf:tievalue} needs straight ties: it cannot be combined with {bf:arcstyle(curved)} or {bf:arcstyle(bundle)}, {bf:layout(arc)}, {bf:layout(chord)}, {bf:layout(hive)}, {bf:layers()} or {bf:interactive}.{p_end}"
			exit 198
		}
		local arcstyle = "straight"
	}
	if "`directed'" == "false" & "`arcstyle'" == "automatic" & "`__nwp_geom'" == "" & `__nwp_nlayers' == 0 {
		local arcstyle = "straight"
	}

	if "`directed'" == "true" {
		local arrows = "arrows"
	}
	// layers(): arrowheads on the ties of directed layers only
	local __nwp_da0 = ("`arrows'" != "")
	forvalues __nwp_k = 1/`__nwp_nlayers' {
		if "`__nwp_ldir_`__nwp_k''" == "true" local arrows = "arrows"
	}
	if "`arrows'" != "" {
		local pc "pcarrow"
		local doarrows = 1
	}
	else {
		local pc "pcspike"
		local doarrows = 0
	}
	if "`scheme'" != "" {
		local schemetwoway "scheme(`scheme')"
	}
	
	///////////////////
	//
	// NODE ATTRIBUTES
	//
	///////////////////

	preserve
	// Two-mode network: the two modes get different node colours and symbols unless color()/symbol() are given
	// (and a legend names them).
	local __nwp_automode 0
	if "`is2mode'" == "true" & ("`color'" == "" | "`symbol'" == "") {
		local __nwp_automode 1
		tempvar __nwp_mode
		qui gen byte `__nwp_mode' = .
		mata: st_store((1::`nodes'), "`__nwp_mode'", 1 :+ (strtoreal(`netobj'->get_modes()') :== 2))
		capture label drop __nwp_modelab
		label define __nwp_modelab 1 "mode 1" 2 "mode 2"
		label values `__nwp_mode' __nwp_modelab
		if "`color'" == "" local color "`__nwp_mode'"
		if "`symbol'" == "" {
			local symbol "`__nwp_mode', legendoff"
			if strpos("s1color s2color economist", "`scheme'") == 0 & "`symbolpalette'" == "" local symbolpalette "circle diamond"
		}
		if "`legendopt'" == "" local legendopt "position(6) rows(1)"
	}
	if "`ifmaster'" != "" {
		keep `ifmaster'
	}
	// layout(chord, ribbons): its own picture
	if "`__nwr_ribbons'" != "" {
		if "`__nwp_eop'" != "" {
			di "{err}{p 0 0 2}{bf:edgeopacity()} cannot be combined with layout(chord, ribbons); use its suboption {bf:ribbonalpha()}.{p_end}"
			exit 198
		}
		if `"`bordercolor'`borderwidth'"' != "" {
			di "{err}{p 0 0 2}{bf:bordercolor()} and {bf:borderwidth()} cannot be combined with layout(chord, ribbons), which draws no node markers.{p_end}"
			exit 198
		}
		local __nwr_more ""
		if "`label'" != "" local __nwr_more `"`__nwr_more' label(`label')"'
		if "`layout_sort'" != "" local __nwr_more `"`__nwr_more' sort(`layout_sort')"'
		if trim(`"`labelopt'"') != "" local __nwr_more `"`__nwr_more' labelopt(`labelopt')"'
		if trim(`"`twowayopt'"') != "" local __nwr_more `"`__nwr_more' twowayopt(`twowayopt')"'
		if trim(`"`export'"') != "" local __nwr_more `"`__nwr_more' export(`export')"'
		if trim(`"`exportopt'"') != "" local __nwr_more `"`__nwr_more' exportopt(`exportopt')"'
		_nwp_ribbons, nodes(`nodes') netobj(`netobj') directed(`directed') `__nwr_opts' `__nwr_more' `replace'
		return add
		return matrix sectors = __nwp_chsec
		return matrix ribbonlist = __nwp_chrib
		restore
		capture nwdrop `__nwptmp'*
		capture mata: mata drop __nwplot_*
		capture confirm number 0
		exit
	}
	
	// Color of nodes
	// the colour group of the nodes without a value of color(); read by _getcolorstyle
	capture macro drop NWP_greyi
	local colorkeys ""
	local colororder ""
	local colorlabels ""
	
	if ("`color'" != ""){
		local 0 = "`color'"
		// BUGFIX: colorpalette() couldn't be abbreviated here (unlike
		// the same-named, same-purpose option in the sibling command
		// nwplotmatrix, which declares it "COlorpalette" - a minimum
		// abbreviation of "co") because this declaration was plain
		// lowercase, which Stata's syntax parser never abbreviates.
		// Capitalized to match the sibling convention.
		syntax [varlist(default=none max=1)] [, foreground(string) norescale forcekeys(string) legendoff COlorpalette(string) mlcolor(string) mlwidth(string) *]
		
		local mlcolor_color = "`mlcolor'"
		local mlwidth_color = "`mlwidth'"
		local colorforeground = "`foreground'"
		
		if "`varlist'" == "" {
			tempvar dummy_col
			gen `dummy_col' = 1
			local varlist "`dummy_col'"
			local legendoff "legendoff"
		}
		local __nwp_colorvar "`varlist'"
		tempvar color_numeric
		capture encode `varlist' , gen(`color_numeric')
		if _rc == 0 {
			local varlist "`color_numeric'"
		}
		
		local colorkeys = "`forcekeys'"
		local colorkeys_legendoff "`legendoff'"
		local fnum : word count `forcekeys'
				
		// Use forced keys
		local j = 1
		if "`forcekeys'" != "" {
			qui tab `varlist' if _n <= `nodes', matrow(__nwp_colorkeysmap)
			foreach i in `forcekeys' {
				local colororder "`colororder' `j'"
				local ckey = __nwp_colorkeysmap[`i', 1]
				_getvaluelabel `varlist', key(`ckey')
				local colorlabels `"`colorlabels' label(`j' "`r(key_label)'")"'
				local j = `j' + 1
			}
		}
			
		// Rescale colors
		if "`rescale'" == "" {	
			tempvar __color
			egen `__color' = group(`varlist')
			mata: __nwplot_ncolor = st_data((1,`nodes'),st_varindex("`__color'"))
			if "`forcekeys'" == "" {
				qui tab `varlist' if _n <= `nodes', matrow(__nwp_colorkeysmap)
				forvalues i = 1/`r(r)' {
					local ckey = __nwp_colorkeysmap[`i', 1]
					local colorkeys "`colorkeys' `i'"
					local colororder "`colororder' `i'"
					_getvaluelabel `varlist', key(`ckey')
					local key_label : label (`varlist') `i'
					local colorlabels `"`colorlabels' label(`i' "`r(key_label)'")"'
					local _nwedit_colorlabel_`i' "`r(key_label)'"
				}
			}
		}
		else {
			mata: __nwplot_ncolor = st_data((1,`nodes'),st_varindex("`varlist'"))
			if "`forcekeys'" == "" {
				qui tab `varlist' if _n <= `nodes', matrow(__nwp_colorkeysmap)
				forvalues i = 1/`r(r)' {


					local ckey = __nwp_colorkeysmap[`i', 1]
					local colorkeys "`colorkeys' `ckey'"
					local colororder "`colororder' `i'"
					_getvaluelabel `varlist', key(`ckey')
					local colorlabels `"`colorlabels' label(`i' "`r(key_label)'")"'
					local _nwedit_colorlabel_`ckey' "`r(key_label)'"
				}
			}
		}
	}
	else {
		mata: __nwplot_ncolor = J(`nodes',1,1)
		local colorkeys = ""
	}
	// a node without a value of color() is drawn, in grey, as a group of its own
	if "`color'" != "" {
		mata: st_local("__nwp_nm", strofreal(missing(__nwplot_ncolor)))
		if `__nwp_nm' > 0 {
			mata: st_local("__nwp_mg", strofreal(max((0 \ __nwplot_ncolor)) + 1))
			mata: _editmissing(__nwplot_ncolor, `__nwp_mg')
			global NWP_greyi `__nwp_mg'
			if "`forcekeys'" == "" & "`legendoff'" == "" {
				local __nwp_nk : word count `colorkeys'
				local colorkeys "`colorkeys' `__nwp_mg'"
				local colororder "`colororder' `=`__nwp_nk' + 1'"
				local colorlabels `"`colorlabels' label(`=`__nwp_nk' + 1' "`__nwp_colorvar' missing")"'
				local _nwedit_colorlabel_`__nwp_mg' "`__nwp_colorvar' missing"
			}
			di "{txt}{p 0 0 2}(note: `__nwp_nm' node(s) without a value of {bf:`__nwp_colorvar'}, drawn in grey){p_end}"
		}
	}
	if "`importcoords'" != "" {
		_nwedit_buildgroupmap, groupvec(__nwplot_ncolor) valuevec(_nwedit_color) prefix(_nwedit_colormap)
	}
	if "`colorkeys_legendoff'" == ""{
		local keysused : word count `colorkeys'
	}
	else {
		local keysused = 0
		local colororder = ""
		local colorlabels = ""
	}
	
	
	// Symbol of nodes
	local symbolkeys ""
	local symbolorder ""
	local symbollabels ""
	if ("`symbol'" != ""){
		// Check for known schemes without symbol support
		if "`scheme'" == "" {
			local scheme = c(scheme)
		}
		
		if ((strpos("s1color s2color economist", "`scheme'") > 0) & "`symbolpalette'" == "") {
			local symbolpalette "circle diamond square triangle smcircle smdiamond smsquare smtriangle"
		}
		
		local 0 = "`symbol'"
		syntax [varlist(default=none max=1)] [, norescale forcekeys(string) legendoff symbolpalette(string) mlcolor(string) mlwidth(string) *]
		local mlcolor_symbol = "`mlcolor'"
		local mlwidth_symbol = "`mlwidth'"
		
		if "`varlist'" == "" {
			tempvar dummy_symb
			gen `dummy_symb' = 1
			local varlist "`dummy_symb'"
			local legendoff "legendoff"
		}
		local __nwp_symbolvar "`varlist'"
		tempvar symbol_numeric
		capture encode `varlist', gen(`symbol_numeric')
		if _rc == 0 {
			local varlist "`symbol_numeric'"
		}
		
		local symbolkeys = "`forcekeys'"
		local symbolkeys_legendoff "`legendoff'"
		local fnum : word count `forcekeys'
				
		// Use forced keys
		forvalues i = 1/`fnum' {
			local j = `i' + `keysused' + 1
			local symbolorder "`symbolorder' `j'"
			_getvaluelabel `varlist', key(`i')
			local symbollabels `"`symbollabels' label(`j' "`r(key_label)'")"'
		}
			
		// Rescale symbols
		if "`rescale'" == "" {	
			tempvar __symbol
			egen `__symbol' = group(`varlist')
			mata: __nwplot_nsymbol = st_data((1,`nodes'),st_varindex("`__symbol'"))
			if "`forcekeys'" == "" {
				qui tab `varlist' if _n <= `nodes', matrow(__nwp_symbolkeysmap)
				forvalues i = 1/`r(r)' {
					local j = `i' + `keysused'
					local skey = __nwp_symbolkeysmap[`i', 1]
					local symbolkeys "`symbolkeys' `i'"
					local symbolorder "`symbolorder' `j'"
					_getvaluelabel `varlist', key(`skey')
					local symbollabels `"`symbollabels' label(`j' "`r(key_label)'")"'
					local _nwedit_symbollabel_`i' "`r(key_label)'"
				}
			}
		}
		else {
			mata: __nwplot_nsymbol = st_data((1,`nodes'),st_varindex("`varlist'"))
			if "`forcekeys'" == "" {
				qui tab `varlist' if _n <= `nodes', matrow(__nwp_symbolkeysmap)
				forvalues i = 1/`r(r)' {
					local j = `i' + `keysused'
					local skey = __nwp_symbolkeysmap[`i', 1]
					local symbolkeys "`symbolkeys' `skey'"
					local symbolorder "`symbolorder' `j'"
					_getvaluelabel `varlist', key(`skey')
					local symbollabels `"`symbollabels' label(`j' "`r(key_label)'")"'
					local _nwedit_symbollabel_`skey' "`r(key_label)'"
				}
			}
		}
	}
	else {
		mata: __nwplot_nsymbol = J(`nodes',1,1)
	}
	// likewise for symbol(): the next symbol of the palette
	if "`symbol'" != "" {
		mata: st_local("__nwp_nm", strofreal(missing(__nwplot_nsymbol)))
		if `__nwp_nm' > 0 {
			mata: st_local("__nwp_mg", strofreal(max((0 \ __nwplot_nsymbol)) + 1))
			mata: _editmissing(__nwplot_nsymbol, `__nwp_mg')
			if "`forcekeys'" == "" & "`legendoff'" == "" {
				local __nwp_nk : word count `symbolkeys'
				local symbolkeys "`symbolkeys' `__nwp_mg'"
				local __nwp_at = `keysused' + `__nwp_nk' + 1
				local symbolorder "`symbolorder' `__nwp_at'"
				local symbollabels `"`symbollabels' label(`__nwp_at' "`__nwp_symbolvar' missing")"'
				local _nwedit_symbollabel_`__nwp_mg' "`__nwp_symbolvar' missing"
			}
			di "{txt}{p 0 0 2}(note: `__nwp_nm' node(s) without a value of {bf:`__nwp_symbolvar'}, drawn with a symbol of their own){p_end}"
		}
	}
	if "`importcoords'" != "" {
		_nwedit_buildgroupmap, groupvec(__nwplot_nsymbol) valuevec(_nwedit_shape) prefix(_nwedit_shapemap)
	}

	local keysused_symbol : word count `symbolkeys'
	if "`symbolkeys_legendoff'" == "" & "`symbol'" != ""{
		local keysused = `keysused' + `keysused_symbol'
	}
	else{
		local symbolkeys = ""
		local symbolorder = ""
		local symbollabels = ""
	}
	
	local __size_raw "`size'"
	local 0 = "`size'"
	syntax [varlist(min=0 max=1 default=none)][, norescale legendoff forcekeys(string) sizebin(integer 1) mlcolor(string) mlwidth(string) *]
	if "`varlist'" != "" {
		capture confirm numeric variable `varlist'
		if _rc {
			di "{err}{p 0 0 2}{bf:size()} needs a numeric variable; {bf:`varlist'} is a string.{p_end}"
			exit 109
		}
	}
	// see the BUGFIX comment above `__sizebin_toplevel' - only fall back
	// to the top-level sizebin() value when size() itself didn't supply
	// its own; a genuine size(var, sizebin(#)) sub-option must still win.
	if !strpos(`"`__size_raw'"', "sizebin(") & "`__sizebin_toplevel'" != "1" {
		local sizebin "`__sizebin_toplevel'"
	}
	local mlcolor_size = "`mlcolor'"
	local mlwidth_size = "`mlwidth'"
	if "`mlcolor_size'" == "" {
		local mlcolor_size = "`mlcolor_color'"
	}
	
	local size "`varlist'"
	// Stashed under its own name because `varlist' itself gets clobbered by
	// every subsequent `syntax' call in this program (color/symbol/edgecolor/
	// edgesize each reuse it) -- the interactive-view size-legend build,
	// much further down, needs the real variable name for its labels and
	// can't rely on `varlist' still holding it by then.
	local _nwedit_sizevarname "`varlist'"
	// Size of nodes
	if ("`size'" != ""){
		local nodefactor = `nodefactor' / 2
		qui sum `varlist' if _n <= `nodes'
		if r(N) == 0 {
			di "{err}{p 0 0 2}{bf:size()}: {bf:`varlist'} is missing for every node.{p_end}"
			exit 2000
		}
		local sizekeys_legendoff "`legendoff'"
		// string() with a format: a bare `=round(x,0.01)' puts values such as
		// 9.870000000000001 into the legend labels
		local _nwp_keymin = strtrim(string(round(`r(min)', 0.01), "%12.0g"))
		local _nwp_keymax = strtrim(string(round(`r(max)', 0.01), "%12.0g"))
		local sizekeys "`_nwp_keymin' `_nwp_keymax'"
		local sizekeys_size "`_nwp_keymin' `_nwp_keymax'"
		
		if "`forcekeys'" != "" {
			local sizekeys "`forcekeys'"
		}	
		capture drop __size
		gen __size = `varlist'
		// `_nwedit_sizekeys_rawnsize': the interactive canvas's own legend
		// (built much further down, in the `interactive' block) needs a
		// px-comparable magnitude for exactly the `sizekeys' values (2
		// representative points, e.g. min/max - the SAME count and values
		// the real static plot's own size legend shows) - NOT one entry
		// per distinct value actually in the data (an earlier version of
		// this fix used `__nwp_nsizerow' for that instead, which is wrong: for a
		// continuous size() variable, __nwp_nsizerow can have a dozen-plus
		// distinct rendered sizes, one per near-unique data value, while
		// nwplot's real legend has always shown just the representative
		// range). Deliberately NOT reusing `sizekeys_size' below for this -
		// that local is scaled for Stata's own msize() graph-legend units
		// (nodefactor baked in here, before its final /20 two lines below),
		// not comparable to the interactive canvas's CSS-px scale, which
		// the mata HTML builder derives from the RAW (pre-nodefactor)
		// magnitude of `nsize' via its own htmlnodefactor multiply. Mirrors
		// each branch's own per-node raw-magnitude formula immediately
		// below, evaluated at each sizekey instead of at each node's own
		// data value.
		local _nwedit_sizekeys_rawnsize ""
		if "`rescale'" == "" {
			local sizekeys_size ""
			if (`r(min)' != `r(max)') {
				qui replace __size = 1000 + 3000 * (`varlist') / (`r(max)')
				foreach szkey in `sizekeys' {
					local sizekeys_size_temp `= 1000 + 3000 * (`szkey' / (`r(max)'))'
					local _nwedit_sizekeys_rawnsize "`_nwedit_sizekeys_rawnsize' `sizekeys_size_temp'"
					local sizekeys_size_temp = `sizekeys_size_temp' * `nodefactor' * 2/20
					local sizekeys_size "`sizekeys_size' `sizekeys_size_temp'"
				}
			}
			else {
				qui replace __size = 1500
				local szkey = 1500
				local sizekeys "`r(min)'"
				local _nwedit_sizekeys_rawnsize "1000"
				local sizekeys_size_temp = 1000
				local sizekeys_size_temp = `sizekeys_size_temp' * `nodefactor' * 2/20
				local sizekeys_size "`sizekeys_size' `sizekeys_size_temp'"
			}
			mata: __nwplot_nsize = st_data((1,`nodes'),st_varindex("__size"))
		}
		else {
			local sizekeys_size ""
			foreach szkey in `sizekeys' {
				local sizekeys_size "`sizekeys_size' `= 0.04 * `szkey''"
				local _nwedit_sizekeys_rawnsize "`_nwedit_sizekeys_rawnsize' `= 40 * `szkey''"
			}
			mata: __nwplot_nsize = st_data((1,`nodes'),st_varindex("__size"))
			mata: __nwplot_nsize = __nwplot_nsize :*40
		}
		local nodefactor = `nodefactor' / 20
		capture drop __size
	}
	else {
		mata: __nwplot_nsize = J(`nodes',1,80)
		local sizekeys ""
	}
	if "`size'" != "" {
		qui count if `size' < 0 in 1/`nodes'
		if r(N) > 0 di "{txt}{p 0 0 2}(note: size() has negative values; marker sizes cannot show them){p_end}"
	}
	
	// a node without a value of size() is drawn at the smallest size
	mata: st_local("__nwp_nm", strofreal(missing(__nwplot_nsize)))
	if `__nwp_nm' > 0 {
		mata: _editmissing(__nwplot_nsize, nonmissing(__nwplot_nsize) > 0 ? min(__nwplot_nsize) : 80)
		di "{txt}{p 0 0 2}(note: `__nwp_nm' node(s) without a value of {bf:`_nwedit_sizevarname'}, drawn at the smallest size){p_end}"
	}
	local sizeorder = ""
	local sizelabels = ""	
	local keysused_size : word count `sizekeys'
	if "`sizekeys_legendoff'" == ""  & "`size'" != ""{
		forvalues i = 1/ `keysused_size' {
			local sizelabel_temp : word `i' of `sizekeys'
			local sizeorder "`sizeorder' `=`keysused' + `i''"
			local sizelabels `"`sizelabels' label(`=`keysused' + `i'' "`varlist' = `sizelabel_temp'")"'
		}
		local keysused = `keysused' + `keysused_size'
	}
	else {
		local sizekeys = ""
	}
	
	// bordercolor() / borderwidth(): a ring around every node, coloured and/or sized by a variable
	local __nwp_nb 0
	local __nwp_bncol 0
	local __nwp_bnw 0
	local __nwp_bclg 0
	local __nwp_bwlg 0
	if `"`bordercolor'`borderwidth'"' != "" {
		if `"`mlcolor_color'`mlcolor_symbol'`mlwidth_color'`mlwidth_symbol'"' != "" | `"`mlcolor_size'`mlwidth_size'"' != "" {
			di "{err}{p 0 0 2}{bf:bordercolor()} and {bf:borderwidth()} cannot be combined with the suboptions {bf:mlcolor()} and {bf:mlwidth()}; use {bf:borderwidth(}{it:var}{bf:, color())} or {bf:bordercolor(}{it:var}{bf:, width())}.{p_end}"
			exit 198
		}
		if !`__nwp_nfgiven' local __nwp_bscale = `__nwp_bscale' * `__nwp_autof'
		_nwp_border, bordercolor(`bordercolor') borderwidth(`borderwidth') nodes(`nodes') scale(`__nwp_bscale')
		local __nwp_nb = r(n)
		forvalues __nwp_b = 1/`__nwp_nb' {
			local __nwp_bcol`__nwp_b' `"`r(color`__nwp_b')'"'
			local __nwp_bwid`__nwp_b' = r(width`__nwp_b')
		}
		local __nwp_bncol = r(ncol)
		forvalues __nwp_b = 1/`__nwp_bncol' {
			local __nwp_bcname`__nwp_b' `"`r(cname`__nwp_b')'"'
			local __nwp_bclab`__nwp_b' `"`r(clab`__nwp_b')'"'
		}
		local __nwp_bnw = r(nw)
		forvalues __nwp_b = 1/`__nwp_bnw' {
			local __nwp_bwkey`__nwp_b' = r(wkey`__nwp_b')
			local __nwp_bwlab`__nwp_b' `"`r(wlab`__nwp_b')'"'
		}
		local __nwp_bwcol `"`r(wcolor)'"'
		local __nwp_bclg = cond(r(clegendoff) == 1, 0, `__nwp_bncol')
		local __nwp_bwlg = cond(r(wlegendoff) == 1, 0, `__nwp_bnw')
	}
	
	restore
	
	// Label of nodes
	qui if ("`label'" != ""){
		capture confirm string variable `label'
		if _rc != 0 {
			tempvar nlabel_string
			tostring `label', generate(`nlabel_string') force
			mata: __nwplot_nlabel = st_sdata((1,`nodes'),st_varindex("`nlabel_string'"))
		}
		else {
			mata: __nwplot_nlabel = st_sdata((1,`nodes'),st_varindex("`label'"))
		}
	}
	else {
		mata: __nwplot_nlabel = J(`nodes',1,"")
	}
	if "`labposvar'" != "" {
		mata: __nwplot_nlabpos = st_data((1,`nodes'),st_varindex("`labposvar'"))
	}

	////////////////////
	//
	//   EDGE ATTRIBUTES
	//
	////////////////////
	
	// Get network data
	nwtomata `netname', mat(__nwplot_plotmat)
	mata: __nwplot_M = (__nwplot_plotmat + __nwplot_plotmat') :/ (__nwplot_plotmat + __nwplot_plotmat')
	mata: _editmissing(__nwplot_M,0)
	// Defaults by network type (valued/signed/two-mode):
	//  - valued network, no edgesize(): the tie values set the line widths (as if edgesize(<network>, legendoff)),
	//    switched off by binary;
	//  - signed network (valued, a negative tie value), no edgecolor(): positive ties solid navy, negative ties dashed
	//    cranberry, with a legend; switched off by nosign. The width follows the absolute value.
	local __nwp_autoes 0
	local __nwp_autosign 0
	if "`valued'" == "true" & "`binary'" == "" & "`edgesize'" == "" {
		local __nwp_autoes 1
		local edgesize "`netname'"
		local edgesize_options ", legendoff"
	}
	if "`valued'" == "true" & "`nosign'" == "" & "`edgecolor'" == "" & `__nwp_minval' < 0 & `__nwp_nlayers' == 0 {
		local __nwp_autosign 1
		capture nwdrop `__nwptmp'_sign
		qui nwduplicate `netname', name(`__nwptmp'_sign)
		qui nwtomata `__nwptmp'_sign, mat(__nwp_S)
		mata: __nwp_S = (editmissing(__nwp_S, 0) :< 0)
		qui nwreplacemat `__nwptmp'_sign, newmat(__nwp_S)
		capture mata: mata drop __nwp_S
		local edgecolor "`__nwptmp'_sign"
		local edgecolor_original "sign"
		local edgecolor_options ", edgecolorpalette(navy cranberry) edgepatternpalette(solid dash)"
		if "`legendopt'" == "" local legendopt "position(6) rows(1)"
	}

	// Get edgesize network data
	if "`edgesize'" != "" {
		if "`edgesize'" == "," {
			nwrandom `nodes', prob(1) name(`__nwptmp'_edgesize_dummy)
			local edgesize "`__nwptmp'_edgesize_dummy,"
			if strpos("`edgesize_options'", "legendoff") == 0 {
				local edgesize_options `"`edgesize_options' legendoff"'
			}
		}
		local 0 "`edgesize'`edgesize_options'"
		capture noi syntax [anything] [, forcekeys(string) legendoff ]
		if _rc != 0 {
			capture nwdrop `__nwptmp'_edgesize_dummy
			error 198
		}
		
		// check and clean networks as edgecolor and edgesize
		local edgesizekeys_legendoff "`legendoff'"
		local edgesize "`anything'"			
		_nwsyntax `edgesize', max(1) nocurrent other(other)
		local edgesize_directed = "`otherdirected'"	
		local edgesize = trim("`othernetname'")
		local siznodes `othernodes'
		
		if "`labs'" != "`otherlabs'" & "`force'" == ""{
			di "{err}{p 0 0 2}{it:network} {bf:`edgesize'} has different labels than {it:network} {bf:`netname'}; use option {bf:force}{p_end}"
			exit 6056
		}
		
		if `nodes' != `siznodes' {
			di "{err}{it:network} {bf:`edgesize'} needs to be of the same size as {it:network} {bf:`netname'}"
			exit 6056
		}
		local edgesizekeys "`forcekeys'"
		nwtomata `edgesize', mat(__nwplot_edgesizemat)
		// default keys: the smallest and largest size (absolute value) among the ties; none when all are equal,
		// because the lines then all have one width
		if "`forcekeys'" == "" {
			mata: __nwp_ev = abs(select(vec(__nwplot_edgesizemat), (vec(__nwplot_edgesizemat) :< .) :& (vec(__nwplot_edgesizemat) :!= 0)))
			mata: st_local("__nwp_emin", rows(__nwp_ev) ? strofreal(round(min(__nwp_ev), 0.01), "%12.0g") : "")
			mata: st_local("__nwp_emax", rows(__nwp_ev) ? strofreal(round(max(__nwp_ev), 0.01), "%12.0g") : "")
			mata: mata drop __nwp_ev
			local edgesizekeys ""
			if trim("`__nwp_emin'") != trim("`__nwp_emax'") local edgesizekeys "`=trim("`__nwp_emin'")' `=trim("`__nwp_emax'")'"
		}
		nwname `edgesize', newdirected("`edgesize_directed'")
	}
	else {
		mata: __nwplot_edgesizemat = J(`nodes',`nodes',1)
		local edgesizekeys ""
	}
	
	local edgesizeorder = ""
	local edgesizelabels = ""	
	local keysused_edgesize : word count `edgesizekeys'
	if "`edgesizekeys_legendoff'" == ""  & "`edgesize'" != ""{
		forvalues i = 1/ `keysused_edgesize' {
			local edgesizelabel_temp : word `i' of `edgesizekeys'
			local edgesizeorder "`edgesizeorder' `=`keysused' + `i''"
			local edgesizelabels `"`edgesizelabels' label(`=`keysused' + `i'' "`edgesize_original' = `edgesizelabel_temp'")"'
		}
		local keysused = `keysused' + `keysused_edgesize'
	}
	else {
		local edgesizekeys = ""	
	}
	
	// Get edgecolor network data
	if "`edgecolor'" != ""  {
		if "`edgecolor'" == "," {
			capture nwdrop `__nwptmp'_edgecol_dummy
			nwrandom `nodes', prob(0) name(`__nwptmp'_edgecol_dummy)
			//nwreplace `__nwptmp'_egdecol_dummy = .
			local edgecolor "`__nwptmp'_edgecol_dummy,"
			if strpos("`edgecolor_options'", "legendoff") == 0 {
				local edgecolor_options `"`edgecolor_options' legendoff"'
			}
		}
		local 0 "`edgecolor'`edgecolor_options'"
		capture noi syntax [anything] [, foreground(string) forcekeys(string) legendoff edgecolorpalette(string) edgepatternpalette(string)]
		local edgeforeground = "`foreground'"
		if _rc != 0 {
			capture nwdrop `__nwptmp'_edgecol_dummy
			error 198
		}
		// check and clean network 
		local edgecolorkeys_legendoff "`legendoff'"
		local edgecolor "`anything'"
		_nwsyntax `edgecolor', max(1) nocurrent other(other)
		local edgecolor_directed = "`otherdirected'"	
		local edgecolor = trim("`othernetname'")
		local siznodes = `othernodes'
		
		if "`labs'" != "`otherlabs'" & "`force'" == ""{
			di "{err}{p 0 0 2}{it:network} {bf:`edgecolor'} has different labels than {it:network} {bf:`netname'}; use option {bf:force}{p_end}"
			exit 6056
		}
		
		if `nodes' != `siznodes' {
			di "{err}{it:network} {bf:`edgecolor'} needs to be of the same size as {it:network} {bf:`netname'}"
			exit 6056
		}
		local edgecolorkeys "`forcekeys'"

		// A continuous (non-integer or negative) edgecolor() network is cut
		// into five classes with a light-to-dark sequential palette; integer
		// values (0, 1, 2, ...) remain categories, one colour each.
		nwtomata `edgecolor', mat(__nwplot_edgecolormat)
		mata: st_local("_ec_nonint", strofreal(any(__nwplot_edgecolormat :!= trunc(__nwplot_edgecolormat)) | any(__nwplot_edgecolormat :< 0)))
		local _ec_binned = (`_ec_nonint' == 1)
		if `_ec_binned' {
			mata: _nwplot_binedgecolor(5)
			if "`edgecolorpalette'" == "" {
				local edgecolorpalette "navy*.3 navy*.45 navy*.6 navy*.8 navy"
			}
			if "`forcekeys'" == "" {
				local edgecolorkeys "`_ecbin_keys'"
			}
		}
		qui if "`forcekeys'" == "" & !`_ec_binned' {
			nwtabulate `edgecolor', matrow(r)
			matrix __nwp_edgecolor_mat = r
			
			local edgecolor_matrows = rowsof(__nwp_edgecolor_mat)
			forvalues i = 1/`edgecolor_matrows'{
				local eckey = __nwp_edgecolor_mat[`i',1]
				local edgecolorkeys "`edgecolorkeys' `=`eckey'+1'"
			}
		}
		mata: __nwplot_edgecolormat = __nwplot_edgecolormat :+ 1
		// An undirected network has one tie per pair, but the network that gives the colors
		// may be directed (nwpath, generate() stores a path as i->j only, in the direction of
		// the walk): a tie is colored if either direction of the colors network is set.
		if "`directed'" != "true" {
			mata: __nwplot_edgecolormat = __nwplot_edgecolormat :+ (__nwplot_edgecolormat' :> __nwplot_edgecolormat) :* (__nwplot_edgecolormat' :- __nwplot_edgecolormat)
		}
		nwname `edgecolor', newdirected("`edgecolor_directed'")
		// default keys: only the colours that a tie of the drawn network has
		if "`forcekeys'" == "" & !`_ec_binned' {
			mata: __nwp_ec = select(vec(__nwplot_edgecolormat), vec((__nwplot_plotmat :!= 0) :& !((J(rows(__nwplot_plotmat), cols(__nwplot_plotmat), ("`selfloops'" == "")) :& I(rows(__nwplot_plotmat), cols(__nwplot_plotmat))))))
			mata: st_local("__nwp_eckeys", rows(__nwp_ec) ? invtokens(strofreal(uniqrows(__nwp_ec))') : "")
			mata: mata drop __nwp_ec
			local edgecolorkeys : list edgecolorkeys & __nwp_eckeys
		}
	}
	else {
		local _ec_binned = 0
		mata: __nwplot_edgecolormat = J(`nodes',`nodes',0)
	}

	local edgecolororder = ""
	local edgecolorlabels = ""	
	local keysused_edgecolor : word count `edgecolorkeys'
	if "`edgecolorkeys_legendoff'" == ""  & "`edgecolor'" != ""{
		forvalues i = 1/ `keysused_edgecolor' {
			local edgecolorlabel_temp : word `i' of `edgecolorkeys'
			local edgecolororder "`edgecolororder' `=`keysused' + `i''"
			if `_ec_binned' {
				local edgecolorlabels `"`edgecolorlabels' label(`=`keysused' + `i'' "`edgecolor_original': `_ecbin_lo_`edgecolorlabel_temp'' to `_ecbin_hi_`edgecolorlabel_temp''")"'
				local _nwedit_edgecolorlabel_`edgecolorlabel_temp' "`edgecolor_original': `_ecbin_lo_`edgecolorlabel_temp'' to `_ecbin_hi_`edgecolorlabel_temp''"
			}
			else if `__nwp_autosign' {
				local __nwp_sl = cond(`edgecolorlabel_temp' == 1, "positive tie", "negative tie")
				local edgecolorlabels `"`edgecolorlabels' label(`=`keysused' + `i'' "`__nwp_sl'")"'
				local _nwedit_edgecolorlabel_`edgecolorlabel_temp' "`__nwp_sl'"
			}
			else {
				local edgecolorlabels `"`edgecolorlabels' label(`=`keysused' + `i'' "`edgecolor_original' = `=`edgecolorlabel_temp'-1'")"'
				local _nwedit_edgecolorlabel_`edgecolorlabel_temp' "`edgecolor_original' = `=`edgecolorlabel_temp'-1'"
			}
		}
		local keysused = `keysused' + `keysused_edgecolor'
	}
	else {
		local edgecolorkeys = ""	
	}

	// layers(): the first network is layer 1 (colour group 1), the networks of layers() follow (groups 2, 3, ...);
	// the legend names the layers; the other layers' matrices are read here
	if `__nwp_nlayers' > 0 {
		mata: __nwplot_edgecolormat = J(`nodes',`nodes',1)
		local edgecolorkeys "1"
		local edgecolorlabels `"label(`=`keysused' + 1' "`masternetname'")"'
		local edgecolororder "`=`keysused' + 1'"
		local __nwp_k = 0
		foreach __nwp_l of local __nwp_layernames {
			local ++__nwp_k
			nwtomata `__nwp_l', mat(__nwplot_layer`__nwp_k')
			local edgecolorkeys "`edgecolorkeys' `=`__nwp_k' + 1'"
			local edgecolororder "`edgecolororder' `=`keysused' + `__nwp_k' + 1'"
			local __nwp_lorig : word `__nwp_k' of `__nwp_layerorig'
			local edgecolorlabels `"`edgecolorlabels' label(`=`keysused' + `__nwp_k' + 1' "`__nwp_lorig'")"'
		}
		local keysused = `keysused' + `__nwp_nlayers' + 1
		if "`legendopt'" == "" local legendopt "position(6) rows(1)"
	}

	////////////////////
	//
	//   CALCULATE NODE COORDINATES
	//
	////////////////////
	
	
	if "`nodexy'" != "" {
		local layout = "nodexy"
		local nodex = word("`nodexy'", 1)
		local nodey = word("`nodexy'", 2)

		/*
		foreach nvar of varlist `nodex' `nodey' {
			qui sum `nvar'
			if (r(min) < 0 | r(max) >= 2) {
				di "{err}Node coordinates not between 0 and 1.5 Option {it:layout(mds)} selected instead."
				local layout = "mds"
			}
		}*/

		// importcoords() overrides nodexy()'s own variables with the
		// interactively dragged positions -- same "manual override beats
		// computed default" pattern nwplot already uses for nodexy()
		// itself overriding a computed Coord.
		if "`importcoords'" != "" {
			mata: st_store((1::rows(_nwedit_x)), "`nodex'", _nwedit_x)
			mata: st_store((1::rows(_nwedit_y)), "`nodey'", _nwedit_y)
		}
	}
	
	/*
	if "`nodexy'" != "" {
		tempvar xcor ycor
		local layout = "nodexy"
		local nodex = word("`nodexy'", 1)
		local nodey = word("`nodexy'", 2)
		local k = 1
		if "`layout_norescale'" == "" {
			gen `xcor' = `nodex'
			gen `ycor' = `nodey'
			qui sum `xcor'
			replace `xcor' =(1.25 * (`xcor' - r(min)) / (r(max) - r(min))) + 0.25
			qui sum `ycor'
			replace `ycor' = (`ycor' - r(min)) / (r(max) - r(min))
			local nodex "`xcor'"
			local nodey "`ycor'"
		}
		else {
			//qui sum `nodex'
			/*if (r(min) < 0.25 | r(max) >= 1.5) {
				di "{err}Node coordinates outside of valid range; {it:layout(mds)} selected instead."
				local layout = "mds"		
			}
			else {
				qui sum `nodey'
				if (r(min) < 0 | r(max) >= 1) {
					di "{err}Node coordinates outside of valid range; {it:layout(mds)} selected instead."
					local layout = "mds"
				}
			}*/
		}
	}*/
	
	
	local layout_gridcols "`columns'"
	local components = "`layout_components'"
	
	if ("`layout'"!="nodexy"){
		di "{text:Calculating node coordinates...}"
	}
	// BUGFIX: every layout below crashed outright on a single-node
	// network with a different raw error (mds: "dimension exceeds
	// #rows of dissimilarity matrix", r(498); circle/grid: a Mata
	// conformability error; mdsclassical: "_outdegree not found",
	// r(111)) - each layout algorithm needs at least 2 nodes to have
	// anything meaningful to compute (a distance matrix, a circle
	// arrangement, etc.), but none of them special-cased the trivial
	// n=1 case, where the only sensible answer is simply "the one node
	// goes somewhere". Placed at the center of this file's own
	// established [0,~1.5] x [0,1] plotting coordinate range (see the
	// nodexy rescale logic above) and every layout-specific computation
	// below skipped entirely for this case, rather than trying to make
	// each of the 7 different layout algorithms individually tolerate
	// a degenerate 1-node input.
	if (`nodes' == 1) {
		mata: __nwplot_Coord = J(1,2,0.5)
	}
	if ("`layout'"=="_layoutfunction" & `nodes' > 1) {
		gettoken _layoutfcn _layoutfcnopt: _layoutfunction, parse(",")
		mata: __nwplot_Coord = `_layoutfcn'(__nwplot_M`_layoutfcnopt')
	}
	if ("`layout'"== "mds" & `nodes' > 1){
		// the layout runs mdsmat: the user's estimation results are set aside (and come back after an error too)
		tempname __nwp_est
		_estimates hold `__nwp_est', nullok restore
		mata: __nwplot_Coord = netplotmds(__nwplot_M, `iterations')
		_estimates unhold `__nwp_est'
	}

	// Layouts that use the tie values (kk and frucht on a valued, one-mode network; `binary' switches it off):
	// _nwwlayout.ado.  When it cannot use the values (signed network, all ties equal) the unweighted code below runs.
	local __nwp_wlayout 0
	if ("`layout'"=="frucht" | "`layout'"=="kk") & `nodes' > 1 & "`valued'" == "true" & "`binary'" == "" & "`is2mode'" != "true" {
		local __nwp_witer = `iterations'
		if "`layout'" == "kk" & `iterations' == 1000 {
			local __nwp_witer = min(1000, max(10, floor(28000000 / (`nodes'^2))))
		}
		_nwwlayout, pmat(__nwplot_plotmat) method(`layout') iterations(`__nwp_witer') out(__nwplot_Coord)
		local __nwp_wlayout = r(weighted)
	}

	if ("`layout'"=="frucht" & `nodes' > 1 & !`__nwp_wlayout'){
		mata: __nwplot_Coord = fruchtrein(__nwplot_M, `iterations')
	}

	if ("`layout'"=="kk" & `nodes' > 1 & !`__nwp_wlayout'){
		// `kk' is now the default layout (previously mds/mdsclassical,
		// chosen by node count) - but its own cost is quadratic in
		// nodes AND linear in iterations() (confirmed by direct timing:
		// 1.1s at 50 nodes, 11.8s at 200, 72s at 500, all at the plain
		// 1000-iteration default - already too slow by the time a
		// network reaches a few hundred nodes to keep as a silent
		// default). When the caller has not overridden iterations()
		// (still sitting at its own unmodified 1000 default), scale it
		// down as node count grows so a default `nwplot` call stays
		// around ~8 seconds regardless of network size, rather than
		// silently taking minutes on a large network - full quality
		// (1000 iterations) is kept for networks up to a few hundred
		// nodes, where it was already fast. An explicit
		// `iterations()' from the caller always overrides this.
		local kk_iter = `iterations'
		if `iterations' == 1000 {
			local kk_iter = min(1000, max(10, floor(28000000 / (`nodes'^2))))
		}
		mata: __nwplot_Coord = kklayout(__nwplot_M, `kk_iter')
	}

	if ("`layout'"=="stress" & `nodes' > 1){
		// stress majorization as in graphlayouts::layout_with_stress (see stresslayout() below); ignores the tie values
		mata: st_local("__nwp_native", strofreal(nwg_comb_version() >= 16 & st_global("NW_NOFASTKERNELS") == ""))
		if `nodes' > 2500 & !`__nwp_native' di "{txt}{p 0 0 2}Note: layout(stress) of `nodes' nodes needs a few minutes and about " %3.1f `nodes'^2 * 8 * 5 / 1e9 " GB of memory (the work grows with the square of the number of nodes); layout(kk) or a sample of the nodes is faster.{p_end}"
		mata: __nwplot_Coord = stresslayout(__nwplot_M, `iterations', `layout_tol', ("`layout_packing'" == "square"))
	}

	if (inlist("`layout'", "arc", "chord", "hive") & `nodes' > 1){
		// position along the line / circle / axis: the order of the nodes, or the order of the variable in sort()
		tempvar __nwp_skey __nwp_akey
		if "`layout_sort'" != "" {
			qui egen `__nwp_skey' = group(`layout_sort') if _n <= `nodes'
			mata: __nwplot_skey = st_data((1,`nodes'), "`__nwp_skey'")
		}
		else mata: __nwplot_skey = J(`nodes', 1, 1)
		if "`layout'" == "arc" {
			// the raw direction-keeping matrix: an arc of a directed tie runs above the line when it points to the right
			mata: __nwplot_Mdir3 = __nwplot_plotmat
			mata: _editmissing(__nwplot_Mdir3, 0)
			// room below the line for the upright labels (share of the height): 0.17, more for long labels
			local __nwp_lroom = 0
			if "`label'" != "" {
				local __nwp_lroom = 0.17
				capture confirm string variable `label'
				if !_rc & !regexm(`"`labelopt'"', "mlaba") {
					tempvar __nwp_ll
					qui gen long `__nwp_ll' = ustrlen(`label') in 1/`nodes'
					qui summarize `__nwp_ll', meanonly
					local __nwp_lroom = max(0.17, min(0.6, 0.02 + 0.03 * r(max)))
				}
			}
			mata: __nwplot_Coord = arclayout(__nwplot_Mdir3, __nwplot_skey, ("`directed'" == "true"), `__nwp_lroom')
			mata: mata drop __nwplot_Mdir3
		}
		if "`layout'" == "chord" {
			mata: __nwplot_Coord = chordlayout(__nwplot_skey)
		}
		if "`layout'" == "hive" {
			qui egen `__nwp_akey' = group(`layout_axes') if _n <= `nodes', label
			qui count if missing(`__nwp_akey') & _n <= `nodes'
			if r(N) > 0 {
				di "{err}{p 0 0 2}layout(hive, axes({bf:`layout_axes'})): the variable has missing values; every node needs an axis.{p_end}"
				exit 416
			}
			mata: __nwplot_Coord = hivelayout(st_data((1,`nodes'), "`__nwp_akey'"), __nwplot_skey)
			// names of the axes (value label or value), kept for the axis captions
			local __nwp_anames ""
			qui levelsof `__nwp_akey' if _n <= `nodes', local(__nwp_alev)
			foreach __nwp_l of local __nwp_alev {
				local __nwp_al : label (`__nwp_akey') `__nwp_l'
				local __nwp_anames `"`__nwp_anames' `"`__nwp_al'"'"'
			}
		}
		mata: mata drop __nwplot_skey
	}

	if ("`layout'"=="hierarchy" & `nodes' > 1){
		// unlike every other layout() branch here, this one needs the
		// RAW, direction-preserving adjacency - `M' just above (line
		// ~1101) is `(plotmat + plotmat''):/(plotmat + plotmat'')', a
		// deliberately symmetrized 0/1 matrix every other layout uses
		// (frucht/mds/kk are all direction-agnostic by design), which
		// would silently discard the very edge-direction information
		// this layering algorithm depends on - confirmed directly via a
		// hand-built 5-node DAG that came out with sources and sinks in
		// the wrong order before this fix. `plotmat' itself (from
		// nwtomata just above) only has a missing diagonal, never
		// missing off-diagonal cells (confirmed directly) - cleared to
		// 0 here rather than left missing, since a Mata `!=0' comparison
		// on a missing value would otherwise evaluate as true.
		mata: __nwplot_Mdir = __nwplot_plotmat
		mata: _editmissing(__nwplot_Mdir, 0)
		mata: __nwplot_Coord = sugiyamalayout(__nwplot_Mdir, `iterations')
		mata: mata drop __nwplot_Mdir
	}

	if ("`layout'"=="bipartite" & `nodes' > 1){
		if "`is2mode'" != "true" {
			di "{err}{p 0 0 2}Option {bf:layout(bipartite)} requires a two-mode network; network `netname' is not two-mode.{p_end}"
			exit 198
		}
		mata: __nwplot_Mdir2 = __nwplot_plotmat
		mata: _editmissing(__nwplot_Mdir2, 0)
		mata: __nwplot_modevec = `netobj'->get_modes()
		mata: __nwplot_Coord = bipartitelayout(__nwplot_Mdir2, __nwplot_modevec, `=("`layout_bipartite_vertical'"!="")')
		mata: mata drop __nwplot_Mdir2 __nwplot_modevec
	}

    qui if ("`layout'"=="mdsclassical" & `nodes' > 1 ){
		// Coordinates matrix to be populated
		mata: __nwplot_Coord = J(`nodes', 2, 0)
		mata: __nwplot_Coord[.,1] = J(`nodes', 1, 1.5) 
		// Deal with isolates
		//
		// was "nwgen `_isolates' = isolates(`netname')" - "isolates(" is
		// listed in nwgenerate.ado's own recognized-keyword vocabulary
		// (so it parses without error) but has no actual dispatch branch
		// implementing it (nwgenerate.ado only implements the
		// NETWORK-producing shortcuts - large/duplicate/dyadprob/.../
		// transpose; "isolates(" is one of a separate, larger family of
		// VARIABLE-producing shortcuts - degree/outdegree/indegree/
		// isolates/components/lgc/clustering/closeness/farness/nearness/
		// between/evcent/context/addnodes/collapse/subset - that are all
		// recognized but silently no-op instead of erroring). This meant
		// the tempvar was never actually created, and the very next
		// line ("count if `_isolates' == 1") crashed with a "not found"
		// - meaning mdsclassical, the DEFAULT layout for any network
		// with more than 50 nodes, was completely broken for every
		// caller, not a rare edge case - confirmed via a minimal
		// "nwrandom 60, prob(.15)" + "nwplot" repro, traced to this
		// exact line via "set trace on". The general nwgen/nwgenerate
		// variable-shortcut gap is a separate, much larger pre-existing
		// issue (see docs/CERTIFICATION.md's Pending table) - out of
		// scope to fix generally here; this fix routes nwplot's own
		// internal isolates lookup through nwdegree's plain default
		// degree computation instead (its own "isolates" option turned
		// out to have a second, independent, genuine bug - confirmed
		// via "set trace on": with "isolates" given and no explicit
		// generate(), nwdegree.ado reserves only ONE output-variable
		// name ("_isolates"), but its directed-network branch
		// unconditionally needs TWO (outdegree and indegree storage) -
		// crashing with an empty target variable name on any directed
		// network, which "nwrandom" defaults to. Recorded as its own,
		// separate, not-yet-fixed bug in docs/CERTIFICATION.md's
		// Pending table rather than patched here, to keep this fix
		// narrowly scoped to nwplot.ado. nwdegree's plain default
		// behaviour - not the buggy "isolates" option - is exactly the
		// same well-tested, heavily-used code path every other caller
		// of nwdegree already relies on, so the isolate indicator is
		// simply derived from it directly afterward.
		// BUGFIX: a single compound "capture drop A B C D" is NOT
		// equivalent to dropping each variable independently - Stata's
		// drop command is all-or-nothing over its whole varlist, so if
		// even ONE named variable does not exist, the ENTIRE command
		// fails and drops NOTHING, not even the others that do exist
		// (confirmed via a direct, minimal probe: "capture drop a b c d"
		// with only a/b existing left both a and b undropped). Exactly
		// one of _degree (undirected) or _outdegree/_indegree (directed)
		// is ever actually created by nwdegree below - the other name(s)
		// never exist - so this compound drop always silently failed via
		// `capture', on every single call, for every network, leaving
		// _isolates and whichever of _degree/_outdegree/_indegree WAS
		// created stranded in the dataset after nwplot returned. That
		// stranded leftover then collided with nwdegree's own "variable
		// already exists" guard on the very next call that tried to
		// generate the same default variable name - nwplot's own next
		// invocation (this exact line, on ANY network), a later user
		// nwdegree call, or nwplot's internal isolates recomputation for
		// a second network, all indistinguishably, since these are
		// ordinary Stata dataset variables shared across the whole
		// session, not scoped to any one network. This is the actual
		// root cause of the "nwplot/nwdegree fail with a bare r(99)
		// after creating a second network" report - reproduces
		// identically on a single network (no second network needed),
		// confirmed via a direct repro before this fix. Splitting into
		// one drop per variable makes each one independent: a missing
		// variable is silently skipped (via `capture'), not treated as
		// a reason to abandon dropping the others.
		// nwdegree's own generate() is now a required option (suite-wide
		// generate()-required style decision, 2026-09-05 - single-purpose
		// commands must be told a name explicitly, matching Stata's own
		// egen/predict convention, rather than silently falling back to
		// a default-named variable that risked exactly the kind of
		// leftover-variable collision this whole block used to fight).
		// Using real tempvars here (rather than the old fixed default
		// names _degree/_outdegree/_indegree) also makes the whole
		// "capture drop" dance above and below unnecessary - a tempvar
		// is already scoped to this program's own execution and never
		// collides with anything in the caller's real dataset.
		capture drop _isolates
		_nwsyntax `netname', max(1)
		if "`directed'" == "true" {
			tempvar nwplotdeg1 nwplotdeg2
			qui nwdegree `netname', silent binary generate(`nwplotdeg1' `nwplotdeg2')
			qui gen _isolates = (`nwplotdeg1' == 0) & (`nwplotdeg2' == 0)
		}
		else {
			tempvar nwplotdeg1
			qui nwdegree `netname', silent binary generate(`nwplotdeg1')
			qui gen _isolates = (`nwplotdeg1' == 0)
		}
		qui count if _isolates == 1
		local isol = `r(N)'
		capture drop _isolates
		local nonisol = `nodes' - `isol'
		
		// Get number of components
		//
		// was "nwgenerate `_component' = components(`netname')" /
		// "nwgen `_component' = lgc(`netname')" - "components(" and
		// "lgc(" are two more instances of the exact same broken-
		// shortcut family as "isolates(" just above (recognized by
		// nwgenerate.ado's own keyword vocabulary, but with no actual
		// dispatch branch implementing either one) - both calls
		// silently left `_component' never created, which crashed the
		// very next real statement ("tab `_component', ...") with
		// "nothing found where name expected" / a Mata "invalid Stata
		// variable name" error. Routed through nwcomponents instead -
		// already well-tested (this session's own certification
		// history), and it directly provides both the per-node
		// component-id variable AND r(components) in one call, exactly
		// what this code already expected to have. Note "local compnum"/
		// "local compnum_nonisol" just below are otherwise-unused dead
		// locals (confirmed via a direct grep across the whole file -
		// nothing downstream ever references either one; the real
		// downstream driver is "comp_nonisol", computed independently a
		// few lines below from __nwp_comp_freqid) - left in place rather than
		// removed, since deleting unrelated dead code is out of scope
		// for this fix.
		tempvar _component
		qui nwcomponents `netname', weak generate(`_component')
		if "`lgc'" != "" {
			qui nwcomponents `netname', lgc weak generate(`_component') replace
			replace `_component' = 1 - `_component'
			local components = 1
		}

		local compnum = r(components)
		local compnum_nonisol = `compnum' - `isol'
		qui tab `_component', matrow(__nwp_comp_id) matcell(__nwp_comp_freq)

		mata: __nwplot_comp_id = st_matrix("__nwp_comp_id")
		mata: __nwplot_comp_freq = st_matrix("__nwp_comp_freq")
		mata: __nwplot_comp_freqid = J(rows(__nwplot_comp_id), 2,0)
		mata: __nwplot_comp_freqid[.,1] = __nwplot_comp_freq
		mata: __nwplot_comp_freqid[.,2] = __nwplot_comp_id
		// ties in size: ascending id (a sort on the size alone orders equal sizes by the state of the random-number generator)
		mata: __nwplot_comp_freqid = sort(__nwplot_comp_freqid, (-1, 2))
		mata: __nwplot_comp_nonisol = sum((__nwplot_comp_freqid[.,1] :> 1))
		mata: st_numscalar("r(comp_nonisol)", __nwplot_comp_nonisol)
		local comp_nonisol = `r(comp_nonisol)'
		mata: st_matrix("__nwp_comp_freqid", __nwplot_comp_freqid)

		// Find overall layout
		// Default = number of (non-isolates) components (undirected)
		if "`components'" == "" {
			local components = `comp_nonisol'
		}
		// Limit number of distinct boxes in graph
		if `components' > `comp_nonisol' {
			local components = `comp_nonisol'
		}
		if `components' > 5 {
			di "{txt}only the {bf:5} largest components are displayed"
			local components = 5
		}
		
		nwtomata `netname', mat(__nwplot_compfull)

		// Go through all (non-isolates) components (that should be plotted in boxes) from large to small
		qui forvalues i = 1/`components' {
			// Original id's of the nodes in component i, taken from the component vector
			// (not from a copy of the network and a row-number variable in the data set: when the data
			// set has more or fewer rows than the network has nodes, the rows no longer matched the
			// nodes and the assignment below failed with r(3301))
			mata: __nwplot_original_id = selectindex(st_data((1::`nodes'), "`_component'") :== __nwplot_comp_freqid[`i', 2])
			mata: __nwplot_compmat = __nwplot_compfull[__nwplot_original_id, __nwplot_original_id]

			// Calculate mds coordinates of network i
			mata: __nwplot_compM = (__nwplot_compmat :+ __nwplot_compmat') :/ (__nwplot_compmat :+ __nwplot_compmat')
			mata: _editmissing(__nwplot_compM,0)
			mata: __nwplot_Coord_comp = mmdslayout(__nwplot_compM)
			//noi mata: Coord_comp = correctCoordClash(Coord_comp, compM, (.05 * `nodeclashchange'), `nodeproximity') 
			// Adjust coordinates for position in layout
			// Deal with largest component
			if `i' == 1  & `components' != 1 {
				mata: __nwplot_Coord_comp[.,1] = __nwplot_Coord_comp[.,1] :* 0.9
				if `components' == 1 {
					mata: __nwplot_Coord_comp[.,1] = __nwplot_Coord_comp[.,1] :+ 0.125
				}
			}
			if `i' == 1  & `components' == 1 {
				mata: __nwplot_Coord_comp[.,1] = __nwplot_Coord_comp[.,1] :+ 0.125
			}
			
			// Deal with second largest component
			if `i' == 2 {
				mata: __nwplot_Coord_comp[.,1] = (__nwplot_Coord_comp[.,1] :*0.45):+ 1.1
				mata: __nwplot_Coord_comp[.,2] = (__nwplot_Coord_comp[.,2] :*0.45):+ .5
			}	
			
			// Assign adjusted coordinates to original network
			mata: __nwplot_Coord[__nwplot_original_id,.] = __nwplot_Coord_comp
			mata: mata drop __nwplot_original_id
		}

		// REAL BUG FOUND AND FIXED: every node's own coordinate starts
		// at the SAME uniform default, `(1.5, 0)' (set near the top of
		// this block), and only nodes belonging to one of the
		// `components' DISPLAYED components (the loop just above) ever
		// get that default overwritten. Any component that did not
		// make the "top `components'" cut - true singleton isolates,
		// but also any small multi-node component once there are more
		// than 5 non-trivial components total, since display is capped
		// at 5 - is silently left at the identical default and renders
		// as one overlapping blob at a single point, not spread apart
		// the way netplotmds()/kklayout() already correctly spread
		// their own isolates. Confirmed directly on `nwwebuse glasgow'
		// + `nwplot glasgow1' (50 nodes, the mdsclassical default
		// layout threshold, 8 real components but only 5 displayed):
		// all 11 nodes belonging to the 3 undisplayed components came
		// back at the exact same coordinate. Fixed by spreading every
		// left-out node's own y along that same x=1.5 column, matching
		// the k/num_isol convention netplotmds()/kklayout() already use
		// for their own isolates.
		// no component is displayed when there is no tie (1::0 would count down, not be empty)
		if `components' > 0 mata: __mdsc_dispcomp = __nwplot_comp_freqid[(1::`components'), 2]
		else mata: __mdsc_dispcomp = J(0, 1, .)
		mata: __mdsc_allcomp = st_data((1::`nodes'), "`_component'")
		mata: __mdsc_isdisp = J(rows(__mdsc_allcomp), 1, 0)
		mata: for (__mdsc_k=1; __mdsc_k<=rows(__mdsc_dispcomp); __mdsc_k++) __mdsc_isdisp = __mdsc_isdisp :| (__mdsc_allcomp :== __mdsc_dispcomp[__mdsc_k])
		mata: __mdsc_leftidx = selectindex(__mdsc_isdisp :== 0)
		mata: st_numscalar("r(mdsc_nleft)", rows(__mdsc_leftidx))
		if `r(mdsc_nleft)' > 0 {
			mata: __nwplot_Coord[__mdsc_leftidx, 2] = (1::rows(__mdsc_leftidx)) :/ rows(__mdsc_leftidx)
		}
		mata: mata drop __mdsc_dispcomp __mdsc_allcomp __mdsc_isdisp __mdsc_leftidx __mdsc_k

		mata: mata drop __nwplot_compfull
	}
	capture replace `label' = `_orig_label'
	
	if ("`layout'"=="circle" & `nodes' > 1){
		mata: __nwplot_Coord = circlelayout(rows(__nwplot_M))
	}
	// center(): the node in the middle of layout(star), by name or by number; default the node with most neighbours
	if "`center'" != "" & "`layout'" != "star" {
		di "{err}{p 0 0 2}layout(, center()) is only for layout(star).{p_end}"
		exit 198
	}
	if (inlist("`layout'", "star", "shell", "spiral", "random", "spectral") & `nodes' > 1){
		local __nwp_center = 0
		if "`center'" != "" {
			capture confirm integer number `center'
			if !_rc local __nwp_center = `center'
			else mata: st_local("__nwp_center", strofreal(nwp_findnode(st_sdata((1, `nodes'), "_nwnode"), st_local("center"))))
			if `__nwp_center' < 1 | `__nwp_center' > `nodes' {
				di "{err}{p 0 0 2}layout(star, center()): there is no node {bf:`center'}.{p_end}"
				exit 198
			}
		}
		mata: __nwplot_order = (1::`nodes')
		if "`layout_sort'" != "" mata: __nwplot_order = order((st_data((1, `nodes'), "`layout_sort'"), (1::`nodes')), (1, 2))
		if "`layout'" == "spectral" & `nodes' > 2000 {
			di "{err}{p 0 0 2}layout(spectral) is limited to 2,000 nodes.{p_end}"
			exit 198
		}
		mata: __nwplot_Coord = nwp_morelayouts("`layout'", __nwplot_M, `__nwp_center', __nwplot_order)
		capture mata: mata drop __nwplot_order
	}
	if ("`layout'"=="grid" & `nodes' > 1){
		if "`layout_gridcols'" == "" {
			local layout_gridcols = ceil(sqrt(`nodes'))
		}
		mata: __nwplot_Coord = gridlayout(rows(__nwplot_M), `layout_gridcols')
	}
	if ("`layout'"=="nodexy" & `nodes' > 1){
		// BUGFIX: layout(nodexy) without also specifying nodexy(xvar
		// yvar) used to crash with a raw Mata st_data() "varlist
		// required" error (r3598) - `nodex'/`nodey' are only ever
		// populated inside the nodexy() option's own parsing block
		// above, which layout(nodexy) alone does not trigger.
		if "`nodex'" == "" | "`nodey'" == "" {
			di "{err}Option {bf:nodexy(xvar yvar)} is required with {bf:layout(nodexy)}."
			exit 198
		}
		mata: __nwplot_Coord = J(rows(__nwplot_M),2,0)
		mata: __nwplot_Coord[.,1] = st_data((1,rows(__nwplot_M)),"`nodex'")
		mata: __nwplot_Coord[.,2] = st_data((1,rows(__nwplot_M)),"`nodey'")
		mata: st_local("__nwp_nxy", strofreal(sum(rowmissing(__nwplot_Coord) :> 0)))
		if `__nwp_nxy' > 0 di "{txt}(note: `__nwp_nxy' of `nodes' nodes have a missing coordinate in {bf:nodexy()}; they and their ties are not drawn)"
	}
	
	
	// Obtain tie coordinates
	if `__nwp_nlayers' > 0 | "`__nwp_loops'" != "" mata: __nwplot_Coord0 = __nwplot_Coord
	// borders: ties and arrowheads end at the outer edge of the ring
	local __nwp_gapsize "__nwplot_nsize"
	if `__nwp_nb' > 0 {
		mata: __nwplot_nsizeB = __nwplot_nsize :+ __nwplot_bw :/ `nodefactor'
		local __nwp_gapsize "__nwplot_nsizeB"
	}
	mata: __nwplot_TC = getTieCoordinates(__nwplot_Coord,`__nwp_gapsize',NumElist(__nwplot_plotmat), __nwplot_edgecolormat, __nwplot_edgesizemat, `nodefactor', `=cond(`__nwp_nlayers' > 0, `__nwp_da0', `doarrows')', `arrowgap')
	// layers(): the ties of the other networks, on the same node coordinates (getTieCoordinates() rescales its Coord argument)
	forvalues __nwp_k = 1/`__nwp_nlayers' {
		// the width of a tie follows its own value when the first network's widths follow the tie values; otherwise the plain width
		if `__nwp_autoes' mata: __nwplot_Le = editmissing(__nwplot_layer`__nwp_k', 1)
		else mata: __nwplot_Le = J(`nodes', `nodes', 1)
		mata: __nwplot_Lc = __nwplot_Coord0
		mata: __nwplot_TC = __nwplot_TC \ getTieCoordinates(__nwplot_Lc, `__nwp_gapsize', NumElist(__nwplot_layer`__nwp_k'), J(`nodes', `nodes', `__nwp_k' + 1), __nwplot_Le, `nodefactor', ("`__nwp_ldir_`__nwp_k''" == "true"), `arrowgap')
	}
	if `__nwp_nlayers' > 0 capture mata: mata drop __nwplot_Lc __nwplot_Le __nwplot_layer*
	if `__nwp_bundle' {
		di "{txt}Bundling edges..."
		mata: __nwplot_TC = nwp_bundle_tc(__nwplot_TC, __nwplot_Coord, NumElist(__nwplot_plotmat), ("`directed'" != "true"), (`__nwp_bpar'), `__nwp_bscale')
		if `"`__nwp_bsave'"' != "" {
			// the bundled ties, one row per point: tie, from node, to node, point number, x, y (node coordinates of the layout)
			tempname __nwp_bfr
			version 16: frame create `__nwp_bfr'
			version 16: frame `__nwp_bfr' {
				mata: st_addobs(rows(__nwplot_BP))
				mata: st_addvar("double", ("tie", "from", "to", "point", "x", "y"))
				if _N > 0 mata: st_store(., ., __nwplot_BP)
				qui save `"`__nwp_bsave'"', replace
			}
			version 16: frame drop `__nwp_bfr'
		}
	}
	mata: st_numscalar("r(TC)", rows(__nwplot_TC))
	local minObs = max(`r(TC)', `nodes')
	local _nwedit_ties = `r(TC)'

	// edgeimport() companion to importcoords() (see nwplot_template.html) -
	// the edge-edit CSV is validated/captured here, once the tie count is
	// finally known (edges have no group/row concept before getTieCoordinates
	// runs, unlike nodes) and before the plotting dataset below stores the
	// real per-tie edgecolor values.
	if "`edgeimport'" != "" {
		preserve
		import delimited "`edgeimport'", clear varnames(1) case(preserve)
		// The page lists an undirected tie once (it has no direction), the
		// plot's tie list holds both (i,j) and (j,i): accept either count.
		local _nwedit_expect = `_nwedit_ties'
		if "`directed'" != "true" {
			mata: st_local("_nwedit_expect", strofreal(sum(NumElist(__nwplot_plotmat)[.,1] :<= NumElist(__nwplot_plotmat)[.,2])))
		}
		if _N != `_nwedit_ties' & _N != `_nwedit_expect' {
			di "{err}{p 0 0 2}edgeimport() file `edgeimport' has `=_N' rows but network `netname' has `_nwedit_expect' ties (`_nwedit_ties' when counting both directions of undirected ties); re-export from the interactive view, or check if/in - edgeimport() must be run against a network of the same size as the interactive export it came from.{p_end}"
			exit 6056
		}
		local _nwedit_edgehalf = (_N != `_nwedit_ties')
		capture assert edge_row == _n
		if _rc {
			di "{err}{p 0 0 2}edgeimport() file `edgeimport' is not in row order (edge_row must read 1, 2, 3, ... in order) - re-export from the interactive view rather than hand-editing the file.{p_end}"
			exit 6056
		}
		mata: _nwedit_edgecolor = st_sdata(., "color")
		mata: _nwedit_edgestyle = st_sdata(., "style")
		if `_nwedit_edgehalf' {
			mata: _nwedit_edgecolor = _nwedit_expandundirected(_nwedit_edgecolor, NumElist(__nwplot_plotmat))
			mata: _nwedit_edgestyle = _nwedit_expandundirected(_nwedit_edgestyle, NumElist(__nwplot_plotmat))
		}
		restore
	}

	// Prepare temporary Stata dataset for plotting
	preserve
	qui drop _all
	qui set obs `minObs'
	qui gen nx = .
	qui gen ny = .
	qui gen nsize = .
	
	qui gen ncolor = .
	qui gen nsymbol = .
	qui mata: st_addvar("str20", "nlabel")
	if "`labposvar'" != "" qui gen nlabpos = .
	qui gen sx = .
	qui gen sy = .
	qui gen ex = .
	qui gen ey = .
	qui gen value = .
	qui gen recip = .
	qui gen edgecolor = .
	qui gen edgesize = .
	
	mata: st_numscalar("r(ties)", rows(__nwplot_TC))
	// arcstyle(bundle): the marker of the last segment of each tie (created also when there are no ties)
	if `__nwp_bundle' qui gen double __nwp_blast = .
	if `r(ties)' > 0 {
		mata: st_store((1::rows(__nwplot_TC)),("sx","sy","ex","ey","value","recip","edgecolor", "edgesize"),__nwplot_TC[.,1..8])
		if `__nwp_bundle' {
			mata: st_store((1::rows(__nwplot_TC)), "__nwp_blast", __nwplot_TC[.,9])
		}
		if "`edgeimport'" != "" {
			mata: _nwedit_edgecolorvec = st_data((1::rows(__nwplot_TC)), "edgecolor")
			_nwedit_buildgroupmap, groupvec(_nwedit_edgecolorvec) valuevec(_nwedit_edgecolor) prefix(_nwedit_edgecolormap)
			_nwedit_buildgroupmap, groupvec(_nwedit_edgecolorvec) valuevec(_nwedit_edgestyle) prefix(_nwedit_edgestylemap)
		}
	}
	
	qui gen straight =  1 - recip
	qui replace straight = 0 if "`arcstyle'" == "curved"
	qui replace straight = 1 if "`arcstyle'" == "straight"
	// layers(): the ties of the first network keep their way of drawing (an undirected network straight), the ties of
	// every other layer are curved, each layer by an amount of its own (bend = a flat curve for a large value)
	qui gen double __nwp_bend = `arcbend'
	if `__nwp_nlayers' > 0 {
		if "`arcstyle'" == "automatic" {
			if "`directed'" != "true" qui replace straight = 1 if edgecolor == 1
			qui replace straight = 0 if edgecolor > 1 & edgecolor < .
		}
		// the height of the arc of layer k + 1 (in units of the tie length): 1.5 * k times the height of the default arc
		local __nwp_h0 = sqrt(`arcbend'^2 + 0.25) - `arcbend'
		forvalues __nwp_k = 1/`__nwp_nlayers' {
			local __nwp_h = `__nwp_h0' * 1.5 * `__nwp_k'
			qui replace __nwp_bend = (0.25 - `__nwp_h'^2) / (2 * `__nwp_h') if edgecolor == `__nwp_k' + 1
		}
	}
	qui gen arrow = straight
	if `__nwp_bundle' qui replace arrow = __nwp_blast
	// sign colours with a dashed line: an undirected tie is in the list twice ((i,j) and (j,i)); two dashed lines with
	// opposite phases look solid, so every undirected tie is drawn once
	qui gen byte __nwp_drawonce = 1
	if `__nwp_autosign' & "`directed'" != "true" & !`__nwp_bundle' qui replace __nwp_drawonce = (sx < ex) | (sx == ex & sy <= ey)
	// large networks (more than 4,000 tie rows): every tie is drawn once. The first layer left out the segments that the
	// second layer draws again (the last segment of each tie, with its arrowhead), and a straight undirected tie is in the
	// list twice, once from each end; the picture is the same, but the renderer of Stata takes time per segment
	local __nwp_l1if ""
	qui count if edgesize < .
	if r(N) > 4000 & !`__nwp_bundle' & "`__nwp_geom'" == "" & "`nofast'" == "" {
		local __nwp_l1if " & arrow == 0"
		if "`directed'" != "true" & "`arcstyle'" == "straight" & `__nwp_nlayers' == 0 qui replace __nwp_drawonce = (sx < ex) | (sx == ex & sy <= ey)
	}
	// layers(): a tie of an undirected layer is drawn once (the two directions would be two mirrored curves)
	if "`directed'" != "true" & `__nwp_nlayers' > 0 qui replace __nwp_drawonce = (sx < ex) | (sx == ex & sy <= ey) if edgecolor == 1
	forvalues __nwp_k = 1/`__nwp_nlayers' {
		if "`__nwp_ldir_`__nwp_k''" != "true" qui replace __nwp_drawonce = (sx < ex) | (sx == ex & sy <= ey) if edgecolor == `__nwp_k' + 1
	}
	// edgeopacity(): the second layer draws the last segment of each tie, so the first leaves it out, and an
	// undirected tie, which is in the list from both ends, is drawn once
	if "`__nwp_eop'" != "" & !`__nwp_bundle' {
		if "`__nwp_geom'" == "" local __nwp_l1if " & arrow == 0"
		if "`directed'" != "true" & `__nwp_nlayers' == 0 qui replace __nwp_drawonce = (sx < ex) | (sx == ex & sy <= ey)
	}
	
	if "`__nwp_geom'" != "" {
		// arc diagram, chord diagram, hive plot: ties as curves (a tie of an undirected network once)
		if "`directed'" != "true" qui replace __nwp_drawonce = (sx < ex) | (sx == ex & sy <= ey)
		local __nwp_cr = 1
		if "`__nwp_geom'" == "chord" local __nwp_cr = 45
		if "`__nwp_geom'" == "hive" local __nwp_cr = 90 * 0.5 / 1.1
		// arc diagram with all arcs on one side of the line: the arcs are stretched upwards (half ellipses) to fill the
		// picture, unless aspectratio() is given
		local __nwp_vs = 1
		if "`__nwp_geom'" == "arc" & !`_nwp_aspectgiven' {
			mata: st_local("__nwp_vs", strofreal(nwp_arcstretch(__nwplot_Coord)))
		}
		qui _nwplotcurves, geom(`__nwp_geom') vscale(`__nwp_vs') splines(`=max(`arcsplines', 24)') cx(72.5) cy(50) rs(`__nwp_cr') `layout_sameaxis'
	}
	else if ("`arcstyle'" != "straight" & !`__nwp_bundle'){
		di "{txt}Generating splines..."
		//save raw.dta, replace
		qui nwplotsplines, unbend(straight) arrow(arrow) x1(sx) y1(sy) x2(ex) y2(ey) bend(`=cond(`__nwp_nlayers' > 0, "__nwp_bend", "`arcbend'")') splines(`arcsplines')
	}
	
	// layers(): no arrowhead on the ties of an undirected layer (the first network's ties, when it is undirected, included)
	if `__nwp_nlayers' > 0 {
		if "`directed'" != "true" qui replace arrow = 0 if edgecolor == 1
		forvalues __nwp_k = 1/`__nwp_nlayers' {
			if "`__nwp_ldir_`__nwp_k''" != "true" qui replace arrow = 0 if edgecolor == `__nwp_k' + 1
		}
	}
	// selfloops: a loop at every node with a tie to itself, as a polygon of short segments (straight, drawn like any tie:
	// width, colour, pattern by the value; an arrowhead on the last segment of a directed loop)
	if "`__nwp_loops'" != "" {
		mata: __nwplot_LP = nwp_loops(__nwplot_plotmat, __nwplot_Coord0, `__nwp_gapsize', __nwplot_edgecolormat, __nwplot_edgesizemat, `nodefactor', `doarrows', `arrowgap', ("`edgecolor'" == "" ? 0 : 1), 24)
		mata: st_numscalar("r(nloop)", rows(__nwplot_LP))
		if r(nloop) > 0 {
			local __nwp_n0 = _N
			qui set obs `=`__nwp_n0' + r(nloop)'
			mata: st_store((`__nwp_n0' + 1 :: `__nwp_n0' + rows(__nwplot_LP)), ("sx", "sy", "ex", "ey", "value", "edgecolor", "edgesize", "arrow"), __nwplot_LP)
			qui replace recip = 0 in `=`__nwp_n0' + 1'/l
			qui replace straight = 1 in `=`__nwp_n0' + 1'/l
			qui replace __nwp_drawonce = 1 in `=`__nwp_n0' + 1'/l
		}
		capture mata: mata drop __nwplot_LP
	}
	capture mata: mata drop __nwplot_Coord0

	// all ties of a hive plot may be left out: keep one row per node
	if _N < `nodes' qui set obs `nodes'
	// hive plot: the axes, from the centre circle to the outermost node of the axis
	local _nwp_axescmd ""
	if "`layout'" == "hive" & `nodes' > 1 {
		local __nwp_k = rowsof(__nwp_hiveaxes)
		if _N < `__nwp_k' qui set obs `__nwp_k'
		qui gen double __nwp_ax1 = .
		qui gen double __nwp_ay1 = .
		qui gen double __nwp_ax2 = .
		qui gen double __nwp_ay2 = .
		forvalues __nwp_a = 1/`__nwp_k' {
			qui replace __nwp_ax1 = 72.5 + 90 * 0.5 / 1.1 * __nwp_hiveaxes[`__nwp_a', 2] * cos(__nwp_hiveaxes[`__nwp_a', 1]) in `__nwp_a'
			qui replace __nwp_ay1 = 50 + 90 * 0.5 / 1.1 * __nwp_hiveaxes[`__nwp_a', 2] * sin(__nwp_hiveaxes[`__nwp_a', 1]) in `__nwp_a'
			qui replace __nwp_ax2 = 72.5 + 90 * 0.5 / 1.1 * __nwp_hiveaxes[`__nwp_a', 3] * cos(__nwp_hiveaxes[`__nwp_a', 1]) in `__nwp_a'
			qui replace __nwp_ay2 = 50 + 90 * 0.5 / 1.1 * __nwp_hiveaxes[`__nwp_a', 3] * sin(__nwp_hiveaxes[`__nwp_a', 1]) in `__nwp_a'
		}
		local _nwp_axescmd `"(pcspike __nwp_ay1 __nwp_ax1 __nwp_ay2 __nwp_ax2 if __nwp_ax1 < ., lcolor(gs8) lwidth(medthick)) ||"'
		// the name of every axis at its outer end (value label or value of the axes variable), outside the axis
		qui gen str20 __nwp_alab = ""
		qui gen byte __nwp_alp = .
		forvalues __nwp_a = 1/`__nwp_k' {
			local __nwp_al : word `__nwp_a' of `__nwp_anames'
			qui replace __nwp_alab = `"`__nwp_al'"' in `__nwp_a'
			qui replace __nwp_alp = mod(round((_pi / 2 - __nwp_hiveaxes[`__nwp_a', 1]) / (_pi / 6)), 12) in `__nwp_a'
			qui replace __nwp_alp = 12 if __nwp_alp == 0 in `__nwp_a'
		}
		local _nwp_axescmd `"`_nwp_axescmd' (scatter __nwp_ay2 __nwp_ax2 if __nwp_ax2 < ., msymbol(i) mlabel(__nwp_alab) mlabvposition(__nwp_alp) mlabcolor(gs6) mlabsize(small)) ||"'
		// the viewport: the drawing (axes, nodes, margin for the names and labels) fills the picture; the coordinates are not touched
		mata: nwp_hiveview(st_matrix("__nwp_hiveaxes"), `=cond("`label'" != "", 1, 0)')
		local __nwp_view "`r(view)'"
	}
	mata: st_store((1::rows(__nwplot_Coord)),("nx","ny"), __nwplot_Coord[.,.])
	mata: st_store((1::rows(__nwplot_nsize)),("nsize"), __nwplot_nsize[.,.])
	mata: st_store((1::rows(__nwplot_ncolor)),("ncolor"), __nwplot_ncolor[.,.])
	mata: st_store((1::rows(__nwplot_ncolor)),("nsymbol"), __nwplot_nsymbol[.,.])
	if `__nwp_nb' > 0 {
		qui gen int __nwp_bc = .
		qui gen double __nwp_bw = .
		mata: st_store((1::rows(__nwplot_bclass)), ("__nwp_bc", "__nwp_bw"), (__nwplot_bclass, __nwplot_bw))
		capture mata: mata drop __nwplot_bclass __nwplot_bw __nwplot_nsizeB
	}
	// hive plot: thin the labels of crowded axes (layout(hive, alllabels) keeps them all)
	if "`layout'" == "hive" & "`label'" != "" & "`layout_alllabels'" == "" mata: __nwplot_nlabel = nwp_hivethin(__nwplot_Coord, __nwplot_nlabel)
	// chord diagram: the labels stand outside the circle (clock position by the angle of the node), the viewport leaves room for them
	local __nwp_cview ""
	if "`layout'" == "chord" & "`label'" != "" & !regexm(`"`labelopt'"', "mlabp") & !regexm(`"`labelopt'"', "mlabv") {
		qui gen byte nlabpos = .
		mata: st_store((1::rows(__nwplot_Coord)), "nlabpos", nwp_chordclock(__nwplot_Coord))
		local scatteropt `"`scatteropt' mlabvposition(nlabpos)"'
		qui mata: st_local("__nwp_ml", strofreal(min((20, max(ustrlen(__nwplot_nlabel))))))
		local __nwp_pad = 2.7 * `__nwp_ml' + 3
		local __nwp_cview "`=27.5 - `__nwp_pad'' `=117.5 + `__nwp_pad'' -3 103"
	}
	mata: st_sstore((1::rows(__nwplot_nlabel)),("nlabel"), __nwplot_nlabel[.,.])
	if "`labposvar'" != "" {
		mata: st_store((1::rows(__nwplot_nlabpos)),("nlabpos"), __nwplot_nlabpos[.,.])
		mata: mata drop __nwplot_nlabpos
	}
	
	local binfactor = 1/`sizebin'
	qui replace nsize = (ceil(nsize * `binfactor'))* `sizebin'
	qui tab nsize, matrow(__nwp_nsizerow)
	qui sum nsize
	local sizemin = r(min)
	local sizemax = r(max)	
	
	// Prepare plots and legend
	qui tab ncolor, matrow(__nwp_ncolorrow)
	local ncols = rowsof(__nwp_ncolorrow)
	if `ncols' == 0 { 
		local ncols = 1
	}
	
	qui tab nsymbol, matrow(__nwp_nsymbolrow)
	local symbs = rowsof(__nwp_nsymbolrow)
	
	qui tab nsize, matrow(__nwp_nsizerow)	
	local sizs = rowsof(__nwp_nsizerow)

	if "`interactive'" != "" {
		di "{text:Preparing interactive view...}"

		mata: st_local("_nwedit_pkgdir", NativeGraphInstallDir())
		local _nwedit_template = "`_nwedit_pkgdir'/nwplot_template.html"
		local _nwedit_vendorjs = "`_nwedit_pkgdir'/lib/vendor/cytoscape.min.js"
		capture confirm file "`_nwedit_template'"
		if _rc {
			di "{err}{p 0 0 2}nwplot_template.html not found at `_nwedit_template'; reinstall the package with {bf:nwinstall, all}, or omit {bf:interactive}.{p_end}"
			exit 601
		}
		capture confirm file "`_nwedit_vendorjs'"
		if _rc {
			di "{err}{p 0 0 2}Vendored cytoscape.min.js not found at `_nwedit_vendorjs'; reinstall the package with {bf:nwinstall, all}, or omit {bf:interactive}.{p_end}"
			exit 601
		}

		// Resolve concrete node colors for the browser -- _getcolorstyle's
		// own col_fill is a scheme-relative token ("scheme p1") whenever no
		// explicit colorpalette() was given, which Stata's own graph
		// renderer resolves internally at draw time but a browser cannot.
		// Every group needing resolution (not already covered by an
		// importcoords() override) is collected first and resolved in ONE
		// batched draw+export+parse pass (_nwedit_resolvecolorstylebatch)
		// rather than one throwaway graph per group - see that program's
		// own header comment for why (one-graph-per-group visibly flashed
		// Stata's real graph window repeatedly in an interactive session).
		local _nwedit_colorpending_n = 0
		local _nwedit_colorplots ""
		forvalues _nwedit_ci = 1/`ncols' {
			local _nwedit_cg = __nwp_ncolorrow[`_nwedit_ci', 1]
			if "`importcoords'" != "" & "`_nwedit_colormap_`_nwedit_cg''" != "" {
				local _nwedit_htmlcolor_`_nwedit_cg' "`_nwedit_colormap_`_nwedit_cg''"
			}
			else {
				_getcolorstyle, i(`_nwedit_cg') j(1) colorpalette(`colorpalette') symbolpalette(`symbolpalette') scheme(`scheme') mlcolor(`mlcolor_color') mlwidth(`mlwidth_color')
				local _nwedit_colorpending_n = `_nwedit_colorpending_n' + 1
				local _nwedit_colorplots `"`_nwedit_colorplots' (scatter _nwedit_y _nwedit_x if _n==`_nwedit_colorpending_n', mcolor("`r(col_fill)'") msymbol(O) msize(large))"'
				local _nwedit_colorpendinggroup`_nwedit_colorpending_n' = `_nwedit_cg'
			}
		}
		if `_nwedit_colorpending_n' > 0 {
			_nwedit_resolvecolorstylebatch, n(`_nwedit_colorpending_n') scheme(`scheme') plots(`"`_nwedit_colorplots'"')
			forvalues _nwedit_k = 1/`_nwedit_colorpending_n' {
				local _nwedit_htmlcolor_`_nwedit_colorpendinggroup`_nwedit_k'' "`_nwedit_batchrgb`_nwedit_k''"
			}
		}

		// Shape: map to the 4 shapes the interactive canvas supports. When
		// no symbolpalette() is given, _getcolorstyle's r(symbol) is an
		// UNRESOLVED scheme-relative token ("scheme p<n>") - the previous
		// version of this loop only ever matched LITERAL names (S/T/D/
		// square/...), so "scheme p<n>" never matched anything and every
		// group silently fell back to circle, even for nwcommands' own
		// s1network/s2network/s3network schemes, which genuinely DO vary
		// symbol p1=circle/p2=diamond/p3=square/p4=triangle/... (confirmed
		// directly in scheme-s1network.scheme) - the real static plot
		// (Stata's own renderer resolves "scheme p<n>" at draw time) was
		// never affected, only this browser-canvas path, which has no
		// live Stata renderer to resolve it. Fixed by reading the actual
		// .scheme file's own "symbol p<n> <name>" lines directly - the
		// same plain-text format every Stata scheme ships in, built-in or
		// not (see `help schemes intro') - so a scheme that never varies
		// symbol by group (e.g. economist, which defines no p1/p2/...
		// lines at all) still correctly falls back to its own single
		// generic "symbol p" default, exactly matching what Stata's own
		// renderer would have drawn.
		capture findfile "scheme-`scheme'.scheme"
		if _rc == 0 {
			local _nwedit_schemefile `"`r(fn)'"'
			local _nwedit_schemesymdefault "circle"
			tempname _nwedit_schfh
			file open `_nwedit_schfh' using `"`_nwedit_schemefile'"', read
			file read `_nwedit_schfh' _nwedit_schline
			while r(eof) == 0 {
				local _nwedit_schline = trim(`"`_nwedit_schline'"')
				if substr(`"`_nwedit_schline'"', 1, 7) == "symbol " {
					local _nwedit_schrest = trim(substr(`"`_nwedit_schline'"', 8, .))
					local _nwedit_schkey : word 1 of `_nwedit_schrest'
					local _nwedit_schval : word 2 of `_nwedit_schrest'
					if `"`_nwedit_schkey'"' == "p" {
						local _nwedit_schemesymdefault "`_nwedit_schval'"
					}
					else if substr(`"`_nwedit_schkey'"', 1, 1) == "p" & length(`"`_nwedit_schkey'"') > 1 & real(substr(`"`_nwedit_schkey'"', 2, .)) < . {
						local _nwedit_schemesym`=substr(`"`_nwedit_schkey'"', 2, .)' "`_nwedit_schval'"
					}
				}
				file read `_nwedit_schfh' _nwedit_schline
			}
			file close `_nwedit_schfh'
		}
		else {
			local _nwedit_schemesymdefault "circle"
		}

		forvalues _nwedit_si = 1/`symbs' {
			local _nwedit_sg = __nwp_nsymbolrow[`_nwedit_si', 1]
			if "`importcoords'" != "" & "`_nwedit_shapemap_`_nwedit_sg''" != "" {
				local _nwedit_htmlshape_`_nwedit_sg' "`_nwedit_shapemap_`_nwedit_sg''"
			}
			else {
				_getcolorstyle, i(0) j(`_nwedit_sg') colorpalette(`colorpalette') symbolpalette(`symbolpalette') scheme(`scheme') mlcolor(`mlcolor_symbol') mlwidth(`mlwidth_symbol')
				local _nwedit_symtok = r(symbol)
				if substr(`"`_nwedit_symtok'"', 1, 6) == "scheme" {
					if `"`_nwedit_schemesym`_nwedit_sg''"' != "" {
						local _nwedit_symtok "`_nwedit_schemesym`_nwedit_sg''"
					}
					else {
						local _nwedit_symtok "`_nwedit_schemesymdefault'"
					}
				}
				local _nwedit_shp "circle"
				if inlist("`_nwedit_symtok'", "S", "square", "smsquare") local _nwedit_shp "square"
				if inlist("`_nwedit_symtok'", "T", "triangle", "smtriangle") local _nwedit_shp "triangle"
				if inlist("`_nwedit_symtok'", "D", "diamond", "smdiamond") local _nwedit_shp "diamond"
				local _nwedit_htmlshape_`_nwedit_sg' "`_nwedit_shp'"
			}
		}

		// pictograms(): one name for all nodes, or one per group in the order of the legend; the groups are those of
		// the shapes when these differ between nodes, else those of the colors
		local _nwedit_pictoby ""
		if `"`pictograms'"' != "" {
			// the options were parsed again further up: bring the names into their standard form
			_nwedit_pictonames `pictograms'
			local pictograms `"`r(names)'"'
			local _nwedit_pictoby = cond(`symbs' > 1, "shape", "color")
			local _nwedit_ng = cond(`symbs' > 1, `symbs', `ncols')
			local _nwedit_np : word count `pictograms'
			if `_nwedit_np' != 1 & `_nwedit_np' != `_nwedit_ng' {
				local _nwedit_glist ""
				forvalues _nwedit_gi = 1/`_nwedit_ng' {
					if `symbs' > 1 {
						local _nwedit_g = __nwp_nsymbolrow[`_nwedit_gi', 1]
						local _nwedit_gl `"`_nwedit_symbollabel_`_nwedit_g''"'
					}
					else {
						local _nwedit_g = __nwp_ncolorrow[`_nwedit_gi', 1]
						local _nwedit_gl `"`_nwedit_colorlabel_`_nwedit_g''"'
					}
					if `"`_nwedit_gl'"' == "" local _nwedit_gl "group `_nwedit_gi'"
					local _nwedit_glist `"`_nwedit_glist'`=cond(`_nwedit_gi' > 1, "; ", "")'`_nwedit_gl'"'
				}
				di `"{err}{p 0 0 2}{bf:pictograms()} has `_nwedit_np' names, but the plot has `_nwedit_ng' `=cond(`_nwedit_ng' == 1, "group", "groups")' of nodes: `_nwedit_glist'. Give one name for all nodes, or one name for each group in this order ({bf:.} keeps the shape of a group).{p_end}"'
				exit 198
			}
			forvalues _nwedit_gi = 1/`_nwedit_ng' {
				if `symbs' > 1 local _nwedit_g = __nwp_nsymbolrow[`_nwedit_gi', 1]
				else local _nwedit_g = __nwp_ncolorrow[`_nwedit_gi', 1]
				local _nwedit_one : word `=cond(`_nwedit_np' == 1, 1, `_nwedit_gi')' of `pictograms'
				local _nwedit_picto_`_nwedit_g' = cond("`_nwedit_one'" == ".", "", "`_nwedit_one'")
			}
		}

		// Edge colors/styles -- same resolution, only if there are ties.
		// Edge line pattern always defaults to solid on initial display
		// (no nwcommands-shipped scheme varies it by group either,
		// verified the same way) unless edgeimport() overrides it.
		if `_nwedit_ties' > 0 {
			qui tab edgecolor, matrow(_nwedit_ecrowmat)
			local _nwedit_ecn = rowsof(_nwedit_ecrowmat)
			local _nwedit_ecpending_n = 0
			local _nwedit_ecplots ""
			forvalues _nwedit_eci = 1/`_nwedit_ecn' {
				local _nwedit_ecg = _nwedit_ecrowmat[`_nwedit_eci', 1]
				if "`edgeimport'" != "" & "`_nwedit_edgecolormap_`_nwedit_ecg''" != "" {
					local _nwedit_htmledgecolor_`_nwedit_ecg' "`_nwedit_edgecolormap_`_nwedit_ecg''"
				}
				else {
					_getcolorstyle, i(`_nwedit_ecg') edgecolorpalette(`edgecolorpalette') edgepatternpalette(`edgepatternpalette') scheme(`scheme')
					local _nwedit_ecpending_n = `_nwedit_ecpending_n' + 1
					local _nwedit_ecplots `"`_nwedit_ecplots' (pcspike _nwedit_y _nwedit_x1 _nwedit_y _nwedit_x2 if _n==`_nwedit_ecpending_n', lcolor("`r(edgecol)'") lwidth(thick))"'
					local _nwedit_ecpendinggroup`_nwedit_ecpending_n' = `_nwedit_ecg'
				}
				if "`edgeimport'" != "" & "`_nwedit_edgestylemap_`_nwedit_ecg''" != "" {
					local _nwedit_htmledgestyle_`_nwedit_ecg' "`_nwedit_edgestylemap_`_nwedit_ecg''"
				}
				else {
					local _nwedit_htmledgestyle_`_nwedit_ecg' "solid"
				}
			}
			if `_nwedit_ecpending_n' > 0 {
				_nwedit_resolvecolorstylebatch, n(`_nwedit_ecpending_n') scheme(`scheme') plots(`"`_nwedit_ecplots'"') mode(line)
				forvalues _nwedit_k = 1/`_nwedit_ecpending_n' {
					local _nwedit_htmledgecolor_`_nwedit_ecpendinggroup`_nwedit_k'' "`_nwedit_batchrgb`_nwedit_k''"
				}
			}
		}

		// NOT tempfile: Stata auto-erases a program-scoped tempfile the
		// moment the creating PROGRAM returns (documented behavior), which
		// here would mean the file could vanish before view browse's
		// non-blocking, asynchronously-launched browser has actually
		// finished reading it - confirmed directly (file existed at every
		// checkpoint inside this program's own execution, including right
		// before `restore', but was already gone by the time the caller's
		// next command ran). Built manually instead, in the OS temp dir,
		// so its lifetime isn't tied to this program's own scope.
		local _nwtd "`c(tmpdir)'"
		if substr("`_nwtd'", -1, 1) != "/" & substr("`_nwtd'", -1, 1) != "\" local _nwtd "`_nwtd'/"
		// unique per Stata process (runiform() is not: fresh Stata sessions start from the same state)
		local _nwedit_dummy = runiform()   // keeps the random stream (seeded layouts) as before
		tempfile _nwedit_tf
		global NW_UCNT = cond("$NW_UCNT" == "", 1, $NW_UCNT + 1)
		mata: st_local("_nwedit_id", invtokens(strofreal(ascii(pathbasename(st_local("_nwedit_tf")))), "") + st_global("NW_UCNT"))
		local _nwedit_out = "`_nwtd'" + "nwedit_" + "`_nwedit_id'" + ".html"
		// fname(): write the interactive HTML to a chosen file instead of the
		// time-stamped temp-folder file; ".html" is appended when the name
		// has no extension, a relative name is taken relative to the
		// working directory, and the file is overwritten.
		if `"`fname'"' != "" {
			local _nwedit_out `"`fname'"'
			if strpos(`"`_nwedit_out'"', ".") == 0 | strpos(substr(`"`_nwedit_out'"', -6, .), ".") == 0 {
				local _nwedit_out `"`_nwedit_out'.html"'
			}
			if substr(`"`_nwedit_out'"', 1, 1) != "/" & substr(`"`_nwedit_out'"', 2, 1) != ":" & substr(`"`_nwedit_out'"', 1, 1) != "~" {
				local _nwedit_out `"`c(pwd)'/`_nwedit_out'"'
			}
		}
		capture erase "`_nwedit_out'"
		local _nwedit_isdirected = ("`directed'" == "true")
		local _nwedit_hasedgesize = ("`edgesize'" != "")
		// The on-canvas legend should only appear when nwplot's own real
		// static plot would show one too -- i.e. keysused>0 territory
		// (nwplot.ado:1932's own legend(off) gate) -- plus a single-entry
		// legend conveys nothing, so require more than one distinct group,
		// not just "the option was passed" (colorkeys/symbolkeys/
		// edgecolorkeys are already "" whenever the corresponding option
		// was never given a real varlist, or legendoff was set - see the
		// dummy-variable/legendoff handling right after each section's own
		// _getvaluelabel loop above).
		local _nwedit_colorkeys_n : word count `colorkeys'
		local _nwedit_symbolkeys_n : word count `symbolkeys'
		local _nwedit_edgecolorkeys_n : word count `edgecolorkeys'
		local _nwedit_hasnodelegend = (`_nwedit_colorkeys_n' > 1 | `_nwedit_symbolkeys_n' > 1)
		local _nwedit_hasedgelegend = (`_nwedit_edgecolorkeys_n' > 1)

		// Node SIZE legend entries -- same discrete-legend idea as color/
		// shape/edgecolor above, but keyed positionally rather than by a
		// _getcolorstyle group id: `__nwp_nsizerow' (from `qui tab nsize' earlier
		// in this program) gives the distinct SCALED node-size values
		// actually present in the rendered data, in the exact same units
		// as the per-node nsizev the mata function below reads -- reusing
		// it directly guarantees legend swatch sizes are pixel-consistent
		// with the real rendered nodes, with no unit-conversion risk
		// (unlike `sizekeys_size', which is baked for Stata's own msize()
		// graph-legend units and isn't comparable to the interactive
		// canvas's CSS-px scale). Labels are matched by ascending position
		// against nwplot's own already-computed `sizekeys' (the same
		// values feeding the real static plot's own size legend) - correct
		// for the common size()-with-no-sizebin()-collapsing case; falls
		// back to a generic "Size N" label (matching the existing color/
		// shape fallback style) whenever the counts don't line up
		// (sizebin() collapsing multiple sizekeys into fewer bins, or
		// forcekeys() specifying a different count). Deliberately kept
		// separate from `_nwedit_hasnodelegend' above (color/shape only,
		// unaffected by size variation) rather than folded in - the two
		// legends are independent dimensions on the real static plot too,
		// and merging them would make the on-canvas legend show a spurious
		// single-entry color/shape row whenever only size varies.
		// Exactly `sizekeys' entries (2 representative points by default -
		// min/max of the size() variable - or as many as forcekeys()
		// specifies): the same small representative set the real static
		// plot's own size legend shows, NOT one entry per distinct value
		// actually rendered (see the long comment above where
		// `_nwedit_sizekeys_rawnsize' is built, next to `sizekeys_size',
		// for why an earlier version of this fix got that wrong - it used
		// `__nwp_nsizerow', which for a continuous size() variable can have a
		// dozen-plus distinct rendered sizes, one per near-unique data
		// value). `sizekeys' is already "" whenever no size legend should
		// show (sizekeys_legendoff set, or size() not given - the same
		// gate nwplot's own static-plot legend loop uses), so its word
		// count alone is the correct display gate.
		// coordinates that are not on the canvas scale (degrees, metres, ...) are rescaled by the page builder;
		// the default node size follows the node density of the rescaled layout
		mata: st_local("_nwedit_k", strofreal(_nwedit_viewmap(`nodes')[5]))
		local nodefactor_html = `nodefactor' * `_nwedit_k'
		// the page sets the label size on screen; labelopt(mlabsize()) scales it, with Stata's
		// text sizes taken relative to medsmall and *# taken as it is
		local _nwedit_labscale 1
		if regexm(`"`labelopt'"', "mlabs[a-z]*\(([^)]*)\)") {
			local _nwedit_mls = strtrim(regexs(1))
			local _nwedit_names "zero tiny vsmall small medsmall medium medlarge large vlarge huge vhuge"
			local _nwedit_scales "0.5 0.6 0.75 0.9 1 1.15 1.3 1.5 1.8 2.2 2.6"
			local _nwedit_pos : list posof "`_nwedit_mls'" in _nwedit_names
			if `_nwedit_pos' > 0 local _nwedit_labscale : word `_nwedit_pos' of `_nwedit_scales'
			else if substr("`_nwedit_mls'", 1, 1) == "*" {
				local _nwedit_num = substr("`_nwedit_mls'", 2, .)
				capture confirm number `_nwedit_num'
				if !_rc local _nwedit_labscale = `_nwedit_num'
			}
			else {
				capture confirm number `_nwedit_mls'
				if !_rc local _nwedit_labscale = `_nwedit_mls' / 2.8
			}
		}
		local _nwedit_sizelegend_n : word count `sizekeys'
		local _nwedit_hassizelegend = (`_nwedit_sizelegend_n' > 0)
		forvalues _nwedit_szi = 1/`_nwedit_sizelegend_n' {
			local _nwedit_szraw : word `_nwedit_szi' of `_nwedit_sizekeys_rawnsize'
			local _nwedit_sizelegend_px_`_nwedit_szi' = `_nwedit_szraw' * `nodefactor_html' * 2 * 7
			local _nwedit_szkeyval : word `_nwedit_szi' of `sizekeys'
			if "`_nwedit_sizevarname'" != "" {
				local _nwedit_sizelegend_label_`_nwedit_szi' "`_nwedit_sizevarname' = `_nwedit_szkeyval'"
			}
			else {
				local _nwedit_sizelegend_label_`_nwedit_szi' "Size `_nwedit_szi'"
			}
		}

		// borders: the colours of the ring classes as the browser needs them, and the legend entries
		local _nwedit_nodefactor_b = `nodefactor'
		local _nwedit_edgeopacity "`__nwp_eop'"
		local _nwedit_bl_n 0
		if `__nwp_nb' > 0 {
			// every distinct colour once: _nwedit_resolvecolorstylebatch records a colour only where it changes
			local _nwedit_bnames ""
			forvalues __nwp_b = 1/`__nwp_nb' {
				local _nwedit_bnames `"`_nwedit_bnames' "`__nwp_bcol`__nwp_b''" "'
			}
			forvalues __nwp_b = 1/`__nwp_bncol' {
				local _nwedit_bnames `"`_nwedit_bnames' "`__nwp_bcname`__nwp_b''" "'
			}
			local _nwedit_bnames `"`_nwedit_bnames' "`__nwp_bwcol'" "'
			local _nwedit_buniq : list uniq _nwedit_bnames
			local _nwedit_bn 0
			local _nwedit_bplots ""
			foreach __nwp_c of local _nwedit_buniq {
				local _nwedit_bn = `_nwedit_bn' + 1
				local _nwedit_bplots `"`_nwedit_bplots' (scatter _nwedit_y _nwedit_x if _n==`_nwedit_bn', mcolor("`__nwp_c'") msymbol(O) msize(large))"'
			}
			_nwedit_resolvecolorstylebatch, n(`_nwedit_bn') scheme(`scheme') plots(`"`_nwedit_bplots'"')
			forvalues __nwp_b = 1/`__nwp_nb' {
				local __nwp_p : list posof "`__nwp_bcol`__nwp_b''" in _nwedit_buniq
				local _nwedit_bcolor_`__nwp_b' "`_nwedit_batchrgb`__nwp_p''"
			}
			forvalues __nwp_b = 1/`__nwp_bncol' {
				local __nwp_p : list posof "`__nwp_bcname`__nwp_b''" in _nwedit_buniq
				local _nwedit_bcrgb`__nwp_b' "`_nwedit_batchrgb`__nwp_p''"
			}
			local __nwp_p : list posof "`__nwp_bwcol'" in _nwedit_buniq
			local _nwedit_bwrgb "`_nwedit_batchrgb`__nwp_p''"
			forvalues __nwp_b = 1/`__nwp_bclg' {
				local _nwedit_bl_n = `_nwedit_bl_n' + 1
				local _nwedit_bl_label_`_nwedit_bl_n' `"`__nwp_bclab`__nwp_b''"'
				local _nwedit_bl_color_`_nwedit_bl_n' "`_nwedit_bcrgb`__nwp_b''"
				local _nwedit_bl_ratio_`_nwedit_bl_n' 0.2
			}
			forvalues __nwp_b = 1/`__nwp_bwlg' {
				local _nwedit_bl_n = `_nwedit_bl_n' + 1
				local _nwedit_bl_label_`_nwedit_bl_n' `"`__nwp_bwlab`__nwp_b''"'
				local _nwedit_bl_color_`_nwedit_bl_n' "`_nwedit_bwrgb'"
				local _nwedit_bl_ratio_`_nwedit_bl_n' = `__nwp_bwkey`__nwp_b'' / 3.2 / `__nwp_bscale'
			}
		}

		if `"`_nwedit_cmd_net'"' == "" local _nwedit_cmd_net "`netname'"
		mata: _nwedit_buildinteractivehtml("`_nwedit_template'", "`_nwedit_vendorjs'", "`_nwedit_out'", `nodes', `_nwedit_ties', `doarrows', `nodefactor_html', `_nwedit_isdirected', `_nwedit_hasnodelegend', `_nwedit_hasedgelegend', `_nwedit_hassizelegend', `_nwedit_sizelegend_n')

		// movieexport(): nwmovie's own hook into this same resolved-color/
		// shape/position JSON, reusing every line of the resolution work
		// just above (batched color/shape/edgecolor lookups) instead of
		// duplicating it - nwmovie calls `nwplot <one network>, interactive
		// noopen movieexport(path)` once per network in its own sequence
		// and reads the plain JSON back, rather than nwmovie re-deriving
		// concrete hex colors/shapes from scratch. Writes the SAME json
		// string _nwedit_buildinteractivehtml() just embedded into the
		// full HTML page, as a standalone .json file - no template/
		// vendored-JS overhead, since nwmovie assembles its own page.
		if "`movieexport'" != "" {
			mata: _nwedit_writejson("`movieexport'", `nodes', `_nwedit_ties', `doarrows', `nodefactor_html', `_nwedit_isdirected', `_nwedit_hasnodelegend', `_nwedit_hasedgelegend', `_nwedit_hassizelegend', `_nwedit_sizelegend_n')
		}

		if "`movieexport'" == "" {
			di as txt "Interactive view written to {bf:`_nwedit_out'}"
		}
		if "`noopen'" == "" {
			di "{text:Opening interactive view...}"
			// Launch logic (chromeless native viewer via `winexec`, falling
			// back to `view browse`) now lives in _nwopenviewer.ado - shared
			// with nwmovie's own Cytoscape-based movie player, which needs
			// the identical launch path including the macOS winexec
			// space-in-path staging fix (see _nwopenviewer.ado's own header
			// comment for the full account). noopen (new, added alongside
			// movieexport()) lets nwmovie resolve one network's own
			// styling/positions without a viewer window popping open for
			// every single network in its own sequence.
			_nwopenviewer "`_nwedit_out'"
		}
	}

	// Prepare ghost plots for legend
	tempvar ghost1 ghost2
	local ghostcmd ""
	qui gen `ghost1' = .
	qui gen `ghost2' = .
	local sizekeys_num = 0
	local colorkeys_num = 0
	local symbolkeys_num = 0
	local colorkeys_num : word count `colorkeys'
	local symbolkeys_num : word count `symbolkeys'	
	local sizekeys_num : word count `sizekeys'
	local edgesizekeys_num : word count `edgesizekeys'
	local edgecolorkeys_num : word count `edgecolorkeys'
	local columns = max(`symbolkeys_num', `colorkeys_num', `sizekeys_num', `edgesizekeys_num', `edgecolorkeys_num', `__nwp_bclg', `__nwp_bwlg')
	

	local cols_found =  strpos("`legendopt'", "cols")
	if `cols_found' == 0 {
		local legendopt "`legendopt' cols(`columns')"
	}
	else {
		local 0 `",`legendopt'"'
		syntax [, cols(string) *]
		local columns = `cols'
	}
	
	
	// Get the ident of the legend
	local colorident = ""
	local temp = mod(`=`colorkeys_num'+1', `columns')
	if "`temp'" == "." {	
		local temp = 1 
	}
	forvalues i = `temp' / `columns' {
		if `colorkeys_num' != 0 {
			local colorident = "`colorident' - "
		}
	}
	
	local symbolident = ""
	local temp = mod(`=`symbolkeys_num'+1', `columns')
	if "`temp'" == "." {	
		local temp = 1 
	}
	forvalues i = `temp' / `columns' {
		if `symbolkeys_num' != 0 {
			local symbolident = "`symbolident' - "	
		}
	}

	local sizeident = "" 
	local temp = mod(`=`sizekeys_num'+1', `columns')
	if "`temp'" == "." {	
		local temp = 1 
	}
	forvalues i = `temp' / `columns' {
		if `sizekeys_num' != 0 {
			local sizeident = "`sizeident' - "
		}
	}
	
	local edgesizeident = "" 
	local temp = mod(`=`edgesizekeys_num'+1', `columns')
	if "`temp'" == "." {	
		local temp = 1 
	}
	forvalues i = `temp' / `columns' {
		if `edgesizekeys_num' != 0 {
			local edgesizeident = "`edgesizeident' - "
		}
	}
	
	
	// Ghost plots for node color
	if "`colorkeys_legendoff'" == "" {
		if `colorkeys_num' >= 1 {	
			local ckey = 0
			foreach i in `colorkeys' {
				_getcolorstyle, i(`i') j(0) colorpalette(`colorpalette') symbolpalette(`symbolpalette') scheme(`scheme') mlcolor(`mlcolor_color') mlwidth(`mlwidth_color')
				local tempcolstyle_fill = r(col_fill)
				local tempcolstyle_line = r(col_line)
				local tempwidth_line = r(line_width)
				if "`importcoords'" != "" & "`_nwedit_colormap_`i''" != "" {
					local tempcolstyle_fill "`_nwedit_colormap_`i''"
					local tempcolstyle_line "`_nwedit_colormap_`i''"
				}
				local ghostcmd `"`ghostcmd' || (scatter `ghost1' `ghost2' if `ghost1' !=.,  msymbol("scheme p0")  mfcolor("`tempcolstyle_fill'") mlwidth("`tempwidth_line'") mlcolor("`tempcolstyle_line'")   msize(2) `scatteropt') "'
			}
		}
	}
	else {
		local colorident ""
	}
	
	// Ghost plots for node symbol
	if "`symbolkeys_legendoff'" == "" {
		if `symbolkeys_num' >= 1 {	
			local skey = 0
			foreach j in `symbolkeys' {
				_getcolorstyle, i(0) j(`j') colorpalette(`colorpalette') symbolpalette(`symbolpalette') scheme(`scheme') mlcolor(`mlcolor_symbol') mlwidth(`mlwidth_symbol')
				local tempsymbol = r(symbol)
				local tempcolstyle_line = r(col_line)
				local tempwidth_line = r(line_width)
				if "`importcoords'" != "" & "`_nwedit_shapemap_`j''" != "" {
					local tempsymbol "`_nwedit_shapemap_`j''"
				}
				local ghostcmd `"`ghostcmd' || (scatter `ghost1' `ghost2' if `ghost1' !=.,  msymbol("`tempsymbol'") mlwidth("`tempwidth_line'") mfcolor("scheme background") mlcolor("`tempcolstyle_line'") msize(2) `scatteropt') "'
			}
		}
	}
	else {
		local symbolident ""
	}
	
	// Ghost plots of size of nodes
	if "`size'" != "" & "`sizekeys_legendoff'" == ""{
		local i = 0
		_getcolorstyle, i(0) j(1) colorpalette(`colorpalette') symbolpalette(`symbolpalette') scheme(`scheme') mlcolor(`mlcolor_size') mlwidth(`mlwidth_size')
		foreach szkey in `sizekeys' {
			local i = `i' + 1
			local szkey_size : word `i' of `sizekeys_size'
			local tempcolstyle_line = r(col_line)
			local tempwidth_line = r(line_width)
			local ghostcmd `"`ghostcmd' || (scatter `ghost1' `ghost2' if `ghost1' !=.,  msymbol(O)  mlcolor("`tempcolstyle_line'") mlwidth(vthin) mfcolor("`tempcolstyle_line'")  msize(`szkey_size') `scatteropt') "'            		
		}
		local sizekeys_num : word count `sizekeys'
	}
	else {
		local sizeident ""
	}
	
	// Ghost plots of size of edges
	// edgesize(): unless edgesizeraw is given, the tie values are mapped linearly onto the
	// widths 1 to 8 units (largest absolute value = 8, a quarter of a Stata line-width unit
	// each, as the interactive view does in pixels), so that valued networks with large
	// or tiny values give a readable plot. When all ties carry the same value, or without
	// edgesize(), the plain default width is kept.
	local esscale 0
	local esmax 1
	// width range: 1 to 8 units for an explicit edgesize(), 1 to 4 for the automatic widths of a valued network
	local esspan = cond(`__nwp_autoes', 3, 7)
	tempvar __nwp_abs
	qui gen double `__nwp_abs' = abs(edgesize) if edgesize < . & value != 0 & value < .
	capture qui sum `__nwp_abs', meanonly
	if _rc == 0 & r(N) > 0 {
		local esmax = r(max)
		// the widths follow the absolute value; ties of one absolute value keep the default width
		local esscale = ("`edgesizeraw'" == "" & "`edgesize'" != "" & r(max) > r(min) & `esmax' > 0)
		// at most 15 width classes (one pcspike layer per distinct value otherwise)
		if `esscale' {
			qui replace edgesize = sign(edgesize) * round(abs(edgesize) / `esmax' * 14) / 14 * `esmax' if edgesize < .
		}
	}
	if "`edgesizekeys'" != "" & "`edgesizekeys_legendoff'" == ""{
		foreach eszkey in `edgesizekeys' {
			if `esscale' {
				local tempkey_s = 1 + `esspan' * abs(`eszkey') / `esmax'
				local tempval_line = (`tempkey_s' / 2) * `edgefactor' / 2
				local tempval_arrow = (`tempkey_s' + 1) * `arrowfactor'
			}
			else {
				local tempval_line = (`eszkey' / 2) * `edgefactor' / 2
				local tempval_arrow = (`eszkey' + 1) * `arrowfactor'
			}
			local tempval_barb = `tempval_arrow' * `arrowbarbfactor'
			local ghostcmd `"`ghostcmd' || (`pc' `ghost1' `ghost2' `ghost2' `ghost1' if `ghost1' !=., lpattern(solid) lwidth(`tempval_line') lcolor("scheme p0") mcolor("scheme p0") msize(`tempval_arrow') barbsize(`tempval_barb') `lineopt') ||"'
		}
		local edgesizekeys_num : word count `edgesizekeys'
	}
	else {
		local edgesizeident ""
	}	
	
	// Ghost plots of color of edges
	if "`edgecolorkeys'" != "" & "`edgecolorkeys_legendoff'" == ""{
		foreach eckey in `edgecolorkeys' {
			_getcolorstyle, i(`=`eckey'') edgecolorpalette(`edgecolorpalette') edgepatternpalette(`edgepatternpalette') scheme(`scheme')
			local temppattern = r(edgepattern)
			local tempcolstyle = r(edgecol)
			local _nwedit_eckey_val = `eckey'
			if "`edgeimport'" != "" & "`_nwedit_edgecolormap_`_nwedit_eckey_val''" != "" {
				local tempcolstyle "`_nwedit_edgecolormap_`_nwedit_eckey_val''"
			}
			if "`edgeimport'" != "" & "`_nwedit_edgestylemap_`_nwedit_eckey_val''" != "" {
				local temppattern "`_nwedit_edgestylemap_`_nwedit_eckey_val''"
			}
			local tempval_arrow = 3 * `arrowfactor'
			local tempval_barb = `tempval_arrow' * `arrowbarbfactor'
			local ghostcmd `"`ghostcmd' || (pcspike `ghost1' `ghost2' `ghost2' `ghost1' if `ghost1' !=., lpattern(`"`temppattern'"') lwidth(1) lcolor(`"`tempcolstyle'"') mcolor(`"`tempcolstyle'"')  `lineopt') ||"'
		}
		local edgesizekeys_num : word count `edgesizekeys'
	}
	else {
		local edgesizeident ""
	}	
	
	// bordercolor() / borderwidth(): their keys come after all others
	local borderorder ""
	local borderlabels ""
	forvalues __nwp_b = 1/`__nwp_bclg' {
		local keysused = `keysused' + 1
		local borderorder "`borderorder' `keysused'"
		local borderlabels `"`borderlabels' label(`keysused' "`__nwp_bclab`__nwp_b''")"'
		local ghostcmd `"`ghostcmd' || (scatter `ghost1' `ghost2' if `ghost1' !=., msymbol(O) msize(2.6) mfcolor("scheme background") mlcolor("`__nwp_bcname`__nwp_b''") mlwidth(.6))"'
	}
	forvalues __nwp_b = 1/`__nwp_bwlg' {
		local keysused = `keysused' + 1
		local borderorder "`borderorder' `keysused'"
		local borderlabels `"`borderlabels' label(`keysused' "`__nwp_bwlab`__nwp_b''")"'
		// the keys keep the ratio of the widths, the widest is never wider than 1.4 (a large nodefactor() would fill the legend)
		local __nwp_w = `__nwp_bwkey`__nwp_b'' * min(1, 1.4 / `__nwp_bwkey`__nwp_bnw'')
		local ghostcmd `"`ghostcmd' || (scatter `ghost1' `ghost2' if `ghost1' !=., msymbol(O) msize(`=1.6 + `__nwp_w'') mfcolor("scheme background") mlcolor("`__nwp_bwcol'") mlwidth(`__nwp_w'))"'
	}

	local arrowgap = `arrowgap' + 1.2
	if "`legendopt'" == "" | `keysused' == 0 {
		local legendcmd = "legend(off)"
		local arrowgap = `arrowgap' - 5.2
	}
	else {
		local legendcmd `"legend(order(`colororder' `colorident' `symbolorder' `symbolident' `sizeorder' `sizeident' `edgesizeorder' `edgesizeident' `edgecolororder' `edgecolorident' `borderorder') `colorlabels' `symbollabels' `sizelabels' `edgesizelabels' `edgecolorlabels' `borderlabels' `legendopt')"'
	}

	// Prepare scatter commands to plot nodes
	local scattercmd ""	
	local scattercmdforeground ""
	local tempsize_rows = rowsof(__nwp_nsizerow)
	local _nwp_skipempty = (`tempsize_rows' * `ncols' * `symbs' > 20)
	
	// Size of nodes
	forvalues tempsiz_mat = 1/`tempsize_rows'{
		local tempsiz = __nwp_nsizerow[`tempsiz_mat',1] 
		// Color of nodes
		forvalues i = 1/`ncols' {
			// Symbol of nodes
			forvalues j = 1/`symbs'{
				local tempcol = __nwp_ncolorrow[`i', 1]
				local tempsymb = __nwp_nsymbolrow[`j',1]
				// many size/colour/symbol classes: the combinations that no node has are not drawn (they are empty layers)
				if `_nwp_skipempty' {
					qui count if ncolor == `tempcol' & nsymbol == `tempsymb' & nsize == `tempsiz' in 1/`nodes'
					if r(N) == 0 continue
				}
				_getcolorstyle, i(`tempcol') j(`tempsymb') colorpalette(`colorpalette') symbolpalette(`symbolpalette') scheme(`scheme') mlcolor(`mlcolor_color') mlwidth(`mlwidth_color')
				local tempsiz_node = `tempsiz' * `nodefactor' * 2
				local tempcolstyle_fill = r(col_fill)
				local tempcolstyle_line = r(col_line)
				local tempsymbol = r(symbol)
				local tempwidth_line = r(line_width)
				if "`importcoords'" != "" & "`_nwedit_colormap_`tempcol''" != "" {
					local tempcolstyle_fill "`_nwedit_colormap_`tempcol''"
					local tempcolstyle_line "`_nwedit_colormap_`tempcol''"
				}
				if "`importcoords'" != "" & "`_nwedit_shapemap_`tempsymb''" != "" {
					local tempsymbol "`_nwedit_shapemap_`tempsymb''"
				}
				if "`label'" != "" {
					local scatterlabel "mlabel(nlabel)"
				}
				
				local foregroundcheck : list tempcol in colorforeground		
				// one layer per ring class; class 0 (no border options, or a missing value) is the node as it is
				forvalues __nwp_b = 0/`__nwp_nb' {
				local __nwp_bcond ""
				local __nwp_mw `"`tempwidth_line'"'
				local __nwp_mc `"`tempcolstyle_line'"'
				local __nwp_ms = `tempsiz_node'
				if `__nwp_nb' > 0 {
					qui count if ncolor == `tempcol' & nsymbol == `tempsymb' & nsize == `tempsiz' & __nwp_bc == `__nwp_b' in 1/`nodes'
					if r(N) == 0 continue
					local __nwp_bcond "& __nwp_bc == `__nwp_b'"
					if `__nwp_b' > 0 {
						// the outline is centred on the edge of the marker: the marker grows by the width, so the
						// fill keeps its size and the whole ring lies outside it
						local __nwp_mw = `__nwp_bwid`__nwp_b''
						local __nwp_mc `"`__nwp_bcol`__nwp_b''"'
						local __nwp_ms = `tempsiz_node' + `__nwp_bwid`__nwp_b''
					}
				}
				if `foregroundcheck' == 0 {
					local scattercmd `"`scattercmd' (scatter ny nx if ncolor == `tempcol' & nsymbol == `tempsymb' & nsize == `tempsiz' `__nwp_bcond',  mlabcolor("scheme label") msymbol("`tempsymbol'") mlwidth("`__nwp_mw'") mlcolor("`__nwp_mc'") mfcolor("`tempcolstyle_fill'") msize(`__nwp_ms') `scatterlabel' `scatteropt') ||"' 
				}
				else {
					local scattercmdforeground `"`scattercmdforeground' (scatter ny nx if ncolor == `tempcol' & nsymbol == `tempsymb' & nsize == `tempsiz' `__nwp_bcond',  mlabcolor("scheme label") msymbol("`tempsymbol'") mlwidth("`__nwp_mw'") mlcolor("`__nwp_mc'") mfcolor("`tempcolstyle_fill'") msize(`__nwp_ms') `scatterlabel' `scatteropt') ||"' 
				}
				}
			}
		}
	}
	
	// large networks: the first layer is drawn as one polyline per class of ties (three rows per tie: start, end and a
	// missing value that breaks the line), which the renderer draws faster than the same number of separate segments
	// (not in Stata 18: its renderer takes minutes for a few thousand polylines with missing values; Stata 17 and 19 do not)
	local __nwp_polyok = (c(stata_version) < 18 | c(stata_version) >= 19)
	local __nwp_fastarr 0
	local __nwp_hk 0
	// arrowheads of a large directed network as polylines: only where their size in data units is known (the
	// default scheme, canvas, aspect ratio and graph size; a legend makes the plot area about 4% smaller)
	local __nwp_segarr = (`__nwp_polyok' == 0)
	if "`__nwp_l1if'" != "" & "`pc'" == "pcarrow" & "`scheme'" == "s1network" & "`lineopt'" == "" & `"`basemap'"' == "" & "`aspectratio'" == ".67" & strpos(`"`twowayopt'"', "size(") == 0 & strpos(`"`twowayopt'"', "region(") == 0 & strpos(`"`twowayopt'"', "aspect") == 0 & strpos(`"`twowayopt'"', "xscale") == 0 & strpos(`"`twowayopt'"', "yscale") == 0 {
		local __nwp_fastarr 1
		local __nwp_l1if ""
		qui gen double __nwp_hx = .
		qui gen double __nwp_hy = .
		qui gen double __nwp_hk = .
		if `__nwp_segarr' {
			qui gen double __nwp_hx2 = .
			qui gen double __nwp_hy2 = .
		}
	}
	// edgeopacity(): ordinary segments only
	if "`__nwp_eop'" != "" {
		local __nwp_fastarr 0
		local __nwp_polyok 0
		local __nwp_segarr 0
	}
	local __nwp_lines 0
	// arcstyle(bundle) with more than 4,000 ties: one polyline for every tie instead of one segment for every pair of its points
	local __nwp_bfast 0
	if `__nwp_bundle' & `__nwp_polyok' & "`nofast'" == "" & "`__nwp_eop'" == "" {
		qui count if __nwp_blast == 1 & edgesize < .
		if r(N) > 4000 local __nwp_bfast 1
	}
	if `__nwp_polyok' & ("`__nwp_l1if'" != "" | `__nwp_fastarr' | `__nwp_bfast') & "`pc'" != "" {
		mata: __nwp_sel = selectindex(st_data(., "value") :!= 0 :& st_data(., "__nwp_drawonce") :== 1 :& (st_local("__nwp_fastarr") == "1" :| st_local("__nwp_bfast") == "1" :| st_data(., "arrow") :== 0) :& st_data(., "edgesize") :< . :& st_data(., "edgecolor") :< .)
		mata: st_numscalar("r(nsel)", rows(__nwp_sel))
		local __nwp_nsel = r(nsel)
		if `__nwp_nsel' > 0 {
			local __nwp_n0 = _N
			// every segment is a polyline of its own, but the segments of a bundled tie are joined into one
			mata: __nwp_last = J(rows(__nwp_sel), 1, 1)
			if `__nwp_bfast' mata: __nwp_last = (st_data(__nwp_sel, "__nwp_blast") :== 1)
			mata: __nwp_last[rows(__nwp_last)] = 1
			mata: st_numscalar("r(nrows)", rows(__nwp_sel) + 2 * sum(__nwp_last))
			qui set obs `=`__nwp_n0' + r(nrows)'
			qui gen double __nwp_lx = .
			qui gen double __nwp_ly = .
			qui gen double __nwp_lval = .
			qui gen double __nwp_les = .
			qui gen double __nwp_lec = .
			mata: __nwp_M = st_data(__nwp_sel, ("sx", "sy", "ex", "ey", "value", "edgesize", "edgecolor"))
			mata: __nwp_L = selectindex(__nwp_last); __nwp_at = runningsum(1 :+ 2 :* __nwp_last) :- 2 :* __nwp_last
			mata: __nwp_T = J(rows(__nwp_M) + 2 * rows(__nwp_L), 5, .); __nwp_T[__nwp_at, .] = __nwp_M[., (1, 2, 5, 6, 7)]; __nwp_T[__nwp_at[__nwp_L] :+ 1, .] = __nwp_M[__nwp_L, (3, 4, 5, 6, 7)]; __nwp_T[__nwp_at[__nwp_L] :+ 2, 3..5] = __nwp_M[__nwp_L, 5..7]
			mata: st_store((`__nwp_n0' + 1 :: `__nwp_n0' + rows(__nwp_T)), ("__nwp_lx", "__nwp_ly", "__nwp_lval", "__nwp_les", "__nwp_lec"), __nwp_T)
			mata: mata drop __nwp_M __nwp_T __nwp_L __nwp_at __nwp_last
			local __nwp_lines 1
		}
		capture mata: mata drop __nwp_sel
	}

	// Prepare pc command to plot arcs/edges
	local pccmd "||"
	local pccmdforeground ""

	// BUGFIX: a network with zero ties at all (e.g. any single-node
	// network - no off-diagonal pair can even exist) leaves `edgesize'/
	// `edgecolor' entirely missing for every observation in this
	// tie-level dataset - `tab' finds no categories to tabulate and
	// does not create `matrow(__nwp_valuerow)'/`matrow(__nwp_edgecolorrow)' at all
	// in that case (not merely empty matrices - the locals are left
	// completely undefined), crashing the very next line ("__nwp_valuerow
	// not found", r(111)). There is nothing to draw on the edge side of
	// the plot when there are no edges, so this whole block is skipped
	// entirely rather than trying to make `tab' tolerate an all-missing
	// input - `pccmd'/`pccmdforeground' simply stay at their own
	// already-initialized "no edges" values ("||"/"").
	qui count if edgesize < .
	if r(N) > 0 {
		qui tab edgesize, matrow(__nwp_valuerow)
		local tempvalue_rows = rowsof(__nwp_valuerow)
		qui tab edgecolor, matrow(__nwp_edgecolorrow)
		local tempecol_rows = rowsof(__nwp_edgecolorrow)

		forvalues tempecol_mat = 1/`tempecol_rows'{
			local tempecol = __nwp_edgecolorrow[`tempecol_mat',1]
			_getcolorstyle, i(`tempecol') edgecolorpalette(`edgecolorpalette') edgepatternpalette(`edgepatternpalette') scheme(`scheme')
			local temppattern = r(edgepattern)
			local tempcolstyle = r(edgecol)
			if "`edgeimport'" != "" & "`_nwedit_edgecolormap_`tempecol''" != "" {
				local tempcolstyle "`_nwedit_edgecolormap_`tempecol''"
			}
			if "`edgeimport'" != "" & "`_nwedit_edgestylemap_`tempecol''" != "" {
				local temppattern "`_nwedit_edgestylemap_`tempecol''"
			}
			// edgeopacity(): takes the place of an opacity written in the colour itself; no outline around
			// the arrowheads, which would lie on top of their fill
			local __nwp_nohead ""
			if "`__nwp_eop'" != "" {
				local tempcolstyle = regexr(`"`tempcolstyle'"', "%[0-9]+", "")
				local tempcolstyle `"`tempcolstyle'%`__nwp_eop'"'
				local __nwp_nohead "mlwidth(none)"
			}
			forvalues tempval_mat = 1/`tempvalue_rows'{
				local tempval = __nwp_valuerow[`tempval_mat',1]
				if `esscale' {
					local tempval_s = 1 + `esspan' * abs(`tempval') / `esmax'
					local tempval_line = (`tempval_s' / 2) * `edgefactor' / 2
					local tempval_arrow = (`tempval_s' + 1) * `arrowfactor'
				}
				else {
					local __nwp_tv = abs(`tempval')
					if "`edgesizeraw'" == "" local __nwp_tv = 1
					local tempval_line = (`__nwp_tv' / 2) * `edgefactor' / 2
					local tempval_arrow = (`__nwp_tv' + 1) * `arrowfactor'
				}
				local tempval_barb = `tempval_arrow' * `arrowbarbfactor'
				// BUGFIX: this formula assumes edgesize() ties are on a
				// small scale (tie counts, small integer weights) -
				// `edgesize()' passes the network's raw tie VALUES
				// through untouched (unlike node size, which does go
				// through a sizebin()-based rescale), so a genuinely
				// large-magnitude valued network (e.g. a food web's
				// carbon-flux weights running into the hundreds of
				// thousands) fed lwidth()/msize()/barbsize() an equally
				// enormous number. Stata's own twoway enforces a hard
				// ceiling on lwidth (1.0e+04) and errors "gm_linewidth
				// must be between 0.000 and 1.0e+04" once it's crossed;
				// other builds/graphics backends were reported to spend
				// a very long time instead of erroring at all - either
				// way, this is a genuine defect in this command, not a
				// caller error, since nothing in edgesize()'s own docs
				// warns that raw large-magnitude values need
				// pre-scaling. Clamped to a generous but sane visual
				// maximum rather than actually rescaling edgesize()'s
				// own display range (a larger redesign, matching how
				// node size's sizebin() option already works, deferred
				// as a separate enhancement) - confirmed this clamp
				// changes nothing for the small-magnitude values every
				// existing example/test already uses.
				local tempval_line = min(`tempval_line', 20)
				local tempval_arrow = min(`tempval_arrow', 20)
				local tempval_barb = min(`tempval_barb', 20)
				local tempecol_orig = `tempecol' - 1
				local foregroundcheck : list tempecol_orig in edgeforeground
				local __nwp_l2c `"(`pc' sy sx ey ex if value != 0 & __nwp_drawonce == 1 & reldif(edgesize, `tempval') < 1e-6  & edgecolor == `tempecol' & arrow == 1,  lpattern(`temppattern') lwidth(`tempval_line') lcolor("`tempcolstyle'") mfcolor("`tempcolstyle'") mcolor("`tempcolstyle'") msize(`tempval_arrow') barbsize(`tempval_barb') `__nwp_nohead' `lineopt')"'
				if `__nwp_fastarr' {
					// arrowheads of a large directed network: polylines (outline and a fan of spokes) in data coordinates
					local __nwp_ppu = (17.690 - 0.2693 * `nodefactor' * 3) * cond(`"`legendcmd'"' == "legend(off)", 1, 0.96)
					// spokes as far apart as their width allows: a few thick lines for a large head (6 pixels is the width .25 in a graph 2800 pixels wide)
					local __nwp_m = min(max(ceil(9.75 * `tempval_arrow' / 12), 2), 4)
					if `__nwp_segarr' local __nwp_m = 1
					local __nwp_hw = max(6, 1.15 * 9.75 * `tempval_arrow' / `__nwp_m')
					mata: __nwp_H = nwp_heads(st_data(., ("sx", "sy", "ex", "ey", "value", "edgesize", "edgecolor", "arrow", "__nwp_drawonce")), `tempval', `tempecol', `__nwp_ppu', `tempval_arrow', `tempval_barb', `__nwp_m', `__nwp_hw')
					if `__nwp_segarr' mata: __nwp_H = nwp_spokes(__nwp_H)
					mata: st_numscalar("r(nh)", rows(__nwp_H))
					local __nwp_nh = r(nh)
					if `__nwp_nh' > 0 {
						local __nwp_n0 = _N
						qui set obs `=`__nwp_n0' + `__nwp_nh''
						local __nwp_hk = `__nwp_hk' + 1
						if `__nwp_segarr' {
							mata: st_store((`__nwp_n0' + 1 :: `__nwp_n0' + `__nwp_nh''), ("__nwp_hx", "__nwp_hy", "__nwp_hx2", "__nwp_hy2"), __nwp_H)
							qui replace __nwp_hk = `__nwp_hk' in `=`__nwp_n0' + 1'/l
							local __nwp_l2c `"(pcspike __nwp_hy __nwp_hx __nwp_hy2 __nwp_hx2 if __nwp_hk == `__nwp_hk', lpattern(solid) lwidth(`=`__nwp_hw' / 24') lcolor("`tempcolstyle'"))"'
						}
						else {
						mata: st_store((`__nwp_n0' + 1 :: `__nwp_n0' + `__nwp_nh'), ("__nwp_hx", "__nwp_hy"), __nwp_H)
						qui replace __nwp_hk = `__nwp_hk' in `=`__nwp_n0' + 1'/l
						local __nwp_l2c `"(line __nwp_hy __nwp_hx if __nwp_hk == `__nwp_hk', cmissing(n) lpattern(solid) lwidth(`=`__nwp_hw' / 24') lcolor("`tempcolstyle'"))"'
						}
					}
					else local __nwp_l2c "(line __nwp_hy __nwp_hx if __nwp_hk == -1)"
					capture mata: mata drop __nwp_H
				}
				if `__nwp_lines' {
					local __nwp_l1c `"(line __nwp_ly __nwp_lx if __nwp_lval != 0 & reldif(__nwp_les, `tempval') < 1e-6 & __nwp_lec == `tempecol', cmissing(n) lpattern(`temppattern') lwidth(`tempval_line') lcolor("`tempcolstyle'") `lineopt')"'
				}
				else {
					local __nwp_l1c `"(pcspike sy sx ey ex if value != 0 & __nwp_drawonce == 1 & reldif(edgesize, `tempval') < 1e-6 & edgecolor == `tempecol'`__nwp_l1if', lpattern(`temppattern') lwidth(`tempval_line') lcolor("`tempcolstyle'") mfcolor("`tempcolstyle'") mcolor("`tempcolstyle'") msize(`tempval_arrow') barbsize(`tempval_barb') `lineopt')"'
				}
				if `foregroundcheck' == 0 {
					local pccmd `"`pccmd' `__nwp_l1c' || `__nwp_l2c' ||"'
				}
				else {
					local pccmdforeground `"`pccmdforeground' `__nwp_l1c' || `__nwp_l2c' ||"'
				}
			}
		}
	}
	
	local pmargin = `nodefactor' * 3

	// interactive already opened its own browser/native-viewer window
	// above (well before this point - see the `interactive' block around
	// line 1650) from data prepared independently of this static plot, so
	// the two are not coupled: suppressing this one changes nothing about
	// the interactive view. We still draw it (not `nodraw' - see
	// _nwedit_resolvecolorstylebatch's own header comment for why that
	// option is unreliable in this codebase, breaking `graph export' with
	// r(693) in a headless/batch session), just under a fixed name so we
	// can immediately `graph close' it afterward - `graph close' only
	// hides the window, it does not drop the graph, so export()/graph
	// save/the Graph Editor via `graph display' all still work exactly as
	// documented above, and a user-supplied name() (rare, but possible
	// via a passthrough twoway_option) is respected instead of overridden.
	local _nwedit_autoname = 0
	if "`interactive'" != "" & strpos(`"`twowayopt'"', "name(") == 0 {
		local twowayopt `"`twowayopt' name(_nwplot_interactive, replace)"'
		local _nwedit_autoname = 1
	}
	// basemap(): outlines drawn under the network, read from a Stata file with the variables _X and _Y
	// (the *_shp.dta file that spshape2dta makes from a shapefile; rows with missing _X break the lines).
	// The outlines are on the scale of nodexy(): longitude and latitude for nodes placed by them. The
	// coordinates get the same transformation as the node coordinates (getTieCoordinates(): 90 x + 5), and
	// the outlines are drawn after the legend's invisible key plots, so the legend numbering stays the same.
	local _nwp_bmcmd ""
	local _nwp_xyscale "yscale(off range(0 100)) xscale(off range(0 150))"
	// the viewport of hive and chord (labels, short axes): range and aspect ratio of the picture; the coordinates stay as they are
	if "`layout'" == "hive" local __nwp_cview "`__nwp_view'"
	if "`__nwp_cview'" != "" & !`_nwp_aspectgiven' {
		tokenize `__nwp_cview'
		local _nwp_xyscale "yscale(off range(`3' `4')) xscale(off range(`1' `2'))"
		local aspectratio = (`4' - `3') / (`2' - `1')
	}
	if `"`basemap'"' != "" {
		local 0 `"`basemap'"'
		// the condition refers to variables of the map file, so syntax cannot check it here
		syntax anything(name=_nwp_bmfile id="file name" everything) [, *]
		local _nwp_bmif ""
		local _nwp_bmpos = strpos(`"`_nwp_bmfile'"', " if ")
		if `_nwp_bmpos' {
			local _nwp_bmif = substr(`"`_nwp_bmfile'"', `_nwp_bmpos' + 1, .)
			local _nwp_bmfile = strtrim(substr(`"`_nwp_bmfile'"', 1, `_nwp_bmpos' - 1))
		}
		local _nwp_bmopt `"`options'"'
		local _nwp_bmfile `_nwp_bmfile'
		if "`nodexy'" == "" {
			di "{err}{p 0 0 2}Option {bf:basemap()} requires {bf:nodexy(xvar yvar)}: the outlines are drawn on the scale of the node coordinates, such as longitude and latitude.{p_end}"
			exit 198
		}
		// a local file, a web address, or the name of a map among the example data ($nwwebpath, as nwwebuse)
		local _nwp_bmweb = regexm(`"`_nwp_bmfile'"', "^https?://")
		if !`_nwp_bmweb' {
			capture confirm file `"`_nwp_bmfile'"'
			if _rc {
				capture confirm file `"`_nwp_bmfile'.dta"'
				if !_rc local _nwp_bmfile `"`_nwp_bmfile'.dta"'
				else if !strpos(`"`_nwp_bmfile'"', "/") & !strpos(`"`_nwp_bmfile'"', "\\") & `"$nwwebpath"' != "" {
					local _nwp_bmfile = subinstr(`"$nwwebpath/`_nwp_bmfile'"', ".dta", "", .) + ".dta"
				}
				else {
					di `"{err}basemap() file `_nwp_bmfile' not found{txt}"'
					exit 601
				}
			}
		}
		// frames need version 16 (the package needs Stata 17 or later anyway)
		tempname _nwp_bmframe
		version 16: frame create `_nwp_bmframe'
		if `"`_nwp_bmif'"' == "" {
			capture version 16: frame `_nwp_bmframe': quietly use _X _Y using `"`_nwp_bmfile'"', clear
		}
		else {
			// basemap(file if exp): keep the outlines that satisfy exp, e.g. state != "Alaska"
			capture version 16: frame `_nwp_bmframe': quietly use `"`_nwp_bmfile'"', clear
			if !_rc capture version 16: frame `_nwp_bmframe': quietly keep `_nwp_bmif'
			if _rc {
				di `"{err}basemap(): the condition `_nwp_bmif' could not be applied to `_nwp_bmfile'{txt}"'
				version 16: frame drop `_nwp_bmframe'
				exit 198
			}
			capture version 16: frame `_nwp_bmframe': keep _X _Y
		}
		local _nwp_bmrc = _rc
		if !`_nwp_bmrc' version 16: frame `_nwp_bmframe': mata: __nwplot_BM = st_data(., ("_X", "_Y"))
		version 16: frame drop `_nwp_bmframe'
		if `_nwp_bmrc' {
			di `"{err}{p 0 0 2}basemap(): could not read the variables {bf:_X} and {bf:_Y} from `_nwp_bmfile'. The file must hold the outline coordinates in them, as the *_shp.dta file of {help spshape2dta} does.{p_end}"'
			exit `_nwp_bmrc'
		}
		mata: st_numscalar("r(bmN)", rows(__nwplot_BM))
		local _nwp_bmN = r(bmN)
		if _N < `_nwp_bmN' qui set obs `_nwp_bmN'
		capture drop __nwp_bmx __nwp_bmy
		qui gen double __nwp_bmx = .
		qui gen double __nwp_bmy = .
		mata: st_store((1::rows(__nwplot_BM)), ("__nwp_bmx", "__nwp_bmy"), __nwplot_BM :* 90 :+ 5)
		// the picture takes the proportions of the map (degrees as they are), unless aspectratio() was given;
		// the fixed canvas ranges of the layouts would add empty space beside a map
		mata: st_numscalar("r(bmasp)", (max(__nwplot_BM[.,2]) - min(__nwplot_BM[.,2])) / (max(__nwplot_BM[.,1]) - min(__nwplot_BM[.,1])))
		// longitude and latitude (all x within -180..180, all y within -90..90): a degree of longitude is
		// cos(latitude) as wide as a degree of latitude, so the picture is narrowed by the cosine of the
		// middle latitude (the equirectangular projection), and the map keeps its familiar shape
		mata: st_numscalar("r(bmgeo)", max(abs(__nwplot_BM[.,1])) <= 180 & max(abs(__nwplot_BM[.,2])) <= 90)
		if r(bmgeo) == 1 {
			mata: st_numscalar("r(bmcos)", cos((max(__nwplot_BM[.,2]) + min(__nwplot_BM[.,2])) / 2 * pi() / 180))
			if r(bmcos) > 0.05 & r(bmasp) < . local _nwp_bmaspv = r(bmasp) / r(bmcos)
			else local _nwp_bmaspv = r(bmasp)
		}
		else local _nwp_bmaspv = r(bmasp)
		if !`_nwp_aspectgiven' & `_nwp_bmaspv' < . & `_nwp_bmaspv' > 0 local aspectratio = `_nwp_bmaspv'
		local _nwp_xyscale "yscale(off) xscale(off)"
		mata: mata drop __nwplot_BM
		local _nwp_bmcmd `"(line __nwp_bmy __nwp_bmx, cmissing(n) lcolor(gs11) lwidth(vthin) `_nwp_bmopt') ||"'
	}
	// tievalue: the value of every tie as a label on the line; for a directed network the label sits nearer the
	// receiver, so that the two ties of a reciprocated pair keep apart
	local __nwp_tvcmd ""
	if "`tievalue'`tievalueopt'" != "" {
		local 0 `", `tievalueopt'"'
		syntax [, FORmat(string) *]
		if "`format'" == "" local format "%9.3g"
		capture confirm numeric format `format'
		if _rc {
			di "{err}{p 0 0 2}{bf:tievalueopt(format())}: {bf:`format'} is not a numeric format.{p_end}"
			exit 120
		}
		local __nwp_tvopt `"`options'"'
		local __nwp_at = cond("`directed'" == "true", 0.65, 0.5)
		qui gen double __nwp_tvx = sx + `__nwp_at' * (ex - sx) if value != 0 & value < . & __nwp_drawonce == 1 & sx < . & ex < . & (sx != ex | sy != ey)
		qui gen double __nwp_tvy = sy + `__nwp_at' * (ey - sy) if __nwp_tvx < .
		qui gen str32 __nwp_tvl = strtrim(string(value, "`format'")) if __nwp_tvx < .
		local __nwp_tvcmd `"(scatter __nwp_tvy __nwp_tvx, msymbol(i) mlabel(__nwp_tvl) mlabposition(0) mlabsize(vsmall) mlabcolor("scheme label") `__nwp_tvopt') ||"'
	}

	local graphcmd `"twoway `ghostcmd' `_nwp_bmcmd' `_nwp_axescmd' `pccmd' `__nwp_tvcmd' `scattercmd' `pccmdforeground' `scattercmdforeground' , ylabel(, nogrid) `_nwp_xyscale' graphregion(color("scheme plotregion")) plotregion(color("scheme plotregion") margin(`pmargin' `pmargin' `pmargin' `pmargin')) aspectratio(`aspectratio') `legendcmd' `schemetwoway' `twowayopt'"'

	di "{text:Plotting network...}"
	//di `"`graphcmd'"'
	`graphcmd'

	// export() is a thin wrapper around Stata's own native "graph
	// export" - the just-drawn twoway graph above (`graphcmd') is an
	// ordinary Stata graph object, so exporting it is nothing more than
	// calling the same command a user would type by hand afterward;
	// this does not touch or replace that graph object, so it remains
	// fully available for graph editor/save/re-export use exactly as if
	// export() had never been given. The output format (SVG/PDF/PNG/...)
	// is inferred by "graph export" itself from the filename's own
	// extension, matching Stata's own established convention - no
	// separate format() option is added. exportopt() is a narrow,
	// explicit passthrough for the handful of "graph export" options
	// that are genuinely still useful to reach without leaving nwplot
	// (chiefly raster width()/height() for PNG/TIF quality); anything
	// more exotic is still one manual "graph export" call away.
	if "`export'" != "" {
		// export(file, replace) works like option replace
		if regexm(`"`export'"', ",[ ]*replace[ ]*$") {
			local export = trim(regexr(`"`export'"', ",[ ]*replace[ ]*$", ""))
			local replace "replace"
		}
		local export = subinstr(`"`export'"', char(34), "", .)
		// SVG export needs Stata 16 or later - check explicitly rather
		// than let "graph export" itself fail with a generic error (or,
		// on an older Stata that silently accepts the option but
		// produces a broken/incomplete file, worse: fail silently).
		if substr(lower("`export'"), -4, .) == ".svg" & c(stata_version) < 16 {
			di "{err}{p 0 0 2}SVG export requires Stata 16 or later (this is Stata `c(stata_version)'). Export to a different format (png/pdf/eps/...), or upgrade Stata.{p_end}"
			exit 9
		}
		di "{text:Exporting graph to `export'...}"
		graph export "`export'", `replace' `exportopt'
		return local export "`export'"
	}

	// Suppress the static plot's own window once interactive is in play -
	// after export() above (if any), so export() still had a displayed
	// graph to work from. `capture': closing is best-effort, mirroring
	// every other `capture' around window/viewer handling in the
	// `interactive' block above - a failure here (e.g. no window server
	// at all in a genuinely headless run) should never abort the command.
	if `_nwedit_autoname' {
		capture graph close _nwplot_interactive
	}

	// the scheme actually used to render this plot - "s1network" unless
	// scheme() was given explicitly (see its own default assignment
	// above)
	return local scheme "`scheme'"
	return scalar autosize = `__nwp_autof'
	// what the network type changed in the picture: r(edgewidth) is "values" (automatic widths from the tie values),
	// "edgesize" (edgesize() given), "binary" (no value widths); r(signcolor) 1 when positive and negative ties
	// got their own colour and line pattern; r(modesymbols) 1 when the two modes got their own symbol and colour
	return local edgewidth = cond(`__nwp_autoes', "values", cond("`edgesize'" != "", "edgesize", "binary"))
	if "`layout'" == "stress" & `nodes' > 1 return scalar stress = scalar(__nwp_stress)
	return scalar signcolor = `__nwp_autosign'
	return scalar modesymbols = `__nwp_automode'
	return local interactive "`_nwedit_out'"
	return local fname "`_nwedit_out'"
	return local importcoords "`importcoords'"

	restore

	if "`generate'" != "" {
		di "{text:Export coordinates...}"
		local generate_x = word("`generate'", 1)
		local generate_y = word("`generate'", 2)
		capture confirm variable `generate_x', exact
		if _rc == 0 drop `generate_x'
		capture confirm variable `generate_y', exact
		if _rc == 0 drop `generate_y'
		if _N < `nodes' {
			set obs `nodes'
		}
		qui gen double `generate_x' = .
		qui gen double `generate_y' = .
		mata: st_store((1::rows(__nwplot_Coord)),("`generate_x'","`generate_y'"), (__nwplot_Coord[.,.]:/100))
		qui replace `generate_x' = (`generate_x' - 0.05) / 0.9
		qui replace `generate_y' = (`generate_y' - 0.05) / 0.9
	}
	mata: mata drop __nwplot_plotmat __nwplot_nsize __nwplot_ncolor __nwplot_nlabel __nwplot_Coord __nwplot_edgesizemat __nwplot_edgecolormat
	capture mata: mata drop __nwplot_BP
	capture mata: mata drop __nwplot_Coord_comp __nwplot_compM __nwplot_comp_freq __nwplot_comp_id __nwplot_comp_freqid __nwplot_compmat __nwplot_compfull __nwplot_comp_nonisol
	capture macro drop NWP_greyi
	capture mata: mata drop __nwplot_TC __nwplot_M __nwplot_nsymbol
	capture nwdrop `__nwptmp'* 
	
	capture mat drop __nwp_edgecolorrow
	capture mat drop __nwp_valuerow
	capture mat drop __nwp_nsymbolrow
	capture mat drop __nwp_ncolorrow
	capture mat drop __nwp_nsizerow
	capture mat drop __nwp_nsymblrow
	capture mat drop __nwp_colorkeysmap
	capture matrix drop __nwp_symbolkeysmap

	//qui nwload `masternetname', labelonly

	// The cleanup captures just above (several of which legitimately
	// "fail" - e.g. the Coord_comp/compM/... Mata cluster only exists
	// when the lgc/component code path actually ran) leave _rc stale
	// at whatever the LAST one happened to return, since nothing
	// between here and the end of the program is a capture-wrapped
	// command that would refresh it (see nwcompressobs.ado's own
	// certified row for the fuller explanation of this Stata
	// behavior - quietly-prefixed commands, mata: blocks, and plain
	// local assignment never update _rc even when they succeed). That
	// stale _rc then survived all the way out to nwplot's own caller,
	// including after a genuinely successful plot/export - confirmed
	// directly while adding export() this unit, and previously worked
	// around rather than fixed in cscripts/test_nwplot.do's own
	// long-standing "assert _rc == 0 | _rc == 3000" pattern. The
	// preceding "mata: st_numscalar("_rc", 0)" line was an earlier,
	// ineffective attempt at this exact fix: st_numscalar("_rc", ...)
	// only creates an ordinary Stata scalar literally named "_rc" in
	// the dataset's own scalar namespace - it has no effect on the
	// interpreter's real _rc state, which only a capture-wrapped
	// command can deterministically set. Reset explicitly and silently.
	capture confirm number 1
	capture mata: mata drop __nwplot_*
	capture confirm number 0
end
	
// bordercolor() and borderwidth(): one ring class per combination of colour and width. Runs on the node data
// (rows 1..nodes). Leaves the Mata vectors __nwplot_bclass (0 = no ring) and __nwplot_bw (width in marker-size
// units) and returns the classes and the legend keys.
capture program drop _nwp_border
program _nwp_border, rclass
	syntax , nodes(integer) scale(real) [ bordercolor(string asis) borderwidth(string asis) ]

	tempvar cg w cls tag
	qui gen long `cg' = 0 in 1/`nodes'
	qui gen double `w' = .
	local ncol 0
	local nw 0
	local wcolor "gs5"
	local clegendoff 0
	local wlegendoff 0
	local width = 0.5

	if `"`bordercolor'"' != "" {
		local 0 `"`bordercolor'"'
		syntax varname [, COlorpalette(string) width(real 0.5) legendoff ]
		local cvar "`varlist'"
		local clegendoff = ("`legendoff'" != "")
		if `width' <= 0 {
			di "{err}{bf:bordercolor(, width())} needs a positive number"
			exit 198
		}
		if `"`colorpalette'"' == "" local colorpalette "black gold forest_green magenta midblue orange purple gs9"
		tempvar grp first
		qui egen long `grp' = group(`cvar') in 1/`nodes'
		qui replace `cg' = cond(`grp' < ., `grp', 0) in 1/`nodes'
		qui sum `cg' in 1/`nodes', meanonly
		local ncol = r(max)
		if `ncol' > 20 {
			di "{err}{p 0 0 2}{bf:bordercolor()} takes a categorical variable with at most 20 values; {bf:`cvar'} has `ncol'. Use {bf:borderwidth()} for a continuous variable.{p_end}"
			exit 198
		}
		local npal : word count `colorpalette'
		local isstr = substr("`: type `cvar''", 1, 3) == "str"
		forvalues i = 1/`ncol' {
			local col : word `=mod(`i' - 1, `npal') + 1' of `colorpalette'
			// a colour written as r,g,b
			local col = subinstr("`col'", ",", " ", .)
			return local cname`i' "`col'"
			local cname`i' "`col'"
			qui gen long `first' = _n if `cg' == `i' in 1/`nodes'
			qui sum `first', meanonly
			local r = r(min)
			drop `first'
			if `isstr' local lab = `cvar'[`r']
			else {
				local val = `cvar'[`r']
				local lab : label (`cvar') `val'
			}
			return local clab`i' `"`cvar' = `lab'"'
		}
		qui replace `w' = `width' * `scale' if `cg' > 0 in 1/`nodes'
	}

	if `"`borderwidth'"' != "" {
		local 0 `"`borderwidth'"'
		syntax varname(numeric) [, range(numlist min=2 max=2 >0 sort) color(string) legendoff ]
		local wvar "`varlist'"
		local wlegendoff = ("`legendoff'" != "")
		if "`range'" == "" local range "0.25 1.5"
		local lo : word 1 of `range'
		local hi : word 2 of `range'
		if "`color'" != "" {
			if "`cvar'" != "" {
				di "{err}{p 0 0 2}{bf:borderwidth(, color())} cannot be combined with {bf:bordercolor()}, which sets the colours.{p_end}"
				exit 198
			}
			local wcolor = subinstr("`color'", ",", " ", .)
		}
		qui sum `wvar' in 1/`nodes', meanonly
		if r(N) == 0 {
			di "{err}{bf:borderwidth()}: {bf:`wvar'} has no nonmissing values"
			exit 2000
		}
		local vmin = r(min)
		local vmax = r(max)
		// at most 9 widths, so that the number of graph layers stays small
		if `vmax' > `vmin' qui replace `w' = `scale' * (`lo' + (`hi' - `lo') * round((`wvar' - `vmin') / (`vmax' - `vmin') * 8) / 8) in 1/`nodes'
		else qui replace `w' = `scale' * (`lo' + `hi') / 2 if `wvar' < . in 1/`nodes'
		// a node with a missing value has no ring
		qui replace `w' = . if `wvar' >= . in 1/`nodes'
		local nw = cond(`vmax' > `vmin', 2, 1)
		return scalar wkey1 = `scale' * cond(`nw' == 2, `lo', (`lo' + `hi') / 2)
		return local wlab1 "`wvar' = `=strtrim(string(`vmin', "%9.3g"))'"
		if `nw' == 2 {
			return scalar wkey2 = `scale' * `hi'
			return local wlab2 "`wvar' = `=strtrim(string(`vmax', "%9.3g"))'"
		}
	}

	// classes: every combination of colour group and width that a node has
	qui egen long `cls' = group(`cg' `w') if `w' < . in 1/`nodes'
	qui replace `cls' = 0 if `cls' >= . in 1/`nodes'
	qui sum `cls' in 1/`nodes', meanonly
	local n = r(max)
	qui egen byte `tag' = tag(`cls') in 1/`nodes'
	forvalues i = 1/`nodes' {
		if `tag'[`i'] != 1 continue
		local k = `cls'[`i']
		if `k' == 0 continue
		local g = `cg'[`i']
		return scalar width`k' = `w'[`i']
		if "`cvar'" == "" return local color`k' "`wcolor'"
		else if `g' > 0 return local color`k' "`cname`g''"
		else return local color`k' "`wcolor'"
	}
	mata: __nwplot_bclass = st_data((1, `nodes'), "`cls'")
	mata: __nwplot_bw = editmissing(st_data((1, `nodes'), "`w'"), 0)
	return scalar n = `n'
	return scalar ncol = `ncol'
	return scalar nw = `nw'
	return scalar clegendoff = `clegendoff'
	return scalar wlegendoff = `wlegendoff'
	return local wcolor "`wcolor'"
end

capture program drop _getvaluelabel
program _getvaluelabel
	syntax varlist(min=1 max=1), key(string)
	
	// Built-in replacement for the user-written -labellist- (SSC): look up
	// the value-label text of -key- for a numeric variable. Builds the
	// keys (strofreal of the value, as -labellist- returned in r(values))
	// and label texts of the variable's value label.
	local llab "`varlist' = `key'"
	local lbln ""
	capture confirm numeric variable `varlist'
	if _rc == 0 {
		local lbln : value label `varlist'
	}
	if "`lbln'" != "" {
		capture label list `lbln'
		if _rc | r(k) == 0 {
			local lbln ""
		}
	}
	if "`lbln'" != "" {
		mata: st_vlload("`lbln'", _nwv = ., _nwt = "")
		mata: st_local("lnum", strofreal(rows(_nwv)))
		forvalues j = 1 /`lnum' {
			mata: st_local("lkey", strofreal(_nwv[`j', 1]))
			if "`lkey'" == "`key'" {
				mata: st_local("llab", _nwt[`j', 1])
			}
		}
		mata: mata drop _nwv _nwt
	}
	mata: st_global("r(key_label)", `"`llab'"')
	mata: st_global("r(key)", "`key'")
end

// one call of the nwgraph plugin (kernel 61, generation 15 or newer): edge bundling of the ties in the Mata matrix __nwplot_FE
// (x1 y1 x2 y2), the polylines in the Mata matrix __nwplot_FB (x of the points, then y). Without any plugin the Mata code is used by the caller.
capture program drop _nwplot_fdeb_plugin
program _nwplot_fdeb_plugin
	syntax , par(string)
	mata: st_local("__pp", NativeGraphAvailable() ? NativeGraphPluginPath() : "")
	mata: st_local("__nties", strofreal(rows(__nwplot_FE), "%18.0g"))
	local __orig = c(frame)
	capture frame drop __nwplot_fdeb
	frame create __nwplot_fdeb
	frame change __nwplot_fdeb
	capture noisily {
		qui set obs `__nties'
		forvalues __j = 1/4 {
			qui gen double v`__j' = .
		}
		mata: st_store((1::`__nties'), ("v1", "v2", "v3", "v4"), __nwplot_FE)
		capture program nwgraph_native, plugin using(`"`__pp'"')
		scalar __nwg_ver = .
		capture plugin call nwgraph_native v1 v2 v3 v4, "100 0 0 0 0"
		if scalar(__nwg_ver) >= . | scalar(__nwg_ver) < 15 {
			di "{err}{p 0 0 2}layout(, bundle) needs the compiled plugin of this version of nwcommands for your platform; the installed one is older. See {help nwinstall}.{p_end}"
			exit 601
		}
		scalar __nwg_status = .
		scalar __nwg_rows = .
		scalar __nwg_cols = .
		// the last number is the number of threads: the processors Stata may use (1 in Stata/BE and /SE)
		plugin call nwgraph_native v1 v2 v3 v4, "61 0 `__nties' `par' `c(processors)'"
		if scalar(__nwg_status) == 2 {
			di "{err}layout(, bundle): not enough memory for the computation."
			exit 900
		}
		if scalar(__nwg_status) != 0 | scalar(__nwg_rows) >= . {
			di "{err}{p 0 0 2}layout(, bundle): the bundling parameters are not valid for the native routine (points per tie must be a whole number, at most 4094).{p_end}"
			exit 198
		}
		local __nc = scalar(__nwg_cols)
		local __vl "v1 v2 v3 v4"
		local __ov ""
		forvalues __j = 1/`__nc' {
			local __v = 4 + `__j'
			qui gen double v`__v' = .
			local __vl "`__vl' v`__v'"
			local __ov "`__ov' v`__v'"
		}
		plugin call nwgraph_native `__vl', "99 0 0 `__nc'"
		mata: __nwplot_FB = st_data((1::`__nties'), tokens("`__ov'"))
	}
	local __rc = _rc
	frame change `__orig'
	capture frame drop __nwplot_fdeb
	capture scalar drop __nwg_ver __nwg_status __nwg_rows __nwg_cols
	if `__rc' exit `__rc'
end

capture program drop _nwp_bundleopt
// bundleopt(): the parameters of edgebundle::edge_bundle_force() (names as in R) and scale() (the layout is multiplied by it before the
// bundling, default 10); returns r(par) = K C P P_rate S I I_rate compatibility_threshold eps
program _nwp_bundleopt, rclass
	syntax [, K(real 1) C(integer 6) P(integer 1) P_rate(real 2) S(real 0.04) I(integer 50) I_rate(string) COMPatibility_threshold(real 0.6) EPS(real 1e-8) SCale(real 10) SAVE(string)]
	if "`i_rate'" == "" local i_rate = 2/3
	capture confirm number `i_rate'
	if _rc {
		capture local i_rate = `i_rate'
		if _rc | missing(real("`i_rate'")) {
			di "{err}bundleopt(): {bf:i_rate()} must be a number"
			exit 198
		}
	}
	if `i_rate' < 0 {
		di "{err}bundleopt(): {bf:i_rate()} must not be negative"
		exit 198
	}
	if `eps' <= 0 {
		di "{err}bundleopt(): {bf:eps()} must be positive"
		exit 198
	}
	foreach v in k s p_rate scale {
		if ``v'' <= 0 {
			di "{err}bundleopt(): {bf:`v'()} must be positive"
			exit 198
		}
	}
	if `c' < 1 | `p' < 1 | `i' < 1 {
		di "{err}bundleopt(): {bf:C()}, {bf:P()} and {bf:I()} must be positive integers"
		exit 198
	}
	return local par "`k', `c', `p', `p_rate', `s', `i', `i_rate', `compatibility_threshold', `eps'"
	return scalar scale = `scale'
	local save = subinstr(`"`save'"', char(34), "", .)
	return local save `"`save'"'
end

capture program drop nwplotsplines
program nwplotsplines
	syntax, unbend(string) arrow(string) y1(string) x1(string) y2(string) x2(string) bend(string) splines(string) 

	tempvar l llid rad mult1 mult2 mult3 alpha beta x3n y3n x3 x4 y3 y4 xtemp ytemp r gamma delta lid alphaX
	gen `l' = sqrt((`x1' - `x2')^2 + (`y1' - `y2')^2)
	gen `rad' = `bend'* `l'

	gen `mult1' = 1 - 2 * (`x2' > `x1')
	replace `mult1' = 1 - 2 * (`y2' > `y1') if `x1' == `x2'
	gen `mult2' = 1 - 2 * (`y2' > `y1')
	replace `mult2' = 1 - 2 * (`x2' > `x1') if `y1' == `y2'

	gen `alpha' = (acos(abs(`x2' - `x1')/`l'))
	replace `alpha' = acos(1) if `alpha' == .
	gen `beta' = _pi / 2 + `alpha'

	gen `x3n' = (`x1' + 1/2 * (`x2' - `x1')) 
	gen `x3' = `x3n' + `mult1' * cos(`beta') * `rad'
	gen `y3n' = (`y1' + 1/2 * (`y2' - `y1'))  
	gen `y3' = `y3n' + `mult2' * sin(`beta') * `rad'

	gen `r' = sqrt(`rad'^2 + (1/2*`l')^2)	
	gen `mult3' = 2 * (`x3' > `x1') - 1
	gen `gamma' =  `beta' + `mult3' * acos(`rad'/`r') 
	gen `delta' =  `beta' - `mult3' * acos(`rad'/`r') 
	
	gen `lid'  = _n
	expand `splines' if `unbend' !=1
	bys `lid': gen `llid' = _n
	gen `alphaX' = `delta' + (`gamma' - `delta') * (`llid' - 1)/(`splines' -1)
	gen `x4' = `x3' + `mult1'* cos(`alphaX' + _pi) * `r'
	gen `y4' = `y3' + `mult2'*sin(`alphaX' + _pi) * `r' 

	replace `x2' = `x4' if `unbend' != 1
	replace `y2' = `y4' if `unbend' != 1
	replace `x1' = `x4'[_n-1] if `unbend' != 1
	replace `y1' = `y4'[_n-1] if `unbend' != 1
	drop if `llid' == 1 & `unbend'!=1
	replace `arrow' = (`llid' == `splines') if (`arrow' != 1) & (`mult1' == 1)
	replace `arrow' = 1 if (`llid' == 2) & (`mult1' == - 1)
	
	gen `xtemp' = `x1'
	gen `ytemp' = `y1'
	replace `x1' = `x2' if (`llid' == 2) & (`mult1' == - 1)
	replace `y1' = `y2' if (`llid' == 2) & (`mult1' == - 1)
	replace `x2' = `xtemp' if (`llid' == 2) & (`mult1' == - 1)
	replace `y2' = `ytemp' if (`llid' == 2) & (`mult1' == - 1)
end

capture mata: mata drop fruchtrein()
capture mata: mata drop nwp_frucht_native()
capture mata: mata drop getTieCoordinates()
capture mata: mata drop nwp_loops()
capture mata: mata drop _nwedit_expandundirected()
capture mata: mata drop _nwplot_binedgecolor()
mata:
// edgeimport() for undirected networks: the page holds one row per
// undirected tie (the (i,j) with i<=j); give both (i,j) and (j,i) rows of
// the plot's tie list the value of that row.
string colvector _nwedit_expandundirected(string colvector v, real matrix topo)
{
	transmorphic A
	real colvector key, kept
	string colvector out
	real scalar i, mx
	mx = max(topo[.,1] \ topo[.,2]) + 1
	key = rowmin(topo[.,1..2]) :* mx + rowmax(topo[.,1..2])
	kept = selectindex(topo[.,1] :<= topo[.,2])
	A = asarray_create("real", 1)
	for (i=1; i<=rows(kept); i++) asarray(A, key[kept[i]], v[i])
	out = J(rows(topo), 1, "")
	for (i=1; i<=rows(topo); i++) out[i] = asarray(A, key[i])
	return(out)
}

// edgecolor() with a continuous network: cut the non-zero tie values into
// nb equal-width classes 0..nb-1 (0 = no tie stays 0 as well; the caller adds 1
// afterwards) and return the class ranges as locals.
void _nwplot_binedgecolor(real scalar nb)
{
	external real matrix __nwplot_edgecolormat
	real matrix b, nz
	real scalar lo, hi, k, present
	string scalar keys, labs
	nz = (__nwplot_edgecolormat :!= 0) :& (__nwplot_edgecolormat :< .)
	lo = min(select(vec(__nwplot_edgecolormat), vec(nz)))
	hi = max(select(vec(__nwplot_edgecolormat), vec(nz)))
	b = J(rows(__nwplot_edgecolormat), cols(__nwplot_edgecolormat), 0)
	if (hi > lo) {
		b = floor((__nwplot_edgecolormat :- lo) :/ (hi - lo) :* nb)
		b = b :* (b :< nb) :+ (nb-1) :* (b :>= nb)
	}
	b = b :* nz
	keys = ""
	for (k=0; k<nb; k++) {
		present = sum(nz :& (b :== k))
		if (present > 0) {
			keys = keys + " " + strofreal(k+1)
			st_local("_ecbin_lo_" + strofreal(k+1), strofreal(lo + k*(hi-lo)/nb, "%9.3g"))
			st_local("_ecbin_hi_" + strofreal(k+1), strofreal(lo + (k+1)*(hi-lo)/nb, "%9.3g"))
		}
	}
	__nwplot_edgecolormat = b
	st_local("_ecbin_keys", strtrim(keys))
}
// selfloops: the polygons of the loops, one row per segment: start x, y, end x, y, tie value, colour group, width value,
// arrow marker (1 on the last segment). P: the network (the diagonal holds the loops), Coord0: node coordinates in layout
// units, EC/ES: colour and width matrices as for getTieCoordinates(); defec: the colour group of a tie without colour value.
// The loop is a circle beside the node, on the side away from the centre of the picture, cut off where it meets the node.
real matrix nwp_loops(real matrix P, real matrix Coord0, real colvector nsize, real matrix EC, real matrix ES,
	real scalar sizefactor, real scalar doarrows, real scalar arrowgap, real scalar defec, real scalar nseg)
{
	real matrix C, L
	real colvector idx
	real rowvector cen, u
	real scalar k, i, j, R, Re, rl, c, phi, ds, de, a0, a1, t0, t1, nrm, v, ec, es
	C = (Coord0 :* 100) :* 0.9 :+ 5
	cen = mean(C)
	idx = selectindex((diagonal(P) :!= 0) :& (diagonal(P) :< .))
	L = J(rows(idx) * nseg, 8, .)
	for (k = 1; k <= rows(idx); k++) {
		i = idx[k]
		v = P[i, i]
		u = C[i, .] - cen
		nrm = sqrt(u[1]^2 + u[2]^2)
		if (nrm < 1e-9) u = (0, 1)
		else u = u / nrm
		R = nsize[i] * sizefactor
		Re = (doarrows ? R + arrowgap : R)
		rl = 3 + 0.8 * R
		c = R + 0.55 * rl
		phi = atan2(-u[2], -u[1])
		ds = acos(max((-1, min((1, (rl^2 + c^2 - R^2) / (2 * rl * c))))))
		de = acos(max((-1, min((1, (rl^2 + c^2 - Re^2) / (2 * rl * c))))))
		a0 = phi + ds
		a1 = phi + 2 * pi() - de
		ec = EC[i, i]
		if (ec >= .) ec = defec
		es = ES[i, i]
		if (es >= .) es = 1
		for (j = 1; j <= nseg; j++) {
			t0 = a0 + (a1 - a0) * (j - 1) / nseg
			t1 = a0 + (a1 - a0) * j / nseg
			L[(k - 1) * nseg + j, .] = (C[i, 1] + c * u[1] + rl * cos(t0), C[i, 2] + c * u[2] + rl * sin(t0),
				C[i, 1] + c * u[1] + rl * cos(t1), C[i, 2] + c * u[2] + rl * sin(t1), v, ec, es, (j == nseg))
		}
	}
	return(L)
}

real matrix function getTieCoordinates(
	real matrix Coord, real matrix size, real matrix List, real matrix EColMat, real matrix ESizMat, real scalar sizefactor, real scalar doarrows, real scalar arrowgap)
{
	real matrix 	TC
	real scalar 	rad, i, radius, x1, y1, x2, y2, x3, y3, An, Op, Hy, cos_theta, sin_theta
	
	radius = ((size):* sizefactor) :+ arrowgap
	Coord = Coord :*100
	Coord = (Coord :*0.9) :+ 5
	TC = J(rows(List),8,.)

	for(i=1;i<=rows(TC);i++){
		rad = radius[List[i,2],1] 
		if (doarrows==0) {
			rad = 0
		}
		TC[i,1] = Coord[List[i,1],1] //start x of tie i
		TC[i,2] = Coord[List[i,1],2] //start y of tie i
		TC[i,3] = Coord[List[i,2],1] //end x of tie i
		TC[i,4] = Coord[List[i,2],2] //end y of tie i
		TC[i,5] = List[i,3] //value of tie
		TC[i,6] = List[i,4]
		TC[i,7] = EColMat[List[i,1],List[i,2]]
		TC[i,8] = ESizMat[List[i,1],List[i,2]] 
		
		//adjust end point of arrow for node size
		x1 = TC[i,1]
		y1 = TC[i,2]
		x2 = TC[i,3]
		y2 = TC[i,4]
		An = y2 - y1
		Op = x2 - x1
		Hy = sqrt(An*An + Op*Op)
		cos_theta = Op / Hy
		sin_theta = An / Hy
		x3 = x2 - (cos_theta*rad)
		y3 = y2 - (sin_theta*rad)
		TC[i,3] = x3
		TC[i,4] = y3
	}
	return(TC)	
}	
end

/*************************************
*	Obtain color for plotting
*************************************/
// interactive/importcoords()/edgeimport() companion helpers (nwedit_
// template.html). Builds one local macro per distinct value in Mata
// group-index vector `groupvec' (ncolor/nsymbol/edgecolor), named
// "<prefix>_<idx>", holding the corresponding row's value from Mata
// string vector `valuevec' -- c_local'd into the CALLING program's scope
// (same c_local convention unw_defs.ado already uses for its own
// constant-like locals). Any single representative row sharing a group
// index is used, since a legend edit in the browser is always applied to
// every node/edge sharing a group at once (buildLegend/applyLegendEdit in
// nwplot_template.html), so every row sharing a group already carries an
// identical override value.
// _nwedit_cmdline: splits an nwplot call into the network, if/in and the options other than those of the
// interactive page (interactive, noopen, fname()), of exporting (export(), exportopt(), replace), of
// saving or reading coordinates (generate(), nodexy(), importcoords(), edgeimport()) and of nwmovie
// (movieexport()). The page's Save do-file button completes the call with nodexy(), importcoords() and
// edgeimport().
capture program drop _nwedit_cmdline
program def _nwedit_cmdline, rclass
	syntax [anything(name=netname)] [if] [in] [, interactive PICTOgrams(string) NOOpen fname(string) GENerate(string) IMPORTCOORDS(string) EDGEIMPORT(string) nodexy(string) movieexport(string) EXPORT(string) EXPORTOPT(string) replace *]
	return local net `"`netname'"'
	return local ifin `"`if' `in'"'
	return local opt `"`options'"'
end

// the pictograms of the interactive view (ICONS in nwplot_template.html); r(names) is the list in lower case, blanks
// or commas between the names, "." (or none) for a group that keeps its shape
capture program drop _nwedit_pictonames
program def _nwedit_pictonames, rclass
	local known "person woman man child senior couple family group house building factory school hospital bank church shop briefcase laptop phone envelope document book chat car airplane flag star heart shield lightbulb tree paw fish"
	local list = lower(subinstr(`"`0'"', ",", " ", .))
	local out ""
	foreach w of local list {
		if "`w'" == "none" local w "."
		local ok : list posof "`w'" in known
		if !`ok' & "`w'" != "." {
			di `"{err}{p 0 0 2}{bf:`w'} is not a pictogram. The pictograms are: `known' (and {bf:.} to keep the shape of a group).{p_end}"'
			exit 198
		}
		local out "`out' `w'"
	}
	return local names = trim("`out'")
end

capture program drop _nwedit_buildgroupmap
program def _nwedit_buildgroupmap
	syntax, groupvec(string) valuevec(string) prefix(string)
	mata: _nwedit_distinct = uniqrows(`groupvec')
	mata: st_numscalar("_nwedit_ngroups", rows(_nwedit_distinct))
	local ngroups = _nwedit_ngroups
	forvalues gi = 1/`ngroups' {
		mata: st_local("_nwedit_g", strofreal(_nwedit_distinct[`gi',1]))
		mata: st_local("_nwedit_repidx", strofreal(selectindex(`groupvec':==_nwedit_distinct[`gi',1])[1]))
		mata: st_local("_nwedit_val", `valuevec'[`_nwedit_repidx',1])
		c_local `prefix'_`_nwedit_g' `"`_nwedit_val'"'
	}
	mata: mata drop _nwedit_distinct
	scalar drop _nwedit_ngroups
end

// Resolves N arbitrary Stata colorstyle tokens (e.g. "scheme p1", a literal
// color name, a literal "r g b" triplet, ...) to literal "r g b" (0-255)
// triplets, by asking Stata's own graphics engine to actually draw and
// export them, then reading the RGB straight out of the resulting EPS
// (plain-text PostScript -- colors appear as "/Ssrgb {r g b} def"
// immediately before each marker's own draw ops). This is the only
// reliable way to resolve a scheme-relative token like "scheme p1" for ANY
// active scheme (including custom user schemes) without hand-parsing
// .scheme/.style files, which only works for schemes already known about.
//
// Batched into ONE combined draw+export+parse call for however many tokens
// are needed, rather than one throwaway graph per token (the original,
// simpler design) - one-graph-per-token visibly flashed Stata's real graph
// window once per distinct color/edgecolor group, in rapid succession,
// ahead of the real plot (confirmed directly: invisible in batch-mode
// testing, since there's no GUI graph window there at all; reported by the
// user as "several windows opening and closing quickly" once tested from a
// real interactive session). `nodraw` looked like the fix but broke graph
// export outright in batch mode ("could not find Graph window", r(693)) -
// nodraw apparently skips creating a renderable surface at all when
// there's no display, not just the on-screen show step, so it isn't a
// viable fix either alone or combined with an explicit name(). Batching
// sidesteps the conflict entirely: still one real (displayed) draw, but
// only ONE flash total regardless of how many tokens are being resolved,
// and it still works headless.
//
// Caller contract: stage the N input tokens into _nwedit_batchtok1..
// _nwedit_batchtok<n> before calling (matches this file's own
// _nwedit_buildgroupmap/_nwedit_colormap_<idx> indirect-local convention);
// resolved values come back the same way, in _nwedit_batchrgb1..
// _nwedit_batchrgb<n>, c_local'd into the caller's own scope.
capture program drop _nwedit_resolvecolorstylebatch
program def _nwedit_resolvecolorstylebatch
	// mode(marker) [default]: resolves node-fill tokens ("scheme p<n>")
	// via mcolor() on a scatter marker, parsing /Ssrgb {r g b} def + a
	// following "Scc" (Stata's circle-marker draw op) out of the EPS.
	//
	// mode(line): resolves edge-line tokens ("scheme p<n>line") via
	// lcolor() on an actual line segment (pcspike), parsing /Slrgb
	// {r g b} def + a following "Sln" (Stata's straight-line draw op)
	// instead. This split is NOT cosmetic - confirmed directly that
	// mcolor() does not correctly resolve "p<n>line" tokens at all (it
	// silently falls back to some other, wrong color - observed
	// concretely as edges coming out in the SAME red as node fill colors
	// whenever mode(marker) was used for edge tokens too, the earlier
	// version's actual bug). "p<n>line" is a line-context scheme
	// reference; it only resolves correctly when asked for in a
	// genuinely line-drawing context, matching how nwplot's own real
	// edge rendering already asks for it via lcolor(), never mcolor().
	// plots(): the FULLY-ASSEMBLED twoway subcommand string, built by the
	// CALLER (referencing whichever of _nwedit_x/_nwedit_y or _nwedit_x1/
	// _nwedit_x2/_nwedit_y this program generates below, per mode) - NOT
	// built from tokens staged into caller-side locals for this program
	// to read back internally, which was this program's own original
	// design and is fundamentally broken: a called ado program cannot see
	// its CALLER's local macros at all (confirmed directly - even a
	// single bare `_nwedit_batchtok1' reference, no indirection, no
	// nested quoting, came back completely empty inside this program).
	// That silently fed empty/invalid color specs to mcolor()/lcolor(),
	// which Stata quietly falls back to a POSITIONAL default color for
	// (matching "p<n>" by the marker's own sequence position) - a fallback
	// that happens to coincide with the correct answer for ordinary
	// sequential node-group resolution (indistinguishable from working),
	// but diverges for anything else, which is exactly how the edge-color
	// version of this same bug first surfaced (p1line's positional
	// fallback is p1's own red, not p1line's real gray). Building the
	// command text in the caller instead sidesteps the whole problem -
	// r(col_fill)/r(edgecol) are ordinary return values, not a cross-
	// program local reference, so there's no scope boundary to cross.
	syntax, n(int) scheme(string) plots(string) [mode(string)]
	if "`mode'" == "" local mode "marker"

	tempfile _nwedit_eps
	// preserve does not bring back the graph scheme
	local _nwedit_userscheme = c(scheme)
	preserve
	qui drop _all
	qui set obs `n'
	qui set scheme `scheme'
	if "`mode'" == "line" {
		qui gen _nwedit_x1 = (_n - 1) * 3
		qui gen _nwedit_x2 = (_n - 1) * 3 + 2
		qui gen _nwedit_y = 1
	}
	else {
		qui gen _nwedit_x = _n
		qui gen _nwedit_y = 1
	}
	// name()'d and closed immediately below rather than left under Stata's
	// default graph name - before nwplot's own main plot was given its own
	// distinct name (_nwplot_interactive, see the `interactive' block),
	// that main plot happened to reuse/overwrite this same default-named
	// graph, so this throwaway one was never actually seen on its own.
	// Once the main plot got its own name, this one was left orphaned as a
	// separate, empty-looking leftover window - a real regression this
	// program introduced for anyone using {opt interactive}, since every
	// resolved color/edgecolor group runs through here.
	qui twoway `plots', legend(off) xlabel(none) ylabel(none) xtitle("") ytitle("") name(_nwedit_colorresolve, replace)
	qui graph export "`_nwedit_eps'", replace as(eps)
	capture graph close _nwedit_colorresolve
	restore
	qui set scheme `_nwedit_userscheme'

	if "`mode'" == "line" {
		local _nwedit_defpat "/Slrgb {"
		local _nwedit_drawop "Sln"
	}
	else {
		local _nwedit_defpat "/Ssrgb {"
		local _nwedit_drawop "Scc"
	}

	tempname _nwedit_epsfh
	file open `_nwedit_epsfh' using "`_nwedit_eps'", read
	local _nwedit_current ""
	local _nwedit_idx = 0
	local _nwedit_recorded = 1
	file read `_nwedit_epsfh' _nwedit_line
	while r(eof) == 0 {
		if strpos(`"`_nwedit_line'"', "`_nwedit_defpat'") > 0 {
			local _nwedit_start = strpos(`"`_nwedit_line'"', "{") + 1
			local _nwedit_close = strpos(`"`_nwedit_line'"', "}")
			local _nwedit_current = substr(`"`_nwedit_line'"', `_nwedit_start', `_nwedit_close' - `_nwedit_start')
			// NOT every color redefinition corresponds to one of this
			// program's own markers/lines - the EPS also carries
			// incidental ones (e.g. a white background-related color-
			// state set) that never get consumed by any following draw
			// op at all. Counting a "new element" here unconditionally
			// (this program's own prior version) silently ate an index
			// slot for such a phantom entry, shifting every real element
			// after it by one and dropping the last one's color entirely
			// (confirmed directly). Only mark a color "pending" here; the
			// index itself only advances where it's actually consumed,
			// below.
			local _nwedit_recorded = 0
		}
		// substr(...)!="/" excludes the "/Scc {"/"/Sln {"-style PROCEDURE
		// DEFINITION line (PostScript boilerplate, appears once near the
		// top of every EPS this program exports) from matching this check
		// - it contains the draw-op name as a substring same as a real
		// draw call does. Real draw calls look like "1568 11757 318 0 1
		// Scc " or "17171 12808 17171 12808 Sln" - numbers first, never a
		// leading "/".
		if strpos(`"`_nwedit_line'"', "`_nwedit_drawop'") > 0 & substr(`"`_nwedit_line'"', 1, 1) != "/" & `_nwedit_recorded' == 0 & "`_nwedit_current'" != "" {
			// mode(marker): each marker draws 2 Scc calls (fill+stroke)
			// off the SAME Ssrgb def; `_nwedit_recorded' (reset only on a
			// fresh color def, not after each draw op) takes just the
			// first of the pair. mode(line) draws exactly one Sln per
			// segment, so this guard is a no-op there but harmless.
			local _nwedit_idx = `_nwedit_idx' + 1
			local _nwedit_r : word 1 of `_nwedit_current'
			local _nwedit_g : word 2 of `_nwedit_current'
			local _nwedit_b : word 3 of `_nwedit_current'
			local _nwedit_r = round(`_nwedit_r' * 255)
			local _nwedit_g = round(`_nwedit_g' * 255)
			local _nwedit_b = round(`_nwedit_b' * 255)
			c_local _nwedit_batchrgb`_nwedit_idx' "`_nwedit_r' `_nwedit_g' `_nwedit_b'"
			local _nwedit_recorded = 1
		}
		file read `_nwedit_epsfh' _nwedit_line
	}
	file close `_nwedit_epsfh'
end

// Builds the interactive HTML page's inline node/edge data and assembles
// the final self-contained file. Done entirely in Mata, and specifically
// via fread()/fwrite() (byte-count based) rather than any line-oriented
// text function (Stata's own `file read`, or Mata's line-oriented fget()):
// confirmed directly, while building this feature, that cytoscape.min.js
// contains lines up to ~229,000 characters, and BOTH `file read` (aborts
// with "invalid syntax") and fget() (silently truncates at 32,768 chars,
// corrupting the file with no error at all) fail on lines that long.
// nsize/ncolor/nsymbol/nlabel/edgecolor read here are the same plotting-
// dataset variables the real twoway graph is built from a few lines below
// (st_store'd in by this same program a little earlier) - this renders
// what nwplot actually resolved, it does not recompute anything.
capture mata: mata drop _nwedit_viewmap()
capture mata: mata drop _nwedit_num()
capture mata: mata drop _nwedit_buildjson()
capture mata: mata drop _nwedit_slurpfile()
capture mata: mata drop _nwedit_buildinteractivehtml()
capture mata: mata drop nwp_heads()
capture mata: mata drop nwp_spokes()
capture mata: mata drop _nwedit_join()
capture mata: mata drop _nwedit_jsstr()
capture mata: mata drop _nwedit_writejson()
mata:
// the spokes of nwp_heads() as segments (x1, y1, x2, y2), for the renderer of Stata 18 (polylines are slow there)
real matrix nwp_spokes(real matrix R)
{
	real colvector sel
	real matrix P

	sel = selectindex(R[., 1] :< .)
	P = R[sel, .]
	P = (P[(1::rows(P) / 2) :* 2 :- 1, .], P[(1::rows(P) / 2) :* 2, .])
	return(P)
}

// Arrowheads for the ties of one class (value tv, edge colour ec) of a large directed network, as polylines in
// data coordinates (a fan of spokes from the tip to the back edge), with a missing row after
// each head. Size and shape follow pcarrow of Stata in the default graph: the head is 17.5 x msize pixels long and
// 19.5 x msize wide, the notch 17.5 x barbsize deep, in a graph 2800 pixels wide where one unit of the data is ppu
// pixels. D holds sx, sy, ex, ey, value, edgesize, edgecolor, arrow, drawonce.
real matrix nwp_heads(real matrix D, real scalar tv, real scalar ec, real scalar ppu, real scalar ms, real scalar bs, real scalar m, real scalar lwpx)
{
	real colvector sel, len, ux, uy
	real matrix S, R, P
	real scalar i, k, n, L, hw, dp, np
	real rowvector tip, u, nrm, b1, b2, nt, q

	sel = selectindex(D[., 5] :!= 0 :& D[., 9] :== 1 :& D[., 8] :== 1 :& D[., 7] :== ec :& abs(D[., 6] :- tv) :/ (abs(tv) + 1) :< 1e-6)
	n = rows(sel)
	if (n == 0) return(J(0, 2, .))
	S = D[sel, .]
	// the lines (lwpx pixels wide in a graph of 2800) add half their width all around: the outline is drawn inside
	L = 17.5 * ms / ppu - lwpx / 2 / ppu
	hw = 9.75 * ms / ppu - lwpx / 2 / ppu
	dp = 17.5 * bs / ppu
	np = 2 * m + 1
	R = J(n * (2 * np + 1), 2, .)
	P = J(np, 2, .)
	for (i = 1; i <= n; i++) {
		tip = (S[i, 3], S[i, 4])
		u = (S[i, 3] - S[i, 1], S[i, 4] - S[i, 2])
		if (u[1] == 0 & u[2] == 0) u = (1, 0)
		u = u :/ sqrt(u[1]^2 + u[2]^2)
		nrm = (-u[2], u[1])
		b1 = tip - L * u + hw * nrm
		b2 = tip - L * u - hw * nrm
		nt = tip - dp * u
		for (k = 0; k <= m; k++) P[k + 1, .] = b1 + (nt - b1) * k / m
		for (k = 1; k <= m; k++) P[m + 1 + k, .] = nt + (b2 - nt) * k / m
		for (k = 1; k <= np; k++) {
			R[(i - 1) * (2 * np + 1) + 2 * k - 1, .] = tip
			R[(i - 1) * (2 * np + 1) + 2 * k, .] = P[k, .]
		}
	}
	return(R)
}

// the pieces joined with commas, in two levels (blocks of 256): appending piece by piece to one growing
// string copies it every time and is quadratic in the size of the page
string scalar _nwedit_join(string colvector p)
{
	real scalar i, j, n, nb
	string colvector blk
	string scalar r

	n = rows(p)
	if (n == 0) return("")
	nb = ceil(n / 256)
	blk = J(nb, 1, "")
	for (i=1; i<=nb; i++) {
		j = min((i * 256, n))
		blk[i] = invtokens(p[|(i-1)*256+1 \ j|]', ",")
	}
	return(invtokens(blk', ","))
}

// a number in the page's data: a missing value (of color(), size() or symbol()) is written as the fallback, never
// as "." (which is not valid JavaScript)
string scalar _nwedit_num(real scalar v, real scalar fallback)
{
	return(strofreal(v < . ? v : fallback))
}

// Viewer canvas mapping of the node coordinates (nx, ny of the plotting dataset). The page places a node at
// 1000 x unit px. The layouts of nwplot give units between 0 and 1.5 and are kept as they are; coordinates
// on another scale (nodexy() in degrees, metres, ... or a very small extent) are shifted to the origin and
// scaled uniformly (aspect ratio kept) so that the larger extent is 1.5 units (1,500 px). Returns
// (rescaled 0/1, min x, min y, scale, node size multiplier): the multiplier is 1 for the unchanged
// layouts, and for rescaled coordinates it adapts the default node size to the node density (spacing of
// the nodes if spread evenly over the canvas: size = 0.3 x spacing, between 8 and 34 px).
real rowvector _nwedit_viewmap(real scalar nn)
{
	real colvector xv, yv
	real scalar minx, maxx, miny, maxy, span, scale, w, h, spacing, k

	xv = (st_data((1::nn), "nx") :/ 100 :- 0.05) :/ 0.9
	yv = (st_data((1::nn), "ny") :/ 100 :- 0.05) :/ 0.9
	if (nn < 2) return((0, 0, 0, 1, 1))
	minx = min(xv); maxx = max(xv); miny = min(yv); maxy = max(yv)
	if (minx >= . | miny >= .) return((0, 0, 0, 1, 1))
	span = max((maxx - minx, maxy - miny))
	if (span <= 0) return((0, 0, 0, 1, 1))
	if (span >= 0.5 & span <= 3 & minx >= -1 & miny >= -1 & maxx <= 4 & maxy <= 4) return((0, 0, 0, 1, 1))
	scale = 1.5 / span
	w = max(((maxx - minx) * scale, 0.15))
	h = max(((maxy - miny) * scale, 0.15))
	spacing = 1000 * sqrt(w * h / nn)
	k = min((max((0.3 * spacing / 22.4, 8 / 22.4)), 34 / 22.4))
	return((1, minx, miny, scale, k))
}

// Split out of what used to be _nwedit_buildinteractivehtml()'s own body
// (harmonisation: nwmovie's own real-world-data movie player, see
// _nwopenviewer.ado's header for the sibling refactor) - this half does
// only the resolved-node/edge JSON construction, with no template/
// vendored-JS/file-output concern at all, so nwmovie's movieexport()
// path (_nwedit_writejson() below) can reuse it directly without paying
// for or depending on the interactive HTML page's own assembly.
// bordercolor() / borderwidth(): the JSON fields of node i ("" without a ring); ratio = width of the ring / size of the node
string scalar _nwedit_border(real scalar i)
{
	real scalar cls, ratio
	string scalar q, col

	if (_st_varindex("__nwp_bc") >= .) return("")
	cls = st_data(i, "__nwp_bc")
	if (cls <= 0 | cls >= .) return("")
	q = char(34)
	col = st_local("_nwedit_bcolor_" + strofreal(cls))
	if (col == "") col = "#444444"
	ratio = st_data(i, "__nwp_bw") / (st_data(i, "nsize") * strtoreal(st_local("_nwedit_nodefactor_b")) * 2)
	if (ratio >= .) return("")
	return(q + "border_color" + q + ":" + q + col + q + "," + q + "border_ratio" + q + ":" + _nwedit_num(ratio, 0) + ",")
}

string scalar _nwedit_borderlegend()
{
	real scalar i, n
	string scalar q, out, lbl

	n = strtoreal(st_local("_nwedit_bl_n"))
	if (n >= . | n <= 0) return("")
	q = char(34)
	out = ""
	for (i = 1; i <= n; i++) {
		lbl = subinstr(subinstr(st_local("_nwedit_bl_label_" + strofreal(i)), char(92), ""), q, "")
		out = out + (i > 1 ? "," : "") + "{" + q + "label" + q + ":" + q + lbl + q + "," +
			q + "color" + q + ":" + q + st_local("_nwedit_bl_color_" + strofreal(i)) + q + "," +
			q + "ratio" + q + ":" + _nwedit_num(strtoreal(st_local("_nwedit_bl_ratio_" + strofreal(i))), 0) + "}"
	}
	return(q + "border_legend" + q + ":[" + out + "],")
}

string scalar _nwedit_buildjson(real scalar nn, real scalar nties,
		real scalar doarrows, real scalar htmlnodefactor, real scalar isdirected,
		real scalar hasnodelegend, real scalar hasedgelegend,
		real scalar hassizelegend, real scalar sizelegendn)
{
	real colvector nxv, nyv, nsizev, ncolorv, nsymbolv, edgecolorv, recipv, edgewv, esv, nomiss
	real rowvector vmap
	string colvector nlabelv
	real matrix topology
	string colvector npieces, epieces
	string scalar json, lbl, colorstr, shapestr, q, grouplbl, shapelbl, edgegrouplbl, sizelbl
	real scalar i, cg, sg, ecg, fromidx, toidx, sizepx, nemitted
	// plotmat is created by ordinary top-level `mata: plotmat = ...` code
	// earlier in this same program (_nwtomata.ado's own assignment, called
	// from nwplot.ado's "Get network data" section) -- a compiled function
	// body does not automatically see a variable from that enclosing
	// interactive scope the way another top-level `mata:` block would;
	// it must be declared `external` here, or it resolves to an empty,
	// never-assigned local of the same name (confirmed directly: omitting
	// this crashed NumElist() with a conformability error, since it was
	// being handed a 0x0 matrix).
	external real matrix __nwplot_plotmat

	q = char(34)

	nxv = st_data((1::nn), "nx")
	nyv = st_data((1::nn), "ny")
	nsizev = st_data((1::nn), "nsize")
	ncolorv = st_data((1::nn), "ncolor")
	nsymbolv = st_data((1::nn), "nsymbol")
	nlabelv = st_sdata((1::nn), "nlabel")

	// a node without a coordinate (nodexy()) is marked: the page does not draw it or its ties, but keeps
	// its row in the files it saves (importcoords() and edgeimport() go by row)
	nomiss = (nxv :>= .) :| (nyv :>= .)

	// node coordinates on the viewer canvas (see _nwedit_viewmap())
	vmap = _nwedit_viewmap(nn)
	nxv = (nxv :/ 100 :- 0.05) :/ 0.9
	nyv = (nyv :/ 100 :- 0.05) :/ 0.9
	if (vmap[1] == 1) {
		nxv = (nxv :- vmap[2]) :* vmap[4]
		nyv = (nyv :- vmap[3]) :* vmap[4]
	}

	json = "{" +
		q+"directed"+q+":"+(isdirected ? "true" : "false")+"," +
		q+"label_font"+q+":"+strofreal(8 * vmap[5])+"," +
		q+"label_scale"+q+":"+st_local("_nwedit_labscale")+"," +
		q+"has_node_legend"+q+":"+(hasnodelegend==1 ? "true" : "false")+"," +
		q+"has_edge_legend"+q+":"+(hasedgelegend==1 ? "true" : "false")+"," +
		q+"has_size_legend"+q+":"+(hassizelegend==1 ? "true" : "false")+"," +
		_nwedit_borderlegend() +
		(st_local("_nwedit_edgeopacity") == "" ? "" : q+"edge_opacity"+q+":"+_nwedit_num(strtoreal(st_local("_nwedit_edgeopacity")) / 100, 0)+",") +
		q+"size_legend"+q+":["
	// Independent of the per-node loop below -- a fixed, small list of
	// {label, size_px} entries built from the `_nwedit_sizelegend_*' locals
	// nwplot.ado stashed just before this call (__nwp_nsizerow-derived, so
	// already in the same CSS-px scale `sizepx' below computes per node).
	for (i=1; i<=sizelegendn; i++) {
		sizelbl = subinstr(subinstr(st_local("_nwedit_sizelegend_label_" + strofreal(i)), char(92), ""), q, "")
		json = json + "{" +
			q+"label"+q+":"+q+sizelbl+q+"," +
			q+"size_px"+q+":"+strofreal(strtoreal(st_local("_nwedit_sizelegend_px_" + strofreal(i)))) +
			"}"
		if (i < sizelegendn) json = json + ","
	}
	json = json + "]," +
		q + "nodes" + q + ":["
	npieces = J(nn, 1, "")
	for (i=1; i<=nn; i++) {
		cg = ncolorv[i]
		sg = nsymbolv[i]
		colorstr = st_local("_nwedit_htmlcolor_" + strofreal(cg))
		shapestr = st_local("_nwedit_htmlshape_" + strofreal(sg))
		// a node without a colour or shape value: grey circle
		if (colorstr == "") colorstr = "#999999"
		if (shapestr == "") shapestr = "ellipse"
		// real Stata legend text (colorlabels'/symbollabels' own
		// _getvaluelabel-resolved strings, captured into these locals
		// alongside nwplot's own legend construction) when the network has
		// a real color()/symbol() grouping variable; falls back to a plain
		// "Group N" when there isn't one (matching the case where nwplot's
		// own static plot shows no legend either, e.g. the default
		// single-dummy-group network).
		grouplbl = st_local("_nwedit_colorlabel_" + strofreal(cg))
		if (grouplbl == "") grouplbl = "Group " + strofreal(cg)
		grouplbl = subinstr(subinstr(grouplbl, char(92), ""), q, "")
		shapelbl = st_local("_nwedit_symbollabel_" + strofreal(sg))
		if (shapelbl == "") shapelbl = "Group " + strofreal(sg)
		shapelbl = subinstr(subinstr(shapelbl, char(92), ""), q, "")
		lbl = subinstr(subinstr(nlabelv[i], char(92), ""), q, "")
		// nsize*htmlnodefactor*2 mirrors the real plot's own tempsiz_node
		// formula (nwplot.ado's node-draw loop) exactly, giving a value
		// already on the same relative scale nwplot itself renders with;
		// *7 brings that into a comfortable CSS-pixel range for cytoscape
		// (empirically tuned against the default no-size()-option case:
		// nsize=80, nodefactor defaults to 1/50, giving ~22px -- an earlier
		// *4 gave ~13px, reported as visibly too small once actually
		// viewed in a real browser rather than just checked numerically).
		sizepx = nsizev[i] * htmlnodefactor * 2 * 7
		npieces[i] = "{" + _nwedit_border(i) + (nomiss[i] ? q+"missing"+q+":true," : "") +
			q+"id"+q+":"+q+"n"+strofreal(i)+q+"," +
			q+"label"+q+":"+q+lbl+q+"," +
			q+"group"+q+":"+q+"grp"+strofreal(cg)+q+"," +
			q+"group_label"+q+":"+q+grouplbl+q+"," +
			q+"shape_label"+q+":"+q+shapelbl+q+"," +
			q+"color"+q+":"+q+colorstr+q+"," +
			q+"shape"+q+":"+q+shapestr+q+"," +
			q+"pictogram"+q+":"+q+(st_local("_nwedit_pictoby") == "" ? "" : st_local("_nwedit_picto_" + strofreal(st_local("_nwedit_pictoby") == "shape" ? sg : cg)))+q+"," +
			q+"size"+q+":"+_nwedit_num(sizepx, 22)+"," +
			q+"color_group"+q+":"+_nwedit_num(cg, 0)+"," +
			q+"shape_group"+q+":"+_nwedit_num(sg, 0)+"," +
			q+"x"+q+":"+_nwedit_num(nxv[i], 0)+"," +
			q+"y"+q+":"+_nwedit_num(nyv[i], 0) +
			"}"
	}
	json = json + _nwedit_join(npieces) 
	json = json + "]," + q+"edges"+q+":["

	if (nties > 0) {
		edgecolorv = st_data((1::nties), "edgecolor")
		recipv = st_data((1::nties), "recip")
		topology = NumElist(__nwplot_plotmat)
		// edgesize(): the page maps the tie values linearly onto line
		// widths 1..8 px (largest |value| = 8); the width slider is a
		// multiplier on top. Without edgesize(), or when all ties have the
		// same value, every tie keeps the plain 3 px.
		edgewv = J(nties, 1, 3)
		if (st_local("_nwedit_hasedgesize") == "1") {
			esv = abs(st_data((1::nties), "edgesize"))
			if (max(esv) > min(esv) & max(esv) > 0) {
				edgewv = 1 :+ (st_local("__nwp_autoes") == "1" ? 5 : 7) :* esv :/ max(esv)
			}
		}
		nemitted = 0
		epieces = J(nties, 1, "")
		for (i=1; i<=nties; i++) {
			ecg = edgecolorv[i]
			fromidx = topology[i,1]
			toidx = topology[i,2]
			// plotmat is symmetric for an undirected network (there's no
			// "direction" to store asymmetrically), so NumElist finds BOTH
			// (i,j) and (j,i) for every undirected tie and marks both
			// recip=1 (since onenet[i,j]!=0 & onenet[j,i]!=0 is trivially
			// true whenever the matrix is symmetric) - confirmed directly:
			// a 10-node undirected test network exported 26 edges for 13
			// real ties, every single one flagged recip=true, rendering as
			// two overlapping curved arcs per tie. nwplot's own REAL static
			// plot has an explicit guard for exactly this (nwplot.ado:740:
			// arcstyle forced to "straight" whenever directed=="false",
			// regardless of the recip flag) - undirected ties never
			// curve, and the resulting doubled straight lines are
			// invisible on top of each other. Cytoscape has no equivalent
			// free pass for doubled edges, so here they're skipped
			// outright (fromidx>toidx half of each undirected pair) rather
			// than drawn twice and merely left uncurved.
			if (isdirected == 0 & fromidx > toidx) continue
			colorstr = st_local("_nwedit_htmledgecolor_" + strofreal(ecg))
			shapestr = st_local("_nwedit_htmledgestyle_" + strofreal(ecg))
			edgegrouplbl = st_local("_nwedit_edgecolorlabel_" + strofreal(ecg))
			if (edgegrouplbl == "") edgegrouplbl = "Group " + strofreal(ecg)
			edgegrouplbl = subinstr(subinstr(edgegrouplbl, char(92), ""), q, "")
			nemitted = nemitted + 1
			epieces[nemitted] = "{" + (nomiss[fromidx] | nomiss[toidx] ? q+"missing"+q+":true," : "") +
				q+"id"+q+":"+q+"e"+strofreal(nemitted)+q+"," +
				q+"source"+q+":"+q+"n"+strofreal(fromidx)+q+"," +
				q+"target"+q+":"+q+"n"+strofreal(toidx)+q+"," +
				q+"edgegroup"+q+":"+q+"grp"+strofreal(ecg)+q+"," +
				q+"edgegroup_label"+q+":"+q+edgegrouplbl+q+"," +
				q+"color"+q+":"+q+colorstr+q+"," +
				q+"style"+q+":"+q+shapestr+q+"," +
				q+"width"+q+":"+_nwedit_num(edgewv[i], 1)+"," +
				q+"arrow"+q+":"+(doarrows==1 ? "true" : "false")+"," +
				q+"recip"+q+":"+((isdirected==1 & recipv[i]==1) ? "true" : "false")+"," +
				q+"edgecolor_group"+q+":"+_nwedit_num(ecg, 0) +
				"}"
		}
		if (nemitted > 0) json = json + _nwedit_join(epieces[|1 \ nemitted|])
	}
	json = json + "]}"
	return(json)
}

// Byte-based slurp (fread(), not fget()/`file read') - required for
// cytoscape.min.js, whose minified lines run up to ~229,000 characters;
// both Stata's own `file read' and Mata's line-oriented fget() fail on
// lines that long (the latter silently truncates at 32,768 chars, with
// no error at all). Shared by both wrappers below.
string scalar _nwedit_slurpfile(string scalar path)
{
	string scalar s, chunk
	transmorphic fh

	s = ""
	fh = fopen(path, "r")
	chunk = fread(fh, 1000000)
	while (chunk != J(0,0,"")) {
		s = s + chunk
		chunk = fread(fh, 1000000)
	}
	fclose(fh)
	return(s)
}

// a JavaScript string literal (for the page's STATA_CMD): backslashes, double quotes and line ends escaped,
// and "</" broken up so that the text cannot close the page's script element
string scalar _nwedit_jsstr(string scalar t)
{
	t = subinstr(t, char(92), char(92) + char(92))
	t = subinstr(t, char(34), char(92) + char(34))
	t = subinstr(t, char(10), " ")
	t = subinstr(t, char(13), " ")
	t = subinstr(t, "</", "<" + char(92) + "/")
	return(char(34) + t + char(34))
}

void _nwedit_buildinteractivehtml(string scalar tplpath, string scalar jspath,
		string scalar outpath, real scalar nn, real scalar nties,
		real scalar doarrows, real scalar htmlnodefactor, real scalar isdirected,
		real scalar hasnodelegend, real scalar hasedgelegend,
		real scalar hassizelegend, real scalar sizelegendn)
{
	string scalar json, tpl, vjs
	transmorphic fh

	json = _nwedit_buildjson(nn, nties, doarrows, htmlnodefactor, isdirected,
		hasnodelegend, hasedgelegend, hassizelegend, sizelegendn)
	tpl = _nwedit_slurpfile(tplpath)
	vjs = _nwedit_slurpfile(jspath)

	tpl = subinstr(tpl, "__NWEDIT_CYTOSCAPE__", vjs)
	tpl = subinstr(tpl, "__NWEDIT_DATA__", json)
	tpl = subinstr(tpl, "__NWEDIT_STATACMD__", "{" + _nwedit_jsstr("netname") + ": " + _nwedit_jsstr(st_local("_nwedit_cmd_net")) + ", " + _nwedit_jsstr("ifin") + ": " + _nwedit_jsstr(strtrim(st_local("_nwedit_cmd_ifin"))) + ", " + _nwedit_jsstr("options") + ": " + _nwedit_jsstr(strtrim(st_local("_nwedit_cmd_opt"))) + "}")

	fh = fopen(outpath, "w")
	fwrite(fh, tpl)
	fclose(fh)
}

// nwmovie's own hook (movieexport() option, added alongside noopen) -
// writes just the resolved node/edge JSON _nwedit_buildjson() produces,
// with none of the template/vendored-JS/full-HTML-page overhead above;
// nwmovie calls `nwplot <net>, interactive noopen movieexport(path)` once
// per network in its own sequence and reads this file back directly.
void _nwedit_writejson(string scalar outpath, real scalar nn, real scalar nties,
		real scalar doarrows, real scalar htmlnodefactor, real scalar isdirected,
		real scalar hasnodelegend, real scalar hasedgelegend,
		real scalar hassizelegend, real scalar sizelegendn)
{
	string scalar json
	transmorphic fh

	json = _nwedit_buildjson(nn, nties, doarrows, htmlnodefactor, isdirected,
		hasnodelegend, hasedgelegend, hassizelegend, sizelegendn)
	fh = fopen(outpath, "w")
	fwrite(fh, json)
	fclose(fh)
}
end

capture program drop _getcolorstyle
program def _getcolorstyle
	syntax [, i(string) j(string) mlcolor(string) mlwidth(string) colorpalette(string) symbolpalette(string) edgecolorpalette(string) edgepatternpalette(string) scheme(string)]

	mata: st_rclear()
	local i = `i' - 1
	local j = `j' - 1
	
	// symbol of node
	if ("`symbolpalette'" != ""){
		local symbolpalette_length : word count `symbolpalette'
		local k  = mod(`j', `symbolpalette_length') + 1
		local symbol : word `k' of `symbolpalette' 
	}
	else {
		local symbol `"scheme p`=`j'+1'"'
	}


	if "`scheme'" == "sj" & "`edgepatternpalette'" == "" {
		local edgepatternpalette "dash solid dot dash solid"
	}
	
	// pattern of edge
	if "`edgepatternpalette'" != "" {
		local edgepatternpalette_length : word count `edgepatternpalette'
		local m  = mod(`i', `edgepatternpalette_length') + 1
		local edgepattern : word `m' of `edgepatternpalette'
	}
	else {
		//local edgepattern = "solid"	
		local edgepattern `"scheme p`=`i'+1'linepattern"'
	}
	
	// color of edge
	if "`edgecolorpalette'" != "" {
		local edgecolorpalette_length : word count `edgecolorpalette'
		local j  = mod(`i', `edgecolorpalette_length') + 1
		local edgecol : word `j' of `edgecolorpalette' 
	}
	else {
		local edgecol `"scheme p`=`i'+1'line"'
		/*
		if (strpos("s1mono s2mono sj s1manual s2manual", "") != 0){
			local edgecol `"scheme p`=`i'+2'"'
		}*/
	}
	
	// color of node
	if "`colorpalette'" != "" {
		local colorpalette_length : word count `colorpalette'
		local j  = mod(`i', `colorpalette_length') + 1
		local col_fill : word `j' of `colorpalette' 
	}
	else {
		local col_fill `"scheme p`=`i'+1'"'
	}
	// nodes without a value of color()
	if "$NWP_greyi" != "" {
		if `i' + 1 == real("$NWP_greyi") local col_fill "gs12"
	}

	
	if "`mlcolor'" == "" {
		local col_line = "`col_fill'"
	}
	else {
		local col_line "`mlcolor'"
	}
	
	if "`mlwidth'" == "" {
		mata: st_global("r(line_width)", "vthin")
	}
	else {
		mata: st_global("r(line_width)", "`mlwidth'")
	}
	// a colour written as three numbers with commas (102,194,165, optionally followed by *intensity) is an RGB colour
	foreach __nwp_cv in col_fill col_line edgecol {
		if regexm(`"``__nwp_cv''"', "^([0-9]+),([0-9]+),([0-9]+)(\*[0-9.]+)?$") {
			local __nwp_r1 = regexs(1)
			local __nwp_r2 = regexs(2)
			local __nwp_r3 = regexs(3)
			local __nwp_r4 ""
			if regexm(`"``__nwp_cv''"', "(\*[0-9.]+)$") {
				local __nwp_r4 = regexs(1)
			}
			local `__nwp_cv' `"`__nwp_r1' `__nwp_r2' `__nwp_r3'`__nwp_r4'"'
		}
	}
	mata: st_global("r(edgepattern)", "`edgepattern'")
	mata: st_global("r(edgecol)", "`edgecol'")
	mata: st_global("r(col_fill)", "`col_fill'")
	mata: st_global("r(col_line)", "`col_line'")
	mata: st_global("r(symbol)", "`symbol'")
end


/*************************************
*	Network layouts functions (Mata)
*************************************/

capture mata: mata drop NumElist()
mata:
real matrix NumElist(matrix onenet){
	real scalar nodes, i
	real matrix id, full, c1, c2, value, c3, from, to, res
	nodes = rows(onenet)
	id = range(1,nodes,1)
	full = J(nodes, nodes, 1)
	c1=colshape(full:* id,1)
	c2=colshape(full:*(id'),1)
	value=colshape(onenet,1)
	c3 = value:/value
	_editmissing(c3,0)
	
	from = select(c1,c3)
	to = select(c2,c3)
	res = J(rows(from),4,0)
	// BUGFIX: on a network with zero ties anywhere (e.g. a single-node
	// network, where no off-diagonal pair can even exist), `from'/`to'
	// are genuinely 0x0 empty matrices - but `res[.,1]' is a 0x1
	// selection (0 rows still expects 1 column), and assigning a 0x0
	// matrix into a 0x1 target is itself a Mata conformability error,
	// even though both sides have zero elements. `res' is already the
	// correct (empty) result in this case, so the assignment is both
	// unnecessary and unsafe - skipped entirely when there is nothing
	// to assign.
	if (rows(from) > 0) {
		res[.,1] = from
		res[.,2] = to
		res[.,3] = select(value, c3)

		for (i = 1; i <= rows(from); i++) {
			res[i,4] = onenet[res[i,1], res[i,2]] != 0 & onenet[res[i,2], res[i,1]] != 0
		}
	}
	return(res)
}
end

// Attempt to implement spring embedder... but sth does not work yet :-(
capture mata: mata drop fruchtreinlayout()
mata:
real matrix function fruchtreinlayout(real matrix M, real scalar Iter)
{
	real matrix Pos, Pos_up, v_disp
	real scalar F_repulsion, F_attraction, e1,e2, i, u, v, W, L, area, V, temperature, k ,v_pos ,e1_pos, e2_pos, delta
	
	W = 1
	L = 1
	area = W * L
	V = rows(M)
	Pos = runiform(V,2)
	F_repulsion = J(V,2,0)
	F_attraction = J(V,2,0)
	
	temperature = 1/10 * W	
	k = sqrt(area/V)
	
	temperature = 0
	
	for(i=1;i<= Iter;i++){
		// calculate repulsive force
		for(v=1;v<=V;v++){
			v_disp = J(1,2,0)
			for(u=1;u<=V;u++){
				if (v!=u) {
					delta = Pos[v,.] - Pos[u,.]
					v_disp = v_disp + (delta :/ abs(delta)) :* ((J(1,2,1):*(k,k)) :/ abs(delta))  
				}
			}

			F_repulsion[v,.] = v_disp
		}

		Pos_up = F_repulsion
		// calculate attractive force
		for(e1=1;e1<=V;e1++){
			for(e2=1;e2<=V;e2++){
				if (M[e1,e2]!=0){		
					delta = Pos[e1,.] - Pos[e2,.]
					//delta
					e1_pos = Pos_up[e1,.] - (delta :/abs(delta)) :* ( (abs(delta):* abs(delta)):/ k)
					e2_pos = Pos_up[e2,.] + (delta :/abs(delta)) :* ( (abs(delta):* abs(delta)):/ k)		
					Pos_up[e1,.] = e1_pos
					Pos_up[e2,.] = e2_pos
				
				}
			}
		}
		// limit displacement
		for (v=1;v<=V;v++){
			delta = Pos_up[v,.] - Pos[v,.]	
			Pos[v,1] = Pos[v,1] + (delta[1,1] / abs(delta[1,1])) * min((abs(delta[1,1]), temperature))
			Pos[v,2] = Pos[v,2] + (delta[1,2] / abs(delta[1,2])) * min((abs(delta[1,2]), temperature))
			
			
			Pos[v,1] = min(( W, max((- W, Pos[v,1]))))
			Pos[v,2] = min(( L, max(( - L, Pos[v,2]))))
			
		}
		
		// reduce temperature linerarly
		temperature = temperature - (1 / 3)*temperature
	}
	return(Pos)
}
end

capture mata: mata drop mmdslayout()
mata:
real matrix function mmdslayout(real matrix G)
{
	real matrix 	D, sCoord, Coord
	string scalar 	dMat, sMat
	real scalar ScaleFactor, rc, CoordMin1, CoordMin2, CoordMax1, CoordMax2

	Coord  =  circlelayout(rows(G))
	if (rows(G) == 2) {
		Coord[1,1] = 0.5
		Coord[2,1] = 0.5
		Coord[1,2] = 0.75
		Coord[2,2] = 0.25
	}

	D = distance(G) //compute distances
	_diag(D,0)
	
	/*
	// correct for two nodes having the same distance scores to all others
	for (i = 1; i< rows(D); i++) {
		for (j = i;j<=rows(D); j++){
			thisrow = J(1,cols(D),1)
			thisrow[1,i] = 0
			thisrow[1,j] = 0
			diff = select(D[i,.],thisrow) - select(D[j,.],thisrow)
			if ((sum(abs(diff)) == 0) & (i != j)){
				
				//dd_i = (J(1,i,1),J(1, (cols(D) - i),.5)) 
				//dd_j = (J(1,j,0),J(1, (cols(D) - j),.5))
				//D[i,j] = 3
				//D[j,i] = 3
				//D_i =  D[i,.] :* ((uniform(1,cols(D)):*0.5):+0.75)
				/*
				D[i,.] = D[i,.]:+ dd_i
				D[.,i] = D[.,i]:+ (dd_i)'
				D[j,.] = D[j,.]:+ dd_j
				D[.,j] = D[.,j]:+ (dd_j)'*/
				//D[i,j] = 3.2
				//D[j,i] = 3.2
				
				//D[i,.] = D[i,.] :+ J(1,cols(D), .5)
				//D[.,i] = D[.,i] :+ J(cols(D),1, .7)
				//D[j,.] = D[j,.] :+ J(1,cols(D), .8)
				//D[.,j] = D[.,j] :+ J(cols(D),1, .8)
				//D[i,.] = D_i
				//D[.,i] = D_i'
			}
		}
	}
	_diag(D,0)*/
	
	dname = st_tempname()
	ehold = st_tempname()
	st_matrix(dname, D) 	    //Distance mat to stata under a temporary name
	// compute MDS coordinates in stata; the user's estimation results are set aside meanwhile
	stata("_estimates hold " + ehold + ", nullok")
	rc = _stata( "  mdsmat " + dname + ",  force noplot method(classical)", 1)
				//" di `test_rc")
	if (rc == 0) {
		Coord = st_matrix("e(Y)") 
		CoordMin1 = min(Coord[.,1])
		CoordMin2 = min(Coord[.,2])
		Coord[.,1] = (Coord[.,1] :- CoordMin1)
		Coord[.,2] = (Coord[.,2] :- CoordMin2)
	
		CoordMax1 = max(Coord[.,1])
		CoordMax2 = max(Coord[.,2])
		Coord[.,1] = (((Coord[.,1] :/ CoordMax1))) 
		Coord[.,2] = (((Coord[.,2] :/ CoordMax2)))
	}
	stata("_estimates unhold " + ehold)
	st_matrix(dname, J(0, 0, .))
	return(Coord)
}
end

capture mata: mata drop correctCoordClash()
mata: 
real matrix function correctCoordClash(real matrix Coord, real matrix net, real scalar b, real scalar prox){ 
	real matrix Coord_new, Ck, Ci
	real scalar i,j,k,x,y, angle
	Coord_new = Coord
	for(i = 1 ; i <= rows(Coord); i++) {
		for(j = (i + 1) ; j <= rows(Coord); j++) {
			//abs(Coord[i,1] - Coord[j,1])
			//abs(Coord[i,2] - Coord[j,2])
			//"next"
			if ((abs(Coord[i,1] - Coord[j,1]) <= prox) & (abs(Coord[i,2] - Coord[j,2]) <= prox)){
				Coord[i,1]
				Coord[j,1]				

			//& (Coord[i,2] == Coord[j,2])) {
				for (k = 1; k <= cols(net); k++) {
					if (net[k,i] != 0) {
						Ck = Coord[k,.]
						Ci = Coord[i,.]
						x = Ck[1,1] - Ci[1,1]
						y = Ck[1,2] - Ci[1,2]
						angle = atan2(y,x)
						Coord_new[i,2] = Coord_new[i,2] - sin(angle) * b
						Coord_new[i,1] = Coord_new[i,1] + cos(angle) * b
						Coord_new[j,2] = Coord_new[j,2] + sin(angle) * b
						Coord_new[j,1] = Coord_new[j,1] - cos(angle) * b
					}
				}
			}
		}
	}
	return(Coord_new)
}
end

capture mata: mata drop netplotmds()
mata:
real matrix function netplotmds(real matrix G, real scalar MaxIt)
{
        real matrix     D, sCoord, Coord
        string scalar   dMat, sMat
        real scalar ScaleFactor, rc, maxSX, maxSY, maxX, minX, maxY, minY, num_isol, maxYY, k,i, nonisolates 
        
		G = (G + G') :/ (G + G')
		_editmissing(G, 0)
		_diag(G,0)
		
        Coord  =  J(rows(G),2,.)
        sCoord = jumble(circlelayout(rows(G))) //circle coordinates as starting positions for mds
	    maxSX = max(sCoord[,1])
		maxSY = max(sCoord[,2])
		
        D = distance(G) //compute distances
        _diag(D,0)
		
        st_matrix(dMat=st_tempname(),D)         //Distance mat to stata under tempname
        st_matrix(sMat=st_tempname(),sCoord)    //Distance mat to stata under tempname

        // compute MDS coordinates in stata
        rc = _stata(  "qui mdsmat " + 
                dMat + 
                ", noplot method(modern) initialize(from(" + 
                sMat + 
                ")) iterate("+strofreal(MaxIt)+")" )
        
        if (rc!=0) {
                errprintf("mds computation failed \n")
                exit(rc)
        }

        Coord = st_matrix("e(Y)")       //pull coordinates back into mata
        st_matrix(dMat, J(0, 0, .))
        st_matrix(sMat, J(0, 0, .))
        
        // rescale coordinates to fit inside circle layout
		
		nonisolates = (rowsum(G):!= 0)
		
		maxX = max(select(Coord[.,1], nonisolates))
		minX = min(select(Coord[.,1], nonisolates))
		maxY = max(select(Coord[.,2], nonisolates))
		minY = min(select(Coord[.,2], nonisolates))

		Coord[,1] = (nonisolates :*(Coord[,1]:-minX) :* (1 / (maxX-minX)) :+ 0.25) :+ ((nonisolates:==0) :* Coord[,1])
		Coord[,2] = (nonisolates :*(Coord[,2]:-minY) :* (1 / (maxY-minY))) :+ ((nonisolates:==0):*Coord[,2])
		
		num_isol = sum( nonisolates:==0)
		maxYY = max(Coord[,2])
		
		k = 1
		for ( i = 1; i <= rows(G); i++) {
			if (nonisolates[i] == 0) {
			   Coord[i,1]=1.5
			   Coord[i,2]= (k / num_isol)
			   k = k + 1
			}
		}
		
        return(Coord)
}
end


// distance() and circlelayout() now live in unw_core.do, compiled into
// lib/lnwcommands.mlib - moved there so nwmovie.ado's own per-wave
// transitioning layout can reach kklayout() (which depends on both)
// reliably from a different .ado file. Calls below resolve against
// those shared definitions.

capture mata: mata drop nwp_findnode()
capture mata: mata drop nwp_spectral()
capture mata: mata drop nwp_morelayouts()
mata:
// number of the node called name; 0 when there is none
real scalar nwp_findnode(string colvector names, string scalar name)
{
	real scalar i

	for (i = 1; i <= rows(names); i++) if (names[i] == name) return(i)
	return(0)
}

// spectral layout: for every component the eigenvectors of its Laplacian for the second and third smallest
// eigenvalue, each component in a cell of its own (largest first). Nodes with the same neighbours can coincide.
real matrix nwp_spectral(real matrix A)
{
	real colvector comp, set, v, size, o, todo
	real matrix    C, B, V, X
	real rowvector L
	real scalar    n, i, j, k, m, nc, side, row, col, h

	n = rows(A)
	comp = J(n, 1, 0)
	nc = 0
	for (i = 1; i <= n; i++) {
		if (comp[i]) continue
		comp[i] = ++nc
		todo = i
		for (h = 1; h <= rows(todo); h++) {
			set = select((1::n), (A[todo[h], .]' :!= 0) :& (comp :== 0))
			if (rows(set)) {
				comp[set] = J(rows(set), 1, nc)
				todo = todo \ set
			}
		}
	}
	size = J(nc, 1, 0)
	for (i = 1; i <= n; i++) size[comp[i]] = size[comp[i]] + 1
	o = order((-size, (1::nc)), (1, 2))
	side = ceil(sqrt(nc))
	C = J(n, 2, 50)
	for (k = 1; k <= nc; k++) {
		set = select((1::n), comp :== o[k])
		m = rows(set)
		X = J(m, 2, 0.5)
		if (m == 2) X = (0, 0.5 \ 1, 0.5)
		if (m > 2) {
			B = A[set, set]
			symeigensystem(diag(rowsum(B)) - B, V = ., L = .)
			for (j = 1; j <= 2; j++) {
				v = V[., m - j]
				if (max(v) < -min(v)) v = -v
				if (max(v) - min(v) > 1e-9) X[., j] = (v :- min(v)) :/ (max(v) - min(v))
			}
		}
		col = mod(k - 1, side)
		row = floor((k - 1) / side)
		C[set, .] = (100 / side) :* (0.1 :+ 0.8 :* X) :+ (col * 100 / side, row * 100 / side)
	}
	return(C)
}

// layouts star, shell, spiral, random and spectral, as coordinates in [0, 100]. M is the adjacency matrix (the
// direction and the value of a tie do not matter here), center the middle node of a star (0: most neighbours),
// ord the order of the nodes along the spiral
real matrix nwp_morelayouts(string scalar kind, real matrix M, real scalar center, real colvector ord)
{
	real scalar    n, i, k, inner, r, a
	real matrix    A, C, V
	real colvector d, o, v, set
	real rowvector L

	n = rows(M)
	A = (editmissing(M, 0) :!= 0)
	A = (A :| A')
	_diag(A, 0)
	d = rowsum(A)
	C = J(n, 2, 50)

	if (kind == "star") {
		if (!center) center = order((-d, (1::n)), (1, 2))[1]
		set = select((1::n), (1::n) :!= center)
		for (k = 1; k <= rows(set); k++) {
			a = 2 * pi() * k / rows(set)
			C[set[k], .] = (50 + 50 * cos(a), 50 + 50 * sin(a))
		}
	}
	else if (kind == "shell") {
		// the third of the nodes with most neighbours on an inner circle, the rest on an outer one
		o = order((-d, (1::n)), (1, 2))
		inner = max((1, ceil(n / 3)))
		for (k = 1; k <= n; k++) {
			if (k <= inner) {
				r = (inner == 1 ? 0 : 22)
				a = 2 * pi() * k / inner
			}
			else {
				r = 50
				a = 2 * pi() * (k - inner) / (n - inner)
			}
			C[o[k], .] = (50 + r * cos(a), 50 + r * sin(a))
		}
	}
	else if (kind == "spiral") {
		// Archimedean spiral with about equal steps along the curve
		for (k = 1; k <= n; k++) {
			a = sqrt(4 * pi() * k)
			r = 50 * sqrt(k / n)
			C[ord[k], .] = (50 + r * cos(a), 50 + r * sin(a))
		}
	}
	else if (kind == "random") {
		C = 100 :* runiform(n, 2)
	}
	else if (kind == "spectral") C = nwp_spectral(A)
	return(C)
}
end

capture mata: mata drop gridlayout()
mata:
real matrix function gridlayout(real scalar N,  real scalar cols0)
{
	real scalar cols

	real colvector 	V, C
	real matrix 	Coord
	real scalar CoordMax1, CoordMax2, rows

	V= (1::N)
	// more columns than nodes: one row of N columns
	cols = (cols0 > N ? N : cols0)
	rows = ceil(N / cols)
	
	Coord=J(N,2,.)
	if (cols > 1) Coord[.,1] = J(N,1,100) :- floor((V:-1) :/rows) :* (100 / (cols - 1))
	else Coord[.,1] = J(N,1,100)
	
	Coord[.,2] = mod(V, rows)
	
	Coord[.,2] = editvalue(Coord[.,2],0,rows)
    Coord[.,2] = J(N,1,100) :- ((Coord[.,2] :- 1) :* (100 / (rows - 1)))
	
	if (rows == 1) {
		Coord[.,2] = J(N, 1, 0.5)
	}
	CoordMax1 = max(Coord[.,1])
	CoordMax2 = max(Coord[.,2])
	Coord[.,1] = (((Coord[.,1] :/ CoordMax1)))
	Coord[.,2] = (((Coord[.,2] :/ CoordMax2)))
	Coord[.,1] = Coord[.,1] * 1.5
	
	return(Coord)
}



// The iterations of the force-directed layout in kernel 62 of the nwgraph plugin (generation 16 or newer).  Pos holds the start; when
// the plugin did the work (returns 1) it holds the result, otherwise (returns 0: no plugin, an older one, two nodes coincide) it is untouched
// and the interpreted loop runs.  wt = 1: the attraction along a tie is multiplied by the tie value.
real scalar nwp_frucht_native(real matrix M, real matrix Pos, real scalar Iter, real scalar wt)
{
	real scalar n, m, j, junk, nobs, ok
	real colvector nz
	real matrix T, R
	string scalar origframe

	if (st_global("NW_NOFASTKERNELS") != "") return(0)
	if (nwg_comb_version() < 16) return(0)
	n = rows(M)
	if (n < 2 | n > 40000) return(0)
	// the pairs e1 < e2 with a tie (a missing value counts as a tie, as in the interpreted `M[e1,e2] != 0')
	nz = selectindex(vec((M :!= 0) :& (lowertriangle(J(n, n, 1), 0)' :== 1) :& (J(n, n, 1) :- diag(J(n, 1, 1)) :== 1)))
	m = length(nz)
	T = J(0, 3, 1)
	if (m > 0) T = (mod(nz :- 1, n) :+ 1, floor((nz :- 1) :/ n) :+ 1, J(m, 1, 1))
	if (wt & m > 0) T[., 3] = vec(M)[nz]
	nz = .
	// the interpreted loop takes the ties row by row (e1 ascending, then e2 ascending)
	if (m > 0) T = T[order(T[., 1..2], (1, 2)), .]
	origframe = st_framecurrent()
	stata("capture frame drop __nwgraph_comb")
	stata("frame create __nwgraph_comb")
	st_framecurrent("__nwgraph_comb")
	nobs = max((2 * n, m, 1))
	st_addobs(nobs)
	junk = st_addvar("double", ("v1", "v2", "v3", "v4"))
	if (m > 0) st_store((1::m), ("v1", "v2", "v3"), T)
	st_store((1::(2 * n)), "v4", (Pos[., 1] \ Pos[., 2]))
	st_numscalar("__nwg_status", .)
	stata("capture program nwgraph_native, plugin using(" + char(34) + NativeGraphPluginPath() + char(34) + ")")
	R = J(0, 0, .)
	if (_stata("plugin call nwgraph_native v1 v2 v3 v4, " + char(34) + "62 " + strofreal(n) + " " + strofreal(m) + " " + strofreal(Iter) + char(34), 1) == 0) {
		if (st_numscalar("__nwg_status") == 0) {
			junk = st_addvar("double", ("v5", "v6"))
			if (_stata("plugin call nwgraph_native v1 v2 v3 v4 v5 v6, " + char(34) + "99 0 0 2" + char(34), 1) == 0) R = st_data((1::n), ("v5", "v6"))
		}
	}
	st_framecurrent(origframe)
	stata("capture frame drop __nwgraph_comb")
	if (rows(R) == n & cols(R) == 2) {
		Pos = R
		return(1)
	}
	return(0)
}

real matrix function fruchtrein(real matrix M, real scalar Iter)
{
 real matrix Pos, Disp
 real vector delta
 real scalar radius, i, v,u,e1,e2,W, L, area, V, temperature, k, r
 W = 2
 L = 2
 area =  W*L
 radius= min((W,L))/2 
 V = rows(M)
 Pos = runiform(V,2):-.5  
 Pos[.,1]=floor(W):*runiform(V,1):-W/2 // Initial random position W
 Pos[.,2]=floor(L):*runiform(V,1):-L/2 // Initial random position L
 Disp = J(V,2,0)
 temperature = W/3
 k = sqrt(area/V)
 // the iterations in compiled code when the plugin is there (same start, same numbers)
 if (nwp_frucht_native(M, Pos, Iter, 0)) return(Pos)


	
 for(i=1;i<= Iter;i++){
 
// calculate repulsive force
	for(v=1;v<=V;v++){
	  for(u=1;u<=V;u++){
		if (v!=u) {
		 delta = Pos[v,.] - Pos[u,.]
		 Disp[v,.] = Disp[v,.] + (delta / norm(delta)) * ((k^2)/norm(delta))
		 }
	  }
	}

// calculate attractive force
	for(e1=1;e1<=V;e1++){
	   for(e2=e1+1;e2<=V;e2++){
		 if (M[e1,e2]!=0){		
		  delta = Pos[e1,.] - Pos[e2,.]
		  Disp[e1,.] = Disp[e1,.] - (delta /norm(delta)) * ( (norm(delta)* norm(delta))/ k)
		  Disp[e2,.] = Disp[e2,.] + (delta /norm(delta)) * ( (norm(delta)* norm(delta))/ k)		
		 }
	   }
	}

// Limit the maximum displacement to the temperature t
		for(v=1;v<=V;v++){
		   Pos[v,.]=Pos[v,.]+(Disp[v,.]/norm(Disp[v,.])*min((norm(Disp[v,.]),temperature)))
		   if (norm(Pos[v,.])>radius) Pos[v,.]=radius*Pos[v,.]/(norm(Pos[v,.]))
		   }
// Reduce temperature
    temperature = temperature - temperature/10
 }
return(Pos)
}

end

// Kamada-Kawai layout (layout(kk)): kklayout() itself, and its
// distance()/circlelayout() dependencies, now live in unw_core.do,
// compiled into lib/lnwcommands.mlib - moved there so nwmovie.ado's own
// per-wave transitioning layout can call kklayout() directly (with its
// optional warm-start `Start' argument) from a different .ado file. A
// Mata function defined inline inside one .ado file's own mata: block
// is not reliably callable from a different .ado file's own Mata code,
// even after the defining file has been auto-loaded via a real command
// call earlier in the same session - confirmed directly, and this is
// this package's own established fix for that (see NWdef and friends).

// Stress-majorization layout (layout(stress)), after graphlayouts::layout_with_stress():
// minimises  sum_{i<j} w_ij (|x_i - x_j| - d_ij)^2  with w_ij = 1/d_ij^2 and d_ij the shortest-path distance of the
// (symmetrised, unweighted) network. Start: classical multidimensional scaling of d plus a small deterministic jitter
// (R: igraph::layout_with_mds + runif(-0.1, 0.1), set.seed(42); here a fixed Park-Miller sequence, so the result is
// the same on every run and does not touch Stata's random-number stream). A sweep moves all nodes at once (Jacobi
// update, as graphlayouts' stress_major); the iteration stops when the relative change of the stress is below tol or after Iter sweeps.
// Components are laid out separately and packed like graphlayouts does (smallest first, left to right, a new row
// when the row is wider than 30 units); a component of one node is a point, of two nodes two points 1 apart.
// The sum of the stress of the components, in graph-distance units, is left in the Stata scalar __nwp_stress.
capture mata: mata drop stresslayout()
capture mata: mata drop _nwp_stress_comp()
capture mata: mata drop _nwp_pm_jitter()
capture mata: mata drop _nwp_pdist()
capture mata: mata drop _nwp_bfs_dist()
capture mata: mata drop _nwp_bfs_cols()
capture mata: mata drop _nwp_stress_start()
capture mata: mata drop _nwp_stress_native()
capture mata: mata drop arclayout()
capture mata: mata drop nwp_arcstretch()
capture mata: mata drop chordlayout()
capture mata: mata drop hivelayout()
capture mata: mata drop _nwp_rank()
mata:
real colvector _nwp_pm_jitter(real scalar n, real scalar seed)
{
	real colvector u
	real scalar i, x
	u = J(n, 1, 0)
	x = seed
	for (i = 1; i <= n; i++) {
		x = mod(16807 * x, 2147483647)
		u[i] = x / 2147483647
	}
	return(u)
}

// shortest-path distances from every node of an undirected 0/1 matrix (breadth-first search); . when not reachable
real matrix _nwp_bfs_dist(real matrix A)
{
	real scalar n, s, head, tail, v, k
	real matrix D
	real colvector queue, nb
	pointer(real colvector) vector adj
	n = rows(A)
	adj = J(1, n, NULL)
	for (v = 1; v <= n; v++) adj[v] = &(selectindex(A[v, .]'))
	D = J(n, n, .)
	queue = J(n, 1, 0)
	for (s = 1; s <= n; s++) {
		D[s, s] = 0
		queue[1] = s
		head = 1
		tail = 1
		while (head <= tail) {
			v = queue[head]
			head++
			nb = *adj[v]
			for (k = 1; k <= rows(nb); k++) {
				if (D[s, nb[k]] >= .) {
					D[s, nb[k]] = D[s, v] + 1
					tail++
					queue[tail] = nb[k]
				}
			}
		}
	}
	return(D)
}

// shortest-path distances from the nodes piv of an undirected 0/1 matrix: column c holds the distances from piv[c] (= D[., piv[c]])
real matrix _nwp_bfs_cols(real matrix A, real colvector piv)
{
	real scalar n, s, c, head, tail, v, k
	real matrix D
	real colvector queue, nb, dc
	pointer(real colvector) vector adj
	n = rows(A)
	adj = J(1, n, NULL)
	for (v = 1; v <= n; v++) adj[v] = &(selectindex(A[v, .]'))
	D = J(n, rows(piv), .)
	queue = J(n, 1, 0)
	for (c = 1; c <= rows(piv); c++) {
		s = piv[c]
		dc = J(n, 1, .)
		dc[s] = 0
		queue[1] = s
		head = 1
		tail = 1
		while (head <= tail) {
			v = queue[head]
			head++
			nb = *adj[v]
			for (k = 1; k <= rows(nb); k++) {
				if (dc[nb[k]] >= .) {
					dc[nb[k]] = dc[v] + 1
					tail++
					queue[tail] = nb[k]
				}
			}
		}
		D[., c] = dc
	}
	return(D)
}

// the start configuration of _nwp_stress_comp() (classical scaling or pivot MDS, plus the jitter), from the adjacency matrix of the component
real matrix _nwp_stress_start(real matrix A)
{
	real scalar n
	real matrix D, B, X, V, U
	real rowvector L, sv
	real colvector piv, u
	n = rows(A)
	if (n <= 100) {
		D = _nwp_bfs_dist(A)
		B = -0.5 :* (D :* D)
		B = B :- mean(B) :- mean(B')' :+ mean(vec(B))
		symeigensystem(B, V, L)
		X = V[., 1..2] :* sqrt(colmax((L[1..2] \ J(1, 2, 0))))
	}
	else {
		piv = order(_nwp_pm_jitter(n, 7), 1)[1..100]
		D = _nwp_bfs_cols(A, piv)
		B = D :* D
		B = B :- mean(B) :- mean(B')' :+ mean(vec(B))
		svd(B, U, sv, V)
		X = B * V[., 1..2]
	}
	u = _nwp_pm_jitter(2 * n, 42)
	return(X + (colshape(u', 2) :- 0.5) :* 0.2)
}

// the sweeps of _nwp_stress_comp() in kernel 63 of the nwgraph plugin (generation 16 or newer).  X holds the start and, when the
// plugin did the work (returns 1), the result and st the stress; otherwise (returns 0) the interpreted code runs.
real scalar _nwp_stress_native(real matrix A, real matrix X, real scalar iter, real scalar tol, real scalar st)
{
	real scalar n, m, junk, nobs
	real colvector nz
	real matrix T, R
	string scalar origframe

	if (st_global("NW_NOFASTKERNELS") != "") return(0)
	if (nwg_comb_version() < 16) return(0)
	n = rows(A)
	if (n < 3 | n > 30000) return(0)
	nz = selectindex(vec((A :!= 0) :& (lowertriangle(J(n, n, 1), 0)' :== 1) :& (J(n, n, 1) :- diag(J(n, 1, 1)) :== 1)))
	m = length(nz)
	T = (mod(nz :- 1, n) :+ 1, floor((nz :- 1) :/ n) :+ 1)
	nz = .
	origframe = st_framecurrent()
	stata("capture frame drop __nwgraph_comb")
	stata("frame create __nwgraph_comb")
	st_framecurrent("__nwgraph_comb")
	nobs = max((2 * n, m, 1))
	st_addobs(nobs)
	junk = st_addvar("double", ("v1", "v2", "v3", "v4"))
	if (m > 0) st_store((1::m), ("v1", "v2"), T)
	st_store((1::(2 * n)), "v4", (X[., 1] \ X[., 2]))
	st_numscalar("__nwg_status", .)
	st_numscalar("__nwg_a1", .)
	stata("capture program nwgraph_native, plugin using(" + char(34) + NativeGraphPluginPath() + char(34) + ")")
	R = J(0, 0, .)
	if (_stata("plugin call nwgraph_native v1 v2 v3 v4, " + char(34) + "63 " + strofreal(n) + " " + strofreal(m) + " " + strofreal(iter, "%18.0g") + " " + strofreal(tol, "%21.15g") + char(34), 1) == 0) {
		if (st_numscalar("__nwg_status") == 0) {
			st = st_numscalar("__nwg_a1")
			junk = st_addvar("double", ("v5", "v6"))
			if (_stata("plugin call nwgraph_native v1 v2 v3 v4 v5 v6, " + char(34) + "99 0 0 2" + char(34), 1) == 0) R = st_data((1::n), ("v5", "v6"))
		}
	}
	st_framecurrent(origframe)
	stata("capture frame drop __nwgraph_comb")
	if (rows(R) == n & cols(R) == 2) {
		X = R
		return(1)
	}
	return(0)
}

// layout of one connected component (3 or more nodes); D = distance matrix; returns the coordinates, the stress in `st'
// n x n matrix of Euclidean distances between the rows of X (n x 2)
real matrix _nwp_pdist(real matrix X)
{
	real scalar n
	n = rows(X)
	return(sqrt((X[., 1] * J(1, n, 1) :- J(n, 1, 1) * X[., 1]') :^ 2 :+ (X[., 2] * J(1, n, 1) :- J(n, 1, 1) * X[., 2]') :^ 2))
}

real matrix _nwp_stress_comp(real matrix D, real scalar iter, real scalar tol, real scalar st)
{
	real scalar n, t, i, s0, s1, k
	real matrix W, WD, X, B, V, DX, Z, U
	real rowvector sv
	real colvector piv
	real rowvector L
	real colvector wsum, u
	n = rows(D)
	W = 1 :/ (D :* D)
	_diag(W, 0)
	WD = W :* D
	// classical scaling: the two leading eigenvectors of -1/2 J D^2 J
	if (n <= 100) {
		B = -0.5 :* (D :* D)
		B = B :- mean(B) :- mean(B')' :+ mean(vec(B))
		symeigensystem(B, V, L)
		X = V[., 1..2] :* sqrt(colmax((L[1..2] \ J(1, 2, 0))))
	}
	else {
		// pivot MDS (Brandes and Pich) from 100 pivots, as graphlayouts::layout_with_pmds(); the pivots are a fixed
		// pseudo-random sample (R draws them with sample())
		piv = order(_nwp_pm_jitter(n, 7), 1)[1..100]
		B = D[., piv] :* D[., piv]
		B = B :- mean(B) :- mean(B')' :+ mean(vec(B))
		svd(B, U, sv, V)
		X = B * V[., 1..2]
	}
	u = _nwp_pm_jitter(2 * n, 42)
	X = X + (colshape(u', 2) :- 0.5) :* 0.2
	// Jacobi sweeps (all nodes move at once, as graphlayouts::stress_major()):
	// x_i <- sum_j w_ij (x_j + d_ij (x_i - x_j) / |x_i - x_j|) / sum_j w_ij
	wsum = rowsum(W)
	DX = _nwp_pdist(X)
	s0 = sum(W :* (DX :- D) :^ 2) / 2
	s1 = s0
	for (t = 1; t <= iter; t++) {
		DX = DX :+ (DX :< 1e-8) :* 1e-8
		Z = WD :/ DX
		_diag(Z, 0)
		X = (W * X :+ rowsum(Z) :* X :- Z * X) :/ wsum
		DX = _nwp_pdist(X)
		s1 = sum(W :* (DX :- D) :^ 2) / 2
		if (s0 > 0) {
			if (abs(s0 - s1) / s0 < tol) break
		}
		s0 = s1
	}
	st = s1
	return(X)
}

real matrix function stresslayout(real matrix M, real scalar iter, real scalar tol, real scalar sq)
{
	real scalar n, nc, c, v, head, tail, curx, cury, maxy, st, stsum, k, wlim, area, wmax, nat
	pointer(real matrix) vector pX
	pointer(real colvector) vector pidx
	real matrix A, X, Coord, D
	real colvector comp, csize, queue, p, idx, nb
	real scalar w, h, sc
	n = rows(M)
	A = (M :!= 0) :& (M :< .)
	A = A :| A'
	_diag(A, 0)
	comp = J(n, 1, 0)
	nc = 0
	queue = J(n, 1, 0)
	for (v = 1; v <= n; v++) {
		if (comp[v] == 0) {
			nc++
			comp[v] = nc
			queue[1] = v
			head = 1
			tail = 1
			while (head <= tail) {
				k = queue[head]
				head++
				nb = selectindex(A[k, .]')
				for (c = 1; c <= rows(nb); c++) {
					if (comp[nb[c]] == 0) {
						comp[nb[c]] = nc
						tail++
						queue[tail] = nb[c]
					}
				}
			}
		}
	}
	csize = J(nc, 1, 0)
	for (c = 1; c <= nc; c++) csize[c] = sum(comp :== c)
	Coord = J(n, 2, 0)
	stsum = 0
	p = order((csize, (1::nc)), (1, 2))
	curx = 0
	cury = 0
	maxy = 0
	// first the layout of every component, then the packing
	pX = J(1, nc, NULL)
	pidx = J(1, nc, NULL)
	for (k = 1; k <= nc; k++) {
		c = p[k]
		idx = selectindex(comp :== c)
		if (rows(idx) == 1) X = (0, 0)
		else if (rows(idx) == 2) X = (0, 0) \ (1, 0)
		else {
			// the sweeps in compiled code when the plugin is there (same start, same numbers up to rounding)
			nat = 0
			if (st_global("NW_NOFASTKERNELS") == "" & nwg_comb_version() >= 16) {
				X = _nwp_stress_start(A[idx, idx])
				nat = _nwp_stress_native(A[idx, idx], X, iter, tol, st)
			}
			if (!nat) {
				D = _nwp_bfs_dist(A[idx, idx])
				X = _nwp_stress_comp(D, iter, tol, st)
			}
			stsum = stsum + st
		}
		if (nc > 1) X = X :- colmin(X)
		pX[k] = &(X :+ 0)
		pidx[k] = &(idx :+ 0)
	}
	// rows of width 30 distance units (graphlayouts); packing(square): the width of a square of the area of all components
	wlim = 30
	if (sq & nc > 1) {
		area = 0
		wmax = 0
		for (k = 1; k <= nc; k++) {
			area = area + (max((*pX[k])[., 1]) + 1) * (max((*pX[k])[., 2]) + 1)
			wmax = max((wmax, max((*pX[k])[., 1])))
		}
		wlim = max((wmax, sqrt(area)))
	}
	for (k = 1; k <= nc; k++) {
		X = *pX[k]
		idx = *pidx[k]
		if (nc > 1) {
			if (curx + max(X[., 1]) > wlim) {
				curx = 0
				cury = maxy + 1
			}
			X[., 1] = X[., 1] :+ curx
			X[., 2] = X[., 2] :+ cury
			curx = max(X[., 1]) + 1
			maxy = max((maxy, max(X[., 2])))
		}
		Coord[idx, .] = X
	}
	st_numscalar("__nwp_stress", stsum)
	// into the plotting box (x 0.25 to 1.25, y 0 to 1), the proportions kept
	w = max(Coord[., 1]) - min(Coord[., 1])
	h = max(Coord[., 2]) - min(Coord[., 2])
	sc = 1
	if (w > 0 | h > 0) sc = 1 / max((w, h))
	Coord[., 1] = (Coord[., 1] :- (max(Coord[., 1]) + min(Coord[., 1])) / 2) :* sc :+ 0.75
	Coord[., 2] = (Coord[., 2] :- (max(Coord[., 2]) + min(Coord[., 2])) / 2) :* sc :+ 0.5
	return(Coord)
}

// rank 1..n of the nodes by key (ties by node number), as R's order()
real colvector _nwp_rank(real colvector key)
{
	real colvector o, r
	o = order((key, (1::rows(key))), (1, 2))
	r = J(rows(key), 1, 0)
	r[o] = (1::rows(key))
	return(r)
}

// Arc diagram (layout(arc)): ggraph layout "linear", nodes on a line in the order of key. Baseline y: ties of a directed
// network run above the line when they point to the right and below when they point to the left; the baseline is lowered
// when every tie is above and raised when every tie is below, so the arcs fit the picture.
real matrix function arclayout(real matrix Mdir, real colvector key, real scalar isdir, real scalar lroom)
{
	real scalar n, up, down
	real colvector r
	real matrix Coord, T
	n = rows(Mdir)
	r = _nwp_rank(key)
	T = (Mdir :!= 0)
	_diag(T, 0)
	up = 0
	down = 0
	if (n > 1) {
		up = sum(T :* ((r * J(1, n, 1)) :< (J(n, 1, 1) * r')))
		down = sum(T :* ((r * J(1, n, 1)) :> (J(n, 1, 1) * r')))
		if (!isdir) down = 0
	}
	Coord = J(n, 2, 0)
	Coord[., 1] = 0.25 :+ (r :- 1) :/ (n - 1)
	Coord[., 2] = J(n, 1, 0.5)
	// room below the line for upright labels
	if (down == 0) Coord[., 2] = J(n, 1, (lroom > 0 ? lroom : 0.02))
	else if (up == 0) Coord[., 2] = J(n, 1, 0.98)
	return(Coord)
}

// stretch of the arcs of an arc diagram whose arcs are all on one side of the line (Coord: node coordinates after
// getTieCoordinates(), in plot units): the widest arc reaches the edge of the picture (at most 3; 1 when arcs are on both sides)
real scalar nwp_arcstretch(real matrix Coord)
{
	real scalar base, width, avail
	base = Coord[1, 2]
	width = max(Coord[., 1]) - min(Coord[., 1])
	if (width <= 0) return(1)
	if (base < 50) avail = 95 - base
	else avail = base - 5
	if (base > 30 & base < 70) return(1)
	return(max((1, min((3, avail / (0.375 * width))))))
}

// Chord diagram (layout(chord)): ggraph "linear" with circular = TRUE; nodes on a circle starting at the top, clockwise,
// in the order of key; the nodes are the centres of equal arcs.
real matrix function chordlayout(real colvector key)
{
	real scalar n
	real colvector r, mid
	real matrix Coord
	n = rows(key)
	r = _nwp_rank(key)
	mid = 2 * pi() :* (r :- 0.5) :/ n
	Coord = J(n, 2, 0)
	Coord[., 1] = 0.75 :+ 0.5 :* sin(mid)
	Coord[., 2] = 0.5 :+ 0.5 :* cos(mid)
	return(Coord)
}

// Hive plot (layout(hive, axes())), after ggraph's layout "hive": one axis per value of the axes variable, in the
// order of the values, evenly spread over the circle, the first one pointing up and the rest following clockwise; the
// distance from the centre is center.size (0.1) + (rank on the axis - 1) / (number of nodes on the axis), the rank by
// key (ties by node number). The unit radius is scaled to 0.5/1.1 of the plotting box. The axes (centre, radius and
// angle of the end points) are left in the Stata matrix __nwp_hiveaxes (rows: axis; columns: angle, r from, r to).
real matrix function hivelayout(real colvector axis, real colvector key)
{
	real scalar n, k, a, m, i, hs
	real colvector ang, r, idx, rk, nang
	real matrix Coord, AX
	n = rows(axis)
	k = max(axis)
	ang = pi() / 2 :- 2 * pi() :* ((1::k) :- 1) :/ k
	r = J(n, 1, 0)
	nang = J(n, 1, 0)
	AX = J(k, 3, 0)
	for (a = 1; a <= k; a++) {
		idx = selectindex(axis :== a)
		m = rows(idx)
		rk = _nwp_rank(key[idx])
		r[idx] = 0.1 :+ (rk :- 1) :/ m
		nang[idx] = J(m, 1, ang[a])
		AX[a, .] = (ang[a], 0.1, max(r[idx]))
	}
	hs = 0.5 / 1.1
	Coord = J(n, 2, 0)
	Coord[., 1] = 0.75 :+ hs :* r :* cos(nang)
	Coord[., 2] = 0.5 :+ hs :* r :* sin(nang)
	st_matrix("__nwp_hiveaxes", AX)
	return(Coord)
}
end

// clock position (1 to 12) of the nodes of a chord diagram by their angle seen from the centre (12 = top, clockwise)
capture mata: mata drop nwp_chordclock()
mata:
real colvector nwp_chordclock(real matrix Coord)
{
	real colvector c
	c = mod(round(atan2(Coord[., 2] :- 50, Coord[., 1] :- 72.5) :/ (pi() / 6)), 12)   // Mata: atan2(x, y); angle from the top, clockwise
	return(c :+ 12 :* (c :== 0))
}
end

// viewport of a hive plot (in plot units): the axes, a margin for the names of the axes and the labels; r(view) = xlo xhi ylo yhi
capture mata: mata drop nwp_hiveview()
capture mata: mata drop nwp_hivethin()
mata:
void nwp_hiveview(real matrix AX, real scalar haslab)
{
	real scalar hs, xl, xh, yl, yh, w, h, c
	real colvector x, y
	hs = 90 * 0.5 / 1.1
	x = 72.5 \ (72.5 :+ hs :* AX[., 2] :* cos(AX[., 1])) \ (72.5 :+ hs :* AX[., 3] :* cos(AX[., 1]))
	y = 50 \ (50 :+ hs :* AX[., 2] :* sin(AX[., 1])) \ (50 :+ hs :* AX[., 3] :* sin(AX[., 1]))
	xl = min(x) - 9
	xh = max(x) + 9 + (haslab ? 22 : 0)
	yl = min(y) - 9
	yh = max(y) + 9
	w = xh - xl
	h = yh - yl
	if (h / w > 2) {
		c = (xl + xh) / 2
		w = h / 2
		xl = c - w / 2
		xh = c + w / 2
	}
	if (h / w < 0.5) {
		c = (yl + yh) / 2
		h = w / 2
		yl = c - h / 2
		yh = c + h / 2
	}
	st_global("r(view)", sprintf("%f %f %f %f", xl, xh, yl, yh))
}

// labels of a hive plot: on a crowded axis only every k-th node keeps its label (k from the room one label needs along the axis)
string colvector nwp_hivethin(real matrix Coord, string colvector lab)
{
	real scalar hs, m, a, k, maxlen, need, u, j
	real colvector ang, r, key, uk, idx, o, pos
	string colvector out
	hs = 90 * 0.5 / 1.1
	out = lab
	if (rows(lab) < 2) return(out)
	// Coord in plot units (centre 72.5, 50)
	ang = atan2(Coord[., 1] :- 72.5, Coord[., 2] :- 50)   // Mata: atan2(x, y)
	r = sqrt((Coord[., 1] :- 72.5) :^ 2 + (Coord[., 2] :- 50) :^ 2)
	key = round(cos(ang) :* 50) :* 1000 + round(sin(ang) :* 50)
	maxlen = max(ustrlen(lab))
	uk = uniqrows(key)
	for (u = 1; u <= rows(uk); u++) {
		idx = selectindex(key :== uk[u])
		m = rows(idx)
		if (m < 2) continue
		a = ang[idx[1]]
		need = 4.5 * abs(sin(a)) + (3.4 * maxlen + 3) * abs(cos(a))
		k = ceil(need / (hs / m))
		if (k <= 1) continue
		o = order(r[idx], 1)
		pos = J(m, 1, 0)
		pos[o] = (1::m)
		for (j = 1; j <= m; j++) if (mod(pos[j] - 1, k) != 0) out[idx[j]] = ""
	}
	return(out)
}
end

// Force-directed edge bundling (Holten and van Wijk 2009) as edgebundle::edge_bundle_force() (R package edgebundle 1.0.1,
// which follows the d3-ForceEdgeBundling code): E (m x 4: x1 y1 x2 y2), par = (K, C, P, P_rate, S, I, I_rate, compatibility
// threshold, eps). Returns m x (2 * npts) coordinates: x of the points 1..npts, then y. npts = P_last + 2 (34 at the defaults:
// the end points and 32 inner points). Deterministic. Details that follow the R implementation: the number of iterations is
// truncated to an integer in every cycle; when an edge is divided again, the new points are placed along the old polyline as
// in the original JavaScript code (a second new point inside one old segment starts from the beginning of that segment).
capture mata: mata drop nwp_fdeb()
capture mata: mata drop _nwp_fdeb_vis()
capture mata: mata drop _nwp_fdeb_visv()
capture mata: mata drop _nwp_fdeb_divide()
mata:
real matrix _nwp_fdeb_divide(real matrix XY, real scalar Pn)
{
	// XY: k x 2 old points of one edge; returns (Pn + 2) x 2
	real scalar i, k, dl, seg, cur, old, pc
	real matrix ND
	real rowvector p0, p1
	ND = J(0, 2, .)
	k = rows(XY)
	dl = 0
	for (i = 2; i <= k; i++) dl = dl + sqrt(sum((XY[i,.] - XY[i-1,.]):^2))
	seg = dl / (Pn + 1)
	cur = seg
	ND = XY[1,.]
	for (i = 2; i <= k; i++) {
		p0 = XY[i-1,.]
		p1 = XY[i,.]
		old = sqrt(sum((p1 - p0):^2))
		while (old > cur) {
			pc = cur / old
			ND = ND \ (p0 + pc :* (p1 - p0))
			old = old - cur
			cur = seg
		}
		cur = cur - old
	}
	ND = ND \ XY[k,.]
	if (rows(ND) > Pn + 2) ND = ND[1..(Pn+1), .] \ XY[k,.]
	while (rows(ND) < Pn + 2) ND = ND[1..(rows(ND)-1), .] \ ND[rows(ND)-1, .] \ XY[k,.]
	return(ND)
}

real matrix nwp_fdeb(real matrix E, real rowvector par)
{
	real scalar K, C, Pn, Prate, S, Iter, Irate, thr, eps, m, i, j, cy, it, e, o, ii, np, kP, d
	real scalar lp, lq, rmax, rlo, rhi, a, hi
	real colvector srt, slen
	real matrix X, Y, FX, FY, XY, V, DXm, DYm, DD, mk, A, DD0, Mid
	real colvector len, len2, len3, ce, mx, mn, kPv, hasc, js, lj, ok, lavg, ang, sc, pos, vis, vis2, r0, r1, len2j, sel
	real rowvector sp, sq, tp, tq, vp, vq, mp, mq, I0, I1, mid, ex, ey
	pointer(real colvector) vector comp

	K = par[1]; C = par[2]; Pn = par[3]; Prate = par[4]; S = par[5]; Iter = par[6]; Irate = par[7]; thr = par[8]; eps = par[9]
	m = rows(E)
	len = sqrt((E[.,3] - E[.,1]):^2 + (E[.,4] - E[.,2]):^2)
	// a tie with a missing end point (node without coordinates) is treated like a tie of length zero: no forces, compatible
	// with nothing, and its own points stay missing (it is not drawn)
	len = editmissing(len, 0)
	// compatibility
	comp = J(1, m, NULL)
	for (i = 1; i <= m; i++) comp[i] = &(J(0, 1, .))
	// Vectorised over the ties j > i. A tie of length zero (both ends at one point: nodes at identical positions) is
	// compatible with nothing (R divides by zero here and returns NaN).
	A = E[., 1..2]
	DD0 = E[., 3..4] - E[., 1..2]
	Mid = (E[., 1..2] + E[., 3..4]) / 2
	len2 = len :* len
	// Pruning that changes nothing: the scale compatibility alone (a factor of the product, every other factor is at most 1) must
	// reach thr, which holds only for ties whose length differs from len[i] by at most the factor rmax. The ties are visited in
	// order of length and every tie is compared with the longer ones inside the window (every pair once, as before).
	rmax = 1
	if (thr > 0 & thr < 1) {
		rlo = 1
		rhi = 1e6
		for (it = 1; it <= 200; it++) {
			rmax = (rlo + rhi) / 2
			if (2 / ((1 + rmax) / 2 + 2 * rmax / (1 + rmax)) >= thr) rlo = rmax
			else rhi = rmax
		}
		rmax = rhi * (1 + 1e-9)
	}
	else if (thr >= 1) rmax = 1 + 1e-9
	else rmax = .
	srt = order(len, 1)
	slen = len[srt]
	for (a = 1; a < m; a++) {
		i = srt[a]
		if (len[i] == 0) continue
		hi = (rmax >= .) ? m : sum(slen :<= len[i] * rmax)
		if (hi <= a) continue
		js = srt[(a + 1)::hi]
		lj = len[js]
		ok = (lj :> 0)
		lavg = (len[i] :+ lj) / 2
		mn = (lj :< len[i]) :* lj :+ (lj :>= len[i]) :* len[i]
		mx = (lj :> len[i]) :* lj :+ (lj :<= len[i]) :* len[i]
		ang = abs(DD0[js,1] * DD0[i,1] :+ DD0[js,2] * DD0[i,2]) :/ (len[i] :* lj)
		sc = 2 :/ (lavg :/ mn :+ mx :/ lavg)
		pos = lavg :/ (lavg :+ sqrt((Mid[js,1] :- Mid[i,1]) :^ 2 :+ (Mid[js,2] :- Mid[i,2]) :^ 2))
		// visibility compatibility of j on i and of i on j: the end points of the other tie projected on the line of the tie
		r0 = ((A[js,1] :- A[i,1]) * DD0[i,1] :+ (A[js,2] :- A[i,2]) * DD0[i,2]) / len2[i]
		r1 = ((E[js,3] :- A[i,1]) * DD0[i,1] :+ (E[js,4] :- A[i,2]) * DD0[i,2]) / len2[i]
		vis = _nwp_fdeb_visv(r0, r1)
		len2j = len2[js] :+ (1 :- ok)
		r0 = ((A[i,1] :- A[js,1]) :* DD0[js,1] :+ (A[i,2] :- A[js,2]) :* DD0[js,2]) :/ len2j
		r1 = ((E[i,3] :- A[js,1]) :* DD0[js,1] :+ (E[i,4] :- A[js,2]) :* DD0[js,2]) :/ len2j
		vis2 = _nwp_fdeb_visv(r0, r1)
		vis = vis :* (vis :<= vis2) :+ vis2 :* (vis :> vis2)
		sel = vec(selectindex(ok :& (ang :* sc :* pos :* vis :>= thr)))
		if (rows(sel) > 0) {
			comp[i] = &(*comp[i] \ js[sel])
			for (j = 1; j <= rows(sel); j++) comp[js[sel[j]]] = &(*comp[js[sel[j]]] \ i)
		}
	}
	// initial division: the end points and the middle
	np = 3
	X = E[.,1], (E[.,1] + E[.,3]) / 2, E[.,3]
	Y = E[.,2], (E[.,2] + E[.,4]) / 2, E[.,4]
	if (Pn != 1) {
		X = J(m, Pn + 2, .)
		Y = J(m, Pn + 2, .)
		for (e = 1; e <= m; e++) {
			XY = _nwp_fdeb_divide((E[e,1], E[e,2] \ E[e,3], E[e,4]), Pn)
			X[e,.] = XY[.,1]'
			Y[e,.] = XY[.,2]'
		}
		np = Pn + 2
	}
	// the ties that have compatible ties (only they feel the attraction of other ties)
	hasc = J(0, 1, .)
	for (e = 1; e <= m; e++) if (rows(*comp[e]) > 0) hasc = hasc \ e
	for (cy = 1; cy <= C; cy++) {
		for (it = 1; it <= Iter; it++) {
			// spring forces on the inner points of all ties at once (ties of length zero feel none)
			kPv = (len :> 0) :* K :/ (len :+ (len :== 0)) :/ (Pn + 1)
			FX = J(m, np, 0)
			FY = J(m, np, 0)
			FX[., 2..(np-1)] = (X[., 1..(np-2)] :- X[., 2..(np-1)] :+ X[., 3..np] :- X[., 2..(np-1)]) :* kPv
			FY[., 2..(np-1)] = (Y[., 1..(np-2)] :- Y[., 2..(np-1)] :+ Y[., 3..np] :- Y[., 2..(np-1)]) :* kPv
			for (o = 1; o <= rows(hasc); o++) {
				e = hasc[o]
				ce = *comp[e]
				DXm = X[ce, 2..(np-1)] :- X[e, 2..(np-1)]
				DYm = Y[ce, 2..(np-1)] :- Y[e, 2..(np-1)]
				DD = sqrt(DXm:^2 + DYm:^2)
				mk = (abs(DXm) :> eps) :| (abs(DYm) :> eps)
				DD = DD :+ (1 :- mk)
				FX[e, 2..(np-1)] = FX[e, 2..(np-1)] + colsum(mk :* DXm :/ DD)
				FY[e, 2..(np-1)] = FY[e, 2..(np-1)] + colsum(mk :* DYm :/ DD)
			}
			X = X + S :* FX
			Y = Y + S :* FY
		}
		S = S / 2
		Pn = Pn * Prate
		Iter = floor(Iter * Irate)
		if (cy < C) {
			np = Pn + 2
			XY = X
			V = Y
			X = J(m, np, .)
			Y = J(m, np, .)
			for (e = 1; e <= m; e++) {
				ex = _nwp_fdeb_divide((XY[e,.]', V[e,.]'), Pn)
				X[e,.] = ex[.,1]'
				Y[e,.] = ex[.,2]'
			}
		}
	}
	return((X, Y))
}

// the same, vectorised: r0, r1 are the positions (in units of the length of the tie p, from its start) of the projections of
// the two end points of the other ties; the visibility is 1 - 2 |distance of the middles| / (length of the projection)
real colvector _nwp_fdeb_visv(real colvector r0, real colvector r1)
{
	real colvector dd, v
	dd = abs(r1 - r0)
	v = 1 :- abs(1 :- (r0 + r1)) :/ (dd :+ (dd :== 0))
	return((dd :> 0) :* (v :> 0) :* v)
}

real scalar _nwp_fdeb_vis(real rowvector p, real rowvector q)
{
	// visibility compatibility of the edge q on the edge p
	real scalar r0, r1, L2, dd
	real rowvector a, b, I0, I1, mid, mp
	a = p[1..2]
	b = p[3..4]
	L2 = sum((b - a):^2)
	r0 = sum((q[1..2] - a) :* (b - a)) / L2
	r1 = sum((q[3..4] - a) :* (b - a)) / L2
	I0 = a + r0 :* (b - a)
	I1 = a + r1 :* (b - a)
	dd = sqrt(sum((I0 - I1):^2))
	if (dd == 0) return(0)
	mid = (I0 + I1) / 2
	mp = (a + b) / 2
	return(max((0, 1 - 2 * sqrt(sum((mp - mid):^2)) / dd)))
}
end

// ties of nwplot as bundled polylines: TC (rows of getTieCoordinates()), Coord (node coordinates in layout units),
// List (tie list: from, to, value, reciprocal), par as nwp_fdeb(); the frame of the bundling is the layout scaled by fscale.
// An undirected network has every tie twice in the list; the bundling takes it once (from <= to). Returns the rows of TC for
// the segments of the polylines (same 8 columns, the end points of consecutive segments meet) and a 9th column that is 1 for
// the last segment of a tie.
capture mata: mata drop nwp_bundle_tc()
mata:
real matrix nwp_bundle_tc(real matrix TC, real matrix Coord, real matrix List, real scalar undirected, real rowvector par, real scalar fscale)
{
	real colvector keep
	real matrix E, B, R
	real scalar m, np, k, s, row, rc
	real matrix pts
	external real matrix __nwplot_BP
	__nwplot_BP = J(0, 6, .)
	if (rows(List) == 0) return(J(0, 9, .))
	keep = (undirected ? selectindex(List[.,1] :<= List[.,2]) : (1::rows(List)))
	m = rows(keep)
	if (m == 0) return(J(0, 9, .))
	// getTieCoordinates() has already scaled Coord in place (x 90 + 5): back to layout units
	E = ((Coord[List[keep,1], .] :- 5) :/ 90, (Coord[List[keep,2], .] :- 5) :/ 90) :* fscale
	E = E[., 1], E[., 2], E[., 3], E[., 4]
	// the plugin when there is one (kernel 61, same results as the Mata routine to rounding), else the Mata routine
	external real matrix __nwplot_FE, __nwplot_FB
	if (NativeGraphAvailable()) {
		__nwplot_FE = E
		rc = _stata("_nwplot_fdeb_plugin, par(" + invtokens(strofreal(par, "%21.15g")) + ")")
		if (rc) exit(rc)
		B = __nwplot_FB
		__nwplot_FE = J(0, 0, .)
		__nwplot_FB = J(0, 0, .)
	}
	else B = nwp_fdeb(E, par)
	np = cols(B) / 2
	R = J(m * (np - 1), 9, .)
	__nwplot_BP = J(m * np, 6, .)
	row = 0
	for (k = 1; k <= m; k++) {
		pts = (B[k, 1..np]', B[k, (np+1)..(2*np)]') :/ fscale
		__nwplot_BP[((k-1)*np+1)..(k*np), .] = (J(np, 1, k), J(np, 1, List[keep[k],1]), J(np, 1, List[keep[k],2]), (1::np), pts)
		pts = pts :* 100 :* 0.9 :+ 5
		for (s = 1; s < np; s++) {
			row++
			R[row, 1..2] = pts[s, .]
			R[row, 3..4] = pts[s+1, .]
			R[row, 5..8] = TC[keep[k], 5..8]
			R[row, 9] = (s == np - 1)
		}
	}
	return(R)
}
end

// Sugiyama-style hierarchical/layered layout (layout(hierarchy)),
// intended for directed, roughly DAG-shaped networks (organizational
// charts, citation/dependency graphs, event sequences). Three standard
// Sugiyama phases: (1) layer assignment via longest-path-from-sources
// ranking, with a documented cycle-tolerant fallback for networks that
// are not actually acyclic (this package does not require callers to
// pre-check acyclicity - true DAGs get an exact longest-path layering,
// networks with cycles get a deterministic, non-crashing "peel the
// current minimum-indegree node(s)" approximation instead of an error
// or an infinite loop); (2) a small fixed number of barycenter sweeps
// to reduce edge crossings within each layer; (3) evenly-spaced
// coordinates by final within-layer order and layer number. For an
// UNDIRECTED network (M symmetric), every active node's in-degree
// equals its own degree, so phase (1) has no true zero-indegree source
// to start from and immediately falls back to plain minimum-degree
// peeling order throughout - still a deterministic, valid, non-crashing
// coordinate assignment, just not a meaningful top-down hierarchy since
// undirected ties carry no hierarchy signal to layer by; this layout is
// only meaningful for directed input, matching how `frucht'/`kk' above
// are likewise agnostic to directedness without claiming to need it.
capture mata: mata drop sugiyamalayout()
mata:
real matrix function sugiyamalayout(real matrix M, real scalar Iter)
{
	real matrix Pos, sortmat
	real colvector active, indeg, remaining, ready, layer, xrank
	real scalar V, i, j, frontier, minindeg, sweeps, s, L, maxlayer, cnt, r, num_isol, k, bsum, bcnt

	V = rows(M)
	active = ((rowsum(M) :+ colsum(M)') :!= 0)

	// --- phase 1: layer assignment ---
	indeg = colsum(M)'
	remaining = active
	layer = J(V,1,-1)
	frontier = 0

	while (sum(remaining) > 0) {
		ready = remaining :& (indeg :== 0)
		if (sum(ready) == 0) {
			// no true source remains (a cycle, or an undirected
			// component) - force progress by peeling whichever
			// remaining node(s) currently have the smallest indegree,
			// same idea as a min-indegree feedback-arc-set heuristic
			minindeg = min(select(indeg, remaining))
			ready = remaining :& (indeg :== minindeg)
		}
		for (i=1; i<=V; i++) {
			if (ready[i]) layer[i] = frontier
		}
		for (i=1; i<=V; i++) {
			if (ready[i]) {
				for (j=1; j<=V; j++) {
					if (M[i,j] != 0 & remaining[j] == 1) indeg[j] = indeg[j] - 1
				}
			}
		}
		remaining = remaining :& (ready :== 0)
		frontier = frontier + 1
	}
	maxlayer = max(layer)
	if (maxlayer < 0) maxlayer = 0

	// initial within-layer order = plain node index order
	xrank = J(V,1,0)
	for (L=0; L<=maxlayer; L++) {
		cnt = 0
		for (i=1; i<=V; i++) {
			if (active[i] & layer[i]==L) {
				cnt = cnt + 1
				xrank[i] = cnt
			}
		}
	}

	// --- phase 2: barycenter crossing-reduction sweeps ---
	// a fixed small number of alternating downward/upward passes - this
	// heuristic converges (or starts cycling) within a handful of
	// sweeps regardless of network size, so unlike the stress-
	// majorization/force-directed layouts above, this one does not
	// scale its own work with iterations()
	sweeps = 8
	for (s=1; s<=sweeps; s++) {
		if (mod(s,2) == 1) {
			for (L=1; L<=maxlayer; L++) {
				cnt = 0
				for (i=1; i<=V; i++) if (active[i] & layer[i]==L) cnt++
				if (cnt > 1) {
					sortmat = J(cnt,2,0)
					r = 0
					for (i=1; i<=V; i++) {
						if (active[i] & layer[i]==L) {
							r++
							sortmat[r,1] = i
							bsum = 0
							bcnt = 0
							for (j=1; j<=V; j++) {
								if (active[j] & layer[j]==L-1 & (M[j,i]!=0 | M[i,j]!=0)) {
									bsum = bsum + xrank[j]
									bcnt = bcnt + 1
								}
							}
							if (bcnt > 0) sortmat[r,2] = bsum/bcnt
							else sortmat[r,2] = xrank[i]
						}
					}
					sortmat = sort(sortmat, (2, 1))
					for (r=1; r<=cnt; r++) xrank[sortmat[r,1]] = r
				}
			}
		}
		else {
			for (L=maxlayer-1; L>=0; L--) {
				cnt = 0
				for (i=1; i<=V; i++) if (active[i] & layer[i]==L) cnt++
				if (cnt > 1) {
					sortmat = J(cnt,2,0)
					r = 0
					for (i=1; i<=V; i++) {
						if (active[i] & layer[i]==L) {
							r++
							sortmat[r,1] = i
							bsum = 0
							bcnt = 0
							for (j=1; j<=V; j++) {
								if (active[j] & layer[j]==L+1 & (M[j,i]!=0 | M[i,j]!=0)) {
									bsum = bsum + xrank[j]
									bcnt = bcnt + 1
								}
							}
							if (bcnt > 0) sortmat[r,2] = bsum/bcnt
							else sortmat[r,2] = xrank[i]
						}
					}
					sortmat = sort(sortmat, (2, 1))
					for (r=1; r<=cnt; r++) xrank[sortmat[r,1]] = r
				}
			}
		}
	}

	// --- phase 3: coordinates - top layer at y=1, bottom at y=0,
	// evenly spaced x within [0.25,1.25] by final within-layer order,
	// same established plotting-box convention as kklayout()/
	// netplotmds() above ---
	Pos = J(V,2,0.5)
	for (i=1; i<=V; i++) {
		if (active[i]) {
			cnt = 0
			for (j=1; j<=V; j++) if (active[j] & layer[j]==layer[i]) cnt++
			if (cnt > 1) Pos[i,1] = 0.25 + ((xrank[i]-1)/(cnt-1))
			else Pos[i,1] = 0.75
			if (maxlayer > 0) Pos[i,2] = 1 - (layer[i]/maxlayer)
			else Pos[i,2] = 0.5
		}
	}

	// isolates -> own column at x=1.5, same convention as kklayout()/netplotmds()
	num_isol = sum(active:==0)
	k = 1
	for (i=1; i<=V; i++) {
		if (active[i] == 0) {
			Pos[i,1] = 1.5
			Pos[i,2] = (k / num_isol)
			k = k + 1
		}
	}

	return(Pos)
}
end

// Dedicated two-mode (bipartite) layout (layout(bipartite)): the two
// modes placed in two parallel bands - two rows by default (mode "1"
// along y=1, mode "2" along y=0), or two columns with `vertical' (mode
// "1" along x=0.25, mode "2" along x=1.25) - with nodes ordered within
// each band via a small number of barycenter sweeps (same crossing-
// reduction idea as sugiyamalayout() above, simplified to exactly two
// bands instead of an arbitrary number of layers). Unlike every other
// layout function in this file, this one does NOT push isolates into
// their own x=1.5 column - an isolated node in a two-mode network still
// has a real, meaningful mode membership, and folding it into its own
// mode's band (rather than a generic third column) is the whole point
// of a mode-aware layout.
capture mata: mata drop bipartitelayout()
mata:
real matrix function bipartitelayout(real matrix M, string rowvector modevec, real scalar vertical)
{
	real matrix Pos, sortmat
	real colvector mode1, mode2, xrank
	real scalar V, i, j, cnt1, cnt2, r, cnt, bsum, bcnt, s

	V = rows(M)
	mode1 = J(V,1,0)
	mode2 = J(V,1,0)
	for (i=1; i<=V; i++) {
		if (modevec[i] == "1") mode1[i] = 1
		else mode2[i] = 1
	}

	// initial within-band order = plain node index order
	xrank = J(V,1,0)
	cnt = 0
	for (i=1; i<=V; i++) {
		if (mode1[i]) {
			cnt = cnt + 1
			xrank[i] = cnt
		}
	}
	cnt1 = cnt
	cnt = 0
	for (i=1; i<=V; i++) {
		if (mode2[i]) {
			cnt = cnt + 1
			xrank[i] = cnt
		}
	}
	cnt2 = cnt

	// alternating barycenter sweeps - only two bands exist, so a couple
	// of passes is enough to settle (no benefit from more, same
	// reasoning as sugiyamalayout()'s own fixed sweep count)
	for (s=1; s<=2; s++) {
		if (cnt1 > 1) {
			sortmat = J(cnt1,2,0)
			r = 0
			for (i=1; i<=V; i++) {
				if (mode1[i]) {
					r = r + 1
					sortmat[r,1] = i
					bsum = 0
					bcnt = 0
					for (j=1; j<=V; j++) {
						if (mode2[j] & (M[i,j]!=0 | M[j,i]!=0)) {
							bsum = bsum + xrank[j]
							bcnt = bcnt + 1
						}
					}
					if (bcnt > 0) sortmat[r,2] = bsum/bcnt
					else sortmat[r,2] = xrank[i]
				}
			}
			sortmat = sort(sortmat, (2, 1))
			for (r=1; r<=cnt1; r++) xrank[sortmat[r,1]] = r
		}
		if (cnt2 > 1) {
			sortmat = J(cnt2,2,0)
			r = 0
			for (i=1; i<=V; i++) {
				if (mode2[i]) {
					r = r + 1
					sortmat[r,1] = i
					bsum = 0
					bcnt = 0
					for (j=1; j<=V; j++) {
						if (mode1[j] & (M[i,j]!=0 | M[j,i]!=0)) {
							bsum = bsum + xrank[j]
							bcnt = bcnt + 1
						}
					}
					if (bcnt > 0) sortmat[r,2] = bsum/bcnt
					else sortmat[r,2] = xrank[i]
				}
			}
			sortmat = sort(sortmat, (2, 1))
			for (r=1; r<=cnt2; r++) xrank[sortmat[r,1]] = r
		}
	}

	Pos = J(V,2,0.5)
	for (i=1; i<=V; i++) {
		if (mode1[i]) {
			if (vertical) {
				Pos[i,1] = 0.25
				if (cnt1 > 1) Pos[i,2] = (xrank[i]-1)/(cnt1-1)
				else Pos[i,2] = 0.5
			}
			else {
				Pos[i,2] = 1
				if (cnt1 > 1) Pos[i,1] = 0.25 + ((xrank[i]-1)/(cnt1-1))
				else Pos[i,1] = 0.75
			}
		}
		else {
			if (vertical) {
				Pos[i,1] = 1.25
				if (cnt2 > 1) Pos[i,2] = (xrank[i]-1)/(cnt2-1)
				else Pos[i,2] = 0.5
			}
			else {
				Pos[i,2] = 0
				if (cnt2 > 1) Pos[i,1] = 0.25 + ((xrank[i]-1)/(cnt2-1))
				else Pos[i,1] = 0.75
			}
		}
	}

	return(Pos)
}
end

// ---------------------------------------------------------------------------------------------------------------
// Chord diagram with ribbons (layout(chord, ribbons)): nodes are arc segments whose width is the total flow, ties are
// ribbons. The geometry follows circlize::chordDiagram() for a square flow matrix (sector width = row sum + column sum,
// the out-flows of a sector first and the in-flows after them, both in descending order of the other node; gaps between
// sectors; ribbons as the quadratic Bezier curves of circlize's getQuadraticPoints()). Angles are degrees clockwise from
// the top (start() added); circlize's own angle is 90 - angle.
capture mata: mata drop nwp_rib_quad()
capture mata: mata drop nwp_rib_arc()
capture mata: mata drop nwp_rib_dd2()
capture mata: mata drop nwp_rib_poly()
capture mata: mata drop nwp_rib_geom()
capture mata: mata drop nwp_rib_pal()
capture mata: mata drop nwp_rib_ring()
mata:
// getQuadraticPoints(theta1, theta2, rou1, rou2, h.ratio, w = 1) of circlize with n points (angles in degrees, circlize's convention)
real matrix nwp_rib_quad(real scalar th1, real scalar th2, real scalar rou1, real scalar rou2, real scalar hratio, real scalar nin)
{
	real scalar thmid, rmin, x1, y1, x2, y2, beta, h, h2, dis, alpha, x0, y0, c, s, k, rad, nc, n
	real colvector t, dx, dy, tt, lx, ly
	real matrix d
	rad = pi() / 180
	n = nin
	th1 = mod(th1, 360)
	th2 = mod(th2, 360)
	if (abs(abs(th2 - th1) - 180) < 0.001) th1 = th1 + 0.001
	if (abs(th2 - th1) > 180) thmid = (th2 + th1) / 2 - 180
	else thmid = (th2 + th1) / 2
	thmid = mod(thmid, 360)
	rmin = min((rou1, rou2))
	x1 = rmin * cos(th1 * rad)
	y1 = rmin * sin(th1 * rad)
	x2 = rmin * cos(th2 * rad)
	y2 = rmin * sin(th2 * rad)
	beta = mod(th1 - th2, 360)
	if (beta > 180) beta = 360 - beta
	h = rmin * (1 - hratio * cos(beta / 2 * rad))
	h2 = h - rmin * (1 - cos(beta / 2 * rad))
	dis = 0.5 * sqrt((x1 - x2)^2 + (y1 - y2)^2)
	if (n <= 0) {
		// circlize's rule: the number of points follows the length of the curve (500 segments for a full circle), odd, at least 3;
		// n < 0: the same, but at most -n points
		tt = (0::49) :/ 49
		lx = (1 :- tt):^2 :* (-dis) :+ tt:^2 :* dis
		ly = 2 :* tt :* (1 :- tt) :* (2 * h2)
		nc = floor(sum(sqrt((lx[2::50] :- lx[1::49]):^2 :+ (ly[2::50] :- ly[1::49]):^2)) / (2 * pi() / 500))
		nc = max((nc, 3))
		if (n < 0) nc = max((11, min((nc, -n))))
		if (mod(nc, 2) == 0) nc = nc + 1
		n = nc
	}
	t = (0::(n - 1)) :/ (n - 1)
	dx = (1 :- t):^2 :* (-dis) :+ t:^2 :* dis
	dy = 2 :* t :* (1 :- t) :* (2 * h2)
	alpha = -90 + (360 - (th1 + th2) / 2)
	if ((thmid > 270 | thmid < 90) & ((th1 - 180) * (th2 - 180) < 0)) alpha = alpha + 180
	c = cos(alpha * rad)
	s = sin(alpha * rad)
	d = (dx :* c :+ dy :* s, -dx :* s :+ dy :* c)
	x0 = (x1 + x2) / 2
	y0 = (y1 + y2) / 2
	d[., 1] = d[., 1] :+ x0
	d[., 2] = d[., 2] :+ y0
	if (mod(th1 - th2, 360) < 180) d = d[rows(d)::1, .]
	if (rou1 > rou2) d = (rou1 * cos(th1 * rad), rou1 * sin(th1 * rad)) \ d
	else if (rou1 < rou2) d = d \ (rou2 * cos(th2 * rad), rou2 * sin(th2 * rad))
	return(d)
}

// arc.points(theta1, theta2, rou) of circlize: the points after theta1 up to theta2 (n - 1 points)
real matrix nwp_rib_arc(real scalar th1, real scalar th2, real scalar rou)
{
	real scalar diff, n
	real colvector a
	th1 = mod(th1, 360)
	th2 = mod(th2, 360)
	diff = mod(th2 - th1, 360)
	n = max((2, floor(diff * pi() / 180 * rou / (2 * pi() / 500))))
	a = (th1 :+ (1::(n - 1)) :* diff / (n - 1)) :* (pi() / 180)
	return((rou :* cos(a), rou :* sin(a)))
}

real scalar nwp_rib_dd2(real scalar a, real scalar b)
{
	return(mod(b - a, 360))
}

// the polygon of one ribbon (circlize::circos.link with two intervals): th11, th12 and th21, th22 are the ends of the two
// intervals (circlize's angles, th11 > th12), rou1 and rou2 the radii of the two ends; arrow > 0: the target end is a point
// (circlize's big.arrow) with arrow = arr.length
real matrix nwp_rib_poly(real scalar t11, real scalar t12, real scalar t21, real scalar t22, real scalar rou1, real scalar rou2, real scalar hratio, real scalar nb, real scalar arrow)
{
	real matrix d, r, d1, d2, r1, r2
	real scalar mid, R
	if (arrow <= 0 & abs(rou1 - rou2) < 1e-5 & nwp_rib_dd2(t12, t21) <= nwp_rib_dd2(t22, t21) + nwp_rib_dd2(t12, t11) & nwp_rib_dd2(t12, t21) >= nwp_rib_dd2(t22, t11)) {
		R = max((rou1, rou2))
		d = nwp_rib_quad(t12, t21, R, R, hratio, nb)
		r = nwp_rib_arc(t12, t21, R)
		return(d \ r[rows(r)::1, .])
	}
	if (arrow <= 0 & abs(rou1 - rou2) < 1e-5 & nwp_rib_dd2(t22, t11) <= nwp_rib_dd2(t12, t11) + nwp_rib_dd2(t22, t21) & nwp_rib_dd2(t22, t11) >= nwp_rib_dd2(t12, t21)) {
		R = max((rou1, rou2))
		d = nwp_rib_quad(t22, t11, R, R, hratio, nb)
		r = nwp_rib_arc(t22, t11, R)
		return(d \ r[rows(r)::1, .])
	}
	r1 = nwp_rib_arc(t12, t11, rou1)
	if (arrow > 0) {
		d1 = nwp_rib_quad(t11, t22, rou1, rou2 - arrow, hratio, nb)
		d2 = nwp_rib_quad(t12, t21, rou1, rou2 - arrow, hratio, nb)
		// the point of the arrow: the middle of the target end on the circle (circlize: arc.midpoint)
		mid = t22 + mod(t21 - t22, 360) / 2
		r2 = (rou2 * cos(mid * pi() / 180), rou2 * sin(mid * pi() / 180))
		return(d1 \ r2 \ d2[rows(d2)::1, .] \ r1)
	}
	d1 = nwp_rib_quad(t11, t22, rou1, rou2, hratio, nb)
	d2 = nwp_rib_quad(t12, t21, rou1, rou2, hratio, nb)
	r2 = nwp_rib_arc(t22, t21, rou2)
	return(d1 \ r2 \ d2[rows(d2)::1, .] \ r1)
}

// a ring segment from angle a1 to a2 (clockwise from the top, degrees), radii rin and rout, closed
real matrix nwp_rib_ring(real scalar a1, real scalar a2, real scalar rin, real scalar rout)
{
	real scalar n
	real colvector a
	real matrix P
	n = max((3, ceil((a2 - a1) / 1) + 1))
	a = (a1 :+ (0::(n - 1)) :* (a2 - a1) / (n - 1)) :* (pi() / 180)
	P = (rout :* sin(a), rout :* cos(a)) \ (rin :* sin(a[n::1]), rin :* cos(a[n::1]))
	return(P \ P[1, .])
}

// flows: positions in the sectors, angles. M: n x n flows (diagonal and values below minflow ignored); grp: group number;
// key: order inside a group; gbig, gsmall: gap (degrees) between groups and between nodes of a group; start: angle of the
// first sector (degrees from the top, clockwise). Writes the Stata matrices __nwp_chsec (one row per node, in node order:
// group, position in the circle, width in data units, start angle, end angle, out-flow, in-flow) and __nwp_chrib (one row per
// ribbon: from, to, value, x1lo, x1hi, x2lo, x2hi, angle of the ends: a1lo a1hi a2lo a2hi) and returns the scale
// (degrees per unit of flow).
real scalar nwp_rib_geom(real matrix M, real colvector grp, real colvector key, real scalar gbig, real scalar gsmall, real scalar start, real scalar minflow, real scalar sortflow, real scalar undirected)
{
	real scalar n, a, b, k, cum, ngap, scale, m, ng
	real matrix A, Ao, SEC, RIB, X1, X2
	real colvector tot, ord, pos, g_o, gap, ss, se, tot_o, outf, inf
	n = rows(M)
	A = M
	_editmissing(A, 0)
	for (a = 1; a <= n; a++) A[a, a] = 0
	A = A :* (A :> 0)
	if (minflow > 0) A = A :* (A :>= minflow)
	if (undirected) A = A :* (J(n, 1, 1) * (1..n) :> (1::n) * J(1, n, 1))
	tot = rowsum(A) :+ colsum(A)'
	ord = order((grp, (sortflow ? -tot : key), (1::n)), (1, 2, 3))
	pos = J(n, 1, .)
	pos[ord] = 1::n
	g_o = grp[ord]
	tot_o = tot[ord]
	Ao = A[ord, ord]
	gap = J(n, 1, gsmall)
	for (k = 1; k <= n; k++) {
		if (g_o[k] != g_o[k == n ? 1 : k + 1]) gap[k] = gbig
	}
	scale = (360 - sum(gap)) / sum(tot_o)
	ss = J(n, 1, 0)
	se = J(n, 1, 0)
	ss[1] = start
	for (k = 1; k <= n; k++) {
		se[k] = ss[k] + tot_o[k] * scale
		if (k < n) ss[k + 1] = se[k] + gap[k]
	}
	X1 = J(n, n, .)
	X2 = J(n, n, .)
	outf = rowsum(Ao)
	inf = colsum(Ao)'
	for (a = 1; a <= n; a++) {
		cum = 0
		for (b = n; b >= 1; b--) {
			if (Ao[a, b] > 0) {
				X1[a, b] = cum
				cum = cum + Ao[a, b]
			}
		}
		for (b = n; b >= 1; b--) {
			if (Ao[b, a] > 0) {
				X2[b, a] = cum
				cum = cum + Ao[b, a]
			}
		}
	}
	m = sum(Ao :> 0)
	RIB = J(m, 11, .)
	k = 0
	for (a = 1; a <= n; a++) {
		for (b = 1; b <= n; b++) {
			if (Ao[a, b] > 0) {
				k++
				RIB[k, .] = (ord[a], ord[b], Ao[a, b], X1[a, b], X1[a, b] + Ao[a, b], X2[a, b], X2[a, b] + Ao[a, b], ///
					ss[a] + X1[a, b] * scale, ss[a] + (X1[a, b] + Ao[a, b]) * scale, ss[b] + X2[a, b] * scale, ss[b] + (X2[a, b] + Ao[a, b]) * scale)
			}
		}
	}
	SEC = J(n, 8, .)
	for (a = 1; a <= n; a++) {
		SEC[ord[a], .] = (g_o[a], a, tot_o[a], ss[a], se[a], outf[a], inf[a], 0)
	}
	st_matrix("__nwp_chsec", SEC[., 1..7])
	st_matrix("__nwp_chrib", RIB)
	return(scale)
}

// palettes: rows of RGB
real matrix nwp_rib_pal(string scalar name)
{
	if (name == "set1") return((228,26,28 \ 55,126,184 \ 77,175,74 \ 152,78,163 \ 255,127,0 \ 166,86,40 \ 247,129,191 \ 153,153,153))
	if (name == "set2") return((102,194,165 \ 252,141,98 \ 141,160,203 \ 231,138,195 \ 166,216,84 \ 255,217,47 \ 229,196,148 \ 179,179,179))
	if (name == "dark2") return((27,158,119 \ 217,95,2 \ 117,112,179 \ 231,41,138 \ 102,166,30 \ 230,171,2 \ 166,118,29 \ 102,102,102))
	if (name == "paired") return((166,206,227 \ 31,120,180 \ 178,223,138 \ 51,160,44 \ 251,154,153 \ 227,26,28 \ 253,191,111 \ 255,127,0 \ 202,178,214 \ 106,61,154 \ 255,255,153 \ 177,89,40))
	if (name == "tab10") return((31,119,180 \ 255,127,14 \ 44,160,44 \ 214,39,40 \ 148,103,189 \ 140,86,75 \ 227,119,194 \ 127,127,127 \ 188,189,34 \ 23,190,207))
	// abel: the region colours of a flow map of the migration literature (reds and oranges, greens, blues, purples)
	return((230,57,43 \ 243,156,18 \ 27,158,91 \ 141,182,60 \ 30,136,200 \ 63,81,168 \ 123,78,163 \ 194,54,140 \ 0,161,156 \ 160,82,45 \ 230,184,0 \ 107,142,35))
}
end

capture mata: mata drop nwp_rib_cols()
capture mata: mata drop nwp_rib_build()
mata:
// node colours (n x 3, node order) and group colours (G x 3): the group takes a colour of the palette, the nodes of a group are
// shades of it (the first the full colour, the last blended 45 percent with white) unless noshades; without groups every node
// takes a colour of the palette
real matrix nwp_rib_cols(real matrix SEC, string scalar pal, real scalar noshades, real scalar nogroup, real matrix GC)
{
	real matrix P, C
	real scalar n, i, g, G, np, rk, mg, f
	real colvector gi, pos
	n = rows(SEC)
	P = nwp_rib_pal(pal)
	np = rows(P)
	gi = SEC[., 1]
	pos = SEC[., 2]
	G = max(gi)
	GC = J(G, 3, 0)
	for (g = 1; g <= G; g++) GC[g, .] = P[mod(g - 1, np) + 1, .]
	C = J(n, 3, 0)
	for (i = 1; i <= n; i++) {
		if (nogroup) {
			C[i, .] = P[mod(pos[i] - 1, np) + 1, .]
			continue
		}
		g = gi[i]
		rk = sum((gi :== g) :& (pos :<= pos[i]))
		mg = sum(gi :== g)
		f = (noshades | mg == 1) ? 0 : 0.45 * (rk - 1) / (mg - 1)
		C[i, .] = GC[g, .] :+ (255 :- GC[g, .]) :* f
	}
	if (nogroup) GC = C
	return(round(C))
}

// the polygons: ribbons (RP: x, y, class; classes in drawing order, 1 = drawn first), segments (SP), outer track (TP, class 1
// out-flow, 2 in-flow); CC and SC the colours of the classes. Mata externals __nwp_rbRP __nwp_rbSP __nwp_rbTP __nwp_rbCC __nwp_rbSC.
// rcmode 1 origin, 2 target, 3 group (colour of the ribbons); segmode 1 a class per node, 2 per group (to stay within the 300 plots
// of a graph); dirmode 0 none, 1 offset (the origin end lower), 2 arrows.
void nwp_rib_build(real matrix SEC, real matrix RIB, real scalar scale, real matrix COL, real matrix GC, real scalar ringw, real scalar dirmode, real scalar rcmode, real scalar segmode, real scalar outertrack, real scalar tw)
{
	external real matrix __nwp_rbRP, __nwp_rbSP, __nwp_rbTP, __nwp_rbCC, __nwp_rbSC
	real scalar m, n, k, i, e, K, rin, rou1, rou2, nb, used, cap, r, dh, arr, sg
	real colvector ent, ents, tot, rk, ord, cls
	real matrix P, RP, CCm, SP, TP, SCm
	n = rows(SEC)
	m = rows(RIB)
	nb = -81
	rin = 1 - ringw - 0.005
	dh = 0.02
	arr = 0.02
	rou1 = rin
	rou2 = rin
	if (dirmode == 1) rou1 = rin - dh
	// class (entity) of every ribbon
	if (rcmode == 1) ent = RIB[., 1]
	else if (rcmode == 2) ent = RIB[., 2]
	else ent = SEC[RIB[., 1], 1]
	if (rcmode != 3 & segmode == 2) ent = SEC[ent, 1] :+ n
	ents = uniqrows(ent)
	K = rows(ents)
	tot = J(K, 1, 0)
	for (k = 1; k <= K; k++) tot[k] = sum(RIB[selectindex(ent :== ents[k]), 3])
	rk = J(K, 1, .)
	rk[order(-tot, 1)] = 1::K
	cls = J(m, 1, .)
	for (k = 1; k <= K; k++) cls[selectindex(ent :== ents[k])] = J(sum(ent :== ents[k]), 1, rk[k])
	ord = order((cls, -RIB[., 3]), (1, 2))
	CCm = J(K, 3, 0)
	for (k = 1; k <= K; k++) {
		e = ents[k]
		if (e > n) CCm[rk[k], .] = GC[e - n, .]
		else if (rcmode == 3) CCm[rk[k], .] = GC[e, .]
		else CCm[rk[k], .] = COL[e, .]
	}
	cap = 4000
	RP = J(cap, 3, .)
	used = 0
	for (r = 1; r <= m; r++) {
		k = ord[r]
		P = nwp_rib_poly(90 - RIB[k, 8], 90 - RIB[k, 9], 90 - RIB[k, 10], 90 - RIB[k, 11], rou1, rou2, 0.5, nb, dirmode == 2 ? arr : 0)
		P = P \ P[1, .]
		if (used + rows(P) + 1 > cap) {
			cap = 2 * cap + rows(P)
			RP = RP \ J(cap - rows(RP), 3, .)
		}
		RP[used + 1..used + rows(P) + 1, .] = (P, J(rows(P), 1, cls[k])) \ (., ., cls[k])
		used = used + rows(P) + 1
	}
	__nwp_rbRP = RP[1..used, .]
	__nwp_rbCC = CCm
	// segments: a small gap is not needed, the sectors are separated by the gap angles
	SP = J(0, 3, .)
	if (segmode == 1) {
		SCm = COL
		for (i = 1; i <= n; i++) SP = SP \ (nwp_rib_ring(SEC[i, 4], SEC[i, 5], 1 - ringw, 1), J(rows(nwp_rib_ring(SEC[i, 4], SEC[i, 5], 1 - ringw, 1)), 1, i)) \ (., ., i)
	}
	else {
		SCm = GC
		for (i = 1; i <= n; i++) SP = SP \ (nwp_rib_ring(SEC[i, 4], SEC[i, 5], 1 - ringw, 1), J(rows(nwp_rib_ring(SEC[i, 4], SEC[i, 5], 1 - ringw, 1)), 1, SEC[i, 1])) \ (., ., SEC[i, 1])
	}
	__nwp_rbSP = SP
	__nwp_rbSC = SCm
	TP = J(0, 3, .)
	if (outertrack) {
		for (i = 1; i <= n; i++) {
			sg = SEC[i, 4] + SEC[i, 6] * scale
			if (SEC[i, 6] > 0) {
				P = nwp_rib_ring(SEC[i, 4], sg, 1.008, 1.008 + tw)
				TP = TP \ (P, J(rows(P), 1, 1)) \ (., ., 1)
			}
			if (SEC[i, 7] > 0) {
				P = nwp_rib_ring(sg, SEC[i, 5], 1.008, 1.008 + tw)
				TP = TP \ (P, J(rows(P), 1, 2)) \ (., ., 2)
			}
		}
	}
	__nwp_rbTP = TP
}
end

// layout(chord, ribbons): the chord diagram with segments and ribbons (called by nwplot with the node data in memory)
capture program drop _nwp_ribbons
program _nwp_ribbons, rclass
	version 14
	syntax , NODES(integer) NETOBJ(string) DIRECTED(string) [ LABel(varname) GRoup(string) SORT(string) GAP(real 6) SGAP(real 1) MINFlow(real 0) ///
		RIBBONColor(string) RIBBONAlpha(real 0.6) DIRection(string) RINGwidth(real 0.07) START(real 0) NOGROUPLabels OUTERtrack SORTFlow NOSHades ///
		PALette(string) LABELOPT(string) TWOWAYOPT(string) EXPORT(string) EXPORTOPT(string) replace ]
	if "`ribboncolor'" == "" local ribboncolor "origin"
	if "`direction'" == "" local direction "offset"
	if "`palette'" == "" local palette "abel"
	_opts_oneof "origin target group" "ribboncolor" "`ribboncolor'" 6556
	_opts_oneof "offset arrows none" "direction" "`direction'" 6556
	_opts_oneof "abel set1 set2 dark2 paired tab10" "palette" "`palette'" 6556
	if `ribbonalpha' < 0 | `ribbonalpha' > 1 {
		di "{err}{p 0 0 2}layout(, ribbonalpha()) must be between 0 and 1.{p_end}"
		exit 198
	}
	if `ringwidth' <= 0 | `ringwidth' >= 0.5 {
		di "{err}{p 0 0 2}layout(, ringwidth()) must be between 0 and 0.5 (share of the radius).{p_end}"
		exit 198
	}
	if `gap' < 0 | `sgap' < 0 | `nodes' * `sgap' + 20 * `gap' >= 340 {
		di "{err}{p 0 0 2}layout(, gap()) and sgap() are degrees and must leave room for the segments.{p_end}"
		exit 198
	}
	if "`ribboncolor'" == "group" & "`group'" == "" {
		di "{err}{p 0 0 2}layout(, ribboncolor(group)) needs layout(, group(varname)).{p_end}"
		exit 198
	}
	if "`noshades'" != "" & "`group'" == "" {
		di "{err}{p 0 0 2}layout(, noshades) needs layout(, group(varname)).{p_end}"
		exit 198
	}
	// groups, order key, labels (read before the data are replaced)
	tempvar gi ki
	local G = 1
	local gnames ""
	if "`group'" != "" {
		qui count if missing(`group') & _n <= `nodes'
		if r(N) > 0 {
			di "{err}{p 0 0 2}layout(, group({bf:`group'})): the variable has missing values; every node needs a group.{p_end}"
			exit 416
		}
		qui egen `gi' = group(`group') if _n <= `nodes'
		qui summarize `gi', meanonly
		local G = r(max)
		capture confirm string variable `group'
		local gstr = (_rc == 0)
		forvalues g = 1/`G' {
			qui levelsof `group' if `gi' == `g' & _n <= `nodes', local(gv)
			if `gstr' local gn `gv'
			else {
				local gv = word(`"`gv'"', 1)
				local gn : label (`group') `gv'
			}
			local gn = subinstr(`"`gn'"', char(34), "", .)
			local gnames `"`gnames' `"`gn'"'"'
		}
	}
	else qui gen byte `gi' = 1 if _n <= `nodes'
	if "`sort'" != "" qui egen `ki' = group(`sort') if _n <= `nodes'
	else qui gen long `ki' = _n if _n <= `nodes'
	tempvar lb
	qui gen strL `lb' = ""
	if "`label'" != "" {
		capture confirm string variable `label'
		if _rc == 0 qui replace `lb' = `label' if _n <= `nodes'
		else {
			capture decode `label', gen(`lb'x)
			if _rc qui replace `lb' = string(`label') if _n <= `nodes'
			else {
				qui replace `lb' = `lb'x if _n <= `nodes'
				drop `lb'x
			}
		}
	}
	mata: __nwp_rbM = *`netobj'->get_matrix()
	mata: __nwp_rbg = st_data((1, `nodes'), "`gi'")
	mata: __nwp_rbk = st_data((1, `nodes'), "`ki'")
	mata: __nwp_rbl = st_sdata((1, `nodes'), "`lb'")
	// the geometry
	mata: st_numscalar("__nwp_rbscale", nwp_rib_geom(__nwp_rbM, __nwp_rbg, __nwp_rbk, `gap', `sgap', `start', `minflow', ("`sortflow'" != ""), ("`directed'" != "true")))
	local scale = scalar(__nwp_rbscale)
	if missing(`scale') {
		local __mf ""
		if `minflow' > 0 local __mf " of at least `minflow'"
		di "{err}{p 0 0 2}The network has no ties`__mf' to draw as ribbons.{p_end}"
		capture mata: mata drop __nwp_rb*
		exit 198
	}
	local nrib = rowsof(__nwp_chrib)
	// the plots: segments, ribbons (classes), labels, group labels; at most 300 plots in a graph
	local segmode 1
	if "`group'" != "" & (3 * `nodes' + 12 + `G' > 290) local segmode 2
	if "`group'" == "" & 3 * `nodes' + 12 > 290 {
		di "{err}{p 0 0 2}layout(chord, ribbons) draws a plot for every node (a graph has at most 300): {bf:`nodes'} nodes are too many without layout(, group()); with groups the colours are shared by the group.{p_end}"
		capture mata: mata drop __nwp_rb*
		exit 198
	}
	local rcmode = cond("`ribboncolor'" == "origin", 1, cond("`ribboncolor'" == "target", 2, 3))
	local dirmode = cond("`direction'" == "none", 0, cond("`direction'" == "offset", 1, 2))
	local tw = `ringwidth' * 0.4
	mata: __nwp_rbGC = J(0, 3, .)
	mata: __nwp_rbCOL = nwp_rib_cols(st_matrix("__nwp_chsec"), "`palette'", ("`noshades'" != ""), ("`group'" == ""), __nwp_rbGC)
	mata: nwp_rib_build(st_matrix("__nwp_chsec"), st_matrix("__nwp_chrib"), `scale', __nwp_rbCOL, __nwp_rbGC, `ringwidth', `dirmode', `rcmode', `segmode', ("`outertrack'" != ""), `tw')
	// canvas
	local labs "small"
	if `nodes' > 20 local labs "vsmall"
	if `nodes' > 45 local labs "tiny"
	if regexm(`"`labelopt'"', "mlabs[a-z]*\(([a-z]+)\)") local labs = regexs(1)
	local csz = cond("`labs'" == "tiny", 0.068, cond("`labs'" == "vsmall", 0.085, cond("`labs'" == "small", 0.105, 0.13)))
	mata: st_local("maxlen", strofreal(min((24, max(ustrlen(__nwp_rbl))))))
	if "`label'" == "" local maxlen 0
	local rl = 1 + cond("`outertrack'" != "", 0.008 + `tw' + 0.012, 0.015)
	local glen 0
	local grl 0
	if "`group'" != "" & "`nogrouplabels'" == "" {
		forvalues g = 1/`G' {
			local gn : word `g' of `gnames'
			local glen = max(`glen', ustrlen(`"`gn'"'))
		}
	}
	local ww = 5.1
	// L: the labels end at rl - 1 + maxlen * csz * 2L / ww, group names beyond them
	local L = 1.12
	forvalues it = 1/12 {
		local u = 2 * `L' / `ww'
		local lend = `rl' + `maxlen' * `csz' * `u' * 0.55
		local grl = `lend' + 0.06
		local gend = `grl' + `glen' * 0.15 * `u' * 0.55
		if "`group'" == "" | "`nogrouplabels'" != "" local gend = `lend'
		local L = max(1.1, `gend' + 0.04)
	}
	// the data
	qui drop _all
	local N = max(rowsof(__nwp_chsec), 1)
	mata: st_local("N", strofreal(max((rows(__nwp_rbRP), rows(__nwp_rbSP), rows(__nwp_rbTP), `nodes', `G'))))
	qui set obs `N'
	qui gen double rx = .
	qui gen double ry = .
	qui gen int rc = .
	qui gen double sx = .
	qui gen double sy = .
	qui gen int sc = .
	qui gen double tx = .
	qui gen double ty = .
	qui gen byte tc = .
	mata: st_store((1::rows(__nwp_rbRP)), ("rx", "ry", "rc"), __nwp_rbRP)
	mata: st_store((1::rows(__nwp_rbSP)), ("sx", "sy", "sc"), __nwp_rbSP)
	mata: nwp_rib_store()
	// labels: radial, rotated, outside the ring; on the left half the text is turned round
	qui gen double lang = .
	qui gen byte lright = .
	qui gen double lx = .
	qui gen double ly = .
	qui gen str244 ltxt = ""
	mata: st_local("hasl", strofreal(max(ustrlen(__nwp_rbl)) > 0))
	if `hasl' {
		mata: nwp_rib_labels(`nodes', `rl')
		qui replace ltxt = ustrtrim(ltxt)
		tempvar bin
		local bw = cond(`nodes' > 150, 6, cond(`nodes' > 90, 3, 1))
		qui gen long `bin' = lright * 100000 + round(lang / `bw') if lx < . & ltxt != ""
		qui egen lcls = group(`bin') if lx < .
		qui summarize lcls, meanonly
		local nlc = r(max)
	}
	else local nlc 0
	// group names at the middle of their group, horizontal, in the colour of the group
	qui gen double gx = .
	qui gen double gy = .
	qui gen byte gpos = .
	qui gen str244 gtxt = ""
	local ngl 0
	if "`group'" != "" & "`nogrouplabels'" == "" {
		mata: nwp_rib_glabels(`G', `grl')
		forvalues g = 1/`G' {
			local gn : word `g' of `gnames'
			qui replace gtxt = `"`gn'"' in `g'
		}
		local ngl `G'
	}
	// ---- the graph command
	local cmd ""
	// segments
	mata: st_local("nsc", strofreal(rows(__nwp_rbSC)))
	forvalues c = 1/`nsc' {
		mata: st_local("rgb", invtokens(strofreal(__nwp_rbSC[`c', .])))
		local cmd `"`cmd' (area sy sx if sc == `c', cmissing(n) nodropbase fcolor("`rgb'") lwidth(none) lcolor("`rgb'"))"'
	}
	if "`outertrack'" != "" {
		local cmd `"`cmd' (area ty tx if tc == 1, cmissing(n) nodropbase fcolor(gs4) lwidth(none)) (area ty tx if tc == 2, cmissing(n) nodropbase fcolor(gs12) lwidth(none))"'
	}
	mata: st_local("nrc", strofreal(rows(__nwp_rbCC)))
	local alpha = round(`ribbonalpha' * 100)
	forvalues c = 1/`nrc' {
		mata: st_local("rgb", invtokens(strofreal(__nwp_rbCC[`c', .])))
		local cmd `"(area ry rx if rc == `c', cmissing(n) nodropbase fcolor("`rgb'%`alpha'") lwidth(none) lcolor("`rgb'%`alpha'")) `cmd'"'
	}
	// labels
	if `nlc' > 0 {
		forvalues c = 1/`nlc' {
			qui summarize lang if lcls == `c', meanonly
			local a = round(r(mean))
			qui summarize lright if lcls == `c', meanonly
			local pos = cond(r(mean) == 1, 3, 9)
			local cmd `"`cmd' (scatter ly lx if lcls == `c', msymbol(i) mlabel(ltxt) mlabposition(`pos') mlabangle(`a') mlabgap(0.5) mlabcolor(black) mlabsize(`labs') `labelopt')"'
		}
	}
	forvalues g = 1/`ngl' {
		mata: st_local("rgb", invtokens(strofreal(__nwp_rbGC[`g', .])))
		local cmd `"`cmd' (scatter gy gx in `g', msymbol(i) mlabel(gtxt) mlabvposition(gpos) mlabcolor("`rgb'") mlabsize(medsmall) mlabgap(0))"'
	}
	local viewopt `"xscale(off range(-`L' `L')) yscale(off range(-`L' `L')) xlabel(none) ylabel(none) xtitle("") ytitle("")"'
	local sizeopt ""
	if !regexm(`"`twowayopt'"', "xsize") local sizeopt "xsize(6)"
	if !regexm(`"`twowayopt'"', "ysize") local sizeopt "`sizeopt' ysize(6)"
	di "{text:Plotting network...}"
	twoway `cmd', aspectratio(1) `viewopt' legend(off) graphregion(color(white)) plotregion(color(white) margin(zero)) `sizeopt' `twowayopt'
	if "`export'" != "" {
		if regexm(`"`export'"', ",[ ]*replace[ ]*$") {
			local export = trim(regexr(`"`export'"', ",[ ]*replace[ ]*$", ""))
			local replace "replace"
		}
		local export = subinstr(`"`export'"', char(34), "", .)
		di "{text:Exporting graph to `export'...}"
		graph export "`export'", `replace' `exportopt'
		return local export "`export'"
	}
	return scalar scale = `scale'
	return scalar ribbons = `nrib'
	return scalar canvas = `L'
	capture mata: mata drop __nwp_rb*
end

capture mata: mata drop nwp_rib_labels()
capture mata: mata drop nwp_rib_glabels()
mata:
// radial labels: position (x, y), the angle of the text and the side (1 right half: text runs outwards)
void nwp_rib_labels(real scalar n, real scalar rl)
{
	real matrix SEC
	real colvector mid
	SEC = st_matrix("__nwp_chsec")
	mid = mod((SEC[., 4] :+ SEC[., 5]) :/ 2, 360)
	st_store((1::n), ("lx", "ly"), (rl :* sin(mid :* pi() / 180), rl :* cos(mid :* pi() / 180)))
	st_store((1::n), "lright", mid :< 180)
	st_store((1::n), "lang", (mid :< 180) :* (90 :- mid) :+ (mid :>= 180) :* (270 :- mid))
	external string colvector __nwp_rbl
	st_sstore((1::n), "ltxt", substr(__nwp_rbl, 1, 244))
}

// group names: the middle of the group, at radius rg; mlabvposition (clock position)
void nwp_rib_glabels(real scalar G, real scalar rg)
{
	real matrix SEC
	real scalar g, mid, p
	real colvector idx
	SEC = st_matrix("__nwp_chsec")
	for (g = 1; g <= G; g++) {
		idx = selectindex(SEC[., 1] :== g)
		mid = mod((min(SEC[idx, 4]) + max(SEC[idx, 5])) / 2, 360)
		st_store(g, "gx", rg * sin(mid * pi() / 180))
		st_store(g, "gy", rg * cos(mid * pi() / 180))
		p = mod(round(mid / 30), 12)
		st_store(g, "gpos", p == 0 ? 12 : p)
	}
}
end

capture mata: mata drop nwp_rib_store()
mata:
void nwp_rib_store()
{
	external real matrix __nwp_rbTP
	if (rows(__nwp_rbTP) > 0) st_store((1::rows(__nwp_rbTP)), ("tx", "ty", "tc"), __nwp_rbTP)
}
end
