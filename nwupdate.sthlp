{smcl}
{* *! version 3.46.0  06dec2026}{...}
{marker topic}
{helpb nwtopical##utilities:[NW-2.7] Utilities}


{title:Title}

{p2colset 9 21 23 2}{...}
{p2col :nwupdate {hline 2}}What has been released since your installed version{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmd:nwupdate}
[{cmd:,}
{opth package(namelist)}
{opt all}
{opt install}
{opth from(string)}]


{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opth package(namelist)}}only these packages: {cmd:nwcommands} (or {cmd:core}), {cmd:nwsaom}, {cmd:nwergm}, {cmd:nwdynam}, {cmd:nwrem}, {cmd:nwalaam}, {cmd:nwsbm}, {cmd:nwlsm}; default: the
core and every model package that is installed{p_end}
{synopt:{opt all}}list every release of the selected packages, not only those newer than the installed version{p_end}
{synopt:{opt install}}install the packages that are behind (runs {cmd:nwinstall}, see below){p_end}
{synopt:{opth from(string)}}read the list of releases from this file or address instead of https://nwcommands.org/releases.txt{p_end}
{synoptline}
{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwupdate} compares the versions that you have installed with the latest releases and prints, for every package that is
behind, one short line for each release that came after your version: the version, the date and a one-sentence summary. The full release
notes are on {browse "https://nwcommands.org/releases/"} and on the GitHub page of each package.

{pstd}
The list of releases is a small text file that {cmd:nwupdate} downloads from nwcommands.org. Nothing about you or your computer is sent.
If the file cannot be read (no internet connection, for example), {cmd:nwupdate} says so, stops, and changes nothing.
Model packages that are not installed are only mentioned, with the command to install them; name them in {opt package()} to see their latest version.

{pstd}
Without {opt install}, {cmd:nwupdate} only prints the command that would update what is behind. With {opt install} it runs
{cmd:nwinstall, all} when the core is behind and {cmd:nwinstall, modelpkg(}{it:list}{cmd:)} for the model packages that are behind
(see {help nwinstall}). The installer takes the current release from GitHub; the release notes shown may therefore be one release
behind a release that was made minutes ago. Restart Stata, or type {cmd:discard}, after an update.


{title:Examples}

{phang2}{cmd:. nwupdate}{p_end}
{phang2}{cmd:. nwupdate, package(nwsaom nwergm)}{p_end}
{phang2}{cmd:. nwupdate, package(core) all}{p_end}
{phang2}{cmd:. nwupdate, install}{p_end}


{title:Stored results}

{pstd}{cmd:nwupdate} stores the following in {cmd:r()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(nreleases)}}number of releases in the list{p_end}
{synopt:{cmd:r(nbehind)}}number of selected packages that are behind{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:r(behind)}}names of the packages that are behind{p_end}
{synopt:{cmd:r(installcmd)}}the {cmd:nwinstall} command(s) that update them{p_end}
{synopt:{cmd:r(latest_nwcommands)}}latest version of the core{p_end}
{p2colreset}{...}


{title:Also see}

{pstd}
{help nwversion} (installed versions), {help nwinstall} (installing and updating){p_end}


{title:Author}

{pstd}Thomas U. Grund, RWTH Aachen University{p_end}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
