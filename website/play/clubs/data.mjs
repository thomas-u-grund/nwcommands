// Downloads for "Shared clubs", generated from logic.js (npm run data writes them to data/).
import { AFFILIATIONS, nameOf } from './logic.js';

// One row per membership, sorted by student; the names are the node names in Stata.
const rows = [...AFFILIATIONS].sort((x, y) => x[0] - y[0] || x[1] - y[1]);
const members = ['student,club', ...rows.map(([s, c]) => `${nameOf(s)},${nameOf(c)}`)].join('\n') + '\n';

const doFile = `* Shared clubs: two-mode networks and their projections
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/clubs/)
* Goes with Tutorial 16: Two-mode networks (https://nwcommands.org/tutorials/16-two-mode-networks/)
*
* Needs nwcommands. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
* Put clubs_members.csv and this file in one folder,
* make it the working directory (cd) and run:  do clubs.do

version 15
clear
nwclear

* --- 1. Who is in which club: one row per membership -----------------------
import delimited using clubs_members.csv, clear varnames(1) stringcols(_all)
list, noobs sepby(student)

* --- 2. A two-mode network: students (mode 1) and clubs (mode 2) ----------
* nw2fromedge takes the first variable as mode 1 and the second as mode 2.
nw2fromedge student club, name(clubs)
nwsummarize clubs

* --- 3. Project onto the students -------------------------------------------
* Two students are tied when they share a club; the tie value is the number
* of clubs they share (the default for a network without tie values).
nw2project clubs, project(1) name(students)
* The binary projection: 1 for every pair that shares at least one club
nw2project clubs, project(1) name(students01) stat(binary)
* The dual projection: clubs tied by the members they share
nw2project clubs, project(2) name(clubnet)
nwsummarize students students01 clubnet

* --- 4. The ties between students, strongest first --------------------------
* nwtoedge replaces the data with the list of ties; the value is in "students".
nwtoedge students, compress
rename students shared
* compress keeps only the pairs that have a tie; the diagonal (each student with themselves) is not a tie.
* Safeguard: drops any pair without a value (here it deletes nothing).
drop if missing(shared)
gsort -shared _ego _alter
list _ego _alter shared, noobs sep(0)
tabulate shared

* --- 5. Classroom follow-up ------------------------------------------------
* Predict first: split the Choir into two choirs of three. In clubs_members.csv
* rename the Choir of Dara, Raj and Tess to Choir2 and run the file again.
* How many ties does the student network lose? Who loses most?
`;

export const files = {
  'clubs_members.csv': members,
  'clubs.do': doFile,
};
