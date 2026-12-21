capture program drop nwinstall
program nwinstall, rclass
	// nogui is read from the raw command line: with the option gui declared, Stata would swallow nogui as its negation
	local __raw = lower(`"`0'"')
	local nogui = cond(regexm(`"`__raw'"', "(^|[ ,])nogui([ ,]|$)"), "nogui", "")
	if "`nogui'" != "" local 0 = ustrregexra(`"`0'"', "(?i)(^|[ ,])nogui(?=[ ,]|$)", "$1")
	syntax [, update menu(string) usermenu gui permanently dialog remove downloadoff help ado ext all path(string) LOCALcopy from(string) dest(string) MODELs EVERYthing MODELPkg(string) RELease(string) MODELSFrom(string) DUPcheck BUILDplugin(string) BUILDMata(string) BUILDFrom(string) BUILDKeep NOPing]
	
	// supported Stata versions: 17 and 18 (the Mata libraries are built with Stata 17); older versions are untested, not blocked
	if c(stata_version) < 17 {
		di as text "nwcommands is tested with Stata 17 and 18; your Stata is version " c(stata_version)
	}

	// buildplugin(): compile the native plugins of the core and the model packages on this computer (nwinstall_buildplugin.ado)
	// buildplugin() with nothing inside means all plugins (Stata cannot tell an empty option from a missing one, so look at the text)
	if "`buildplugin'" == "" & ustrregexm(`"`__raw'"', "(?i)(^|[ ,])buildp[a-z]*\(\s*\)") local buildplugin "all"
	if "`buildplugin'" != "" {
		nwinstall_buildplugin, pkgs(`buildplugin') from(`buildfrom') release(`release') `=cond("`buildkeep'" != "", "keep", "")' dest(`dest')
		return add
		exit
	}

	// buildmata(): rebuild the Mata libraries with the Stata that is running (fallback and repair, nwinstall_buildmata.ado)
	if "`buildmata'" != "" {
		nwinstall_buildmata, pkgs(`buildmata') from(`"`buildfrom'"') release(`release') `=cond("`buildkeep'" != "", "keep", "")' dest(`dest')
		return add
		exit
	}

	// dupcheck: report dialog files that exist in more than one folder of the ado path (read-only, nothing is changed)
	if "`dupcheck'" != "" {
		nwinstall_dlgscan
		return scalar ndup = r(ndup)
		exit
	}

	// nogui: leave the "Network Analysis" menu and the profile.do line out (for all and everything)
	if "`nogui'" != "" {
		if "`everything'`all'" == "" {
			di as err "nogui can only be used together with all or everything"
			exit 198
		}
		if "`gui'`permanently'`usermenu'" != "" {
			di as err "nogui cannot be combined with gui, permanently or usermenu"
			exit 198
		}
	}

	// nwinstall with no option does nothing (and must not send an install count): say what to type
	if "`update'`menu'`usermenu'`gui'`permanently'`dialog'`remove'`downloadoff'`help'`ado'`ext'`all'`localcopy'`models'`everything'`modelpkg'`dupcheck'" == "" {
		di as err "{p 0 0 2}nwinstall needs an option; without one it installs nothing. To install or update the core type {stata nwinstall, all:nwinstall, all}; add the model packages and nwknotly with {stata nwinstall, everything:nwinstall, everything}. In a do-file or batch run add {bf:nogui}, for example {bf:nwinstall, all nogui}. See {help nwinstall}.{p_end}"
		exit 198
	}

	// everything = the core (exactly what all installs) plus the seven model packages (what models installs), as one consistent set
	if "`everything'" != "" {
		local all "all"
		local models "models"
		if "`modelpkg'" != "" {
			di as err "{p 0 0 2}everything installs all seven model packages; it cannot be combined with modelpkg(){p_end}"
			exit 198
		}
	}

	// gui is the documented name of the option that installs the "Network Analysis" menu and dialogs permanently; permanently remains accepted as the older name
	if "`gui'" != "" local permanently "permanently"

	// the model packages nwsaom, nwergm, nwdynam, nwrem, nwalaam, nwsbm, nwlsm are separate GPL-3 packages (nwinstall_models.ado)
	local __nw_models = ("`models'" != "" | "`modelpkg'" != "")
	if `__nw_models' & "`update'`usermenu'`permanently'`dialog'`downloadoff'`help'`ado'`ext'`all'`localcopy'" == "" {
		nwinstall_models, pkgs(`modelpkg') release(`release') from(`modelsfrom') `remove'
		capture noisily nwinstall_ping, kind(models) state(na) `noping' `remove' `=cond(`"`modelsfrom'"' != "", "customsource", "")'
		exit
	}
	if "`usermenu'" != "" | "`downloadoff'" != "" {
		window menu clear
		qui nwinstall_menu, menu("`menu'")
		exit
	}
	
	if "`update'" != "" {
		window menu clear
		nwinstall, help usermenu menu("`menu'")
		// ADD NEW PACKAGES HERE	
	}
	
	// first installation or update: is the core already there? (only the kind of the anonymous install count; nothing is stored about you)
	capture quietly findfile nwset.ado
	local __nw_state = cond(_rc == 0, "update", "new")
	capture confirm number 1
	local pathgiven = ("`path'" != "")
	if "`path'" == "" {
		// BUGFIX (3.17.3): the default was the current folder, so a run from a project folder (or a batch run)
		// wrote profile.do where Stata reads it only when it starts in that folder. See nwinstall_profiledir.
		nwinstall_profiledir
		local path `"`r(dir)'"'
	}
	// source of the core package files: GitHub, or from() (a local folder or URL; used by tools/smoke_fresh_install.sh)
	local __nw_src = cond(`"`from'"' == "", "https://raw.githubusercontent.com/thomas-u-grund/nwcommands/main", `"`from'"')
	
	tempname fh1 fh2

	// everything: before touching anything, make sure every model repository is reachable and that no model needs a newer core than the one about to be installed
	if "`everything'" != "" & "`remove'" == "" & "`localcopy'" == "" {
		nwinstall_corever, src(`"`__nw_src'"')
		local __nw_cv "`r(ver)'"
		nwinstall_models, release(`release') from(`modelsfrom') preflight corever(`__nw_cv')
		nwinstall_models, from(`modelsfrom') preflight corever(`__nw_cv') knotly       // the companion package nwknotly
	}
	
	if "`all'" != "" {
		local help = "help"
		local dialog = "dialog"
		if "`nogui'" == "" local permanently = "permanently"
	}

	// Offline install path (see the "Computers without internet access
	// or admin rights" section of nwinstall.sthlp): for machines that
	// cannot reach GitHub or cannot write anywhere but their own
	// PERSONAL ado directory. Copies files directly from an already-
	// obtained full nwcommands source folder (`from()', default: the
	// current directory) into a local ado directory (`dest()', default:
	// c(sysdir_personal) - already on Stata's default adopath, so
	// nothing further needs to be set for the default case) instead of
	// running `net install' against the GitHub repo.
	if "`localcopy'" != "" {
		if "`from'" == "" {
			local from "`c(pwd)'"
		}
		if "`dest'" == "" {
			local dest : sysdir PERSONAL
		}
		capture mkdir "`dest'"
		if "`ado'" != "" | "`all'" != "" {
			nwinstall_copymanifest, manifest("_pkg_ado.txt") from("`from'") dest("`dest'")
			capture copy "`from'/nwinstall_buildplugin.ado" "`dest'/nwinstall_buildplugin.ado", replace
			capture copy "`from'/nwinstall_buildmata.ado" "`dest'/nwinstall_buildmata.ado", replace
			nwinstall_ancillary, from(`"`from'"') dest(`"`dest'"')
		}
		if "`help'" != "" | "`all'" != "" {
			nwinstall_copymanifest, manifest("_pkg_hlp.txt") from("`from'") dest("`dest'")
		}
		if "`dialog'" != "" | "`all'" != "" {
			nwinstall_copydialogs, from("`from'") dest("`dest'")
		}
		di as result _n "Copied nwcommands files from `from' into `dest'."
		if `"`dest'"' != `"`: sysdir PERSONAL'"' {
			di as result "{p 0 0 2}This is not your PERSONAL ado directory - add it to your ado path in every session, e.g. with:{p_end}"
			di as text `"    adopath ++ "`dest'""'
			di as text "{p 0 0 2}(add that same line to your profile.do to make it permanent - see {help nwinstall##offline:help nwinstall} for the exact steps).{p_end}"
		}
	}

	// Stata's own .pkg format has a hard, previously-undiscovered line
	// limit ("package file too long" - confirmed empirically, see
	// _nwdeploy.ado's own comment on nwdeploy_writepkgchunks) that this
	// package's core command count and help-file count both exceed, so
	// _nwdeploy.ado now ships each as several numbered packages
	// (nwcommands-ado1.pkg, nwcommands-ado2.pkg, ...) instead of one.
	// Installing them all means trying chunk numbers upward until one
	// genuinely doesn't exist - `capture' turns that expected stop into
	// a silent, clean loop exit rather than a surfaced error, matching
	// how many chunks stata.toc happens to list right now without this
	// command needing to hardcode that count.
	if ("`ado'" != "" | "`all'" != "") & "`localcopy'" == "" {
		capture ado uninstall "nwcommands-ado"
		net from "`__nw_src'"
		// no `all': the ancillary files (templates, JavaScript, viewer binaries) are copied by nwinstall_ancillary below,
		// with their lib/ layout; `all' only dropped them, flattened, into the current working directory
		nwinstall_chunks, kind(ado) src(`"`__nw_src'"')
		local __nw_failed `"`__nw_failed' `r(failed)'"'
		// The loop's own natural exit is an EXPECTED, captured failure
		// (chunk `i' genuinely doesn't exist) - without this, that
		// leaves a misleading nonzero `_rc' standing even when every
		// real chunk installed successfully (the same `_rc'-staleness
		// bug class fixed elsewhere this session, e.g. nwsync.ado).
		capture confirm number 1
		// net install puts nwset.ado and the other n* files into PLUS/n; nwplot and nwmovie look next to nwset.ado
		local __nw_instdir : sysdir PLUS
		nwinstall_ancillary, from(`"`__nw_src'"') dest(`"`__nw_instdir'n"')
	}

	if "`help'" != "" & "`localcopy'" == "" {
		capture ado uninstall "nwcommands-hlp"
		net from "`__nw_src'"
		nwinstall_chunks, kind(hlp) src(`"`__nw_src'"') all
		local __nw_failed `"`__nw_failed' `r(failed)'"'
		capture confirm number 1
	}

	if "`localcopy'" == "" {
		// REMOVED (2026-09-02): nwcommands-ext.pkg (nwdissimilar/
		// nwhierarchy/nwdendrogram) used to be its own separately
		// net-installed package, requested via the `ext' option. It
		// turned out to be 100% redundant - all three commands'
		// .ado/.sthlp files were ALREADY listed in _pkg_ado.txt/
		// _pkg_hlp.txt too, so they already ship as part of the
		// ordinary `ado'/`help' install above; there was never a real
		// reason to call them out as a separate "Extension" distinct
		// from every other command in the package. The `ext' option
		// itself stays accepted (a harmless no-op) for any saved
		// script that still passes it. What remains genuinely needed
		// here is migration: a user who installed under the old
		// "nwcommands-ext" name (or the transient, never-published
		// "nwcommands-ext1" this fix briefly used mid-development)
		// would otherwise be left with a stale duplicate registered
		// after upgrading - uninstall both (each `capture'd, since
		// neither may exist for a given user) unconditionally, not
		// gated on `ext', so it always runs once on every update.
		capture ado uninstall "nwcommands-ext"
		capture ado uninstall "nwcommands-ext1"
	}


	if "`dialog'" != "" & "`localcopy'" == "" {
		capture ado uninstall "nwcommands-dlg"
		net from "`__nw_src'"
		// BUGFIX: was a single `net install "nwcommands-dlg", all' -
		// the dialog rebuild grew the .dlg count past Stata's
		// per-package line limit (see _nwdeploy.ado's own comment on
		// nwdeploy_writepkgchunks), so nwcommands-dlg.pkg is now
		// shipped chunked (nwcommands-dlg1.pkg, -dlg2.pkg, ...) just
		// like -ado/-hlp already were; this loop matches those.
		nwinstall_chunks, kind(dlg) src(`"`__nw_src'"') all
		local __nw_failed `"`__nw_failed' `r(failed)'"'
		capture confirm number 1
	}
	
	
	if "`remove'" == "" & ("`ado'" != "" | "`all'" != "") {
		capture mata: mata mlib index   // the core library lnwcommands.mlib has just been installed; harmless if it fails
	}
	if `__nw_models' {
		nwinstall_models, pkgs(`modelpkg') release(`release') from(`modelsfrom') `remove' `=cond("`everything'" != "" & "`remove'" == "", "stop", "")'
	}
	// the companion package nwknotly goes with the core (all) and with the whole set (everything); not with models alone.
	// From a local copy (localcopy) it is left out, unless everything with modelsfrom() brings it along.
	if "`all'" != "" & ("`localcopy'" == "" | "`everything'" != "") {
		if "`everything'" != "" {
			nwinstall_models, from(`modelsfrom') `remove' knotly
		}
		else {                                     // all alone: a missing nwknotly must never spoil the core install
			capture noisily nwinstall_models, from(`modelsfrom') `remove' knotly
		}
	}

	set more off
	
	local __nw_guimsg ""
	if "`remove'" != "" {
		capture window menu clear
		capture window menu refresh
		local __nw_instdir : sysdir PLUS
		nwinstall_ancillary, dest(`"`__nw_instdir'n"') remove
		// the ado, help and dialog files are installed as numbered packages (nwcommands-ado1, -ado2, ...); the unnumbered names are the older layout
		foreach __pk in ado hlp dlg {
			capture ado uninstall "nwcommands-`__pk'"
			forvalues __i = 1/30 {
				capture ado uninstall "nwcommands-`__pk'`__i'"
			}
		}
		capture ado uninstall "nwcommands-ext"
		capture ado uninstall "nwcommands-ext1"
		local permanently "permanently"
	}
	else if "`nogui'" == "" {
		// the menu is built after "window menu clear" (inside nwinstall_menu), so running this twice in one session shows each entry once;
		// a failure here (for example a Stata without window menus) is only a warning and never stops an install or a batch run
		capture noisily qui nwinstall_menu, menu("`menu'")
		if _rc {
			di as text "{p 0 0 2}nwinstall: the menu could not be built in this session (error " _rc "); the installation itself is complete. Try{space 2}nwinstall, usermenu{space 2}in an interactive Stata.{p_end}"
		}
	}
		
		
	if "`permanently'" != "" {
		// BUGFIX (3.1.1): the profile.do edit no longer uses `shell' (mv/rename) at all.
		// The old Mac/Unix code built  shell export PATH="...`c(adopath)'..."; mv ...
		// and c(adopath) contains compound-quoted entries (`"dir"') whenever a directory
		// was added with `adopath ++ "dir"'. That unbalanced the shell quote, so mv never ran,
		// while the original profile.do had already been erased: silent loss of the user's
		// profile.do. Now the new content goes to a temp file, is verified, and replaces the
		// original with Stata's own copy (no shell, no quoting issue, same on every OS); the
		// original is never erased, and any failure leaves it untouched (or restores it).
		// The line "nwinstall, usermenu" is written at most once: older spellings of it count as the same line,
		// and a menu line of any other origin (or in another profile.do that Stata reads) stops us from adding a second menu.
		local otherprof ""
		nwinstall_otherprofiles, path(`"`path'"') `=cond(`pathgiven', "explicit", "")'
		local otherprof `"`r(files)'"'
		capture findfile "profile.do", path(`"`path'"')
		if _rc == 0 {
			local existingProfile `"`r(fn)'"'
			local targetfile `"`existingProfile'"'
			nwinstall_rewriteprofile, file(`"`existingProfile'"') tmp(`"`path'/profile_nwinstall.tmp"') action(`=cond("`remove'" != "", "remove", "add")') others(`"`otherprof'"')
			local __nw_status "`r(status)'"
		}
		else if "`remove'" == "" {
			// no profile.do yet: create it, unless a menu line already exists in another profile.do that Stata reads
			local targetfile `"`path'/profile.do"'
			nwinstall_scanmany, files(`"`otherprof'"')
			if r(nmenu) > 0 {
				local __nw_status "elsewhere"
				di as text `"{p 0 0 2}nwinstall: the menu is already started from `r(first)' (line: `r(line)'); no second line was added, and no new profile.do was created.{p_end}"'
			}
			else {
				capture file open `fh2' using `"`path'/profile.do"', write text
				if _rc != 0 {
					di as error `"nwinstall: could not create `path'/profile.do (rc = `=_rc')"'
					local __nw_status "failed"
				}
				else {
					file write `fh2' `"nwinstall, usermenu"' _n
					file close `fh2'
					local __nw_status "added"
				}
			}
		}
		if "`remove'" == "" {
			if "`__nw_status'" == "added" local __nw_guimsg `"Network Analysis menu: installed. The line 'nwinstall, usermenu' was added to `targetfile'; the menu is built once each time Stata starts."'
			if "`__nw_status'" == "present" local __nw_guimsg `"Network Analysis menu: already set up in `targetfile'; the line was not added a second time."'
		}
	}	

	if "`remove'" == "" & ("`dialog'" != "" | "`all'" != "" | "`localcopy'" != "") {
		// read-only: a dialog file that exists in several folders of the ado path is used from the first one only
		nwinstall_dlgscan
	}

	if "`__nw_guimsg'" != "" di as text _n `"`__nw_guimsg'"'
	else if "`nogui'" != "" & "`remove'" == "" di as text _n "{p 0 0 2}Network Analysis menu: not installed (nogui). To add it later type: nwinstall, gui{p_end}"

	if "`everything'" != "" & "`remove'" == "" {
		// the versions of the whole set, as nwversion shows them (the model packages are indexed by the Mata call above)
		capture program drop nwversion
		nwversion
	}
	else if "`all'" != "" & !`__nw_models' & "`remove'" == "" {
		di as text _n "{p 0 0 2}To also install the model packages type: nwinstall, models{space 3}(or nwinstall, everything){p_end}"
	}
	// parts of the core that could not be downloaded (3.20.1: these used to be skipped without a message)
	local __nw_failed = strtrim(`"`__nw_failed'"')
	if `"`__nw_failed'"' != "" {
		di as err _n "{p 0 0 2}nwinstall: the installation is INCOMPLETE. These parts could not be downloaded from `__nw_src': `__nw_failed'. Check the internet connection and run the same nwinstall command again.{p_end}"
		exit 677
	}
	// one anonymous install count, for a finished download install only (see the privacy section of the help file)
	local __nw_kind = cond("`everything'" != "", "everything", cond("`all'" != "", "all", cond("`update'" != "", "update", "parts")))
	capture noisily nwinstall_ping, kind(`__nw_kind') state(`__nw_state') `noping' `remove' `localcopy' `=cond(`"`from'"' != "", "customsource", "")'
end


capture program drop nwinstall_ping
program nwinstall_ping
	// ONE anonymous count per finished install: version of the package, kind of install, first installation or update, operating system, Stata version.
	// No IP address, no identifier, nothing about the computer or the user. The counter keeps one number per day and combination
	// (tools/nwstats). Off with the option noping, with  global NW_NOPING 1  (profile.do) or with the environment variable
	// NW_NOPING or DO_NOT_TRACK. Never for remove, localcopy or an install from from() (offline and test installs).
	// A slow or blocked network cannot hold the install up (timeouts of 2 seconds, restored afterwards) or break it (everything is captured).
	syntax , kind(string) [state(string) NOPing remove localcopy customsource]
	if "`noping'`remove'`localcopy'`customsource'" != "" exit
	if `"$NW_NOPING"' != "" & `"$NW_NOPING"' != "0" exit
	foreach __v in NW_NOPING DO_NOT_TRACK {
		local __e : environment `__v'
		if `"`__e'"' != "" & `"`__e'"' != "0" exit
	}
	di as text "{p 0 0 2}nwinstall sends one anonymous install count (version, kind of install, new or update, operating system, Stata version; no IP address, no ID). To turn it off, add the option noping or see {help nwinstall##privacy:help nwinstall}.{p_end}"
	local __t1 = c(timeout1)
	local __t2 = c(timeout2)
	set timeout1 2
	set timeout2 2
	capture {
		nwinstall_corever, src("https://raw.githubusercontent.com/thomas-u-grund/nwcommands/main")
		local __ver "`r(ver)'"
		if "`__ver'" == "" local __ver "unknown"
		tempfile __tmp
		quietly copy "https://nwstats.knotly.workers.dev/p?v=`__ver'&k=`kind'&s=`state'&os=`c(os)'&st=`c(stata_version)'" "`__tmp'", replace
	}
	set timeout1 `__t1'
	set timeout2 `__t2'
end


capture program drop nwinstall_corever
program nwinstall_corever, rclass
	// version of the core package at the install source (its nwcommands.pkg, line "d Version: X.Y.Z"); empty if unreadable
	syntax , src(string)
	tempfile pk
	local ver ""
	capture copy `"`src'/nwcommands.pkg"' `"`pk'"', replace
	if _rc == 0 {
		tempname fh
		file open `fh' using `"`pk'"', read text
		file read `fh' line
		while r(eof) == 0 {
			if substr(`"`line'"', 1, 11) == "d Version: " & "`ver'" == "" local ver = strtrim(substr(`"`line'"', 12, .))
			file read `fh' line
		}
		file close `fh'
	}
	return local ver "`ver'"
end


capture program drop nwinstall_countlines
program nwinstall_countlines, rclass
	// number of lines of a text file; r(rc) != 0 if it cannot be read
	syntax , file(string)
	tempname fh
	return scalar n = 0
	capture file open `fh' using `"`file'"', read text
	if _rc != 0 {
		return scalar rc = _rc
		exit
	}
	local n = 0
	capture {
		file read `fh' line
		while r(eof) == 0 {
			local ++n
			file read `fh' line
		}
	}
	local rc = _rc
	capture file close `fh'
	return scalar rc = `rc'
	return scalar n = `n'
end


capture program drop nwinstall_classify
program nwinstall_classify, rclass
	// Classifies one line of a profile.do (r(kind)):
	//   ours     "nwinstall, usermenu" or the older "nwinstall, downloadoff" (any spacing, case, quietly/capture prefix, trailing // comment)
	//   legacy   "run nwinstall_dlg.do", the line nwcommands 1.1.x wrote (that do-file no longer exists)
	//   foreign  a menu line of another origin: "window menu ... Network Analysis", nwcommands menu, nw_menu, nwmenu
	//   other    anything else (including comments)
	syntax , [line(string)]
	local t = strtrim(`"`line'"')
	local k "other"
	if substr(`"`t'"', 1, 1) != "*" & substr(`"`t'"', 1, 2) != "//" {
		local cpos = strpos(`"`t'"', " //")
		if `cpos' > 0 local t = substr(`"`t'"', 1, `cpos' - 1)
		local n = lower(`"`t'"')
		local n = subinstr(`"`n'"', " ", "", .)
		local n = subinstr(`"`n'"', char(9), "", .)
		local n = subinstr(`"`n'"', char(34), "", .)
		foreach pre in capturenoisily quietly noisily capture quiet qui cap {
			if substr(`"`n'"', 1, strlen("`pre'") + 9) == "`pre'nwinstall" local n = substr(`"`n'"', strlen("`pre'") + 1, .)
		}
		if `"`n'"' == "nwinstall,usermenu" | `"`n'"' == "nwinstall,downloadoff" local k "ours"
		else if inlist(`"`n'"', "runnwinstall_dlg.do", "donwinstall_dlg.do", "runnwinstall_dlg", "donwinstall_dlg") local k "legacy"
		else if strpos(`"`n'"', "windowmenu") > 0 & strpos(`"`n'"', "networkanalysis") > 0 local k "foreign"
		else if inlist(`"`n'"', "nwcommandsmenu", "nw_menu", "nwmenu", "nwcommands_menu", "nwcommands,menu") local k "foreign"
		else if substr(`"`n'"', 1, 8) == "nw_menu," | substr(`"`n'"', 1, 7) == "nwmenu," local k "foreign"
	}
	return local kind "`k'"
