*! version 3.42.0  30nov2026  author: Thomas U. Grund
* The names of the networks that ntimes(#) creates, in the caller's local __ntnames; all are settled before the first
* network is made.
*   a name typed by the user (given(1)): stem_1 ... stem_#; if one is in use the command stops, unless replace
*   the default name (given(0)):         the next # free numbers: stem_1, stem_2, ..., leaving out those in use
capture program drop _nwtimesnames
program _nwtimesnames
	version 9
	syntax , stem(name) times(integer) given(integer) [replace]
	local names ""
	local n 0
	local k 0
	while `n' < `times' {
		local ++k
		quietly nwvalidate `stem'_`k'
		if "`r(exists)'" == "true" {
			if !`given' continue
			if "`replace'" == "" {
				di "{err}{p 0 0 2}Network {bf:`stem'_`k'} already exists. Specify option {bf:replace} to overwrite it, or choose another name.{p_end}"
				exit 483
			}
		}
		local names `names' `stem'_`k'
		local ++n
	}
	c_local __ntnames `names'
end
