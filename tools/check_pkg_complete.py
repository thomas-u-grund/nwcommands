#!/usr/bin/env python3
"""check_pkg_complete.py -- every command file of the core must be installable, and every file a .pkg lists must exist (exit 1 otherwise).

Tracked files in the repo root (*.ado, *.dlg, *.sthlp, _*.do) need an 'f' line in one of the nwcommands*.pkg files; a command that is in the
repo but in no .pkg is never installed by net install / nwinstall (nwplotevents, nw2level, nwtseries were missed this way at 3.50-3.52.0).
Fix: add new helper files to _pkg_ado.txt / _pkg_hlp.txt / _pkg_boot.txt if needed and regenerate with _nwdeploy (GOTCHA.md); never by hand.
"""
import glob, os, re, subprocess, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(root)
# development helpers that are deliberately not shipped
NOT_SHIPPED = {"nw_helpwriter.ado", "nw_resetrc.ado", "schemeinfo.ado"}
tracked = subprocess.run(["git", "ls-files"], capture_output=True, text=True, check=True).stdout.split("\n")
files = {f for f in tracked if "/" not in f and re.fullmatch(r"(.+\.(ado|dlg|sthlp)|_.+\.do)", f)}  # a root _*.do must be renamed .ado: net install does not install .do files
listed = set()
for p in glob.glob("nwcommands*.pkg"):
    listed |= set(re.findall(r"^f (\S+)\s*$", open(p, encoding="utf-8", errors="replace").read(), re.M))
bad = [f"{f}: in the repo but in no nwcommands*.pkg (not installable)" for f in sorted(files - listed - NOT_SHIPPED)]
bad += [f"{f}: listed in a .pkg but missing from the repo" for f in sorted(x for x in listed if not os.path.exists(x))]
bad += [f"{f}: a .do file in a .pkg is not installed by net install (name Mata/helper files .ado)" for f in sorted(x for x in listed if x.endswith(".do"))]
bad += [f"{f}: marked as not shipped but is listed in a .pkg" for f in sorted(NOT_SHIPPED & listed)]
if bad:
    print("package problems:"); print("\n".join("  " + b for b in bad)); sys.exit(1)
print(f"packages complete: {len(files) - len(NOT_SHIPPED & files)} command files, all listed in the .pkg files")