end


capture program drop nwinstall_profiledir
program nwinstall_profiledir, rclass
	// The folder of profile.do when path() is not given. Stata reads profile.do from the folder where Stata is
	// installed, the current folder, the path, the home folder (Windows: %USERPROFILE%; macOS: ~/Documents/Stata)
	// and the ado-path ([GSW] B.3, [GSM] B.1, [GSU] B.1). The current folder is not used: Stata reads a profile.do
	// there only when it starts in that folder. An existing profile.do in the home folder, PERSONAL or SITE is
	// edited; otherwise one is created in the home folder (Unix: PERSONAL, which is on the ado-path).
	local home ""
	if c(os) == "Windows" {
		local home : environ USERPROFILE
	}
	else if c(os) == "MacOSX" {
		local h : environ HOME
		if `"`h'"' != "" local home `"`h'/Documents/Stata"'
	}
	local cands ""
	if `"`home'"' != "" local cands `""`home'""'
	local cands `"`cands' "`c(sysdir_personal)'" "`c(sysdir_site)'""'
	foreach d of local cands {
		local f = subinstr(`"`d'/profile.do"', "//", "/", .)
		capture confirm file `"`f'"'
		if _rc == 0 {
			return local dir `"`d'"'
			exit
		}
	}
	if `"`home'"' == "" {
		local home `"`c(sysdir_personal)'"'
		local parent = substr(`"`home'"', 1, length(`"`home'"') - 1)
		local parent = substr(`"`parent'"', 1, strrpos(`"`parent'"', "/") - 1)
		if `"`parent'"' != "" capture mkdir `"`parent'"'
	}
	else if c(os) == "MacOSX" capture mkdir `"`h'/Documents"'
	capture mkdir `"`home'"'
	return local dir `"`home'"'
