capture program drop nwgenvar
program nwgenvar
	local arg ="`0'"
	// variables only: a network function or expression belongs to nwgen
	local varfcn "degree|outdegree|indegree|isolates|components|lgc|clustering|closeness|farness|nearness|between|evcent|context"
	local alterfcn "mean|wmean|sum|min|max|sd|count|diversity|proportion"
	if regexm(`"`arg'"', "=") {
		if !regexm(`"`arg'"', "^[^=]*=[ ]*(`varfcn')[ ]*[(]") & !regexm(`"`arg'"', "^[^=]*=[ ]*(`alterfcn')[(][ ]*alter[.]") {
			di "{err}{p 0 0 2}{bf:nwgenvar} creates variables only. To create a network use {helpb nwgen}.{p_end}"
			exit 198
		}
	}
	nwgen `arg'
end
