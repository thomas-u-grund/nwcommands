---
title: "nwupdate"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "What has been released since your installed version"
---

# `nwupdate`

What has been released since your installed version

## Syntax

```stata
nwupdate
[,
package(namelist)
all
install
from(string)]
```

| | |
|---|---|
| `package(namelist)` | only these packages: `nwcommands` (or `core`), `nwsaom`, `nwergm`, `nwdynam`, `nwrem`, `nwalaam`, `nwsbm`, `nwlsm`; default: the core and every model package that is installed |
| `all` | list every release of the selected packages, not only those newer than the installed version |
| `install` | install the packages that are behind (runs `nwinstall`, see below) |
| `from(string)` | read the list of releases from this file or address instead of https://nwcommands.org/releases.txt |

## Description

`nwupdate` compares the versions that you have installed with the latest releases and prints, for every package that is behind, one short line for each release that came after your version: the version, the date and a one-sentence summary. The full release notes are on [https://nwcommands.org/releases/](https://nwcommands.org/releases/) and on the GitHub page of each package.

The list of releases is a small text file that `nwupdate` downloads from nwcommands.org. Nothing about you or your computer is sent. If the file cannot be read (no internet connection, for example), `nwupdate` says so, stops, and changes nothing. Model packages that are not installed are only mentioned, with the command to install them; name them in `package()` to see their latest version.

Without `install`, `nwupdate` only prints the command that would update what is behind. With `install` it runs `nwinstall, all` when the core is behind and `nwinstall, modelpkg(`*list*`)` for the model packages that are behind (see [nwinstall](nwinstall)). The installer takes the current release from GitHub; the release notes shown may therefore be one release behind a release that was made minutes ago. Restart Stata, or type `discard`, after an update.

## Examples

```stata
. nwupdate
. nwupdate, package(nwsaom nwergm)
. nwupdate, package(core) all
. nwupdate, install
```

## Stored results

`nwupdate` stores the following in `r()`:

- **Scalars**
- **`r(nreleases)`** --- number of releases in the list
- **`r(nbehind)`** --- number of selected packages that are behind

- **Macros**
- **`r(behind)`** --- names of the packages that are behind
- **`r(installcmd)`** --- the `nwinstall` command(s) that update them
- **`r(latest_nwcommands)`** --- latest version of the core

## Also see

[nwversion](nwversion) (installed versions), [nwinstall](nwinstall) (installing and updating)

## Author

Thomas U. Grund, RWTH Aachen University

---

*nwcommands version 3.61.2, 21 December 2026* ([check your installed version](nwversion))
