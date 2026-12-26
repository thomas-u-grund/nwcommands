---
title: "netexample"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Example network data sets"
---

# `netexample`

Example network data sets

## Example networks

The datasets listed are in [Stata network file-format](nwsave) and hosted on the package's website (nwcommands.org/examples; the GitHub repository is the fallback); `describe` shows the variables of a data set without loading it.

- *Longitudinal social networks*
- [czech](netexample)`use` | `describe`
- [glasgow](netexample)`use` | `describe`
- [hpotter](netexample)`use` | `describe`
- [kapferer](netexample)`use` | `describe`
- [klas12b](netexample)`use` (downloaded)
- [s50](netexample)`use` | `describe`
- *One-time social networks*
- [florentine](netexample)`use` | `describe`
- [gang](netexample)`use` | `describe`
- [lazega](netexample)`use` | `describe`
- [sampson](netexample)`use` | `describe`
- [usstates](netexample)`use` | `describe`
- [zachary](netexample)`use` | `describe`
- *Two-mode networks*
- [davis](netexample)`use` | `describe`
- [ftdirectors_se](netexample)`use` | `describe`
- *Signed networks*
- [gahuku](netexample)`use` | `describe`
- [senate114](netexample)`use` | `describe`
- [senate93](netexample)`use` | `describe`
- *Event data*
- [manufacturing](netexample)`use` | `describe`
- *Networks that are not social*
- [airlines](netexample)`use` | `describe`
- [chesapeake](netexample)`use` | `describe`
- [macaque](netexample)`use` | `describe`
- [usair](netexample)`use` | `describe`
- [usair_full](netexample)`use` | `describe`
- [usmap](netexample)(a map for `basemap(usmap)`, not a network) | `describe`
- *The networkdata collection (not shipped)*

## Czech school classes (czech)

**Networks:** *class1\_w1*, *class1\_w2*, *class2\_w1*, ... *class12\_w2* (24 networks)

Friendship in 12 Grade 6 classrooms of six lower-secondary schools in South Moravia, Czech Republic, at the start (*w1*) and the end (*w2*) of the school year 2021/22: 276 pupils, 20 to 26 per classroom. Each pupil wrote down the names of the classmates he or she was friends with, as many as he or she wanted. The networks are directed. Pupils who did not answer a wave have missing outgoing ties in it (47 of the 552 questionnaires). A node is named *s* followed by the student ID of the source (*s0101* is pupil 01 of classroom 1), so names differ between classrooms. Six classrooms took part in a program on classroom talk and six were controls.

The attributes of the 276 pupils are in the plain data set `czech_pupils`: *\_nwnode*, *class*, *pupil* (number within the classroom, in the order of the networks' nodes), *studentid*, *female*, *experimental*, *esec* and *hisei* (parents' occupation), *talk1* and *talk2* (seconds of whole-classroom talk per lesson), *lit1* and *lit2* (reading literacy at the two waves), *need\_success* and *avoid\_failure* (motivation, 1 to 5) and *nact* (the logarithm of the number of pupils in the classroom). Literacy and parents' occupation have missing values. When you fit `nwsaom` to these networks, declare the missing ties with its option `missnet()`.

Each network has the pupils of its own classroom as nodes. Stack them with [nwstack](nwstack) for a joint model of several groups (`nwsaom`, option `groups()`) and merge the pupils' attributes by classroom and number:

```stata
. nwwebuse czech, nwclear
. clear
. nwstack class*_w1, name(w1) group(class)
. nwstack class*_w2, name(w2)
. generate row = _n
. bysort class (row): generate pupil = _n
. merge 1:1 class pupil using "$nwwebpath/czech_pupils.dta", nogenerate
```
**Source and licence**

