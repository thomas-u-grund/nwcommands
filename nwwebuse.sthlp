{smcl}
{* *! version 1.0.4  20nov2014 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##import:[NW-2.2] Import/Export}


{title:Title}

{p2colset 9 17 23 2}{...}
{p2col :nwwebuse {hline 2}}Load network data over the web{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{phang}
Load network data over the web

{p 8 16 2}
{cmd:nwwebuse} [{cmd:"}]{it:{help filename}}[{cmd:"}] [{cmd:,} {cmd:nwclear}]


{phang}
Load a network from the networkdata collection (R package by David Schoch; no R needed)

{p 8 16 2}
{cmd:nwwebuse} {it:name} [{cmd:,} {it:options}]

{p 8 16 2}
{cmd:nwwebuse} {cmd:networkdata} {cmd:list}

{p 8 16 2}
{cmd:nwwebuse} {cmd:networkdata} {cmd:describe} {it:name}

{p 8 16 2}
{cmd:nwwebuse} {cmd:networkdata} {it:name} [{cmd:,} {it:options}]{space 4}(for {cmd:macaque}, {cmd:s50}, {cmd:sampson})

{p 8 16 2}
{cmd:nwwebuse} {it:name}{cmd:, networkdata} [{it:options}]{space 4}(same)


{phang}
Report URL from which datasets will be obtained

{p 8 16 2}
{cmd:nwwebuse} {cmd:query}


{phang}
Specify URL from which network dataset will be obtained

{p 8 16 2}
{cmd:nwwebuse} {cmd:set} [{it:http://}]{it:url}[{cmd:/}]


{phang}
Reset URL to default

{p 8 16 2}
{cmd:nwwebuse} {cmd:set}


{marker description}{...}
{title:Description}

{pstd}
{cmd:nwwebuse} {it:filename} loads the specified network dataset, obtaining it
over the web and {help nwset:sets all networks} in this dataset. By default, datasets are obtained from
{it:https://nwcommands.org/examples}, a copy of the {cmd:data} folder of the nwcommands repository on GitHub. If
the website cannot be reached, {cmd:nwwebuse} loads the same file from GitHub
({it:https://raw.githubusercontent.com/thomas-u-grund/nwcommands/main/data}).

{pstd}
Several {help netexample:network datasets} are available from this source. If {it:filename} is specified without a suffix, {cmd:.dta} is assumed.

{pstd}
{cmd:nwwebuse} {it:name} also loads the network data sets of the R package {it:networkdata} by David Schoch
({it:https://github.com/schochastics/networkdata}), for example {cmd:nwwebuse karate} or {cmd:nwwebuse southern_women}: a name that
nwcommands has no data set of, but the collection does, is loaded from the collection. The data are not part of
nwcommands: {cmd:nwnetworkdata} downloads them from the author's repository the first time you ask for a data set and keeps
them in a cache, and reads them with Stata alone ({bf:no R is needed}; the option {opt withr} of {cmd:nwnetworkdata} converts with R
and the package igraph instead). Every load prints which network was loaded and where the data come from. Cite the collection and the original
source of each data set; see {help nwnetworkdata} and {browse "https://nwcommands.org/datasets/schoch/":nwcommands.org/datasets/schoch}.
Options (for example {cmd:name()}, {cmd:element()}) are passed to {cmd:nwnetworkdata}.

{pstd}
The data sets of nwcommands come first: {cmd:macaque}, {cmd:s50} and {cmd:sampson} are in both and {cmd:nwwebuse sampson} loads the
file of nwcommands; {cmd:nwwebuse networkdata sampson} (or {cmd:nwwebuse sampson, networkdata}) loads the collection's. The word
{cmd:networkdata} is needed only for these three names and for the overview: {cmd:nwwebuse networkdata list} lists all data sets and
{cmd:nwwebuse networkdata describe} {it:name} shows one; {cmd:nwwebuse networkdata} alone gives a short overview. The earlier
spelling {cmd:schoch} is still accepted in place of {cmd:networkdata}. After {cmd:nwwebuse set}, names are looked up at your
address only.

{pstd}
{cmd:nwwebuse} {cmd:query} reports the URL from which network datasets will be obtained.

{pstd}
{cmd:nwwebuse} {cmd:set} allows you to specify the URL to be used as the source
for network datasets.

{pstd}
{cmd:nwwebuse} {cmd:set} without arguments resets the source
to {it:https://nwcommands.org/examples}.


{marker option}{...}


{title:Option}

{phang}
{cmd:nwclear} specifies that it is okay to replace all network data in memory, even
though the current network data have not been saved to disk.


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}).{p_end}


{marker examples}{...}
{title:Examples}

{pstd}Report URL from which network datasets will be obtained{p_end}
{phang2}{cmd:. nwwebuse query}

{pstd}Change URL from which datasets will be obtained{p_end}
{phang2}{cmd:. nwwebuse set http://www.zzz.edu/users/~sue}

{pstd}Reset URL to the default{p_end}
{phang2}{cmd:. nwwebuse set}

{pstd}Load the {help netexample:Florentine network dataset} that is stored at
https://nwcommands.org/examples{p_end}
{phang2}{cmd:. nwwebuse florentine, nwclear}

{pstd}Equivalent to above command{p_end}
{phang2}{cmd:. nwwebuse https://nwcommands.org/examples/florentine, nwclear}{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwuse}, {help nwimport}, {help webuse}

{hline}
{pstd}{it:nwcommands version 3.53.2, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