end

capture program drop nwinstall_otherprofiles
program nwinstall_otherprofiles, rclass
	// The profile.do files Stata may read besides the one nwinstall edits (read-only use): the folders STATA, SITE, PERSONAL and the current folder;
	// when path() was not given also the user's Stata folder in the home directory. The target file itself is left out.
	// Each folder is quoted: folder names with blanks (C:/Program Files/...) were split into pieces before 3.17.3.
	syntax , path(string) [explicit]
	local dirs `""`c(sysdir_stata)'" "`c(sysdir_site)'" "`c(sysdir_personal)'" "`c(pwd)'""'
	if "`explicit'" == "" {
		local home : environ HOME
		if `"`home'"' != "" local dirs `"`dirs' "`home'/Documents/Stata" "`home'""'
		local up : environ USERPROFILE
		if `"`up'"' != "" local dirs `"`dirs' "`up'""'
	}
	local tgt = subinstr(`"`path'/profile.do"', "//", "/", .)
	local out ""
	foreach d of local dirs {
		local f = subinstr(`"`d'/profile.do"', "//", "/", .)
		capture confirm file `"`f'"'
		if _rc == 0 & `"`f'"' != `"`tgt'"' & strpos(`" `out' "', `" "`f'" "') == 0 {
			local out `"`out' "`f'""'
		}
	}
	return local files `"`out'"'
