{smcl}
{* *! version 2.0.0  2april2014}{...}
{marker topic}
{helpb nwtopical##visualization:[NW-2.8] Visualization}


{title:Title}

{p2colset 9 15 22 2}{...}
{p2col :nwdendrogram {hline 2}}Plot a wheel dendrogram{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwdendrogram}
[{it:clname}] 
[{cmd:,} {it:options} {it:{help twoway_options}}]

{synoptset 25}{...}
{p2col:{it:options}}Description{p_end}
{p2line}
{p2col:{opth factor(float)}}zoom in or out{p_end}
{p2col:{opt name(string)}}name of the graph in memory; an existing graph is replaced; the graph is unnamed when {opt name()}, {opt saving()} and {opt export()} are all absent{p_end}
{p2col:{opt sav:ing(filename)}}save the graph to a {cmd:.gph} file; an existing file is replaced{p_end}
{p2col:{opt exp:ort(filename[, options])}}write the graph with {helpb graph export}; the file extension sets the format{p_end}
{p2col:{opt lab}}display node labels saved with the network ({bf:_nwnode}), the same convention {help nwplot} and {help nwplotmatrix} use; takes precedence over an explicit {opt label()} if both are
given{p_end}
{p2col:{opth label(varname)}} label observations{p_end}
{p2col:{opt colorpalette}({it:colstyle1 ...})} overwrite colorpalette{p_end} 
{p2col:{opt symbolpalette}({it:symbstyle1 ...})} overwrite symbolpalette{p_end} 
{p2col:{opt obsopt}({help scatter##marker_options:marker_options})} send options to markers for observations{p_end} 
{p2col:{opt nodeopt}({help scatter##marker_options:marker_options})} send options to markers for hubs{p_end} 
{p2col:{opt coreopt}({help scatter##marker_options:marker_options})} send options to markers for the core{p_end} 
{p2col:{opt ringopt}({help scatter##help connect_options:connect_options})} options for plotting the rings {p_end} 
{p2col:{opt beamopt}({help scatter##help connect_options:connect_options})} options for plotting the beams {p_end} 


{title:Description}
{pstd}
Displays results from hierarchical clustering (see {help nwhierarchy} or {help cluster}) as wheel dendrogram.
The cluster levels must be nested in each other; when they are not, the command stops with error 459.
An error of the graph itself (for example an option that {cmd:twoway} does not know) is shown and returned.{p_end}


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}).{p_end}


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwhierarchy flomarriage}
	{cmd:. nwdendrogram _clus_1}


{title:Stored results}

{pstd}
{cmd:nwdendrogram} stores no results of its own in {cmd:r()}.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
