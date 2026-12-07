// Downloads for "Who acts, and whom do they choose?", generated from logic.js (npm run data writes them to data/).
import { NODES, EVENTS, GROUPS, THETA, SENDER, nameOf } from './logic.js';

const messages = ['sender,receiver,t', ...EVENTS.map(([a, b], k) => `${nameOf(a)},${nameOf(b)},${k + 1}`)].join('\n') + '\n';
const people = ['id,name,team', ...NODES.map((n) => `${n.id},${n.name},${GROUPS[n.group].name}`)].join('\n') + '\n';
const S = nameOf(SENDER);
const r = THETA.rate, c = THETA.choice;

const doFile = `* Who acts, and whom do they choose? The two decisions of a DyNAM
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/dynam-choices/)
* Goes with nwdynam Tutorial 1: A first DyNAM
* (https://nwcommands.org/nwdynam/tutorial-1-first-dynam/)
*
* Needs nwcommands and the package nwdynam. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall
*     nwinstall, modelpkg(nwdynam)
* Put dynam_messages.csv, dynam_people.csv and this file in one folder,
* make it the working directory (cd) and run:  do dynam-choices.do

version 15
clear
nwclear

* --- 1. The people: one row each ------------------------------------------
import delimited using dynam_people.csv, clear varnames(1) stringcols(2 3)
rename name label
tempfile people
quietly save \`people'

* --- 2. The messages: one row each, in time order (t = 1, 2, ...) -----------
import delimited using dynam_messages.csv, clear varnames(1) stringcols(1 2)
list in -5/l, noobs

* For each person: to how many different people they have written (outdeg)
* and from how many they have heard (indeg). Also: whom ${S} has written to,
* and who has written to ${S}.
preserve
contract sender receiver
quietly levelsof receiver if sender == "${S}", local(wrote) clean
quietly levelsof sender if receiver == "${S}", local(heard) clean
contract sender, freq(wrote_to)
rename sender label
tempfile out
quietly save \`out'
restore, preserve
contract sender receiver
contract receiver, freq(heard_from)
rename receiver label
tempfile in
quietly save \`in'
restore

* --- 3. Declare the events: a network that grows message by message ---------
nwset sender receiver, directed eventtime(t) name(office)

* One row per person, in the actor order of the network; attach the counts
nwload office, xvars
generate long row = _n
rename _nwnode label
merge 1:1 label using \`people', assert(match) nogenerate
merge 1:1 label using \`out', nogenerate
merge 1:1 label using \`in', nogenerate
replace wrote_to = 0 if missing(wrote_to)
replace heard_from = 0 if missing(heard_from)
sort row

* --- 4. The next message by hand, with the example values of the browser -----
* (the estimates of nwdynam Tutorial 1, rounded)
* Decision 1, who writes: every person is a candidate
generate double rate_score = ${r.outdeg.toFixed(2)} * wrote_to + ${r.indeg.toFixed(2)} * heard_from
egen double rate_sum = total(exp(rate_score))
generate double p_rate = exp(rate_score) / rate_sum
format p_rate %5.3f
list label team wrote_to heard_from p_rate, noobs sep(0)

* Decision 2, if ${S} writes, whom to: everyone else is a candidate
generate byte inertia = strpos(" \`wrote' ", " " + label + " ") > 0
generate byte recip = strpos(" \`heard' ", " " + label + " ") > 0
generate double choice_score = ${c.inertia} * inertia + ${c.recip} * recip + ${c.indeg} * heard_from if label != "${S}"
egen double choice_sum = total(exp(choice_score))
generate double p_choice = exp(choice_score) / choice_sum
format p_choice %5.3f
list label inertia recip heard_from p_choice if label != "${S}", noobs sep(0)

* --- 5. The two sub-models, estimated from all ${EVENTS.length} messages ---------------
* The choice sub-model (default effects: inertia recip indeg)
nwdynam office
estimates store choice
* The rate sub-model (default effects: indeg outdeg)
nwdynam office, submodel(rate)
estimates store rate

* --- 6. Classroom follow-up ------------------------------------------------
* Predict first: do colleagues prefer to write within their own team?
* Write down the sign you expect, then run
*     nwdynam office, inertia recip indeg same(team)
`;

export const files = {
  'dynam_messages.csv': messages,
  'dynam_people.csv': people,
  'dynam-choices.do': doFile,
};
