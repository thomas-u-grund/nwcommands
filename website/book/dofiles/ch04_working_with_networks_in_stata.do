* --------------------------------------------------------------------------
* Network Analysis with Stata (Stata Press)
* Chapter 4: Working with networks in Stata
*
* All commands of the chapter, in the order in which the book prints them.
* Requires Stata 17 or later and nwcommands (see Getting started:
*     net install nwcommands, from(https://nwcommands.org/net/)
*     nwinstall, everything
* ). The data sets are loaded from the internet with nwwebuse.
* The do-file runs from top to bottom. It was checked against nwcommands 3.43.1,
* nwergm 1.17.1, nwsaom 1.10.2, nwrem 1.7.3, nwdynam 1.11.3, nwalaam 1.4.2,
* nwlsm 1.0.8 and nwsbm 1.1.2, the versions the book was printed with.
* Lines marked "setup" are not printed in the book but are needed to run it; lines marked "run" are fits that the text summarizes.
* Commands that the book shows failing on purpose are run with capture noisily.
* Do-files for all chapters: https://nwcommands.org/book/dofiles/
* --------------------------------------------------------------------------

clear all
set more off

* ============================================================
* Declaring network data: nwset
* ============================================================
nwclear
nwset, mat((0,1,0,0\0,0,1,0\1,0,0,1\0,0,0,0)) directed name(toy) ///
    labs(Anna, Sophie, Gwen, Leh)
nwdegree toy, generate(_outdegree _indegree)

* ============================================================
* Node attributes
* ============================================================
nwclear
clear
input str6 name byte age
"Sophie" 2
"Leh" 5
"Anna" 5
"Fion" 6
end
save ages, replace
clear
nwset, mat((0,1,0,0\0,0,1,0\0,1,0,0\1,0,0,0)) directed name(club) ///
    labs(Sophie, Fion, Leh, Anna)
generate name = _nwnode
merge 1:1 name using ages, nogenerate
generate nodelabel = _nwnode + ", " + string(age)
set seed 42
nwplot club, size(age) label(nodelabel)

* ============================================================
* Importing from external formats
* ============================================================
type "https://nwcommands.org/examples/edgelist_example.txt"

nwclear
nwimport "https://nwcommands.org/examples/edgelist_example.txt", ///
    type(edgelist) name(tiny)
nwsummarize tiny

* ============================================================
* Building an edge list from raw survey data
* ============================================================
nwclear
clear
input str6 id str6 friend1 str6 friend2 str6 friend3
"anna" "sophie" "gwen" ""
"sophie" "anna" "" ""
"gwen" "anna" "leh" "fion"
"leh" "" "" ""
"fion" "gwen" "sophie" ""
end

quietly reshape long friend, i(id) j(nomination)
drop if missing(friend) & nomination > 1
list, clean

nwfromedge id friend, name(friends) undirected
nwsummarize friends

* ============================================================
* Multiple networks, one dataset
* ============================================================
nwwebuse lazega, nwclear
nwset
quietly nwdegree *_adv, generate(adv_out adv_in)
summarize adv_out adv_in

* ============================================================
* Saving, using, and loading
* ============================================================
nwclear
set seed 12345
nwrandom 20, ntimes(5) prob(.2)
nwsave mynets, replace
nwclear
nwuse mynets, nwclear
nwds
erase mynets.nwdta

* ============================================================
* Creating and changing networks
* ============================================================
nwwebuse lazega, nwclear
nwgenerate both = lazega_adv * lazega_fr
nwsummarize both
nwreplace both["n12","n13"] = 0
nwreplace both[4,5] = 0

nwwebuse lazega, nwclear
nwsubset lazega_adv if office == "Boston", name(adv_boston)
nwkeepnodes lazega_adv, nodes(1/10) name(adv_first10)
nwsymmetrize lazega_fr, mode(max) name(fr_or)
nwsymmetrize lazega_fr, mode(min) name(fr_and)
nwsummarize adv_boston fr_or fr_and

* ============================================================
* Missing ties and missing attribute values
* ============================================================
nwclear
clear
input str6 ego str6 alter
"Sophie" "Fion"
"Anna" "Sophie"
"Leh" "Fion"
end
nwset ego alter, edgelist directed name(club)
nwreplace club["Fion","Anna"] = .
nwreplace club["Fion","Leh"] = .
nwreplace club["Fion","Sophie"] = .
nwsummarize club
