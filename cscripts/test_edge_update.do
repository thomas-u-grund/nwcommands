* Edge cases of nwupdate: release lines with quotes, bars, braces, a byte order mark and Windows line ends; version numbers compared as
* numbers; lines that are no releases; files that are empty or missing. The list is read from a local file with from(); no internet.
clear all
set more off
local dir "`c(tmpdir)'/nwupdate_edge_`=int(runiform()*1e8)'"
mkdir `"`dir'"'
tempname fh

* ---- a summary keeps its quotes, braces, backtick, dollar sign, percent sign and later bars (the text goes to the screen as it is)
file open `fh' using `"`dir'/q.txt"', write text replace
file write `fh' `"nwcommands|3.60.0|2099-01-01|stopped with "file ..." and {braces} and 50% and a|bar"'  _n
file write `fh' "nwcommands|3.59.0|2099-01-01" _n
file write `fh' "nwcommands|3.58.0" _n
file write `fh' "nwcommands||2099-01-01|no version" _n
file write `fh' "||3.70.0|2099-01-01|no package" _n
file write `fh' "garbage" _n
file write `fh' "|||" _n
file write `fh' "NWCOMMANDS|3.80.0|2099-01-01|upper case is another package" _n
file write `fh' "nwfoo|9.9.9|2099-01-01|unknown package" _n
file close `fh'
nwupdate, from(`"`dir'/q.txt"') package(nwcommands)
assert r(nreleases) == 4
assert "`r(latest_nwcommands)'" == "3.60.0"
assert r(nbehind) == 1

* ---- the output shows the text after a quote
tempfile lg
quietly log using `"`lg'"', text replace name(updlog)
nwupdate, from(`"`dir'/q.txt"') package(nwcommands)
quietly log close updlog
file open `fh' using `"`lg'"', read text
local seen 0
file read `fh' line
while r(eof) == 0 {
	if strpos(`"`macval(line)'"', "and a|bar") > 0 local seen 1
	file read `fh' line
}
file close `fh'
assert `seen' == 1

* ---- a byte order mark at the start of the file, and Windows line ends
file open `fh' using `"`dir'/bom.txt"', write binary replace
file write `fh' %1bu (239) %1bu (187) %1bu (191)
foreach s in "nwcommands|3.71.0|2099-01-01|bom line" "nwcommands|3.50.0|2099-01-01|second" {
	file write `fh' %`=length("`s'")'s ("`s'") %1bu (13) %1bu (10)
}
file close `fh'
nwupdate, from(`"`dir'/bom.txt"') package(nwcommands)
assert r(nreleases) == 2
assert "`r(latest_nwcommands)'" == "3.71.0"

* ---- numeric comparison of the versions: 3.9.0 < 3.10.0; the same version is not newer
file open `fh' using `"`dir'/v.txt"', write text replace
file write `fh' "nwcommands|3.9.0|2099-01-01|a" _n "nwcommands|3.10.0|2099-01-02|b" _n
file close `fh'
nwupdate, from(`"`dir'/v.txt"') package(nwcommands)
assert "`r(latest_nwcommands)'" == "3.10.0"
quietly nwversion
local cur "`r(version)'"
file open `fh' using `"`dir'/same.txt"', write text replace
file write `fh' "nwcommands|`cur'|2099-01-02|installed" _n
file close `fh'
nwupdate, from(`"`dir'/same.txt"') package(nwcommands)
assert r(nbehind) == 0

* ---- files that are not release lists, a missing file, a directory
file open `fh' using `"`dir'/empty.txt"', write text replace
file close `fh'
capture nwupdate, from(`"`dir'/empty.txt"')
assert _rc == 198
capture nwupdate, from(`"`dir'/nofile.txt"')
assert _rc != 0
capture nwupdate, from(`"`dir'"')
assert _rc != 0
capture nwupdate, package(nwfoo) from(`"`dir'/v.txt"')
assert _rc == 198
* an address that cannot be reached: a clear error, and the time-outs are as they were
local t1 = c(timeout1)
local t2 = c(timeout2)
capture nwupdate, from("https://nwcommands.invalid/releases.txt")
assert _rc != 0
assert c(timeout1) == `t1' & c(timeout2) == `t2'

di as text "PASS test_edge_update"
