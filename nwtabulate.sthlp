{smcl}
{* *! 12jul2016: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##information:[NW-2.4] Information}


{title:Tables of networks}

    See

{p 8 32 2}
{helpb nwtab1:nwtabulate oneway}{space 7}for one-way table of network ties

{p 8 32 2}
{helpb nwtab2:nwtabulate twoway}{space 7}for two-way table of networks 

{p 8 32 2}
{helpb nwtab3:nwtabulate twoway}{space 7}for two-way table of network and node attribute


{title:Network types}

{pstd}
{bf:Directed:} yes. {bf:Valued:} the one-way table and the table of two networks show the tie values; the table by
{opt attribute()} counts ties only; for it, a valued network gets a note.
{bf:Two-mode:} same as for the bipartite graph read as a one-mode network. {bf:Signed:} not applicable. See
{help nwnetworktypes}.{p_end}

{smcl}
{* *! 12jul2016: Thomas Grund}{...}


{title:Title}

{p2colset 9 20 23 2}{...}
{p2col :nwtabulate {hline 2}}One-way table of dyads{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwtab:ulate} 
[{it:{help netname}}]
[{cmd:,}
{it:{help tabulate_oneway##tabulate1_options:tabulate1_options}}]


{title:Description}

{pstd}
The one-way nwtabulate simply tabulates all ties in the network and shows the distribution of tie
values. It works just as {help tabulate}, but on the level of network ties. The command recognizes when a network is undirected or selflooped.

{pstd}
For example, for a directed network with 5 nodes, the commands displays the distribution of a total of 5 * 4 = 20 tie values. For an undirected network
with 5 nodes, the commands displays the distribution of a total of (5 * 4)/2 = 10 tie values. 

{pstd}
The command makes use of the normal {help tabulate} command, hence, all 
{it:{help tabulate_oneway##tabulate1_options:tabulate1_options}} can be applied. This can be useful to extract the distribution of tie values for further calculation.


{title:Examples}
	
   {cmd:. nwwebuse gang, nwclear}
   {cmd:. nwtabulate gang}
{res}
{txt}   Network:  {res}gang{txt}{col 24}Directed: {res}false{txt}

       gang {c |}      Freq.     Percent        Cum.
{hline 12}{c +}{hline 35}
          0 {c |}{res}      1,116       77.99       77.99
{txt}          1 {c |}{res}        182       12.72       90.71
{txt}          2 {c |}{res}         92        6.43       97.13
{txt}          3 {c |}{res}         25        1.75       98.88
{txt}          4 {c |}{res}         16        1.12      100.00
{txt}{hline 12}{c +}{hline 35}
      Total {c |}{res}      1,431      100.00

	  {pstd}{txt}
In the {it:gang} network, 1116 potential (undirected) co-offending ties are not realized, 182 ties have the value 1,
92 ties have the value 2 and so on.


{title:Missing values}

{pstd}
In a table by {opt attribute()}, ties with a node whose attribute is missing are left out of the table, of the E-I
index and, in each draw, of the permutations; a note says how many entries of the tie list that is. Two missing
values do not count as the same group.


{title:Limits}

{pstd}
The table of one network counts the dyads of each value without listing them, so the time depends on the number of ties,
not on the square of the number of nodes. A network held as a matrix (a two-mode network) is counted from that
matrix, so there the time and the memory grow with the square of the number of nodes.
The tabulation of a network by an attribute lists the ties only; the permutation test ({opt permutations()}, default 100) permutes the attribute on the dense
matrix and takes most of the time (10,000 nodes: 4.8 GB). The tabulation of two
networks uses the dyad list and the full matrix.

{pstd}
The command stops at once with r(484) when it would need more than 12 GB: the table of two networks above about
9,000 to 10,000 nodes, and the permutation test of a network held as a matrix (two-mode) above about 14,000
nodes ({opt permutations(1)} gives the table and the E-I index without the test). Option {opt force} runs the
command anyway.

{pstd}
With {opt attribute()} the permutation test acts on the stored ties of a network that is held that way. The test of two networks works on the matrices.

{pstd}
Frequency weights of Stata stop at 2,147,483,647: a directed network of more than about 46,000 nodes (an undirected one of 65,000) has more dyads than that. The table is then written by
{cmd:nwtabulate} itself (value, frequency, percent, cumulative percent; the options of {help tabulate} are ignored).


{title:Also see}

    {help nwtab2:two-way nwtabulate}, {help tabulate}

{smcl}
{* *! 12jul2016: Thomas Grund}{...}


{title:Title}

{p2colset 9 20 23 2}{...}
{p2col :nwtabulate {hline 2}}Two-way table of two networks{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwtab:ulate} 
{it:{help netname:netname1}}
{it:{help netname:netname2}}
[{cmd:,}
{opth permutations(integer)}
{opt unvalued}
{opth save(filename)}
{opt plot}
{opt plotoptions}({it:{help tabplot:tabplot_options}})
{opt eiplot}
{opt eiplotoptions}({it:{help kdensity:kdensity_options}})
{opt name(string)}
{opt saving(filename)}
{opt export(filename[, options])}
{opt force}
{it:{help tabulate twoway:tabulate2_options}}]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt force}}run although the command would need more than 12 GB{p_end}
{synopt:{opt plot}}Make a tabplot{p_end}
{synopt:{opt eiplot}}Make a plot for significance of E-I-index{p_end}
{synopt:{opt name(string)}}Name of the graphs in memory: {it:name}{bf:_plot} and {it:name}{bf:_eiplot}; the graphs are unnamed when {opt name()}, {opt saving()} and {opt export()} are all
absent{p_end}
{synopt:{opt sav:ing(filename)}}Save the graph; with both plots, the graph name is put before the extension to a {cmd:.gph} file; an existing file is replaced{p_end}
{synopt:{opt exp:ort(filename[, options])}}Write the graph(s) with {helpb graph export}; the file extension sets the format{p_end}
{synopt:{opth permutations(integer)}}QAP permutations for significance of E-I-index; default = 100{p_end}
{synopt:{opt unvalued}}count every tie as 1, whatever its value, in the table and in the E-I index{p_end}
{synopt:{opth save(filename)}}save the E-I indices of the permutations (variables {bf:EI_simulated}, {bf:EI_observed}) as a Stata data set{p_end}


{title:Description}

{pstd}
The command produces the network version of {help tabulate twoway} for two networks. It
shows the overlap of ties for two networks that share the same nodes (see {help nodeid}) on the dyadic level. The
command essentially transforms {it:netname1} and {it:netname2} in edgelist format (see {help nwtoedge})
and runs a normal {help tabulate twoway}, hence,
all {help tabulate twoway:tabulate2_options} can be used as well.  

{pstd}
When at least one of the networks {it:netname1} or {it:netname2} is directed, the command produces a full edgelist for the networks with
two entries for the node pair (i,j). 

{pstd}
The command also calculates the E-I-index (Krackhardt and Stern 1988). The Krackhardt E/I Ratio
is a social network measure of the relative density of internal connections within a social group 
compared to the number of connections that group has to the external world. Applied to two networks the number of internal
connections refers to the number of times that the tie value for the pair (i,j) is the same in {it:netname1} and {it:netname2}.

	{it:E-I-index = (E - I) / (E + I)}

{pstd}
where I (internal) is the number of ties within a social group G and E is 
the number of ties to the external world (outside of group G). The E-I-index ranges 
between -1 (only within-group ties exist) and 1 (only between-group ties exist). 

{pstd}
More intuitively, the E-I-index simply calculates the number of 
ties off the diagonal (in the table produced by the command)
by the total number of ties. By default, the command runs 100 QAP
permutations of the network (see {help nwqap}) to obtain a p-value
for the E-I-index. Basically, the network is randomly permuted and the
E-I-index is calculated again to obtain a distribution for the E-I-index
under the condition that the network and the attribute are unrelated.


{title:Examples}

{pstd}
This loads the Florentine {help netexample:data} and shows the overlap between
the networks {it:flomarriage} and {it:flobusiness}. Both have the same nodes, i.e. 16 Florentine families. 

     {com}. nwwebuse florentine, nwclear
     {com}. nwtabulate flomarriage flobusiness
{res}
     {txt}   Network1:  {res}flomarriage{txt}{col 36}Directed : {res}false{txt}
     {txt}                           {txt}{col 36}Selfloops: {res}false{txt}
     {res}{txt}   Network2:  {res}flobusiness{txt}{col 36}Directed : {res}false{txt}
     {txt}                           {txt}{col 36}Selfloops: {res}false{txt}

     flomarriag {c |}      flobusiness
              e {c |}         0          1 {c |}     Total
     {hline 11}{c +}{hline 22}{c +}{hline 10}
              0 {c |}{res}        93          7 {txt}{c |}{res}       100 
     {txt}         1 {c |}{res}        12          8 {txt}{c |}{res}        20 
     {txt}{hline 11}{c +}{hline 22}{c +}{hline 10}
          Total {c |}{res}       105         15 {txt}{c |}{res}       120 

     {txt}   E-I Index: {res}-.683{txt} p-value: {res}0{txt}

	
{pstd}
There are 120 possible (undirected) ties between Florentine families that can overlap in the two networks. There are 8 undirected ties
where families have both a marriage and a business relationship. In contrast, there are 7 undirected pairs of families with a business, but not with a marriage
relationship.


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(EI_index)}}E-I index{p_end}
{synopt:{bf:r(EI_pvalue)}}p-value of the E-I index from the QAP permutations (with {opt permutations()} > 1){p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(netname1)}}name of the first network (two networks){p_end}
{synopt:{bf:r(netname2)}}name of the second network (two networks){p_end}
{synopt:{bf:r(netname)}}name of the network (with {opt attribute()}){p_end}
{synopt:{bf:r(attribute)}}name of the attribute variable (with {opt attribute()}){p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:r(table)}}the cell frequencies of the table{p_end}
{synopt:{bf:r(row)}}the tie values of {it:netname1} (rows){p_end}
{synopt:{bf:r(col)}}the tie values of {it:netname2} (columns){p_end}