end


capture program drop nwinstall_scanmany
program nwinstall_scanmany, rclass
	// Reads the given profile.do files (read-only) and reports lines that already start a "Network Analysis" menu
	syntax [, files(string)]
	local nmenu = 0
	local first ""
	local fline ""
	capture findfile nwinstall_dlg.do
	local legacyalive = (_rc == 0)
	tempname fh
	foreach f of local files {
		capture file open `fh' using `"`f'"', read text
		if _rc continue
		capture {
			file read `fh' line
			while r(eof) == 0 {
				nwinstall_classify, line(`"`line'"')
				local kind "`r(kind)'"
				if "`kind'" == "ours" | "`kind'" == "foreign" | ("`kind'" == "legacy" & `legacyalive') {
					local ++nmenu
					if `"`first'"' == "" {
						local first `"`f'"'
						local fline `"`line'"'
					}
				}
				file read `fh' line
			}
		}
		capture file close `fh'
	}
	return scalar nmenu = `nmenu'
	return local first `"`first'"'
	return local line `"`fline'"'
end


capture program drop nwinstall_rewriteprofile
program nwinstall_rewriteprofile, rclass
	// Adds (action(add)) or removes (action(remove)) the line "nwinstall, usermenu" in profile.do, so that it is there at most once.
	//  - "nwinstall, downloadoff" (older versions) and other spellings of the same line count as the same line; a second copy is dropped on add;
	//  - add: nothing is added when the file (or one of others()) already contains a menu line of another origin; the line and file are named in a message;
	//  - remove: our lines and the old "run nwinstall_dlg.do" line are removed; other menu lines are left alone and named in a message.
	// Safe edit: new content -> tmp file, verified by line count, backup of the original, replace
	// via -copy- (no shell), verify again, restore the backup on any failure. The original is
	// never erased; if anything fails it is left as it was and a message is printed.
	// r(status): added, present, removed, skipped (other menu line), elsewhere (menu line in another profile.do), unchanged, failed
	syntax , file(string) tmp(string) action(string) [others(string)]
	tempname fin fout
	return local status "failed"
	capture erase `"`tmp'"'
	capture file open `fin' using `"`file'"', read text
	if _rc != 0 {
		di as error `"{p 0 0 2}nwinstall: cannot read `file' (rc = `=_rc'); profile.do left unchanged{p_end}"'
		exit
	}
	capture file open `fout' using `"`tmp'"', write text replace
	if _rc != 0 {
		local rc = _rc
		capture file close `fin'
		di as error `"{p 0 0 2}nwinstall: cannot write the temporary file `tmp' (rc = `rc'); profile.do left unchanged{p_end}"'
		exit
	}
	capture findfile nwinstall_dlg.do
	local legacyalive = (_rc == 0)
	local nours = 0
	local nforeign = 0
	local nlegacy = 0
	local foreignline ""
	local changed = 0
	local nout = 0
	capture {
		file read `fin' line
		while r(eof) == 0 {
			nwinstall_classify, line(`"`line'"')
			local kind "`r(kind)'"
			if "`kind'" == "ours" {
				local ++nours
				if "`action'" == "add" & `nours' == 1 {
					file write `fout' `"`line'"' _n
					local ++nout
				}
				else local changed = 1
			}
			else if "`kind'" == "legacy" {
				local ++nlegacy
				if "`action'" == "add" {
					file write `fout' `"`line'"' _n
					local ++nout
				}
				else local changed = 1
			}
			else {
				if "`kind'" == "foreign" {
					local ++nforeign
					if `"`foreignline'"' == "" local foreignline `"`line'"'
				}
				file write `fout' `"`line'"' _n
				local ++nout
			}
			file read `fin' line
		}
		// add the line only when no menu line exists anywhere
		if "`action'" == "add" & `nours' == 0 & `nforeign' == 0 & !(`nlegacy' > 0 & `legacyalive') {
			nwinstall_scanmany, files(`"`others'"')
			if r(nmenu) == 0 {
				file write `fout' `"nwinstall, usermenu"' _n
				local ++nout
				local changed = 1
			}
			else {
				local elsewhere `"`r(first)'"'
				local elseline `"`r(line)'"'
			}
		}
	}
	local rc = _rc
	capture file close `fin'
	capture file close `fout'
	if `rc' != 0 {
		capture erase `"`tmp'"'
		di as error `"{p 0 0 2}nwinstall: editing profile.do failed (rc = `rc'); profile.do left unchanged{p_end}"'
		exit
	}
	// messages about lines we leave alone
	if "`action'" == "add" {
		if `nforeign' > 0 & `nours' == 0 {
			di as text `"{p 0 0 2}nwinstall: `file' already contains a menu line of another origin: `foreignline'{p_end}"'
			di as text "{p 2 2 2}No second menu was added. If that line starts the nwcommands menu, you can delete it and run{space 2}nwinstall, gui{space 2}again.{p_end}"
		}
		if `nlegacy' > 0 & !`legacyalive' {
			di as text `"{p 0 0 2}nwinstall: `file' contains the line{space 2}run nwinstall_dlg.do{space 2}(from nwcommands 1.1.x). That file no longer exists; the line does nothing and can be deleted.{p_end}"'
		}
		if `"`elsewhere'"' != "" {
			di as text `"{p 0 0 2}nwinstall: the menu is already started from `elsewhere' (line: `elseline'); no second line was added to `file'.{p_end}"'
		}
	}
	else if `nforeign' > 0 {
		di as text `"{p 0 0 2}nwinstall: `file' contains a menu line of another origin that was left alone: `foreignline'{p_end}"'
	}
	if "`action'" == "add" {
		local status = cond(`nours' > 0 | `nforeign' > 0 | (`nlegacy' > 0 & `legacyalive'), "present", cond(`"`elsewhere'"' != "", "elsewhere", "added"))
		if `nours' > 0 & `changed' == 0 local status "present"
		if `nforeign' > 0 & `nours' == 0 local status "skipped"
	}
	else local status = cond(`changed', "removed", "unchanged")
	// nothing to change
	if !`changed' {
		capture erase `"`tmp'"'
		return local status "`status'"
		exit
	}
	nwinstall_countlines, file(`"`tmp'"')
	if r(rc) != 0 | r(n) != `nout' {
		capture erase `"`tmp'"'
		di as error "{p 0 0 2}nwinstall: the edited copy of profile.do could not be verified; profile.do left unchanged{p_end}"
		exit
	}
	local bak `"`file'.nwinstall_bak"'
	capture copy `"`file'"' `"`bak'"', replace
	if _rc != 0 {
		capture erase `"`tmp'"'
		di as error "nwinstall: could not make a backup of profile.do; profile.do left unchanged"
		exit
	}
	capture copy `"`tmp'"' `"`file'"', replace
	local rc = _rc
	nwinstall_countlines, file(`"`file'"')
	if `rc' != 0 | r(rc) != 0 | r(n) != `nout' {
		capture copy `"`bak'"' `"`file'"', replace
		if _rc != 0 {
			di as error `"{p 0 0 2}nwinstall: writing profile.do failed and it could not be restored automatically; your original is saved as `bak'{p_end}"'
		}
		else {
			capture erase `"`bak'"'
			di as error "nwinstall: writing profile.do failed; the original was restored"
		}
		capture erase `"`tmp'"'
		exit
	}
	capture erase `"`tmp'"'
	capture erase `"`bak'"'
	return local status "`status'"
