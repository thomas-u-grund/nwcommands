cscript

* nwupdate: lists the releases newer than the installed version. The release list is read from a local file (from()),
* so the test needs no internet. The installed version of a model package is faked with a one-line ado file.

clear mata
set more off

* a fake release list: core 3.99.0, 3.98.1 (newer than installed 3.46.0 or later), 3.1.0 (older); nwsaom 1.0.1, 1.0.0
tempfile rel
file open fh using `"`rel'"', write text replace
file write fh "# test list" _n
file write fh "nwcommands|3.99.0|2099-01-02|nwfoo has a new option bar" _n
file write fh "nwcommands|3.98.1|2099-01-01|patch release. nwcentral works again." _n
file write fh "nwcommands|3.1.0|2026-01-01|an old release" _n
file write fh "nwsaom|1.0.1|2099-01-03|new effect" _n
file write fh "nwsaom|1.0.0|2099-01-01|first" _n
file write fh "nwsbm|1.1.2|2026-12-01|latest of a package that is not installed" _n
file close fh

* ---- 1. core behind, model not installed
nwupdate, from(`"`rel'"')
assert r(nreleases) == 6
assert r(nbehind) == 1
assert "`r(behind)'" == "nwcommands"
assert "`r(latest_nwcommands)'" == "3.99.0"
assert `"`r(installcmd)'"' == "nwinstall, all"

* ---- 2. a model package installed at 1.0.0: behind by one release
tempname d
local dir "`c(tmpdir)'/nwupdate_test_`=int(runiform()*1e8)'"
capture mkdir `"`dir'"'
file open fh using `"`dir'/nwsaom.ado"', write text replace
file write fh "*! version 1.0.0  01jan2099" _n
file write fh "program define nwsaom" _n "end" _n
file close fh
adopath ++ `"`dir'"'
nwupdate, from(`"`rel'"') package(nwsaom)
assert r(nbehind) == 1
assert "`r(behind)'" == "nwsaom"
assert `"`r(installcmd)'"' == "nwinstall, modelpkg(nwsaom)"
nwupdate, from(`"`rel'"')
assert r(nbehind) == 2
assert `"`r(installcmd)'"' == "nwinstall, all ; nwinstall, modelpkg(nwsaom)"

* ---- 3. up to date: installed equals the newest release
file open fh using `"`dir'/nwsaom.ado"', write text replace
file write fh "*! version 1.0.1  01jan2099" _n
file write fh "program define nwsaom" _n "end" _n
file close fh
nwupdate, from(`"`rel'"') package(nwsaom)
assert r(nbehind) == 0
assert `"`r(installcmd)'"' == ""
nwupdate, from(`"`rel'"') package(nwsaom) all
assert r(nbehind) == 0

* ---- 4. errors
capture nwupdate, package(nwfoo)
assert _rc == 198
capture nwupdate, from(`"`c(tmpdir)'/does_not_exist_nwupdate.txt"')
assert _rc != 0
file open fh using `"`dir'/empty.txt"', write text replace
file write fh "# nothing" _n
file close fh
capture nwupdate, from(`"`dir'/empty.txt"')
assert _rc == 198

* ---- 5. version comparison does not compare text: 3.100.0 is newer than 3.99.0
file open fh using `"`dir'/rel2.txt"', write text replace
file write fh "nwcommands|3.100.0|2099-02-01|big minor" _n
file close fh
nwupdate, from(`"`dir'/rel2.txt"') package(nwcommands)
assert r(nbehind) == 1

* ---- 6. the file order does not matter: the latest release is the highest version, the lines are newest first
file open fh using `"`dir'/rel3.txt"', write text replace
file write fh "nwcommands|3.47.0|2099-01-01|middle" _n
file write fh "nwcommands|3.200.0|2099-01-02|newest" _n
file write fh "nwcommands|3.46.0|2026-12-05|installed one" _n
file write fh "nwcommands|3.48.0|2099-01-03|older than newest by version" _n
file close fh
nwupdate, from(`"`dir'/rel3.txt"') package(nwcommands)
assert "`r(latest_nwcommands)'" == "3.200.0"
assert r(nbehind) == 1

adopath - `"`dir'"'
di as text "test_nwupdate: all assertions passed"