{title:Saving and exporting the graph}

{pstd}
{opt name()} names the graph in memory, {opt saving()} writes it to a {cmd:.gph} file and {opt export()} writes it with {helpb graph export}: the file extension sets the format, and {cmd:width()} and
the
other {cmd:graph export} options follow a comma. A graph or file of the same name is replaced; a trailing {cmd:, replace} is accepted and ignored. {opt plotoptions()} and {opt eiplotoptions()} remain
the
way to pass options to the two graphs ({opt twoway_options} cannot be used here: other options go to {helpb tabulate}).

{phang2}{cmd:. nwtabulate flomarriage flobusiness, plot export(tab.png, width(1200))}{p_end}


{title:Remarks on plot}

{pstd}
The {opt plot} option draws the table with a built-in bar plot (the same plot the user-written {help tabplot} draws; {cmd:tabplot} itself is not needed, and is not used even if it is installed). Any
further options in {opt plotoptions()} are passed to {help twoway}. The built-in plot follows the idea and the look of Nick Cox's {cmd:tabplot} (SSC); thanks to N. J. Cox.


{title:Also see}

{p 4 4 2}{help nwtab1:one-way nwtabulate}, {help nwtab3:two-way nwtabulate attribute}, {help nwcorrelate}, {help nwqap}, {help tabulate}{p_end}

