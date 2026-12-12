---
title: "Install"
parent: "nwdynam (DyNAM)"
nav_order: 2
permalink: /nwdynam/install/
description: "Install nwdynam for Stata: the core nwcommands first, then the nwdynam package; specific releases, updating, and the native plugin."
---

# Installing nwdynam

`nwdynam` is a separate package (GPL-3) that needs the core `nwcommands`. Install the core first, then `nwdynam`.

## 1. The core

```stata
. net install nwcommands, from(https://nwcommands.org/net/) replace
. nwinstall, everything
```

`nwinstall, everything` installs the core and all seven model packages in one step; `nwinstall, all` installs the core only.

See [Installation & Setup](../../tutorials/01-installation-setup/) for details, including computers without
internet access or administrator rights.

## 2. nwdynam

```stata
. nwinstall, models
```

If you used `nwinstall, everything` above, the model packages are already installed; after `nwinstall, all` (core only) add them with `nwinstall, models`. Repeating either command updates them. To install nwdynam only, or a specific tagged version, use its own address:

```stata
. net install nwdynam, from(https://raw.githubusercontent.com/thomas-u-grund/nwdynam/main/)
```

(`nwinstall, modelpkg(nwdynam)` does the same from the core.)

### A specific release

Every release is tagged on GitHub and each tag has its own address. For version 1.13.2:

```stata
. net install nwdynam, from(https://raw.githubusercontent.com/thomas-u-grund/nwdynam/v1.14.1/) replace
```

Use a tagged release when you want an analysis to be reproducible: you can then say exactly which
version produced the results.

## 3. Check the installation

```stata
. nwdynam version
nwdynam version 1.14.1, 12dec2026
  core package nwcommands : installed (development copy, no distribution date)
  native plugin           : .../d/dynam_sim_macos.plugin (ships with the package, no separate version number)
  compared with           : R goldfish 1.6.12
  license                 : GNU GPL-3
```

The output shows the release of `nwdynam`, the core, the native plugin and the version of goldfish that the
results were compared with. (The line about the core says "development copy" here because the examples on
this website were run from a source checkout; a normal installation shows the distribution date of the core.)
The release is stored in `r(version)`, and after a fit in `e(version)`; quote it when you report an analysis.
`nwversion` lists the core and all installed model packages. `help nwdynam` opens the complete documentation.

## Without internet access

On a computer without internet access, install from zip files. Download the [nwdynam zip](https://github.com/thomas-u-grund/nwdynam/archive/refs/heads/main.zip) and the [nwcommands zip](https://github.com/thomas-u-grund/nwcommands/archive/refs/heads/main.zip) elsewhere, unzip them, rename the unzipped `nwdynam-main` folder to `nwdynam`, and run `nwinstall, localcopy all` in the core folder followed by `nwinstall, modelpkg(nwdynam) modelsfrom("<folder that holds nwdynam>")`. The steps, with all five zip files, are on the [installation page of the core](../../nwcommands/install/#no-internet-access-or-administrator-rights).

## Updating

Repeat the `net install` line with `replace`. Updating the core never overwrites `nwdynam`, and updating
`nwdynam` never changes the core. `net describe nwdynam` shows the installed version and distribution date.

## The native plugin

The package ships a compiled plugin for macOS, Linux and Windows. It is installed together with the package and
found automatically; nothing needs to be configured. The plugin of version 1.10.0 (the same file as in 1.8.0) has been tested on macOS, Linux and Windows. Every fit (choice, rate, rate with
intercept and choice coordination, with all effects and options) evaluates the likelihood, its gradient and its
Hessian in the plugin, which the optimizer in Mata calls. There is no slower fallback: without a working plugin
`nwdynam` stops with return code 601 (plugin file missing) or 3495 (plugin older than the package or not loadable).
`nwdynam version` shows the path of the plugin in use, or "missing" if none is found.

### If the plugin does not work on your computer

If the plugin of your platform is missing, older than the `.ado` files (the Linux and Windows files are built by an
automatic process and can lag behind the macOS file for a while), or does not load on your system, compile it on your own computer:

```stata
. nwinstall, buildplugin(nwdynam)
```

The command fetches the C source of the package from its GitHub repository, compiles it with the compiler of your computer and
installs the plugin where `net install` puts it (an existing file is kept with the extension `.prev`). You need a C compiler, installed once:
on a Mac the command line tools of Xcode (`xcode-select --install` in the Terminal), on Linux `gcc` and `make`, on Windows Microsoft's free [Build Tools for Visual Studio](https://visualstudio.microsoft.com/visual-cpp-build-tools/) with the workload *Desktop development with C++*, which the command finds by itself; if the compiler is missing, the command says what to install. Restart Stata
afterwards. A plugin depends on the operating system and the processor, not on the version or the flavour of Stata (BE, SE, MP), so a plugin built
on your computer works in every Stata installed there. The build was tested on macOS; on Windows the search for the compiler and the message were tested. The source is free software (GPL-3); `net get nwdynam, from(https://raw.githubusercontent.com/thomas-u-grund/nwdynam/main)`
copies it into the current directory, and it is in the folder `native/` of the [repository](https://github.com/thomas-u-grund/nwdynam).

If you have an old copy of `nwdynam` in Stata's PLUS folder as well as a new one elsewhere on the ado-path, Stata
uses the first one it finds; `which nwdynam` and `nwdynam version` show which copy is in use.

## Rebuilding the Mata libraries on your own computer

The Mata libraries of the packages are built with Stata 17. A library built by an older Stata loads in every later Stata, but a library built by a *newer* Stata is
ignored by an older one (Stata says "compiled by Stata 18, is too new to be run by this version of Stata and so was ignored", and every Mata function is then "not found",
r(3499)). If that happens, build the libraries with your own Stata:

```stata
. nwinstall, buildmata(nwdynam)
```

The command fetches the Mata source from the GitHub repositories, compiles it with the Stata that is running and installs the libraries where Stata finds the current
ones, keeping an existing file as a `.prev` copy. `buildmata()` takes `nwcommands`, `nwsaom`, `nwergm`, `nwdynam`, `nwrem`, `nwalaam` or `all` (the core and every installed package).
Three things to know: the build **clears the data and the Mata objects in memory** (it stops with error 4 if data is loaded, so save first); the libraries of nwsaom and
nwergm are compiled against the core library, so rebuilding the core rebuilds the installed nwsaom and nwergm libraries as well; and a build takes a few minutes.
Update the packages first (`nwinstall, all` and `nwinstall, models`), because the source of the current release is used. Restart Stata afterwards. The shipped
libraries are the better choice when they load; a build with your own Stata is the fallback and the repair.

## Requirements

- Stata 17 or later; Stata/BE is enough. Tested on macOS with Stata 17, 18 and 19 and on Linux and Windows with Stata 19 (the Mata libraries are built with Stata 17, the oldest tested version; Stata 16 and older are untested). The examples on this site used Stata/BE 18.
- Linux: the plugin is built on Ubuntu 22.04 and needs glibc 2.14 or newer. If it cannot be loaded, the error message says why; compile it on your computer with `nwinstall, buildplugin(nwdynam)`.
- The core `nwcommands`, as above. No R and no other software (not even for the networkdata reader of the core, `nwwebuse karate`).

## Next

[Tutorial 1](../tutorial-1-first-dynam/) fits a first model.