end


capture program drop nwinstall_dlgscan
program nwinstall_dlgscan, rclass
	// Read-only: lists dialog files (.dlg) of nwcommands and of the model packages that exist in more than one folder of the ado path.
	// Stata uses the first one found; the others are never used. Nothing is deleted.
	local names ""
	foreach d in PLUS PERSONAL {
		local dd : sysdir `d'
		foreach sub in "" n s d m {
			capture local fl : dir `"`dd'`sub'"' files "nw*.dlg"
			if _rc == 0 local names `"`names' `fl'"'
		}
	}
	local names : list uniq names
	local ndup = 0
	foreach f of local names {
		local hits ""
		local nh = 0
		capture findfile `f', all
		if _rc == 0 {
			// with several hits r(fn) is a list of quoted paths, with one hit a plain path
			local all_ `"`r(fn)'"'
			if substr(`"`all_'"', 1, 1) == char(34) {
				foreach h of local all_ {
					local ++nh
					local hits `"`hits' "`h'""'
				}
			}
			else {
				local nh = 1
				local hits `""`all_'""'
			}
		}
		if `nh' > 1 {
			local ++ndup
			gettoken win rest : hits
			di as text `"{p 0 0 2}nwinstall: the dialog file `f' exists in `nh' places; Stata uses the first one, `win'. The others are ignored:{p_end}"'
			foreach h of local rest {
				di as text `"    `h'"'
			}
		}
	}
	if `ndup' > 0 di as text "{p 2 2 2}Nothing was deleted. Remove the older copies by hand (or reinstall with{space 2}nwinstall, dialog) so that only one remains.{p_end}"
	return scalar ndup = `ndup'
end


