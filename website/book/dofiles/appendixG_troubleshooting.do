* --------------------------------------------------------------------------
* Network Analysis with Stata (Stata Press)
* Appendix: When things go wrong
*
* All commands of the chapter, in the order in which the book prints them.
* Requires Stata 17 or later and nwcommands (see Getting started:
*     net install nwcommands, from(https://nwcommands.org/net/)
*     nwinstall, everything
* ). The data sets are loaded from the internet with nwwebuse.
* The do-file runs from top to bottom. It was checked against nwcommands 3.43.0,
* nwergm 1.17.0, nwsaom 1.10.1, nwrem 1.7.2, nwdynam 1.11.2, nwalaam 1.4.1,
* nwlsm 1.0.7 and nwsbm 1.1.1, the versions the book was printed with.
* Lines marked "setup" are not printed in the book but are needed to run it; lines marked "run" are fits that the text summarizes.
* Commands that the book shows failing on purpose are run with capture noisily.
* Do-files for all chapters: https://nwcommands.org/book/dofiles/
* --------------------------------------------------------------------------

clear all
set more off

* ============================================================
* Category 1: an unknown or missing network
* ============================================================
nwwebuse florentine, nwclear
capture noisily nwsummarize doesnotexist
di "_rc = " _rc

* ============================================================
* Category 2: overwriting something that already exists
* ============================================================
nwwebuse florentine, nwclear
capture noisily nwdegree flomarriage, generate(wealth)
di "_rc = " _rc

* ============================================================
* Category 3: the wrong network type for the command
* ============================================================
clear
input str8 ego str8 alter
"Anna" "Oxford"
"Sophie" "Oxford"
"Sophie" "LiU"
end
nwset ego alter, edgelist twomode name(bip)
nwclustering bip, generate(_clustering)
capture noisily nwspectral bip, generate(spc)
di "_rc = " _rc

* ============================================================
* Category 4: a structural precondition the command needs
* ============================================================
nwwebuse florentine, nwclear
capture noisily nwconcor flomarriage, generate(_concor)
di "_rc = " _rc

* ============================================================
* Category 5: incompatible dimensions between two networks
* ============================================================
nwwebuse florentine, nwclear
nwrandom 10, prob(.2) undirected name(small10)
capture noisily nwcorrelate flomarriage small10
di "_rc = " _rc

* ============================================================
* Installing and updating in detail
* ============================================================
* (installation; run once by hand, see Getting started) net install nwsaom, from("https://raw.githubusercontent.com/thomas-u-grund/nwsaom/main/")
* (installation; run once by hand, see Getting started) net install nwsaom, from("https://raw.githubusercontent.com/thomas-u-grund/nwsaom/v1.10.1/") replace
