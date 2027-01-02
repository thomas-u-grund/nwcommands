*! Runs a node command once for every network of a list; the variable of network x is generate()_x.
*  _nwovernets cmd "suffixes" [netlist] [, generate() replace options]: sets the local __nwov of the caller to 1 when the
*  list has two or more networks (and the command has been run for each); otherwise it does nothing.
*  A network named twice is run once. When one network fails, the variables created for the others are dropped
*  again (no preserve: the commands may be called inside a preserve of the caller).
capture program drop _nwovernets
program _nwovernets
	gettoken cmd 0 : 0
	gettoken suffixes 0 : 0
	capture syntax [anything(name=netname)] [, GENerate(string) replace *]
	if _rc exit
	capture _nwsyntax `netname', max(9999)
	if _rc exit
	if `networks' < 2 exit
	c_local __nwov 1
	local nets : list uniq netname
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	if `: word count `generate'' > 1 {
		di "{err}{p 0 0 2}{bf:generate()} takes one name for a list of networks; the name of each network is added to it.{p_end}"
		exit 198
	}
	// every name is checked before the first variable is written
	local created
	foreach net of local nets {
		local new "`generate'_`net'"
		if "`suffixes'" != "" {
			local new ""
			foreach s of local suffixes {
				local new "`new' `generate'_`net'_`s'"
			}
		}
		foreach v of local new {
			capture confirm name `v'
			if _rc | strlen("`v'") > 32 {
				di "{err}{p 0 0 2}{bf:`v'} is not a valid variable name; choose a shorter {bf:generate()}.{p_end}"
				exit 198
			}
			capture confirm variable `v', exact
			if _rc local created "`created' `v'"
			else if "`replace'" == "" {
				di "{err}{p 0 0 2}Variable {bf:`v'} already exists. Specify option {bf:replace} to overwrite it, or choose another name.{p_end}"
				exit 110
			}
		}
	}
	foreach net of local nets {
		capture noisily `cmd' `net', generate(`generate'_`net') `replace' `options'
		if _rc {
			local rc = _rc
			foreach v of local created {
				capture drop `v'
			}
			exit `rc'
		}
	}
end
