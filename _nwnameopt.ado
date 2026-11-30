*! version 3.42.0  30nov2026  author: Thomas U. Grund
* name() names a new network; generate() is the older spelling of the same option and is still accepted.
* Called right after -syntax- as    _nwnameopt, name(`name') generate(`generate') [replace(`replace')]
* Sets in the caller: generate (the new name or names, from whichever option was used) and __byname
* (1 if name() was used). With name(), an existing network is overwritten only with -replace-;
* what generate() does with an existing network is left to each command, as before.
capture program drop _nwnameopt
program _nwnameopt
	version 9
	syntax [, name(string) generate(string) replace(string)]
	c_local __byname 0
	if `"`name'"' == "" exit
	if `"`generate'"' != "" & `"`generate'"' != `"`name'"' {
		di "{err}{p 0 0 2}Specify {bf:name()} or {bf:generate()}, not both ({bf:generate()} is the older spelling of {bf:name()}).{p_end}"
		exit 198
	}
	local dups : list dups name
	if `"`dups'"' != "" {
		di "{err}{p 0 0 2}{bf:name()} names a network twice ({bf:`: word 1 of `dups''}); every result needs its own name.{p_end}"
		exit 198
	}
	if "`replace'" == "" {
		foreach one of local name {
			quietly nwvalidate `one'
			if "`r(exists)'" == "true" {
				di "{err}{p 0 0 2}Network {bf:`one'} already exists. Specify option {bf:replace} to overwrite it.{p_end}"
				exit 483
			}
		}
	}
	c_local generate `"`name'"'
	c_local __byname 1
end