{smcl}
{* *! 12jul2016: Thomas Grund}{...}


{title:Title}

{p2colset 9 20 23 2}{...}
{p2col :nwtabulate {hline 2}}Two-way table of network and node attribute{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwtab:ulate} 
{it:{help netname:netname}}
{cmd:,}
{opth attribute(varname)}
[{opth permutations(integer)}
{opt unvalued}
{opth save(filename)}
{opt plot}
{opt plotoptions}({it:{help tabplot:tabplot_options}})
{opt eiplot}
{opt eiplotoptions}({it:{help kdensity:kdensity_options}})
{opt name(string)}
{opt saving(filename)}
{opt export(filename[, options])}
{opt force}
{it:{help tabulate twoway:tabulate2_options}}]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opth attribute(varname)}}Node-level attribute, numeric or string{p_end}
{synopt:{opt force}}run although the permutation test would need more than 12 GB{p_end}
{synopt:{opt plot}}Make a tabplot{p_end}
{synopt:{opt eiplot}}Make a plot for significance of E-I-index{p_end}
{synopt:{opt name(string)}}Name of the graphs in memory: {it:name}{bf:_plot} and {it:name}{bf:_eiplot}; the graphs are unnamed when {opt name()}, {opt saving()} and {opt export()} are all
absent{p_end}
{synopt:{opt sav:ing(filename)}}Save the graph; with both plots, the graph name is put before the extension to a {cmd:.gph} file; an existing file is replaced{p_end}
{synopt:{opt exp:ort(filename[, options])}}Write the graph(s) with {helpb graph export}; the file extension sets the format{p_end}
{synopt:{opth permutations(integer)}}QAP permutations for significance of E-I-index; default = 100{p_end}
{synopt:{opt unvalued}}accepted; the table counts ties already, whatever their values{p_end}
{synopt:{opth save(filename)}}save the E-I indices of the permutations (variables {bf:EI_simulated}, {bf:EI_observed}) as a Stata data set{p_end}


