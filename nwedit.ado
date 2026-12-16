*! version 1.0.0  16dec2026  Thomas U. Grund
*! change a network in the drawing window; the same window as nwdraw
capture program drop nwedit
program define nwedit, rclass
	version 17.0
	gettoken netname rest : 0, parse(" ,")
	if `"`netname'"' == "" | `"`netname'"' == "," {
		di as err "say which network: {bf:nwedit} {it:netname}; for a new drawing use {bf:nwdraw}"
		exit 198
	}
	// no switch to an interview map here (map as an option still opens one)
	local comma = cond(strpos(`"`rest'"', ","), "", ",")
	nwdraw `netname' `rest' `comma' nomapbox
	return add
end
