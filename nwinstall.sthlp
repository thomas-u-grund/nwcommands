{smcl}
{* *! version 1.0.0  3sept2014}{...}
{marker topic}
{helpb nwtopical##utilities:[NW-2.7] Utilities}


{title:Title}

{p2colset 9 20 23 2}{...}
{p2col :nwinstall {hline 2}}Install the dialogs, menus and the model packages{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwinstall}
[,
{opt gui}
{opt remove }
{opt help}
{opt ado}
{opt ext}
{opt dialog}
{opt usermenu}
{opt update}
{opt downloadoff}
{opt menu(string)}
{opt all}
{opth path(string)}
{opt local:copy}
{opth from(string)}
{opth dest(string)}
{opt model:s}
{opt every:thing}
{opt nogui}
{opt dup:check}
{opth modelp:kg(namelist)}
{opth rel:ease(string)}
{opth modelsf:rom(string)}
{opth buildp:lugin(namelist)}
{opth buildm:ata(namelist)}
{opth buildf:rom(string)}
{opt buildk:eep}
{opt noping}]



{synoptset 30 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gui}}install the "Network Analysis" menu permanently on your Stata ({opt permanently} is a synonym); it is set up once, however often you type it - see
{help nwinstall##menu:The menu is installed once}{p_end}
{synopt:{opt remove}}remove the "Network Analysis" menu from your Stata, the line {cmd:nwinstall, usermenu} from {bf:profile.do}, and the nwcommands files{p_end}
{synopt:{opt help}}download the help files{p_end}
{synopt:{opt ado}}download the core command (.ado) files{p_end}
{synopt:{opt ext}}accepted, does nothing ({help nwdissimilar}, {help nwhierarchy} and {help nwdendrogram} are ordinary commands installed with every other {opt ado}/{opt help} install){p_end}
{synopt:{opt dialog}}download the dialog boxes{p_end}
{synopt:{opt usermenu}}update menu items for dialog-boxes{p_end}
{synopt:{opt update}}refresh the installed menu (an internal, self-recursive flag: re-invokes {cmd:nwinstall, help usermenu}){p_end}
{synopt:{opt downloadoff}}rebuild the menu from what is already installed, without downloading anything (used internally by {bf:profile.do} integration; equivalent to {opt usermenu} for this
purpose){p_end}
{synopt:{opth menu(string)}}install in this menu; default = "stUser"{p_end}
{synopt:{opt all}}download the core commands, help files, and dialog boxes, and set up the menu (as {opt gui}); with {opt nogui} the menu is left out{p_end}
{synopt:{opth path(string)}}directory of the {bf:profile.do} to edit; default: the folder where an existing {bf:profile.do} is found (your home folder, PERSONAL or SITE), otherwise the folder Stata
recommends: %USERPROFILE% on Windows, ~/Documents/Stata on macOS, PERSONAL on Unix{p_end}
{synopt:{opt local:copy}}install by copying files from an existing local nwcommands folder instead of downloading from GitHub - see
{help nwinstall##offline:Computers without internet access or admin rights} below{p_end}
{synopt:{opth from(string)}}with {opt localcopy}: the local folder to copy nwcommands files from; default: the current directory{p_end}
{synopt:{opth dest(string)}}with {opt localcopy}: the local ado directory to copy files into; default: your PERSONAL ado directory (already on Stata's ado path, so nothing further needs to be
configured for the default case){p_end}

{synopt:{opt model:s}}also install the seven model packages {cmd:nwsaom}, {cmd:nwergm}, {cmd:nwdynam}, {cmd:nwrem}, {cmd:nwalaam}, {cmd:nwsbm} and {cmd:nwlsm} (see below); with {opt remove} they are
uninstalled{p_end}
{synopt:{opt every:thing}}install the core (everything {opt all} installs) and the seven model packages (what {opt models} installs) as one set, set up the menu (as {opt gui}), and show all eight; it
also installs the companion package {bf:nwknotly} (live collection of networks, from the knotly repository)
versions at the end{p_end}
{synopt:{opt nogui}}with {opt all} or {opt everything}: do not set up the menu and do not touch {bf:profile.do}{p_end}
{synopt:{opt dup:check}}report dialog files (.dlg) that exist in more than one folder of the ado path; changes nothing{p_end}
{synopt:{opth modelp:kg(namelist)}}install only these model packages (any of nwsaom, nwergm, nwdynam, nwrem, nwalaam, nwsbm, nwlsm); can be used alone{p_end}
{synopt:{opth buildp:lugin(namelist)}}compile the native plugins of these packages on this computer (any of nwcommands, nwsaom, nwergm, nwdynam, nwrem, nwalaam, nwsbm, nwlsm; {cmd:all} for all eight)
and install them; macOS and
Linux; used alone{p_end}
{synopt:{opth buildm:ata(namelist)}}rebuild the Mata libraries of these packages with the Stata that is running (any of nwcommands, nwsaom, nwergm, nwdynam, nwrem, nwalaam, nwsbm, nwlsm; {cmd:all} for
the core and every
installed package); the repair if the shipped library was built by a newer Stata; used alone{p_end}
{synopt:{opth buildf:rom(string)}}with {opt buildplugin()} or {opt buildmata()}: a folder or URL with one subfolder per package that holds the source ({cmd:native/} for the plugins, the {cmd:unw_*.do}
files for the Mata libraries); default: the GitHub repositories{p_end}
{synopt:{opt buildk:eep}}with {opt buildplugin()} or {opt buildmata()}: keep the build folder (it holds the build log){p_end}
{synopt:{opth rel:ease(string)}}with {opt models} or {opt modelpkg()}: the release to install, for example {cmd:v1.0.0}; default: the current release{p_end}
{synopt:{opth modelsf:rom(string)}}with {opt models}: a folder or URL with one subfolder per package, instead of the GitHub repositories (for local clones and offline installs){p_end}
{synopt:{opt noping}}do not send the anonymous install count for this run; see {help nwinstall##privacy:Privacy}{p_end}
{synoptline}


{title:Description}

{pstd}
This command loads Stata dialog boxes for the nwcommands and installs a menu "Network Analysis" inside the "User" menu. Almost
all nwcommands (and their functions) can be executed via dialog boxes. Notice, however, that some more 
advanced functions are only available through Stata syntax (see {help nwcommands}).


{marker models}{...}
{title:The model packages}

{pstd}
The commands {cmd:nwsaom} (stochastic actor-oriented models), {cmd:nwergm} (exponential random graph models), {cmd:nwdynam} (dynamic network actor models), {cmd:nwrem} (relational event models),
{cmd:nwalaam} (autologistic actor attribute models), {cmd:nwlsm} (latent space models) and {cmd:nwsbm} (stochastic block models) are
packages of their own, installed separately from {cmd:nwcommands} and distributed under the GNU General Public License, version 3.
They need {cmd:nwcommands} (install it first, then run {cmd:nwinstall, all}).
{cmd:nwinstall, models} installs all seven from their GitHub repositories; {cmd:nwinstall, modelpkg(nwsaom nwergm)} installs only some, and {cmd:nwinstall, models release(v1.0.0)} installs a
particular
release.
{cmd:nwinstall, all} installs the core (and sets up the menu, unless {opt nogui}) and the companion package {bf:nwknotly}, and ends with a hint about the model packages. If nwknotly cannot be
downloaded, the core is installed all the same and a message says so.
{cmd:nwinstall, models} and {cmd:nwinstall, modelpkg()} install packages only; they do not touch the menu or {bf:profile.do}.
{cmd:nwinstall, everything} installs the core and the seven model packages in one step, sets up the {it:Network Analysis} menu with the dialog boxes (the same as adding {opt gui}; add {opt nogui} to
skip that), and prints the version of each package at the end (as {help nwversion} does).
{cmd:nwinstall, everything remove} removes {bf:nwknotly} with the model packages. Before anything is installed, {opt everything} checks that every model repository and the knotly repository can be
reached and that no model needs a newer core than the one being installed; if not, it stops with a message that
names the package and installs nothing.
{cmd:nwinstall, all models} installs the core and the seven model packages like {cmd:nwinstall, everything}, but without the check before the install and without the list of versions at the end.
With {opt everything} (and with {opt models}), {opt from()} is the source of the core package, {opt modelsfrom()} the folder with one subfolder per model package (and the subfolder {cmd:knotly/stata}
for {bf:nwknotly}), and {opt release()} the release of
the model packages; for an offline install point both at local folders.

{pstd}
{bf:nwknotly} (live collection of network data in class or in a survey) is a companion package from the knotly repository. {cmd:nwinstall, all} and {cmd:nwinstall, everything} install it; {opt models}
and {opt modelpkg()} alone do not. With {opt localcopy} it is left out. To install it alone, type
{cmd:net install nwknotly, from("https://raw.githubusercontent.com/thomas-u-grund/knotly/main/stata/") replace}. {cmd:nwversion} lists it with the other packages.

{pstd}
Each package has a {cmd:version} subcommand, for example {cmd:nwsaom version}.
Updating {cmd:nwcommands} never replaces an installed model package.


{marker menu}{...}
{title:The menu is installed once}

{pstd}
{opt gui} (and therefore {opt all} and {opt everything}, unless you add {opt nogui}) puts the single line {cmd:nwinstall, usermenu} into your {bf:profile.do}, so that Stata builds the
{it:Network Analysis} menu in the {it:User} menu each time it starts.
The line is never written twice, however often you run {cmd:nwinstall}:

{phang2}o  Other spellings of the line ({cmd:nwinstall, downloadoff}, extra spaces, a {cmd:quietly} in front) count as the same line; extra copies are dropped, and the rest of your {bf:profile.do} is
kept as it was.{p_end}
{phang2}o  If {bf:profile.do} (or another {bf:profile.do} Stata reads, in your PERSONAL, SITE or home folder or the current folder) already starts a {it:Network Analysis} menu in some other way, for
example with a {cmd:window menu} line of your own, no second menu is added; {cmd:nwinstall} names the line and the file in a message. Lines it cannot identify with certainty are never deleted.{p_end}
{phang2}o  Within one session the menu is rebuilt from an empty {it:User} menu, so typing the command twice shows every entry once. Note that this clears all other menu entries you added to the
{it:User} menu in that session.{p_end}
{phang2}o  The menu entries of the model packages {cmd:nwsaom} and {cmd:nwergm} appear only when the package's dialog boxes are installed. There is one entry for each package under
{it:Statistical Models}, {it:Stochastic actor-oriented model (nwsaom)} and {it:Exponential random graph model (nwergm)}. The other dialogs of a package (Bayesian estimation, several networks,
postestimation, simulation and so on) open from buttons inside its main dialog.{p_end}
{phang2}o  If the menu cannot be built (a Stata without menus, a batch run), you get a note and the installation goes on; nothing fails.{p_end}
{phang2}o  {cmd:nwinstall, remove} takes the menu, the {cmd:nwinstall, usermenu} line and the nwcommands files away again.{p_end}

{pstd}
{opt dupcheck} lists dialog files that exist in more than one folder of the ado path (for example an old copy in your PERSONAL folder next to the installed one). Stata uses the first copy it finds;
{cmd:nwinstall} tells you which one that is and deletes nothing.
{cmd:nwinstall, all} runs this check at the end.


{marker buildplugin}{...}
{title:Building the plugins on this computer}

{pstd}
{cmd:nwinstall} installs compiled plugins for macOS, Linux and Windows. If the plugin of your platform is missing, older than the
{cmd:.ado} files, or does not load on your computer (for example a Linux system with an older C library), you can compile it yourself:

{phang2}{cmd:. nwinstall, buildplugin(nwsaom)}{p_end}
{phang2}{cmd:. nwinstall, buildplugin(all)}{p_end}

{pstd}
The command copies the C source of the package from its GitHub repository (the same source that {cmd:net get} <package> copies), compiles it
with the compiler of your computer and puts the plugin where {cmd:net install} puts it, in the folder of the PLUS directory; an existing plugin
is kept as a file with the extension {cmd:.prev}. Restart Stata afterwards, because a plugin that is already loaded is not replaced in a running session.
The plugin does not depend on the version or the flavour of Stata (BE, SE, MP; the plugin interface is the same), only on the operating system and
the processor, so a plugin built on your computer works in every Stata of that computer.

{pstd}
You need a C compiler, installed once: on macOS the command line tools of Xcode (type {cmd:xcode-select --install} in the Terminal), on Linux {cmd:gcc}
and {cmd:make} (for example the package {cmd:build-essential}), on Windows Microsoft's free
{browse "https://visualstudio.microsoft.com/visual-cpp-build-tools/":Build Tools for Visual Studio} with the workload {bf:Desktop development with C++}
(or Visual Studio with that workload). If the compiler is missing, the command says what to install and stops; nothing is changed.
On Windows the compiler is found automatically; nothing has to be set up. {cmd:buildplugin()} with nothing in the parentheses builds all plugins.
{opt buildfrom()} points to a local copy of the repositories instead of GitHub, and {opt release()} to a tagged release.


{marker buildmata}{...}
{title:Rebuilding the Mata libraries on this computer}

{pstd}
The Mata libraries ({cmd:lnwcommands.mlib}, {cmd:lnwsaom1.mlib}, {cmd:lnwsaom2.mlib}, {cmd:lnwergm.mlib}, {cmd:lnwdynam.mlib}, {cmd:lnwrem.mlib}, {cmd:lnwalaam.mlib}) are
built with Stata 17. A library built by an {it:older} Stata loads in every later Stata, but a library built by a {it:newer} Stata is silently ignored
by an older one (the message is "compiled by Stata 18, is too new to be run by this version of Stata and so was ignored"), and every Mata function is
then "not found", r(3499). If that happens, or if the shipped libraries do not load for another reason, build them with your own Stata:

{phang2}{cmd:. nwinstall, buildmata(all)}{p_end}
{phang2}{cmd:. nwinstall, buildmata(nwsaom)}{p_end}

{pstd}
The command copies the Mata source of each package from its GitHub repository, compiles it with the Stata that is running, and puts the libraries where
Stata finds the current ones (normally the folder of the PLUS directory); an existing library is kept as a file with the extension {cmd:.prev}.
{cmd:buildmata(all)} builds the core and every installed model package. Restart Stata afterwards.

{pstd}
Three things to know. First, the build {bf:clears the data and the Mata objects in memory}, including loaded networks; the command stops
with error 4 if there is data in memory, so save your work first. Second, the libraries of nwsaom and nwergm are compiled against the core library and are
only accepted by exactly that core library (error 3021 otherwise). Rebuilding the core therefore always rebuilds the installed nwsaom and nwergm
libraries as well, in the right order, and {cmd:buildmata(nwsaom)} alone compiles against the core library that is installed. Third, a build takes a few
minutes (the core source has more than 13,000 lines), needs the internet unless {opt buildfrom()} points to a local copy, and uses the source
of the current release: update the packages first ({cmd:nwinstall, all}, {cmd:nwinstall, models}) and then rebuild.
{opt buildfrom()} points to a local copy of the repositories, {opt release()} to a tagged release, and {opt dest()} puts the libraries into another folder.
The shipped libraries are the better choice when they load: a build with your own Stata is the fallback and the repair.


{marker privacy}{...}
{title:Privacy: the anonymous install count}

{pstd}
GitHub does not count downloads of files that {cmd:nwinstall} fetches, so {cmd:nwinstall} sends {bf:one anonymous count} when a download install has finished. It
is sent once per run, never for {opt remove}, {opt localcopy} or an installation from {opt from()}, and never from the menu or from {cmd:nwinstall, usermenu}.{p_end}

{pstd}
{bf:What is sent:} the version of nwcommands, the kind of install ({cmd:all}, {cmd:everything}, {cmd:models}, {cmd:update} or other parts), whether it is a first installation or an update
(the check is
whether nwcommands is already installed), your operating system
(Windows, MacOSX or Unix) and the version of Stata. {bf:What is not sent:} no IP address is stored, no name, no identifier, no cookie, nothing about your computer, your files or your data. The
counter keeps one number for each day and each combination of these four values, and no log of requests. The connection itself goes through Cloudflare, which handles
the IP address while the connection is open; the counter never reads or stores it. Reinstalling counts again, because nothing identifies an installation. The code of the counter
is in the folder {bf:tools/nwstats} of the repository.{p_end}

{pstd}
A slow or blocked network cannot hold up the install: the count is sent with a time limit of 2 seconds, your own time limits are restored afterwards, and a failure is ignored.{p_end}

{pstd}
{bf:To turn it off:}{p_end}
{phang2}{cmd:. nwinstall, all noping}{space 6}for one run{p_end}
{phang2}{cmd:. global NW_NOPING 1}{space 6}for good: put this line in your {bf:profile.do}{p_end}
{phang2}or set the environment variable {cmd:NW_NOPING} or {cmd:DO_NOT_TRACK} to 1 (any value other than 0 turns it off){p_end}


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}).{p_end}


{title:Examples}

{pstd}
New to nwcommands? The full install is two commands:

	{cmd:. net install nwcommands, from(https://nwcommands.org/net/) replace}
	{cmd:. nwinstall, everything}

{pstd}
The first command installs just {cmd:nwinstall} itself and the landing help topics (see {help nwcommands}); if {cmd:nwcommands.org} cannot be reached,
{cmd:from("https://raw.githubusercontent.com/thomas-u-grund/nwcommands/main/")} works as well. The second downloads
everything else - the core commands, all help files, and the dialog boxes with the {it:Network Analysis} menu (set up once, in {bf:profile.do}) - and the seven model packages
{cmd:nwsaom}, {cmd:nwergm}, {cmd:nwdynam}, {cmd:nwrem}, {cmd:nwalaam}, {cmd:nwsbm} and {cmd:nwlsm}, and the companion package {cmd:nwknotly}. To install the core and nwknotly without the model
packages, type {cmd:nwinstall, all}; to leave the menu out, add {opt nogui}.
nwcommands needs Stata 17 or later (tested on macOS with Stata 17, 18 and 19 and on Windows with Stata 19; StataBE is enough).


{pstd}
This installs a menu for the nwcommands:

	{cmd:. nwinstall, gui}


{title:Stored results}

{pstd}
{cmd:nwinstall} stores results only with {opt dupcheck}, {opt buildmata()} or {opt buildplugin()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{bf:r(ndup)}}with {opt dupcheck}: number of dialog files found in more than one folder{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{bf:r(built)}}with {opt buildmata()}: names of the Mata libraries that were built{p_end}
{synopt:{bf:r(plugin_}{it:pkg}{bf:)}}with {opt buildplugin()}: file name of the plugin installed for package {it:pkg}{p_end}


{marker offline}{title:Computers without internet access or admin rights}

{pstd}
The two-command install above needs {cmd:net install} to reach nwcommands.org and GitHub, and writes into a
Stata-managed ado directory. Some machines - locked-down office computers, air-gapped
servers, anywhere outbound internet access is blocked - cannot do either. For these,
{opt localcopy} installs by copying files directly from an nwcommands folder you already
have (e.g. handed to you as a zip file, on a USB drive, or over a shared network drive),
with no download and no admin rights required.

{pstd}
Step by step:

{phang}
1. Get the full nwcommands folder onto the computer somehow (email, USB drive, shared
drive - anything that is not {cmd:net install}) and unzip it if needed. This folder must be
the full source folder, not just a couple of files - it needs the {cmd:.ado}/{cmd:.sthlp}/
{cmd:.dlg} files and {cmd:lib/lnwcommands.mlib} together.{p_end}

{phang}
2. In Stata, {cmd:cd} to that folder (or note its full path) and run:{p_end}

{phang2}{cmd:. cd "C:\path\to\nwcommands_2016"}{p_end}
{phang2}{cmd:. nwinstall, localcopy all}{p_end}

{phang}
This copies every {cmd:.ado}/{cmd:.sthlp}/{cmd:.dlg}/{cmd:.idlg} file (and the compiled
{cmd:lnwcommands.mlib}) into your {bf:PERSONAL} ado directory - already on Stata's default
ado path, the same one plain {cmd:sysdir} lists, and always somewhere in your own user
profile, so it needs no admin rights on any platform. Nothing further needs to be set for
this default case: {cmd:nwset}, {cmd:nwdegree}, and the rest are immediately available, and
so are the dialog boxes (e.g. {cmd:db nwplot}).{p_end}

{phang}
3. To also get the "Network Analysis" menu:{p_end}

{phang2}{cmd:. nwinstall, gui}{p_end}

{phang}
This is the same {opt gui} step used after a normal install (step 3 does not depend
on {opt localcopy} at all - it only edits your local {cmd:profile.do}).{p_end}

{pstd}
If even your PERSONAL ado directory is not writable (rare, but possible on some managed
machines), point {opt dest()} at any folder you can write to instead, e.g. a folder on a
network drive or an external disk:

	{cmd:. nwinstall, localcopy all dest("D:\my_ado")}

{pstd}
In that case Stata will not find it automatically, so add it to your ado path every session:

	{cmd:. adopath ++ "D:\my_ado"}

{pstd}
or make that permanent by adding the same line to your own {cmd:profile.do} (see {help profile}).

{pstd}
{opt localcopy} accepts the same {opt ado}/{opt help}/{opt dialog}/{opt all}
selectors as the normal network install ({opt ext} is accepted but does nothing, same as
without {opt localcopy} - see {opt ext} above), so e.g. {cmd:nwinstall, localcopy dialog}
copies only the dialog boxes.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.

{hline}
{pstd}{it:nwcommands version 3.64.0, 26 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
