*! version 3.42.0  30nov2026  author: Thomas U. Grund
* Drops the networks with exactly these names; a name without a network is passed over. Every command that clears the
* name of a result before it makes it uses this, never nwdrop: nwdrop would take the name for an abbreviation and
* drop another network.
* Called as    _nwdropexact name [name ...]
capture program drop _nwdropexact
program _nwdropexact
	version 9
	syntax [anything(name=names)]
	foreach one of local names {
		_nwexists `one'
		if `__nwexists' capture nwdrop `one'
	}
end