capture program drop nwinstall_menu
program nwinstall_menu
	syntax [, menu(string)]
	if "`menu'" == "" {
		local menu "stUser"
	}
	// start from an empty user menu, so that building the menu a second time in the same session shows every entry once
	window menu clear
	window menu append submenu "`menu'" "Network Analysis"

	window menu append item "Network Analysis" "Example Networks" "help netexample"
	window menu append item "Network Analysis" "Getting Started" "help nwstart"
	window menu append separator "Network Analysis"
	window menu append submenu "Network Analysis" "Paths and Ego Networks"
	window menu append item "Paths and Ego Networks" "Generate a variable from alter/neighbor attributes" "db nwaltergen"
	window menu append item "Paths and Ego Networks" "Ego-network size and density" "db nwego"
	window menu append item "Paths and Ego Networks" "Ego-network composition by a node attribute" "db nwegocomp"
	window menu append item "Paths and Ego Networks" "Ego-alter similarity (homophily of each node)" "db nwegosim"
	window menu append item "Paths and Ego Networks" "Ego-network tie composition" "db nwegotie"
	window menu append item "Paths and Ego Networks" "Reciprocity of the ties of each node" "db nwegorecip"
	window menu append item "Paths and Ego Networks" "Census of paths and cycles up to a length" "db nwkcensus"
	window menu append item "Paths and Ego Networks" "Calculate shortest paths between nodes" "db nwgeodesic"
	window menu append item "Paths and Ego Networks" "Time-respecting paths of a temporal network: reachable sets, closeness, betweenness" "db nwtpath"
	window menu append item "Paths and Ego Networks" "Statistics of a temporal network in a series of time windows" "db nwtseries"
	window menu append item "Paths and Ego Networks" "Extract the network neighbors of a node" "db nwneighbor"
	window menu append item "Paths and Ego Networks" "Calculate paths between nodes" "db nwpath"
	window menu append item "Paths and Ego Networks" "Calculate reachability network" "db nwreach"

	window menu append submenu "Network Analysis" "Centrality"
	window menu append item "Centrality" "Two-mode (bipartite) degree centrality" "db nw2degree"
	window menu append item "Centrality" "Calculate betweenness centrality" "db nwbetween"
	window menu append item "Centrality" "Calculate closeness centrality" "db nwcloseness"
	window menu append item "Centrality" "Degree centrality and distribution" "db nwdegree"
	window menu append item "Centrality" "Calculate eigenvector centrality" "db nwevcent"
	window menu append item "Centrality" "Hubs and authorities" "db nwhits"
	window menu append item "Centrality" "Calculate a Katz-inspired distance-decay centrality" "db nwkatz"
	window menu append item "Centrality" "PageRank centrality" "db nwpagerank"
	window menu append item "Centrality" "PN centrality of a signed network" "db nwpncent"
	window menu append item "Centrality" "Information and subgraph centrality" "db nwcentral"
	window menu append item "Centrality" "Prestige (influence domain, proximity)" "db nwprestige"

	window menu append submenu "Network Analysis" "Cohesion and Subgroups"
	window menu append item "Cohesion and Subgroups" "Bipartite motifs of a two-mode network" "db nw2motifs"
	window menu append item "Cohesion and Subgroups" "Nestedness (NODF, C-score) of a two-mode network" "db nw2nested"
	window menu append item "Cohesion and Subgroups" "Network-level and level-specific indices of a two-mode network" "db nw2level"
	window menu append item "Cohesion and Subgroups" "Calculate bridges" "db nwbridges"
	window menu append item "Cohesion and Subgroups" "Maximal clique enumeration" "db nwclique"
	window menu append item "Cohesion and Subgroups" "Calculate network components / largest component" "db nwcomponents"
	window menu append item "Cohesion and Subgroups" "Maximal k-component enumeration" "db nwkcomponents"
	window menu append item "Cohesion and Subgroups" "k-core decomposition" "db nwkcore"
	window menu append item "Cohesion and Subgroups" "Maximal k-plex enumeration" "db nwkplex"
	window menu append item "Cohesion and Subgroups" "Maximal n-clan enumeration" "db nwnclan"
	window menu append item "Cohesion and Subgroups" "Maximal n-clique enumeration" "db nwnclique"
	window menu append item "Cohesion and Subgroups" "Calculate Simmelian ties" "db nwsimmelian"

	window menu append submenu "Network Analysis" "Community and Spectral"
	window menu append item "Community and Spectral" "Detect communities (Louvain, Leiden, Infomap...)" "db nwcommunity"
	window menu append item "Community and Spectral" "Score an existing node partition using Newman's modularity" "db nwmodularity"
	window menu append item "Community and Spectral" "Graph Laplacian spectral analysis" "db nwspectral"

	window menu append submenu "Network Analysis" "Positions and Equivalence"
	window menu append item "Positions and Equivalence" "Clustering coefficient (transitivity) of a two-mode network" "db nw2clustering"
	window menu append item "Positions and Equivalence" "Newman's assortativity coefficient" "db nwassortativity"
	window menu append item "Positions and Equivalence" "Structural balance of a signed network" "db nwbalance"
	window menu append item "Positions and Equivalence" "Gould-Fernandez brokerage roles" "db nwbrokerage"
	window menu append item "Positions and Equivalence" "Calculate Burt structural hole measures" "db nwburt"
	window menu append item "Positions and Equivalence" "Correspondence analysis of a network's matrix" "db nwca"
	window menu append item "Positions and Equivalence" "Clustering coefficient (transitivity) of a network" "db nwclustering"
	window menu append item "Positions and Equivalence" "CONCOR structural-equivalence blockmodel" "db nwconcor"
	window menu append item "Positions and Equivalence" "Calculate Burt's constraint" "db nwconstraint"

	window menu append item "Positions and Equivalence" "Discrete core-periphery detection" "db nwcoreperiphery"
	window menu append item "Positions and Equivalence" "Generate node dissimilarities" "db nwdissimilar"
	window menu append item "Positions and Equivalence" "Hierarchical clustering of nodes (role/position analysis)" "db nwhierarchy"
	window menu append item "Positions and Equivalence" "Classical multidimensional scaling of a network's matrix" "db nwmds"
	window menu append item "Positions and Equivalence" "E-I index and mixing table for a categorical node attribute" "db nwmixing"
	window menu append item "Positions and Equivalence" "Number of shared neighbors between nodes" "db nwshared"
	window menu append item "Positions and Equivalence" "Classes of regularly equivalent nodes" "db nwregular"
	window menu append item "Positions and Equivalence" "Generate node similarities" "db nwsimilar"
	window menu append item "Positions and Equivalence" "Common-neighbor similarity indices between all node pairs" "db nwsimindex"

	window menu append submenu "Network Analysis" "Statistical Models"
	window menu append item "Statistical Models" "Compare fit statistics of stored network models" "db nwcompare"
	window menu append item "Statistical Models" "Coefficient plot of network model results" "db nwcoefplot"
	window menu append item "Statistical Models" "Correlate networks and variables" "db nwcorrelate"
	window menu append item "Statistical Models" "Conditional Uniform Graph (CUG) test" "db nwcug"
	window menu append item "Statistical Models" "Multivariate QAP regression" "db nwqap"
	window menu append item "Statistical Models" "Spatial weighting matrix from a network, for spregress" "db nwspmatrix"
	window menu append item "Statistical Models" "Utility scores (Jackson and Wolinsky 1996)" "db nwutility"

	// Model packages: ONE menu entry per package (nwsaom, nwergm, nwalaam, nwsbm, nwlsm); every other dialog of a package (Bayes, several networks,
	// postestimation, simulation, ...) opens from a button inside the main dialog. An entry is listed only when the
	// package is installed, that is, its command (.ado) and its dialog are both found: nwalaam.dlg ships with the
	// core, so the dialog file alone does not show it (nwdynam and nwrem have no dialogs)
	local __nwmodeldlg ""
	local __nwmodeldlg `"`__nwmodeldlg' "nwsaom|Stochastic actor-oriented model (nwsaom)""'
	local __nwmodeldlg `"`__nwmodeldlg' "nwergm|Exponential random graph model (nwergm)""'
	local __nwmodeldlg `"`__nwmodeldlg' "nwalaam|Autologistic actor attribute model (nwalaam)""'
	local __nwmodeldlg `"`__nwmodeldlg' "nwsbm|Stochastic block model (nwsbm)""'
	local __nwmodeldlg `"`__nwmodeldlg' "nwlsm|Latent space model (nwlsm)""'
	local __nwfirst = 1
	foreach __nwd of local __nwmodeldlg {
		gettoken __nwdn __nwdl : __nwd, parse("|")
		local __nwdl = substr(`"`__nwdl'"', 2, .)
		capture findfile `__nwdn'.ado
		local __nwrc = _rc
		capture findfile `__nwdn'.dlg
		if _rc == 0 & `__nwrc' == 0 {
			if `__nwfirst' window menu append separator "Statistical Models"
			local __nwfirst = 0
			window menu append item "Statistical Models" `"`__nwdl'"' "db `__nwdn'"
		}
	}

	window menu append submenu "Network Analysis" "Other Analysis"
	window menu append item "Other Analysis" "Create a context variable" "db nwcontext"
	window menu append item "Other Analysis" "Diffusion and contagion: exposure, thresholds, curve, simulation" "db nwdiffuse"
	window menu append item "Other Analysis" "Network extensions to generate" "db nwgenerate"
	window menu append item "Other Analysis" "Checks if node exists in a network" "db nwnode"
	window menu append item "Other Analysis" "Tie turnover/stability between two waves of the same network" "db nwturnover"
	window menu append item "Other Analysis" "Returns a tie value" "db nwvalue"

	window menu append submenu "Network Analysis" "Import and Export"
	window menu append item "Import and Export" "Import two-mode network data from edgelist" "db nw2fromedge"
	window menu append item "Import and Export" "Declare data to be two-mode network data" "db nw2set"
	window menu append item "Import and Export" "Convert two-mode network to edgelist" "db nw2toedge"
	window menu append item "Import and Export" "Append network dataset" "db nwappend"
	window menu append item "Import and Export" "Export network as Pajek or Ucinet file" "db nwexport"
	window menu append item "Import and Export" "Import network data from an edge list" "db nwfromedge"
	window menu append item "Import and Export" "Network of egocentric survey data" "db nwfromego"
	window menu append item "Import and Export" "Import network" "db nwimport"
	window menu append item "Import and Export" "Save network data in file" "db nwsave"
	window menu append item "Import and Export" "Declare data to be network data" "db nwset"
	window menu append item "Import and Export" "Convert network to edgelist" "db nwtoedge"
	window menu append item "Import and Export" "Load Stata network dataset" "db nwuse"
	window menu append item "Import and Export" "Load network data over the web" "db nwwebuse"

	window menu append submenu "Network Analysis" "Manipulate Networks"
	window menu append item "Manipulate Networks" "One-mode projection of a two-mode network" "db nw2project"
	window menu append item "Manipulate Networks" "Add nodes to network" "db nwaddnodes"
	window menu append item "Manipulate Networks" "Static graph view of a temporal network at a given time" "db nwattime"
	window menu append item "Manipulate Networks" "Backbone of a valued network or of a two-mode projection" "db nwbackbone"
	window menu append item "Manipulate Networks" "Collapse a network" "db nwcollapse"
	window menu append item "Manipulate Networks" "Drop networks or network nodes" "db nwdrop"
	window menu append item "Manipulate Networks" "Drop nodes from a network" "db nwdropnodes"
	window menu append item "Manipulate Networks" "Keep a network (or only certain nodes)" "db nwkeep"
	window menu append item "Manipulate Networks" "Keep nodes of a network" "db nwkeepnodes"
	window menu append item "Manipulate Networks" "Obtain and change meta-information of a network" "db nwname"
	window menu append item "Manipulate Networks" "Rename a single node in a network" "db nwnoderename"
	window menu append item "Manipulate Networks" "Preserve and restore network data" "db nwpreserve"
	window menu append item "Manipulate Networks" "Recode network" "db nwrecode"
	window menu append item "Manipulate Networks" "Rename a network" "db nwrename"
	window menu append item "Manipulate Networks" "Replace network" "db nwreplace"
	window menu append item "Manipulate Networks" "Replace network with Stata or Mata matrix" "db nwreplacemat"
	window menu append item "Manipulate Networks" "Restore network data previously preserved" "db nwrestore"
	window menu append item "Manipulate Networks" "Subset the nodes of a network" "db nwsubset"
	window menu append item "Manipulate Networks" "Symmetrize network" "db nwsym"
	window menu append item "Manipulate Networks" "Transpose a network" "db nwtranspose"

	window menu append submenu "Network Analysis" "Generate Networks"
	window menu append item "Generate Networks" "Duplicate a network" "db nwduplicate"
	window menu append item "Generate Networks" "Generate a network based on tie probabilities" "db nwdyadprob"
	window menu append item "Generate Networks" "Expand variable to network" "db nwexpand"
	window menu append item "Generate Networks" "Generate a homophily network" "db nwhomophily"
	window menu append item "Generate Networks" "Generate a lattice network" "db nwlattice"
	window menu append item "Generate Networks" "Generate permutation of a network" "db nwpermute"
	window menu append item "Generate Networks" "Generate a preferential-attachment network" "db nwpref"
	window menu append item "Generate Networks" "Generate a random network" "db nwrandom"
	window menu append item "Generate Networks" "Generate a ring-lattice network" "db nwring"
	window menu append item "Generate Networks" "Generate a small-world network" "db nwsmall"

	window menu append submenu "Network Analysis" "Network Information"
	window menu append item "Network Information" "Report and set current network" "db nwcurrent"
	window menu append item "Network Information" "Dyad census" "db nwdyads"
	window menu append item "Network Information" "Check if network is symmetric" "db nwissymmetric"
	window menu append item "Network Information" "Summarize a network" "db nwsummarize"
	window menu append item "Network Information" "One-way table of dyads" "db nwtabulate"
	window menu append item "Network Information" "Triad census of the network" "db nwtriads"

	window menu append submenu "Network Analysis" "Utilities"
	window menu append item "Utilities" "Clear all networks and variables from memory" "db nwclear"
	window menu append item "Utilities" "List loaded networks, in the style of Stata's own" "db nwds"
	window menu append item "Utilities" "Install Stata menu/dialogs" "db nwinstall"
	window menu append item "Utilities" "Load a network as Stata variables" "db nwload"
	window menu append item "Utilities" "Check for new releases and update" "db nwupdate"
	window menu append item "Utilities" "Reorder networks in dataset" "db nworder"
	window menu append item "Utilities" "Sync network with Stata variables" "db nwsync"
	window menu append item "Utilities" "Return adjacency matrix of network" "db nwtomata"
	window menu append item "Utilities" "Return link to adjacency matrix of network" "db nwtomatafast"
	window menu append item "Utilities" "Copy a Mata matrix into Stata variables" "db nwtostata"
	window menu append item "Utilities" "Unabbreviate network list" "db nwunab"
	window menu append item "Utilities" "Validate network name" "db nwvalidate"
	window menu append item "Utilities" "Validate Stata variables for network" "db nwvalidvars"

	window menu append submenu "Network Analysis" "Visualize Networks"
	window menu append item "Visualize Networks" "Plot a wheel dendrogram" "db nwdendrogram"
	window menu append item "Visualize Networks" "Animate a sequence of networks" "db nwmovie"
	// no dialog: the drawing window opens at once (an empty canvas, or the interview map)
	window menu append item "Visualize Networks" "Draw a network on screen" "nwdraw"
	window menu append item "Visualize Networks" "Draw an interview network map on screen" "nwdraw, map"
	window menu append item "Visualize Networks" "Draw the ego network of one node" "db nwegoplot"
	window menu append item "Visualize Networks" "Plot a network" "db nwplot"
	window menu append item "Visualize Networks" "Plot a network as sociomatrix" "db nwplotmatrix"
	window menu append item "Visualize Networks" "Plot the sequence of relational events" "db nwplotevents"

	window menu append separator "Network Analysis"
	window menu append item "Network Analysis" "Help NWCOMMANDS" "help nwcommands"
	window menu refresh
