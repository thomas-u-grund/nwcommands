* Tutorial: Node attributes
* Run from a directory with nwcommands net-installed (not a dev checkout).

* A file with one row per person
nwclear
clear
input str6 name byte age str6 office
"Dora" 31 "north"
"Anna" 20 "north"
"Carl" 40 "south"
"Ben"  30 "south"
end
save people, replace

* Ties first: declare the network
clear
input str6 ego str6 alter
"Anna" "Ben"
"Ben"  "Anna"
"Carl" "Dora"
"Dora" "Carl"
"Anna" "Carl"
end
nwset ego alter, edgelist directed name(advice)

* Then the attributes, merged by name
list _nwnode, clean
generate name = _nwnode
merge 1:1 name using people, nogenerate
nwsync advice, label
list _nwnode age office, clean

* Use them (a text variable must be encoded as numbers first)
encode office, generate(site)
nwassortativity advice, attribute(site)

* After sorting
sort age
list _nwnode age, clean
nwsync advice, label
list _nwnode age, clean

* A second relation among the same people
nwset, mat((0,1,0,0 \ 1,0,0,0 \ 0,0,0,1 \ 0,0,1,0)) labs(Dora, Carl, Ben, Anna) name(lunch)
nwname lunch
display "`r(labs)'"
nwcorrelate advice lunch

* _nwnode deleted
preserve
sort age
drop _nwnode
capture noisily nwdegree advice
nwsync advice, id(name)
list _nwnode age office, clean
restore

* No variable with the names left, rows not moved
preserve
drop _nwnode name
nwsync advice, byposition
list _nwnode age office, clean
restore

* The same after sorting: byposition cannot tell
preserve
sort age
drop _nwnode name
nwsync advice, byposition
list _nwnode age office, clean
restore

* Two rows for one person
preserve
expand 2 if _nwnode == "Ben"
capture noisily nwsync advice, label
restore

* A later wave: Anna has left, Eve has joined
preserve
clear
input str6 ego str6 alter
"Ben"  "Carl"
"Carl" "Dora"
"Dora" "Eve"
"Eve"  "Ben"
end
nwset ego alter, edgelist directed name(advice2)
list, clean
restore
nwsync advice2, label
list _nwnode age office _nwinclude, clean
nwcorrelate advice advice2
nwsync advice, label
list _nwnode age office _nwinclude, clean

* A matrix without names, over your own data
nwclear
clear
input str6 person byte age
"Anna" 20
"Ben"  30
"Carl" 40
end
nwset, mat((0,1,0 \ 0,0,1 \ 1,0,0)) name(ring)
list, clean
