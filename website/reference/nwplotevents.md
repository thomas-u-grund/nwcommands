---
title: "nwplotevents"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Plot the sequence of relational events"
---

# `nwplotevents`

Plot the sequence of relational events

## Syntax

```stata
nwplotevents
[netname]
[, options twoway_options]
```

| *options* | Description |
|:---|:---|
| `arc` | arc diagram instead of the timeline |
| `order(string)` | order of the actors: `activity` (default), `first`, `name` or `id` |
| `from(#)` | draw the events at this time or later |
| `to(#)` | draw the events at this time or earlier |
| `top(#)` | draw only the *#* most active actors and the events among them |
| `type` | colour by the value of the event |
| `eventorder` | timeline: x axis is the number of the event instead of its time |
| `lines` | timeline: connect sender and receiver by a line (default up to 1,500 events) |
| `dotsonly` | timeline: no connecting lines, only the markers |
| `noarrows` | timeline of a directed network: no arrow heads |
| `maxlabels(#)` | at most *#* actor names on the axis; 0 for none; default 40 |
| `name(string)` | name of the graph in memory; default `nwplotevents`; an existing graph is replaced |
| `saving(filename)` | save the graph to a `.gph` file; an existing file is replaced |
| `export(filename[, options])` | write the graph with `graph export`; the file extension (`.svg`, `.pdf`, `.png`, ...) sets the format |

*netname* is an event network, declared with the option `eventtime()` of [nwset](nwset); the current network if omitted.

## Description

`nwplotevents` draws the event log of an event network, so that it can be looked at before and after a model (`nwrem`, `nwdynam`) is fitted. It reads the events straight from the network, so an event network made as in the examples of those packages needs no preparation. It works for directed and undirected events and for events at the same time. A network that is not an event network is refused (error 198).

**Timeline** (default). The actors are the rows (ordered by `order()`, the first at the top) and time is the x axis. Each event is a vertical line from the row of the sender to the row of the receiver at the time of the event: a filled dot marks the sender, a hollow ring the receiver, and for a directed network up to 300 events also an arrowhead points at the receiver. Lines and dots are transparent, so that bursts of events and quiet periods show as dark and light places, and repeated events between the same two actors darken. The picture stays readable from about 100 events (every event can be told apart) to about 5,000 events (the pattern of activity per actor and time shows); above 1,500 events the connecting lines are left out unless `lines` is given, as they form a block of colour. For an undirected event both ends are filled dots. Several events at the same time lie on one vertical; `eventorder` spreads them by plotting the number of the event (events sorted by time, ties in the order of the network) instead of the time. An event of an actor with itself is a dot on the row.

**Arc diagram** (`arc`). The actors stand on a horizontal line and each event is an arc between sender and receiver. For a directed network an event from an actor on the left to one on the right is drawn above the line and one in the other direction below it; undirected events are drawn above. The colour runs from early (violet) to late (orange), so that bursts and repetition show; arcs are transparent, and a pair with many events shows as a dense arc. With `type` the colour tells the value of the event instead of the time. Events of an actor with itself have no arc and are counted in `r(N_loops)`. An arc diagram of more than about 1,000 events or 60 actors is hard to read: use `top()` or `from()` and `to()`.

**Order of the actors.** `activity`: the number of events sent and received, the most active first. `first`: the time of the first event, the earliest first. `name`: alphabetical. `id`: the order of the nodes in the network. Actors without an event in the drawn part are not drawn. With 40 actors or fewer all names are on the axis; with more, every second, third, ... name.

**Window and most active actors.** `from()` and `to()` keep the events in the time window. `top(#)` then keeps the *#* actors with the most events in the window and draws only the events between two of them; the others are counted in `r(N_window)` less `r(N)`.

**Types of events.** The value of an event (the third variable of `nwset` *sender receiver value*`, eventtime()`; 1 when there is none) can serve as the type of the event: `type` gives each value its own colour and a legend. It works for up to 12 different values (error 198 for more). When all events have the value 1 the picture has one colour and a legend with the single value.

All options of `twoway_options` can be added (for example `xlabel(, format(%tdMon_DD))` or `title()`); they come after the options of the command and win over its defaults.

## Examples

The e-mails of the first four days of the manufacturing company ([nwwebuse](nwwebuse)), as an event network:

```stata
. nwwebuse manufacturing, nwclear
. keep if t < 5
. nwset sender receiver, directed eventtime(t) name(mail)
```
Timeline of all events, then of the 25 most active employees, with arrowheads; the nights are the gaps:

```stata
. nwplotevents mail
. nwplotevents mail, top(25)
```
Arc diagram of the 25 most active employees on the last day, written to a file:

```stata
. nwplotevents mail, arc top(25) from(4) export(mail_arcs.svg)
```
Events as a sequence, the actors in order of their first event:

```stata
. nwplotevents mail, top(25) eventorder order(first)
```
Events with a value, coloured by it:

```stata
. clear
. set seed 17
. set obs 300
. generate s = ceil(12*runiform())
. generate r = ceil(12*runiform())
. replace r = mod(s, 12) + 1 if r == s
. generate t = ceil(50*runiform())
. generate v = 1 + (runiform() < .3)
. nwset s r v, undirected eventtime(t) name(ev)
. nwplotevents ev, type
```

## Network types

Only event networks (see [nwnetworktypes](nwnetworktypes)). **Directed:** arrowheads and rings mark the receiver; in the arc diagram the direction is above or below the line. **Undirected:** no direction is shown. **Two-mode** event networks are drawn like one-mode ones (the actors of both modes are the rows). Snapshot and interval networks (`time()`, `interval()`) are refused; [nwattime](nwattime) cuts a static view of them.

## Limits

The arc diagram holds 22 points for each event, so 5,000 events make 110,000 points (a few seconds). The timeline draws up to 12 colours.

## Stored results

`nwplotevents` stores in `r()`:

- **Scalars**
- **`r(N)`** --- events drawn
- **`r(N_total)`** --- events of the network
- **`r(N_window)`** --- events in the window (`from()`, `to()`)
- **`r(N_actors)`** --- actors drawn
- **`r(N_nodes)`** --- nodes of the network
- **`r(N_tied)`** --- drawn events that share their time with another drawn event
- **`r(N_loops)`** --- arc diagram: events of an actor with itself, not drawn
- **`r(tmin)`, `r(tmax)`** --- first and last time drawn
- **`r(directed)`** --- 1 for a directed network

- **Macros**
- **`r(layout)`** --- `timeline` or `arc`
- **`r(order)`** --- order of the actors
- **`r(netname)`** --- name of the network
- **`r(graph)`** --- name of the graph in memory
- **`r(actors)`** --- names of the actors drawn, in the order of the picture
- **`r(types)`** --- with `type`: the values of the events

## Also see

- [nwset](nwset), [nwattime](nwattime), [nwplot](nwplot), [nwmovie](nwmovie), [nwrem](nwrem), [nwdynam](nwdynam)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