end


capture program drop nwinstall_ancillary
program nwinstall_ancillary
	// The files of the package that `net install' does not install because of their extension (Stata treats them as
	// ancillary): the page templates and JavaScript of nwplot, interactive and nwmovie, and the native viewer.
	// nwplot and nwmovie look for them in the folder of nwset.ado, under the same relative paths as in the repository
	// (NativeGraphInstallDir(), NweditViewerPath()), so they are copied there one by one, keeping the lib/ layout.
	// Keep this list equal to the f lines of _pkg_ado.txt with these extensions (cscripts/test_nwinstall_ancillary.do checks it).
	syntax , dest(string) [from(string) remove]
	local files nwmovie_template.html nwplot_template.html nwdraw_template.html lib/vendor/cytoscape.min.js lib/vendor/gif.js ///
		lib/vendor/gif.worker.js lib/vendor/mp4-muxer.js lib/vendor/webm-muxer.js lib/plugins/macos/nwedit_viewer_macos ///
		lib/plugins/windows/nwedit_viewer_windows.exe lib/plugins/unix/nwedit_viewer_unix
	if "`remove'" != "" {
		foreach f of local files {
			capture erase `"`dest'/`f'"'
		}
		exit
	}
	foreach d in lib lib/vendor lib/plugins lib/plugins/macos lib/plugins/windows lib/plugins/unix {
		capture mkdir `"`dest'/`d'"'
	}
	local failed ""
	foreach f of local files {
		capture copy `"`from'/`f'"' `"`dest'/`f'"', replace
		if _rc local failed `"`failed' `f'"'
	}
	if `"`failed'"' != "" {
		di as text `"{p 0 0 2}nwinstall: could not copy`failed' from `from' to `dest'; nwplot, interactive and nwmovie need these files.{p_end}"'
	}
	if "`c(os)'" != "Windows" {
		foreach f in lib/plugins/macos/nwedit_viewer_macos lib/plugins/unix/nwedit_viewer_unix {
			capture shell chmod +x "`dest'/`f'"
		}
	}
