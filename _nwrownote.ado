*! The note on rows added to data that had no node names: _nwrownote rows netname observations
capture program drop _nwrownote
program _nwrownote
	args rows net obs
	// the rows may have been removed again (a command that works on a copy of the data)
	if _N <= `obs' exit
	// a temporary network of a command is not named
	local which "of network {bf:`net'}"
	if substr("`net'", 1, 2) == "__" local which "of the network"
	di as txt "{p 0 0 2}(note: `rows' rows for the nodes `which' were added in front of your `obs' observations, which had no node names. To keep your data apart, save them and {bf:clear} before you work with the network; see {help nwattributes}.){p_end}"
end
