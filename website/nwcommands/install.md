---
title: "Installation"
parent: "Packages and reference"
nav_order: 1
description: "Installing the nwcommands core and, optionally, the model packages."
permalink: /nwcommands/install/
---

# Install
{: .no_toc }

Requirements: Stata 17 or later. The packages are tested on macOS with Stata 17, 18 and 19 and on Windows with Stata 19; StataBE is enough. The Mata
libraries are built with Stata 17, and older versions are untested. No other software is needed: nwcommands runs without R, also the reader for the networkdata collection (R package by David Schoch; `nwwebuse`, `nwnetworkdata`), which reads the data it downloads with Stata alone (an option can use R with the package igraph instead).

## Everything: the core, the seven model packages and nwknotly

```stata
. net install nwcommands, from(https://nwcommands.org/net/) replace
. nwinstall, everything
```

The first line installs `nwinstall` and the landing help topics. `nwinstall, everything` then downloads the
core (every command, all help files and every dialog box), the seven model packages and the companion package [nwknotly](https://thomas-u-grund.github.io/knotly/), checks first that every
package can be reached, sets up the "Network Analysis" menu in Stata's User menu (one line in your `profile.do`, written only once, however often you run the command), and prints the version of each package at the end. Add `nogui` (`nwinstall, everything nogui`) to leave the menu out.

## The core and nwknotly

```stata
. nwinstall, all
```

installs the core and the companion package [nwknotly](https://thomas-u-grund.github.io/knotly/), and ends with a hint on how to add the model packages. If nwknotly cannot be downloaded, the core is installed all the same.

## Check the version

```stata
. nwversion
```

shows the core version and which model packages are installed.

## Optional: ffmpeg for movie export on Linux

`nwmovie` writes `.gif` files on every system without extra software. On Windows and macOS it also writes `.mp4` and `.webm` without anything to install. On Linux the viewer's web engine cannot encode video, so `nwmovie` draws a GIF and `ffmpeg` converts it to `.mp4` or `.webm`; install `ffmpeg` once:

```
sudo apt install ffmpeg      # Debian, Ubuntu
sudo dnf install ffmpeg      # Fedora, with the RPM Fusion repository enabled
```

The colours of the video are those of a 256-colour GIF, which is fine for network pictures. Without `ffmpeg`, `nwmovie` says so and stops before it starts; `export(movie.gif)` still works.

## How large a network can be

The core builds and describes networks of 100,000 nodes, but not every command scales that far. See
[how large a network can be](../size-limits/) before you start on a big network.

## Model packages

The statistical models are separate packages that need the core: [nwsaom](../../nwsaom/install/),
[nwergm](../../nwergm/install/), [nwdynam](../../nwdynam/install/), [nwrem](../../nwrem/install/), [nwalaam](../../nwalaam/install/), [nwlsm](../../nwlsm/install/) and [nwsbm](../../nwsbm/install/). If you installed the core with `nwinstall, all`, add all seven with

```stata
. nwinstall, models
```

or pick one on its own page. `nwinstall, everything` does both steps at once.

## Compiling the plugins on your own computer

The core and all seven model packages (`nwsaom`, `nwergm`, `nwdynam`, `nwrem`, `nwalaam`, `nwsbm` and `nwlsm`) ship compiled plugins for macOS, Linux and Windows. The current releases of the model packages have been tested on macOS (Stata 17, 18 and 19), on Linux (Ubuntu 22.04, StataNow 19.5 MP) and on Windows 11 (StataNow 19.5 MP); the [news](../../news/) entries give the details for each release.
If the plugin of your platform is
missing, is older than the `.ado` files or does not work on your system, compile it there:

```stata
. nwinstall, buildplugin(all)
```

`buildplugin()` takes `nwcommands`, `nwsaom`, `nwergm`, `nwdynam`, `nwrem`, `nwalaam`, `nwsbm`, `nwlsm` or `all`. The command fetches the C source from the GitHub repositories, compiles it with
the compiler of your computer (a C compiler is needed, installed once: on a Mac the command line tools of Xcode, `xcode-select --install`; on
Linux `gcc` and `make`; on Windows Microsoft's free [Build Tools for Visual Studio](https://visualstudio.microsoft.com/visual-cpp-build-tools/) with the workload *Desktop development with C++*, which the command finds by itself; if the compiler is missing, the command says what to install) and installs the plugins where `net install` puts them. Restart Stata afterwards. A plugin depends on the operating system and the
processor, not on the version or the flavour of Stata, so one built on your computer works in every Stata installed there. The build was tested on macOS; on Windows the search for the compiler and the message were tested.
The source of each package is also available with `net get`, for example `net get nwcommands, from(https://nwcommands.org/net/)`, together with a short build note.

## Rebuilding the Mata libraries on your own computer

The Mata libraries of the packages are built with Stata 17. A library built by an older Stata loads in every later Stata, but a library built by a *newer* Stata is
ignored by an older one (Stata says "compiled by Stata 18, is too new to be run by this version of Stata and so was ignored", and every Mata function is then "not found",
r(3499)). If that happens, build the libraries with your own Stata:

```stata
. nwinstall, buildmata(all)
```

The command fetches the Mata source from the GitHub repositories, compiles it with the Stata that is running and installs the libraries where Stata finds the current
ones, keeping an existing file as a `.prev` copy. `buildmata()` takes `nwcommands`, `nwsaom`, `nwergm`, `nwdynam`, `nwrem`, `nwalaam`, `nwsbm`, `nwlsm` or `all` (the core and every installed package).
Three things to know: the build **clears the data and the Mata objects in memory** (it stops with error 4 if data is loaded, so save first); the libraries of nwsaom and
nwergm are compiled against the core library, so rebuilding the core rebuilds the installed nwsaom and nwergm libraries as well; and a build takes a few minutes.
Update the packages first (`nwinstall, all` and `nwinstall, models`), because the source of the current release is used. Restart Stata afterwards. The shipped
libraries are the better choice when they load; a build with your own Stata is the fallback and the repair.

## No internet access or administrator rights?

Download the packages as zip files on a computer that has internet access, carry them over (USB drive, shared drive, email), and install from the unzipped folders. This needs no internet connection and no administrator rights on the target computer; the files go into your personal ado folder.

| Package | Zip file (current release) |
|---|---|
| nwcommands (core, always needed) | [nwcommands.zip](https://github.com/thomas-u-grund/nwcommands/archive/refs/heads/main.zip) |
| nwsaom | [nwsaom.zip](https://github.com/thomas-u-grund/nwsaom/archive/refs/heads/main.zip) |
| nwergm | [nwergm.zip](https://github.com/thomas-u-grund/nwergm/archive/refs/heads/main.zip) |
| nwdynam | [nwdynam.zip](https://github.com/thomas-u-grund/nwdynam/archive/refs/heads/main.zip) |
| nwrem | [nwrem.zip](https://github.com/thomas-u-grund/nwrem/archive/refs/heads/main.zip) |
| nwalaam | [nwalaam.zip](https://github.com/thomas-u-grund/nwalaam/archive/refs/heads/main.zip) |
| nwsbm | [nwsbm.zip](https://github.com/thomas-u-grund/nwsbm/archive/refs/heads/main.zip) |
| nwlsm | [nwlsm.zip](https://github.com/thomas-u-grund/nwlsm/archive/refs/heads/main.zip) |

A particular release has its own zip, for example `https://github.com/thomas-u-grund/nwsaom/archive/refs/tags/v1.5.9.zip`. Take the model packages you need; each needs the core. The core zip is about 10 MB.

1. Unzip the core zip. GitHub names the folder `nwcommands-main`.
2. Make a new folder for the model packages, unzip the model zips into it and rename each unzipped folder to the plain package name: `nwsaom-main` becomes `nwsaom`, `nwergm-main` becomes `nwergm`, and so on. The installer looks for these names.
3. In Stata, go to the core folder, copy the core into your personal ado folder, then install the models from their folder:

```stata
. cd "C:\path\to\nwcommands-main"
. nwinstall, localcopy all
. nwinstall, models modelsfrom("C:\path\to\models")
```

Use `nwinstall, modelpkg(nwsaom nwergm)` in place of `models` to install only some packages. Add `nwinstall, gui` for the *Network Analysis* menu. The compiled plugins for Windows, macOS and Linux are in the zips, so nothing has to be built; if one does not work on your computer, see [Compiling the plugins on your own computer](#compiling-the-plugins-on-your-own-computer): `nwinstall, buildplugin()` can compile it from the same source if a C compiler is installed. `help nwinstall` has the full list of options, including `dest()` for another target folder.

## Privacy: the anonymous install count

`nwinstall` sends one anonymous count when a download install has finished: the version, the kind of install, whether it is a first installation or an update, your operating system and your Stata version. No IP address is stored, and there is no name, no identifier and no log; reinstalling counts again. It is never sent for `localcopy`, `remove` or an install from your own folder. Turn it off for one run with `nwinstall, all noping`, or for good with `global NW_NOPING 1` in your `profile.do` (or the environment variable `DO_NOT_TRACK=1`). Details: `help nwinstall` and the [reference page](/reference/nwinstall/).

## Updating and releases

To update, repeat the `net install ... replace` line. The short address `https://nwcommands.org/net/` always serves the current release; if it is not reachable, `https://raw.githubusercontent.com/thomas-u-grund/nwcommands/main/` serves the same files. Updating the core never overwrites a model package.
To install a particular release of the core, put its tag in both lines:

```stata
. net install nwcommands, from(https://raw.githubusercontent.com/thomas-u-grund/nwcommands/v3.56.0/) replace
. nwinstall, all from(https://raw.githubusercontent.com/thomas-u-grund/nwcommands/v3.56.0)
```

The first line installs only the start package (`nwinstall` and the landing help topics); the second installs the commands, help files and dialogs of that release. Without `from()` the second line installs the current release, whatever tag the first line named. A model package at a given release needs only its own line, `net install nwergm, from(.../nwergm/v1.16.0/) replace`.
The [Installation & Setup tutorial](../../tutorials/01-installation-setup/) covers choosing a release.