end

capture program drop nwinstall_copymanifest
program nwinstall_copymanifest
	// Copies every file listed in one of this package's own _pkg_*.txt
	// manifests (the same manifests _nwdeploy.ado reads to build the
	// GitHub .pkg files - see that file) from a local source folder
	// into a local destination ado directory. Files listed under a
	// subdirectory (currently only "lib/lnwcommands.mlib") are
	// flattened into `dest' directly, matching how a real net-installed
	// package ends up as one flat directory - Mata's own library
	// search just needs the .mlib to be somewhere on the ado path, not
	// specifically under a "lib" subfolder.
	syntax , manifest(string) from(string) dest(string)
	capture confirm file "`from'/`manifest'"
	if _rc != 0 {
		di as error "{p 0 0 2}manifest not found: `from'/`manifest' - is `from' a full nwcommands source checkout?{p_end}"
		exit 601
	}
	tempname fh
	file open `fh' using "`from'/`manifest'", read
	file read `fh' line
	while r(eof) == 0 {
		if substr(`"`line'"', 1, 2) == "f " {
			local relfile = substr(`"`line'"', 3, .)
			// flatten to the file name: lib/lnwcommands.mlib and lib/plugins/<os>/<plugin> end up directly in dest
			local basefile "`relfile'"
			while strpos("`basefile'", "/") {
				local basefile = substr("`basefile'", strpos("`basefile'", "/") + 1, .)
			}
			capture copy "`from'/`relfile'" "`dest'/`basefile'", replace
		}
		file read `fh' line
	}
	file close `fh'
end


capture program drop nwinstall_copydialogs
program nwinstall_copydialogs
	// Dialog boxes have no fixed manifest (_nwdeploy.ado globs *.dlg/
	// *.idlg fresh at package-build time - see its own comment on why),
	// so this does the same glob directly against the source folder.
	syntax , from(string) dest(string)
	local dlgfiles : dir "`from'" files "*.dlg"
	foreach f of local dlgfiles {
		capture copy "`from'/`f'" "`dest'/`f'", replace
	}
	local idlgfiles : dir "`from'" files "*.idlg"
	foreach f of local idlgfiles {
		capture copy "`from'/`f'" "`dest'/`f'", replace
	}
end


*! v1.5.0 __ 17 Sep 2015 __ 13:09:53
*! v1.5.1 __ 17 Sep 2015 __ 14:54:23
*! v2.1.0 __ added LOCALcopy/from()/dest() offline install path

capture program drop nwinstall_chunks
program nwinstall_chunks, rclass
	// installs the numbered packages nwcommands-<kind>1, -<kind>2, ... (the .pkg format has a line limit, so
	// the core ships in chunks). The number of chunks is read from stata.toc; a chunk that fails is tried once
	// more and then reported in r(failed) (3.20.1: the old loop stopped at the first failure, so a download
	// error in the middle silently dropped that chunk and every later one).
	syntax , kind(string) src(string) [all]
	local n .
	tempfile toc
	capture copy `"`src'/stata.toc"' `"`toc'"', replace
	if _rc == 0 {
		tempname fh
		capture file open `fh' using `"`toc'"', read text
		if _rc == 0 {
			local n 0
			file read `fh' line
			while r(eof) == 0 {
				if regexm(`"`line'"', "^p +nwcommands-`kind'[0-9]+ *$") local ++n
				file read `fh' line
			}
			file close `fh'
		}
	}
	local failed ""
	if `n' < . & `n' > 0 {
		forvalues i = 1/`n' {
			capture net install "nwcommands-`kind'`i'", `all' replace
			if _rc capture net install "nwcommands-`kind'`i'", `all' replace
			if _rc local failed "`failed' nwcommands-`kind'`i'"
		}
	}
	else {
		// stata.toc could not be read: install upward until a chunk is missing; the first one must exist
		local i 1
		local go 1
		while `go' {
			capture net install "nwcommands-`kind'`i'", `all' replace
			if _rc {
				if `i' == 1 local failed "nwcommands-`kind'1"
				local go 0
			}
			local ++i
		}
	}
	return local failed = strtrim("`failed'")
end
