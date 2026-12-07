// Downloads for "Chose them, or became like them?", generated from logic.js (npm run data writes them to data/).
import { NODES, FRAMES, WAVE_AT, tieList, nameOf } from './logic.js';
import { FIT, FIT_N } from './fit-data.js';

const waves = (c) => WAVE_AT[c].map((k) => FRAMES[c][k]);
const W = { a: waves('a'), b: waves('b') };

const pupils = ['id,name,club_a1,club_a2,club_a3,club_b1,club_b2,club_b3',
  ...NODES.map((n) => [n.id, n.name, ...['a', 'b'].flatMap((c) => W[c].map((m) => m.z[n.id - 1] - 1))].join(','))].join('\n') + '\n';

const ties = ['class,wave,from_id,to_id,from_name,to_name',
  ...['a', 'b'].flatMap((c) => W[c].flatMap((m, w) => tieList(m).map(([i, j]) => `${c},${w + 1},${i},${j},${nameOf(i)},${nameOf(j)}`)))].join('\n') + '\n';

const n = NODES.length;
const doFile = `* Chose them, or became like them? Selection and influence
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/saom-steps/)
* Goes with nwsaom Tutorial 4: Selection and influence
* (https://nwcommands.org/nwsaom/tutorial-4-selection-influence/)
*
* Needs nwcommands and the package nwsaom. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
*     nwinstall, modelpkg(nwsaom)
* Put saom_pupils.csv, saom_ties.csv, saom_fit_pupils.csv, saom_fit_ties.csv
* and this file in one folder,
* make it the working directory (cd) and run:  do saom-steps.do
*
* Two classes with the same ${n} pupils, three waves each (1 = September,
* 2 = February, 3 = June). The years were simulated in the browser: in Class A
* pupils chose friends like themselves, in Class B they became like their friends.

version 15
clear
nwclear

* --- 1. The friendships: one ${n} x ${n} matrix per class and wave -----------
* Row i, column j is 1 when pupil i names pupil j as a friend.
import delimited using saom_ties.csv, clear varnames(1) stringcols(1 5 6)
foreach c in a b {
    forvalues w = 1/3 {
        matrix \`c'\`w' = J(${n}, ${n}, 0)
    }
}
forvalues r = 1/\`=_N' {
    local c = class[\`r']
    local w = wave[\`r']
    local i = from_id[\`r']
    local j = to_id[\`r']
    matrix \`c'\`w'[\`i', \`j'] = 1
}

* --- 2. The pupils (one row each, in id order) and the six networks -------
* club_a1 ... club_b3: 1 = in a sport club, by class and wave
import delimited using saom_pupils.csv, clear varnames(1) stringcols(2)
sort id
foreach c in a b {
    forvalues w = 1/3 {
        nwset, mat(\`c'\`w') directed name(class_\`c'\`w') nooutput
    }
}

* How many friendships join two pupils who are alike (both in a club or both not)?
matrix one = J(${n}, 1, 1)
foreach c in a b {
    forvalues w = 1/3 {
        mkmat club_\`c'\`w', matrix(z)
        matrix s = z' * \`c'\`w' * z + (one - z)' * \`c'\`w' * (one - z)
        matrix t = one' * \`c'\`w' * one
        scalar alike_\`c'\`w' = s[1, 1]
        scalar ties_\`c'\`w' = t[1, 1]
        display "Class " upper("\`c'") ", wave \`w': " alike_\`c'\`w' " of " ties_\`c'\`w' " friendships alike"
    }
}

* --- 3. What changed between the waves --------------------------------------
nwsaom describe, waves(class_a1 class_a2 class_a3) behavior(club_a1 club_a2 club_a3)
matrix periods_a = r(periods)
matrix beh_a = r(behchange)
nwsaom describe, waves(class_b1 class_b2 class_b3) behavior(club_b1 club_b2 club_b3)
matrix periods_b = r(periods)
matrix beh_b = r(behchange)

* --- 4. The same model, fitted to two larger classes -----------------------
* Sixteen pupils are too few to estimate a SAOM: with only a few club changes
* per period the influence effect is not identified and the estimation diverges.
* So the fit uses two larger classes of ${FIT_N} pupils, simulated in the same way
* (Class A: selection only; Class B: influence only, with milder strengths).
* They are in saom_fit_pupils.csv and saom_fit_ties.csv. The 16-pupil data in
* memory are kept and come back after the fit (preserve/restore).
preserve
import delimited using saom_fit_ties.csv, clear varnames(1) stringcols(1)
foreach c in a b {
    forvalues w = 1/3 {
        matrix F\`c'\`w' = J(${FIT_N}, ${FIT_N}, 0)
    }
}
forvalues r = 1/\`=_N' {
    local c = class[\`r']
    local w = wave[\`r']
    local i = from_id[\`r']
    local j = to_id[\`r']
    matrix F\`c'\`w'[\`i', \`j'] = 1
}
import delimited using saom_fit_pupils.csv, clear varnames(1)
sort id
foreach c in a b {
    forvalues w = 1/3 {
        nwset, mat(F\`c'\`w') directed name(big_\`c'\`w') nooutput
    }
}
nwsaom describe, waves(big_a1 big_a2 big_a3) behavior(club_a1 club_a2 club_a3)
nwsaom describe, waves(big_b1 big_b2 big_b3) behavior(club_b1 club_b2 club_b3)

* Selection (behsim) and influence (avalt) in one model, for each class
nwsaom, waves(big_a1 big_a2 big_a3) outdegree reciprocity behsim ///
    behavior(club_a1 club_a2 club_a3) linear avalt seed(1)
estimates store class_a
nwsaom, waves(big_b1 big_b2 big_b3) outdegree reciprocity behsim ///
    behavior(club_b1 club_b2 club_b3) linear avalt seed(1)
estimates store class_b
restore

foreach c in a b {
    estimates restore class_\`c'
    scalar behsim_\`c' = _b[behsim]
    scalar avalt_\`c' = _b[beh_avalt]
    display "Class " upper("\`c'") ":  selection (behsim) = " %6.2f behsim_\`c' ///
        "   influence (beh_avalt) = " %6.2f avalt_\`c'
}

* --- 5. Classroom follow-up ------------------------------------------------
* Predict first: fit Class A again WITHOUT behsim. Does the influence effect
* (avalt) now take over some of the work that selection did?
* To try it, load the larger classes again (section 4, up to the nwset loop), then
*     nwsaom, waves(big_a1 big_a2 big_a3) outdegree reciprocity ///
*         behavior(club_a1 club_a2 club_a3) linear avalt seed(1)
`;

const fitPupils = ['id,club_a1,club_a2,club_a3,club_b1,club_b2,club_b3',
  ...Array.from({ length: FIT_N }, (_, i) => [i + 1, ...['a', 'b'].flatMap((c) => FIT[c].map((w) => w.z[i] - 1))].join(','))].join('\n') + '\n';
const fitTies = ['class,wave,from_id,to_id',
  ...['a', 'b'].flatMap((c) => FIT[c].flatMap((w, k) => w.ties.flatMap((r, i) => r.map((v, j) => (v ? `${c},${k + 1},${i + 1},${j + 1}` : null)).filter(Boolean))))].join('\n') + '\n';

export const files = {
  'saom_pupils.csv': pupils,
  'saom_fit_pupils.csv': fitPupils,
  'saom_fit_ties.csv': fitTies,
  'saom_ties.csv': ties,
  'saom-steps.do': doFile,
};
