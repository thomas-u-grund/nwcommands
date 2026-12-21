---
title: "nwversion"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Version of nwcommands and of the installed model packages"
---

# `nwversion`

Version of nwcommands and of the installed model packages

## Syntax

```stata
nwversion
```

## Description

`nwversion` shows the version and release date of the `nwcommands` core package and, for each of the seven model packages `nwsaom`, `nwergm`, `nwdynam`, `nwrem`, `nwalaam`, `nwsbm` and `nwlsm`, whether it is installed and in which version. It also lists the companion package `nwknotly` (installed by `nwinstall, all`). The model packages are installed separately (`nwinstall, models`, see [help nwinstall](nwinstall)); each has its own `version` subcommand, for example `nwsaom version`.

Versions follow semantic versioning (MAJOR.MINOR.PATCH). The current release is installed from `net install nwcommands, from(https://nwcommands.org/net/) replace`; an older one can be installed by its tag, for example `net install nwcommands, from("https://raw.githubusercontent.com/thomas-u-grund/nwcommands/v3.0.0/") replace`.

## Stored results

`nwversion` stores `r(version)` (for example `3.0.0`) and `r(date)` (for example `24oct2026`) in `r()`.

## Author

Thomas U. Grund, RWTH Aachen University

---

*nwcommands version 3.61.2, 21 December 2026* ([check your installed version](nwversion))
