---
title: "nwknotly (collect networks live)"
nav_order: 12
permalink: /nwknotly/
description: "nwknotly: collect a network live in class or in a survey. People answer on their phones, the network grows on your screen and arrives in Stata. Installation, tutorial and the knotly website."
parent: "Packages and reference"
---

<h1 class="pkg-logo"><img src="{{ '/assets/images/packages/nwknotly.png' | relative_url }}" alt="nwknotly" width="249" height="75"></h1>

Collect a network live in the room, or in a survey: people answer on their phones and the network arrives in Stata.
{: .fs-6 .fw-300 }

[Install](#install){: .btn .btn-primary .fs-5 .mb-4 .mb-md-0 .mr-2 }
[Tutorial 25](../tutorials/25-collecting-networks/){: .btn .fs-5 .mb-4 .mb-md-0 .mr-2 }
[knotly website](https://thomas-u-grund.github.io/knotly/){: .btn .fs-5 .mb-4 .mb-md-0 .mr-2 }
[nwknotly on GitHub](https://github.com/thomas-u-grund/knotly){: .btn .fs-5 .mb-4 .mb-md-0 }

## What nwknotly is

`nwknotly` is the Stata part of **knotly**. You start a session, show a QR code, and the people in the room scan it and
answer one or more network questions on their phones ("who do you talk to most?"). The network grows on your screen while
they answer. When you are done, it is in Stata, ready for every nwcommands command. No app and no account is needed.
The same tool also works as a survey form, and there is a version for R and a web version without any software; they are
described on the [knotly website](https://thomas-u-grund.github.io/knotly/).

`nwknotly shared` runs a session for a class or a team, `nwknotly ego` collects personal networks, and `db nwknotly` opens a
dialog. The help file (`help nwknotly`) lists all options. The worked example is
[Tutorial 25: Collecting Networks in the Room](../tutorials/25-collecting-networks/).

## Install

`nwknotly` needs the nwcommands core. It is installed with `nwinstall, all` and with `nwinstall, everything`
(see [Installation](../nwcommands/install/)). To install it alone:

```stata
. net install nwknotly, from("https://raw.githubusercontent.com/thomas-u-grund/knotly/main/stata/") replace
```

`nwversion` shows the installed version. Participants' names are kept in the session only; the privacy notes are in `help
nwknotly` and on the knotly website.

## Key facts

| | |
|---|---|
| Needs | the nwcommands core, Stata 17 or later |
| Repository | [thomas-u-grund/knotly](https://github.com/thomas-u-grund/knotly) (the Stata files are in the folder `stata/`) |
| Also available as | R package and web version, see the [knotly website](https://thomas-u-grund.github.io/knotly/) |
| License | GNU General Public License, version 3 |
