*! version 3.42.0  30nov2026  author: Thomas U. Grund
* The name of a result network that the user did not name: the default, or the next free name when the default is taken.
* Called as    _nwdefaultname default    Sets in the caller: __freename
capture program drop _nwdefaultname
program _nwdefaultname
	version 9
	args stem
	quietly nwvalidate `stem'
	local free "`r(validname)'"
	if "`free'" != "`stem'" {
		di "{txt}{p 0 0 2}(network {res}`stem'{txt} exists; the result is network {res}`free'{txt}){p_end}"
	}
	c_local __freename "`free'"
end
