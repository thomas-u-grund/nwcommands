*! _nwreservedvar: variables the package keeps for the node names and the node selection cannot receive the results of a command
*! (generate(_nwnode) replace would remove the names of the nodes and every later command would stop with error 459).
capture program drop _nwreservedvar
program _nwreservedvar
	foreach name of local 0 {
		if inlist(`"`name'"', "_nwnode", "_nwinclude") {
			di `"{err}{p 0 0 2}{bf:`name'} is the variable that holds the node names (or the node selection) and cannot be used for the results; choose another name.{p_end}"'
			exit 198
		}
	}
end