Lintner, T., Sedova, K., Sedlacek, M., Salamounova, Z., Svaricek, R., Malikova, K., Rozmahel, I., Vlcek, J. and Nekardova, B. (2023). Relational and interactional dynamic network data from Czech lower-secondary school students. Mendeley Data, version 2, [https://doi.org/10.17632/9c3dth6cwp.2](https://doi.org/10.17632/9c3dth6cwp.2), licensed under CC BY 4.0 ([https://creativecommons.org/licenses/by/4.0/](https://creativecommons.org/licenses/by/4.0/)). Data article: the same authors (2023), Data in Brief 51, 109641, [https://doi.org/10.1016/j.dib.2023.109641](https://doi.org/10.1016/j.dib.2023.109641). The data are not covered by the GPL-3 of this package. Changes: the friendship matrices were converted to the nwcommands format, nodes were renamed, the attributes were recoded and renamed, *class*, *pupil* and *nact* were added, and the interaction data of the source are not included.

## Glasgow data

**Networks:** *glasgow1, glasgow2, glasgow3*

**Vertex attributes:** *smoke1, smoke2, smoke2, alcohol1, alcohol2, alcohol3, sport1, sport2, sport3*

This is an excerpt of 50 girls from the Teenage Friends and Lifestyle Study data set. The social network data were collected in the Teenage Friends and Lifestyle Study (Michell and Amos 1997, Pearson and Michell 2000, Pearson and West 2003). Friendship network data and substance use were recorded for a cohort of pupils in a school in the West of Scotland. The panel data were recorded over a three year period starting in 1995, when the pupils were aged 13, and ending in 1997. A total of 160 pupils took part in the study, 129 of whom were present at all three measurement points. The friendship networks were formed by allowing the pupils to name up to twelve best friends. Pupils were also asked about substance use and adolescent behavior associated with, for instance, lifestyle, sporting behavior and tobacco, alcohol and cannabis consumption. The question on sporting activity asked if the pupil regularly took part in any sport, or go training for sport, out of school (e.g. football, gymnastics, skating, mountain biking). The school was representative of others in the region in terms of social class composition (Pearson and West 2003).

The variables included are:

*smoke1, smoke2, smoke3*: Smoking behavior at waves 1, 2 and 3.

- = 1 (non)
- = 2 (occasional)
- = 3 (regular, i.e. more than once per week).

*alcohol1, alcohol2, alcohol3*: Drinking behavior at waves 1, 2 and 3.

- = 1 (non)
- = 2 (once or twice a year)
- = 3 (once a month)
- = 4 (once a week)
- = 5 (more than once a week).

*sport1, sport2, sport3*: Sport behavior at waves 1, 2 and 3.

- = 1 (not regular)
- = 2 (regular).

**Licence**

Published data of a widely used excerpt (the *s50* data of the Siena project, also distributed with R's `RSiena`), redistributed with citation of the sources. We know of no licence statement for the data, and they are not covered by the GPL-3 of nwcommands. The Siena page says that the 50-pupil excerpt is not a properly delineated network and should be used for numerical illustration only.

**References**

Michell, L., and A. Amos 1997. Girls, pecking order and smoking. Social Science and Medicine, 44, 1861 - 1869.

Pearson, M.A., and L. Michell. 2000. Smoke Rings: Social network analysis of friendship groups, smoking and drug-taking. Drugs: education, prevention and policy, 7, 21-37.

Pearson, M., and P. West. 2003. Drifting Smoke Rings: Social Network Analysis and Markov Processes in a Longitudinal Study of Friendship Groups and Risk-Taking. Connections, 25(2), 59-76.

Pearson, Michael, Steglich, Christian, and Snijders, Tom. Homophily and assimilation among sport-active adolescent substance users. Connections 27(1), 47-63. 2006.

## Harry Potter data

**Networks:** *hpbook1, hpbook2, hpbook3, hpbook4, hpbook5, hpbook6* (directed)

**Vertex attributes:** *schoolyear, gender, and house*

Goele Bossaert and Nadine Meidert have coded the support ties between 64 characters in the well-known books about Harry Potter. They analyzed this by Siena; their findings were published in

**Reference**

Goele Bossaert and Nadine Meidert (2013). 'We are only as strong as we are united, as weak as we are divided'. A dynamic analysis of the peer support networks in the Harry Potter books. Open Journal of Applied Sciences, Vol. 3 No. 2, pp. 174-185. http://dx.doi.org/10.4236/ojapps.2013.32024

## Kapferer tailor shop data

**Networks:** *kapferer\_t1* (39 nodes), *kapferer\_t2* (43 nodes) - both undirected

**Vertex attributes:** none

Bruce Kapferer's 1972 study of sociation among workers at a Zambian tailor shop, observed at two time points around a labor dispute (an unsuccessful attempt to unionize) - *kapferer\_t1* is the "before" network, *kapferer\_t2* the "after" one. The two networks do NOT share a common node set (workers left and joined the shop between observations, a real and deliberate feature of the original study, not a data-quality issue) - they are two independent networks, not a two-wave panel on the same actors the way [s50](netexample) / [klas12b](netexample) are.

**Reference**

Kapferer, B. (1972). Strategy and Transaction in an African Factory. Manchester University Press.

Distributed with R's own `ergm` package as `data(kapferer)` (part of the Statnet Project).

## Klas12b data (downloaded, not part of nwcommands)

`nwwebuse klas12b` downloads the data set *knecht* from David Schoch's [networkdata collection](nwnetworkdata) ([github.com/schochastics/networkdata](https://github.com/schochastics/networkdata)) and gives the networks and variables the names used here. nwcommands does not ship these data, and we know of no licence for them: check the source and cite it before you pass them on.

**Networks:** *klas12b\_wave1, klas12b\_wave2, klas12b\_wave3, klas12b\_wave4* (directed)

**Vertex attributes:** *delinq4, alcohol4, sex, age, ethnicity, religion*. With `nwappend`, the variables keep the names of the source (*deli, alcohol, gender, age, ethnic, religion*).

The collection has one tie of a pupil to themselves at wave 2, which `nwwebuse` removes. It does not have delinquency and alcohol use at earlier waves, school advice, or the network of pupils who went to the same primary school. A nomination is 1 and anything else 0, so a 0 does not distinguish a pupil who was not named from a missing answer or a pupil who was not in the class at that wave.

This data is about a friendship network in a Dutch school class. The data were collected between September 2003 and June 2004 by Andrea Knecht, supervised by Chris Baerveldt, at the Department of Sociology of the University of Utrecht (NL). The entire study is reported in Knecht (2008). The project was funded by the Netherlands Organisation for Scientific Research NWO, grant 401-01-554.

The 26 students were followed over their first year at secondary school during which friendship networks as well as other data were assessed at four time points at intervals of three months. There were 17 girls and 9 boys in the class, aged 11-13 at the beginning of the school year. Network data were assessed by asking students to indicate up to twelve classmates which they considered good friends.

*delinq4*: delinquency at wave 4, the rounded average of four items (stealing, vandalism, graffiti, fighting), from 1 (never) to 5 (more than 10 times); 0 = missing.

*alcohol4*: how often the pupil drank alcohol with friends in the last three months, from 1 (never) to 5 (more than 10 times); 0 = missing.

*sex*: 1 = girl, 2 = boy. *age*: in years. *ethnicity*: 1 = Dutch, 2 = other, 0 = missing. *religion*: 1 = Christian, 2 = non-religious, 3 = non-Christian religion, 0 = missing.

**Reference**

Knecht, A., 2008. Friendship Selection and Friends' Influence. Dynamics of Networks and Actor Attributes in Early Adolescence. PhD dissertation, University of Utrecht.

Andrea Knecht, Tom A. B. Snijders, Chris Baerveldt, Christian E. G. Steglich, and Werner Raub. Friendship and Delinquency: Selection and Influence Processes in Early Adolescence, Social Development. http://dx.doi.org/10.1111/j.1467-9507.2009.00564.x.

Snijders, T.A.B., Steglich, C.E.G., and van de Bunt, G.G. (2010). Introduction to actor-based models for network dynamics. Social Networks, 32, 44-60. http://dx.doi.org/10.1016/j.socnet.2009.02.004.

Steglich, Christian, and Knecht, Andrea (2009), Die statistische Analyse dynamischer Netzwerkdaten. In: Christian Stegbauer and Roger Häußling (Eds.), Handbuch der Netzwerkforschung, Wiesbaden (Verlag für Sozialwissenschaften).

## s50 data

**Networks:** *s50\_w1, s50\_w2, s50\_w3* (directed - friendship nominations among the same 50 girls at three time points)

**Vertex attributes:** *alcohol1, alcohol2, alcohol3, smoke1, smoke2, smoke3*

This is the 50-girl excerpt of the Teenage Friends and Lifestyle Study that is distributed as the "s50" example data with the RSiena software, the single most commonly used teaching dataset for Stochastic Actor-Oriented Models (SAOM, `nwsaom`); its networks are the same as those of the [Glasgow data](netexample), which in addition has the sport variable. The study is described there. *alcohol1-3* (1 = never to 5 = more than once a week) and *smoke1-3* (1 = non-smoker to 3 = regular smoker) are each girl's own self-reported behavior at the matching wave. Node labels are plain sequential ids (1-50).

**References**

Michell, L., and A. Amos 1997. Girls, pecking order and smoking. Social Science and Medicine, 44, 1861 - 1869.

Pearson, M.A., and L. Michell. 2000. Smoke Rings: Social network analysis of friendship groups, smoking and drug-taking. Drugs: education, prevention and policy, 7, 21-37.

Pearson, M., and P. West. 2003. Drifting Smoke Rings: Social Network Analysis and Markov Processes in a Longitudinal Study of Friendship Groups and Risk-Taking. Connections, 25(2), 59-76.

Distributed with the RSiena software/package (part of the Siena/RSiena project, https://www.stats.ox.ac.uk/~snijders/siena/).

## Florentine data

**Networks:** *flomarriage* and *flobusiness*

**Vertex attributes:** *wealth* and *priorates*

This is a dataset of marriage and business ties among Renaissance Florentine families. The data is originally from Padgett (1994). Breiger & Pattison (1986), in their discussion of local role analysis, use a subset of data on the social relations among Renaissance Florentine families (person aggregates) collected by John Padgett from historical documents. The relations are marriage alliances (flomarriage between the families) and business relationships (recorded financial ties such as loans, credits and joint partnerships).

As Breiger & Pattison point out, the original data are symmetrically coded. This is perhaps acceptable perhaps for marital ties. Vertex information is provided on (1) *wealth* each family's net wealth in 1427 (in thousands of lira); (2) the number of *priorates* (seats on the civic council) held between 1282- 1344.

Substantively, the data include families who were locked in a struggle for political control of the city of Florence around 1430. Two factions were dominant in this struggle: one revolved around the infamous Medicis (9), the other around the powerful Strozzis (15).

**Licence**

Published historical data, widely distributed with network software; they are facts about marriages and business ties and are redistributed with citation of the sources. No licence statement of the collector is known to us, and they are not covered by the GPL-3 of nwcommands. The R package [statnet.data](https://github.com/statnet/statnet.data) distributes the marriage and business ties under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

**References**

Padgett, John F. 1994. Marriage and Elite Structure in Renaissance Florence, 1282-1500. Paper delivered to the Social Science History Association.

Breiger R. and Pattison P. (1986). Cumulated social roles: The duality of persons and their algebras, Social Networks, 8, 215-256.

## Gang data

**Networks:** *gang*

**Vertex attributes:** *Age, Birthplace, Residence, Arrests, Convictions, Prison, Music*.

This is a dataset of co-offending in a London-based youth gang. Data were collected by James Densley and Thomas Grund. The data has been used in Grund & Densley (2012) and Grund & Densley (2014).

Network tie values:

- = 1 (hang out together)
- = 2 (co-offend together)
- = 3 (co-offend together, serious crime)
- = 4 (co-offend together, serious crime, kin)

**Licence**

The data are available under the [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) licence (credit Grund and Densley and cite the publications below), not under the GPL-3 of nwcommands.

**References**

Grund, T. and Densley, J. (2014) Ethnic Homophily and Triad Closure: Mapping Internal Gang Structure Using Exponential Random Graph Models. Journal of Contemporary Criminal Justice. online first

Grund, T. and Densley, J. (2012) Ethnic Heterogeneity in the Activity and Structure of a Black Street Gang. European Journal of Criminology, Vol. 9, Issue 3, pp. 388-406.

## Lazega lawyers data

**Networks:** *lazega\_adv, lazega\_cow, lazega\_fr* (directed - advice, co-work, and friendship ties among the same 71 lawyers)

**Vertex attributes:** *age, gender, office, officenum, practice, practicenum, school, seniority, status, partner, yrs\_frm*

This is Emmanuel Lazega's corporate law partnership network: three ties among 71 lawyers at a Northeastern US corporate law firm - *lazega\_adv* ("Who do you go to for professional advice?"), *lazega\_cow* ("Who do you work with?"), and *lazega\_fr* ("Who is a personal friend?"). One of the standard multiplex/multi-relational ERGM and SAOM teaching networks, widely used to illustrate same-office/same-practice/same-status homophily. *status* is *partner* or *associate*; *practice* is *litigation* or *corporate*; *office* is the lawyer's own Boston/Hartford/ Providence location; *school* is *Harvard/Yale*, *UConnecticut*, or *other*; *seniority* is each lawyer's own rank by years since joining the firm; *yrs\_frm* is years with the firm. *officenum* (1 Boston, 2 Hartford, 3 Providence), *practicenum* (1 corporate, 2 litigation) and *partner* (1 partner, 0 associate) hold office, practice and status as numbers with value labels, for commands that need numeric groups. Node labels are plain sequential ids (1-71) - the original data anonymizes the lawyers themselves.

**Licence**

Public data, free to use (permission of E. Lazega). The study's data are archived at Sciences Po, [doi:10.21410/7E4/TZU9ZM](https://doi.org/10.21410/7E4/TZU9ZM), under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) (credit, same licence for changed versions). They are not covered by the GPL-3 of nwcommands.

**Reference**

Lazega, E. (2001). The Collegial Phenomenon: The Social Mechanisms of Cooperation Among Peers in a Corporate Law Partnership. Oxford University Press.

Lazega, E. and van Duijn, M. (1997). Position in formal structure, personal characteristics and choices of advisors in a law firm: A logistic regression model for dyadic network data. Social Networks, 19, 375-397.

Distributed with R's own `ergm.multi` package as `data(Lazega)` (part of the Statnet Project).

## Sampson monastery data

**Networks:** *samplk1, samplk2, samplk3* (directed, valued - positive-affect ranking among the same 18 monks at three time points), *samplike* (directed, valued - the same monks' own final-wave "liking" ranking, the relation most commonly used on its own in ERGM teaching)

**Vertex attributes:** *faction, cloisterville*

This is Samuel Sampson's classic monastery study: 18 novice monks at a New England monastery, each asked to rank their top three (later four) choices on several relations across the training period leading up to a political crisis that split the monastery into factions. Every tie value is 1/2/3, ranking that choice's own strength (1 = highest). *faction* is each monk's own eventually-revealed group - *Loyal* (supported the group in power), *Turks* (the opposition), or *Outcasts* (aligned with neither) - the single most commonly cited example of using ERGM/SNA methods to recover real-world faction structure from network data alone. *cloisterville* flags the handful of monks who transferred in from a minor seminary already called "Cloisterville" rather than entering directly. Node labels are the monks' own (pseudonymous, as originally published) first names.

**Reference**

Sampson, S.F. (1969). Crisis in a Cloister. Unpublished doctoral dissertation, Cornell University.

Distributed with R's own `ergm` package as `data(samplk)`/`data(sampson)` (part of the Statnet Project).

## US states data

**Networks:** *usstates* (undirected)

**Vertex attributes:** none - vertex labels are the two-letter state abbreviations.

A tie between two US states means they share a land border. 50 states, 107 border ties.

## Zachary karate club data

**Networks:** *zachary\_bin* (undirected, binary), *zachary\_val* (undirected, valued - the same ties, weighted by the number of contexts the two members interacted in outside the club)

**Vertex attributes:** *group*

Wayne Zachary's 1970s study of a university karate club: 34 members, a tie whenever two members were observed interacting outside the club's own scheduled activities. Partway through the study a dispute between the club's president and instructor split the club into two factions - *group* (1/2) records which side each member ultimately joined, making this the single most widely used worked example for community-detection/faction-recovery methods in network analysis. Node labels are *Mr Hi* (the instructor), *Actor 2*-*Actor 34* (the officer/president is node 34).

**Reference**

Zachary, W.W. (1977). An information flow model for conflict and fission in small groups. Journal of Anthropological Research, 33, 452-473.

Distributed with R's own `igraphdata` package as `data(karate)`.

## Southern women (two-mode)

**Networks:** *davis*

18 women and the 14 social events they attended in 1936 in a Southern US town ("Old City"): 32 nodes (mode 1 *woman*, mode 2 *event*) and 89 ties. Women are labeled by first name, events *E1* to *E14*. Attributes: *surname* and *title* (Miss or Mrs) of the women, *eventdate* of the events. The attendance matrix is the classic one distributed with many network programs; the data have no licence of their own and contain only the facts of who attended which event.

**Reference**

Davis, A., Gardner, B. B., and Gardner, M. R. (1941). Deep South: A Social Anthropological Study of Caste and Class. Chicago: University of Chicago Press.

## Company directors in Sweden (two-mode)

**Networks:** *ftdirectors\_se*

5,092 directors and the 455 Swedish listed companies on whose boards they sit: 5,547 nodes (mode 1 *director*, mode 2 *company*) and 5,669 ties. Identifiers are anonymous. Attributes of the directors: *gender* and *age*; of the companies: *sector*, *industry* and *employees*. Missing values are empty or missing.

**Source and licence**

Evtushenko, A. and Gastner, M. T. (2019). Data set discussed in "Beyond Fortune 500: Women in a Global Network of Directors". Zenodo, doi:10.5281/zenodo.3553442. Licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). The original data come from the company profiles of the Financial Times web site (retrieved 17 September 2016). This is a derived subset: only companies located in Sweden and all of their directors were kept, and only the columns named above; identifiers were renamed, "NA" became missing, and age and the number of employees were made numeric.

Evtushenko, A. and Gastner, M. T. (2020). Beyond Fortune 500: Women in a Global Network of Directors. In Cherifi, H. et al. (eds.), Complex Networks and Their Applications VIII, vol. 1, 586-598. Springer.

## Gahuku-Gama tribes (signed)

**Networks:** *gahuku*

Alliances (positive) and enmities (negative) among 16 tribes of the Eastern Central Highlands of New Guinea, undirected: 16 nodes, 29 positive and 29 negative ties. Nodes are named by tribe; there are no attributes. Of the 68 closed triads 59 are balanced; only 2 violate weak balance (7 of the 9 unbalanced triads have three negative ties), so the network is a standard example for strong versus weak balance ([nwbalance](nwbalance)).

**Source and licence**

Read, K. E. (1954). Cultures of the Central Highlands, New Guinea. Southwestern Journal of Anthropology 10(1), 1-43, doi:10.1086/soutjanth.10.1.3629074. Analysed by Hage, P. and Harary, F. (1983). Structural Models in Anthropology. Cambridge: Cambridge University Press. The data have no licence statement of their own, so no licence is asserted here: they are facts about which tribes are allied and which are enemies, not covered by the GPL-3 of this package, and are redistributed with citation of the sources. The ties come from the version distributed with the R package signnet.

## US Senate, signed co-sponsorship (signed)

**Networks:** *senate114* (file senate114), *senate93* (file senate93)

Signed networks of the US Senate, undirected, with ties of +1 and -1 (no tie is 0). *senate114* (114th Congress, 2015-16): 100 senators, 1,435 positive and 2,261 negative ties. *senate93* (93rd Congress, 1973-74): 101 senators, 581 positive and 1,858 negative ties. A positive tie means that two senators co-sponsored significantly more bills together than expected by chance, a negative tie significantly fewer. Nodes are named by surname and initial. Attributes: *state* and *party* (D, R, I; one senator of the 93rd Senate has the party C, Conservative). Use them with [nwbalance](nwbalance) (in the 114th Senate 97.3 percent of the closed triads are balanced, in the 93rd 55.0 percent) and for signed degrees.

The signs are not observed likes and dislikes. They are inferred from the co-sponsorship of bills by a statistical model (the stochastic degree sequence model), and the 114th network is dense (75 percent of all pairs carry a tie).

**Source and licence**

Neal, Z. P. (2020). A Sign of the Times: Dataset of US Congress signed network backbones from co-sponsorship data, 1973-2016. figshare, doi:10.6084/m9.figshare.8096429. Licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Described in Neal, Z. P. (2020). A sign of the times? Weak and strong polarization in the U.S. Congress, 1973-2016. Social Networks 60, 103-112, doi:10.1016/j.socnet.2018.07.007. The method is that of Neal, Z. P. (2014). The backbone of bipartite projections: Inferring relationships from co-authorship, co-sponsorship, co-attendance and other co-behaviors. Social Networks 39, 84-97, doi:10.1016/j.socnet.2014.06.001.

These files are a derived subset, adapted by Thomas U. Grund: only the Senates of the 93rd and the 114th Congress were kept (the sheets S93 and S114 of the workbook); of the original columns only the tie sign and, from the row labels, the senator's name, state and party were kept; the result is stored in the nwcommands network file format. The files stay under CC BY 4.0; they are not covered by the GPL-3 of the code.

## Manufacturing company emails (events)

**Loaded as:** a plain (not pre-declared) Stata dataset, unlike the ready-made networks above. `nwwebuse manufacturing` loads three variables, *sender*, *receiver* and *t*, one row per email, 50,233 rows sorted by time. Declare the event network with [`nwset`](nwset):

```stata
. nwwebuse manufacturing, nwclear
. nwset sender receiver, eventtime(t) directed name(mail)
```
**Vertex attributes:** a companion dataset, `manufacturing_nodes.dta` (`nwwebuse` `manufacturing_nodes`), holds *label*, *supervisor*, *level* and *division* for the 154 employees (144 of them send or receive an email in the data). *supervisor* is the direct supervisor (empty for the CEO, E86), *level* the number of steps to the CEO in the reporting hierarchy (0 = CEO) and *division* the branch of the CEO that the employee belongs to. After `nwset` the node-level dataset carries each employee's label in `_nwnode`; rename it to `label`, merge, then rename back:

```stata
. rename _nwnode label
. merge 1:1 label using "$nwwebpath/manufacturing_nodes.dta", keep(master match) nogen
. rename label _nwnode
```
The emails were sent in a mid-sized manufacturing company between January and 30 September 2010 (*t* is the time in days since 1 January 2010, 00:00). Only the metadata are given (who wrote to whom and when), no content. This is a derived subset of the original data: only emails with exactly one recipient, and only the 154 employees whose supervisor is known, were kept; emails to oneself were removed and the employee identifiers were prefixed with *E*. The file is a large event history (144 actors); for a small subset, for example to try `nwrem` or `nwdynam`, keep the first two weeks with `keep if t < 14`: 2,738 emails among 129 employees.

**Source**

Michalski, R. (2020). Manufacturing company email metadata and corporate hierarchy. Harvard Dataverse, V2, doi:10.7910/DVN/6Z3CGX. Related paper: Nurek, M. and Michalski, R. (2020). Combining machine learning and social network analysis to reveal the organizational structures. Applied Sciences, 10(5), 1699.

**Licence**

The original data are released under CC0 1.0 (public-domain dedication, http://creativecommons.org/publicdomain/zero/1.0). Attribution is not required but is given here.

## Chesapeake Bay food web data

**Networks:** *chesapeake* (directed, valued - tie value is carbon flux)

**Vertex attributes:** *ECO* and *Biomass*

This is a food web of the Chesapeake Bay mesohaline ecosystem with 39 nodes: 33 groups of living organisms, three pools of nonliving organic carbon (dissolved, suspended and sediment), and the three bookkeeping nodes Input, Output and Respiration. A directed, valued tie from node *i* to node *j* gives the carbon that flows from *i* to *j* in a year (mg C per square meter per year). *ECO* codes the type of node (1 = living, 2 = nonliving pool, 3 = Input, 4 = Output, 5 = Respiration); *Biomass* is the standing stock of a compartment (mg C per square meter) and 0 for the three bookkeeping nodes. Not a social network: an example of a published food web of comparable size to the other example networks.

**Source and licence**

R package enaR 3.0.0 (Borrett and Lau; [https://cran.r-project.org/package=enaR](https://cran.r-project.org/package=enaR)), data set *enaModels*, model "Chesapeake Bay", distributed under the GNU General Public License, version 3. The package gives no separate licence for the data; its models were compiled by the SEE Lab at the University of North Carolina Wilmington. The original study is Baird and Ulanowicz (1989). Changes: the flows that cross the boundary of the system became ties with the nodes Input, Output and Respiration; the flow of one compartment to itself (Blue Crab, 249.7562) is left out; two spellings were corrected ("Partculate", "Microflagelates"). The scripts *tools/build\_chesapeake.R* and *tools/build\_chesapeake.do* in the source repository rebuild the file.

**Reference**

Baird, D. and Ulanowicz, R.E. (1989). The seasonal dynamics of the Chesapeake Bay ecosystem. Ecological Monographs, 59, 329-364.

## Macaque cortical network data

**Networks:** *macaque*

**Vertex attributes:** none - vertex names are the cortical area labels themselves (V1, V2, MT, FEF, and so on).

This is a directed network of 45 visuotactile areas of the macaque cerebral cortex, with a tie from area *i* to area *j* whenever a projection from *i* to *j* is documented in the neuroanatomical literature. Not a social network: included as a worked example of a real, published, non-social directed network of comparable size to this package's other bundled examples.

**Licence**

Taken from the R package `igraphdata`, which distributes the data under [CC BY-SA 2.0 UK](https://creativecommons.org/licenses/by-sa/2.0/uk/) (credit, same licence for changed versions). Not covered by the GPL-3 of nwcommands.

**Reference**

Negyessy, L., Nepusz, T., Kocsis, L., and Bazso, F. (2006). Prediction of the main cortical areas and connections involved in the tactile function of the visual cortex by network analysis. European Journal of Neuroscience, 23(7), 1919-1930.

## Airline routes, 2014 (airlines)

**Networks:** *airlines*

An undirected, valued network of the 700 busiest airports in 2014 and the 12,174 routes between them; the tie value is the number of airlines on a route. The node variables are *Name*, *Country*, *Lat* and *Lon*, and the node names are the IATA codes. Draw it on a globe with `nwglobe airlines` (see [nwglobe](nwglobe)).

**Source:** OpenFlights airports and routes database (openflights.org/data), 2014, Open Database License (ODbL).

## US airports data

**Networks:** *usair*

**Vertex attributes:** *Name, City, Lat, Lon, degree*

A directed network of the 50 best connected US airports in 2025 and the routes among them, taken from [usair_full](netexample): the 50 airports with direct ties to the most other airports. A tie from airport *i* to airport *j* means that US carriers performed at least 52 scheduled passenger departures from *i* to *j* in 2025. *degree* is the number of airports an airport is directly tied to, in either direction, in the full network, so it differs from [nwdegree](nwdegree)'s count on *usair* as loaded. Not a social network: a real, directed transportation network. The outlines of the US states, for drawing the airports on a map, are in **usmap** (not a network): `nwplot usair, nodexy(Lon Lat) basemap(usmap)` (see [nwplot](nwplot)).

**Source**

US Bureau of Transportation Statistics, as for [usair_full](netexample).

## Full US airport network (usair_full)

**Networks:** *usair\_full*, and the valued networks *usair\_full\_passengers* and *usair\_full\_departures*

**Vertex attributes:** *iata, name, city, state, lat, lon, \_outdegree, \_indegree, \_degree*

The US domestic scheduled passenger network of 2025: 648 airports (including airports in US territories) and 7,702 directed routes. A tie from airport *i* to airport *j* means that US carriers performed at least 52 departures of scheduled passenger service (service class F, with passengers on board) from *i* to *j* in the year, on average one a week. *usair\_full\_passengers* gives the passengers of each of these routes in the year, and *usair\_full\_departures* the departures. *iata* is the airport code of the 2025 data; name, city, state and position are those valid on 31 December 2025. Ignoring direction, the network has six components (627, 8, 6, 3, 2 and 2 airports), so it is a real example of a larger network that is not connected: use [nwcloseness](nwcloseness) with `unconnected(max)`.

**Source**

U.S. Department of Transportation, Bureau of Transportation Statistics, TranStats ([https://www.transtats.bts.gov/](https://www.transtats.bts.gov/)): T-100 Domestic Segment (U.S. Carriers), 2025, and the Master Coordinate table of the Aviation Support Tables, both downloaded on 30 November 2026. These are data of a US federal agency; please cite the Bureau of Transportation Statistics. We have not seen a licence statement for these two tables. The files are built with *tools/build\_usair.do*; they are a selection and aggregation by Thomas U. Grund, not an official product of the agency.

Versions of `nwcommands` before this one load earlier networks of the same names, built from OpenFlights ([https://openflights.org/data](https://openflights.org/data), Open Database License). Those files, *usair.nwdta* and *usair\_full.nwdta*, remain available; `nwwebuse usair` now loads *usair\_bts.nwdta*.

## US state outlines (usmap, a map)

The borders of the 50 US states and the District of Columbia as lines, for drawing a network with longitude and latitude under `nwplot ..., nodexy(Lon Lat) basemap(usmap)`. A plain Stata file in the format of `spshape2dta` (*\_ID*, *\_X* longitude, *\_Y* latitude, *shape\_order*, *state*); rows with a missing *\_X* separate the lines. It is not loaded with `nwwebuse`: give the name to `basemap()`.

Source and licence: US Census Bureau, cartographic boundary file *cb\_2018\_us\_state\_20m* (2018, scale 1:20,000,000); a work of the US federal government and so in the public domain. Converted with `spshape2dta`; Puerto Rico left out.

## The networkdata collection

David Schoch's R package *networkdata* (https://github.com/schochastics/networkdata) is a collection of 989 network data sets (2,274 networks: a data set can be a list of networks, for example the waves of a longitudinal study). `nwwebuse` loads them by name. **No data of this collection are part of nwcommands**: the original file of a data set is downloaded from Schoch's repository the first time you ask for it, kept in a cache in your PLUS directory and read on your computer with Stata alone (**no R is needed**; the option `withr` of `nwnetworkdata` uses R with the package igraph instead). Every load prints which network was loaded and where the data came from.

Load a network by its name. Zachary's karate club (34 nodes, 78 ties, undirected) and the Southern women (two-mode: 32 nodes, 18 women and 14 events, 89 ties):

```stata
. nwwebuse karate, nwclear
. nwwebuse southern_women, nwclear
```
The ten directed networks of the Sampson monks (`sampson_1` to `sampson_10`), or only the third. `sampson` is also a data set of nwcommands, so here the word `networkdata` says that you want the collection's (this holds for `macaque` and `s50`, too):

```stata
. nwwebuse networkdata sampson, nwclear
. nwwebuse networkdata sampson, nwclear element(3)
```
The networks of Game of Thrones (`got`, one per season), 54 tennis networks (`atp`) and a valued network of dolphins (`dolphins_1`):

```stata
. nwwebuse got, nwclear
. nwwebuse atp, nwclear
. nwwebuse dolphins_1, nwclear
```
To see what the collection holds, list all data sets, or describe one:

```stata
. nwwebuse networkdata list
. nwwebuse networkdata describe karate
```

**Source, licence and citation.** The R package networkdata is distributed under the MIT licence (Copyright (c) 2019 David Schoch), which covers the package itself. It documents no licence or permission for the individual data sets, which come from many original sources and may have their own terms; please check the original sources. Cite the collection: Schoch, D. (2022), *networkdata: Repository of Network Datasets*, doi:10.5281/zenodo.7189928, and the original source of each data set as `nwnetworkdata describe` *name* and the page [nwcommands.org/datasets/schoch](https://nwcommands.org/datasets/schoch/) give it. See [nwnetworkdata](nwnetworkdata).

---

*nwcommands version 3.64.1, 26 December 2026* ([check your installed version](nwversion))
