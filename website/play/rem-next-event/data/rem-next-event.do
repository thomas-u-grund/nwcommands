* Who writes next? Relational events
* A "Try it first" exercise for nwcommands (https://nwcommands.org/play/rem-next-event/)
* Goes with nwrem Tutorial 1: A first relational event model
*     (https://nwcommands.org/nwrem/tutorial-1-first-rem/)
*
* Needs nwcommands and the package nwrem. To install:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall, everything
* Put rem-next-event_messages.csv and this file in one folder,
* make it the working directory (cd) and run:  do rem-next-event.do

version 15
clear
nwclear

* --- 1. The messages: one row each, in the order they were sent ---------
* Messages 1-18 are the ones in the exercise. Messages 19-400 were drawn at random
* from the chances in the exercise (weights: repeat 2, reply 3).
import delimited using rem-next-event_messages.csv, clear varnames(1) stringcols(2 3)
list in 1/18, noobs sep(0)
tempfile messages
quietly save `messages'

* --- 2. Declare them as events: sender, receiver and the time (here the order) ---
nwset sender receiver, directed eventtime(t) name(chat)

* --- 3. A relational event model with the two effects of the exercise ---
* frpsndsnd ("repeat"): share of the sender's earlier messages that went to this receiver
* frrecsnd  ("reply"):  share of the sender's received messages that came from this receiver
* condition(18): the first 18 messages only build the history (they were written by hand)
nwrem chat, frpsndsnd frrecsnd condition(18)
display "messages: " e(N) " (" e(N_cond) " only build the history), people: " e(nodes)

* --- 4. Back to the exercise: after message 18, Ben -> Ana against Ana -> Ben ---
* Ben -> Ana: Ben has sent nothing yet (repeat = 1/7 for everyone); all 4 messages
*             Ben received came from Ana (reply = 1)
* Ana -> Ben: all 4 messages Ana sent went to Ben (repeat = 1); Ana received
*             nothing from Ben (reply = 0)
display "Ben -> Ana is " %5.2f exp(_b[frpsndsnd]/7 + _b[frrecsnd]) / exp(_b[frpsndsnd]) " times as likely as Ana -> Ben"
use `messages', clear

* --- 5. Classroom follow-up ------------------------------------------------
* Predict first: fit only one effect at a time,
*     nwrem chat, frpsndsnd condition(18)
*     nwrem chat, frrecsnd condition(18)
* Will each weight be larger or smaller than in the model with both? Why?
* Then try nwrem's activity effects (as in Tutorial 1):
*     nwrem chat, nodsnd nidrec frpsndsnd frrecsnd condition(18)