{title:Description}

{pstd}
When one network and one attribute is given in option {opt attribute()}, the command
produces a two-way table that indicates the number of ties between
network nodes with certain attributes (tie values are not considered). This can be used to 
detect homophily in a network (the tendency for ties to exist between similar 
nodes). 

{pstd}
The command also calculates the E-I-index (Krackhardt and Stern 1988). The Krackhardt E/I Ratio
is a social network measure of the relative density of internal connections within a social group 
compared to the number of connections that group has to the external world.

	{it:E-I-index = (E - I) / (E + I)}

{pstd}
where I (internal) is the number of ties within a social group G and E is 
the number of ties to the external world (outside of group G). The E-I-index ranges 
between -1 (only within-group ties exist) and 1 (only between-group ties exist). 

{pstd}
More intuitively, the E-I-index simply calculates the number of 
ties off the diagonal (in the table produced by the command)
by the total number of ties. By default, the command runs 100 QAP
permutations of the network (see {help nwqap}) to obtain a p-value
for the E-I-index. Basically, the network is randomly permuted and the
E-I-index is calculated again to obtain a distribution for the E-I-index
under the condition that the network and the attribute are unrelated.


{title:Examples}

{pstd}
This loads the Florentine {help netexample:data} and shows the attributes of the sending and receiving nodes for those pairs (i,j) who are connected
with each other. In this case, it shows the marriage connections between Florentine families who both have a seat in the civic council and so on. For example,
there are 12 undirected marriage ties between two Florentine families where both have a seat in the civic council. There are 4 marriage ties where one family
has a seat in the civic council and the other one does not. 


     {com}. nwwebuse florentine, nwclear
     {com}. nwtabulate flomarriage, attribute(seat)
     {res}
     {txt}   Network:  {res}flomarriage{txt}{col 36}Directed : {res}false{txt}
     {txt}                           {txt}{col 36}Selfloops: {res}false{txt}
     {txt}   Attribute:  {res}seat{txt}
     {res}
                {txt}{c |}      seat_alter
       seat_ego {c |}         0          1 {c |}     Total
     {hline 11}{c +}{hline 22}{c +}{hline 10}
              0 {c |}{res}         0          4 {txt}{c |}{res}         4 
     {txt}         1 {c |}{res}         4         12 {txt}{c |}{res}        16 
     {txt}{hline 11}{c +}{hline 22}{c +}{hline 10}
          Total {c |}{res}         4         16 {txt}{c |}{res}        20 

     {txt}   E-I Index: {res}-.2{txt}   p-value: {res}.84


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(EI_index)}}E-I index{p_end}
{synopt:{bf:r(EI_pvalue)}}p-value of the E-I index from the permutations (with {opt permutations()} > 1){p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(netname)}}name of the network{p_end}
{synopt:{bf:r(attribute)}}name of the attribute{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:r(table)}}the cell frequencies of the table{p_end}
{synopt:{bf:r(row)}}the attribute values of the sender (rows){p_end}
{synopt:{bf:r(col)}}the attribute values of the receiver (columns){p_end}


{title:Remarks on plot}

{pstd}
The {opt plot} option draws the table with a built-in bar plot (the same plot the user-written {help tabplot} draws; {cmd:tabplot} itself is not needed, and is not used even if it is installed). Any
further options in {opt plotoptions()} are passed to {help twoway}. The built-in plot follows the idea and the look of Nick Cox's {cmd:tabplot} (SSC); thanks to N. J. Cox.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

{p 4 4 2}{help nwtab1:one-way nwtabulate}, {help nwtab2:two-way nwtabulate network}, {help nwcorrelate}, {help nwqap}, {help tabulate}{p_end}

{hline}
{pstd}{it:nwcommands version 3.64.2, 26 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
