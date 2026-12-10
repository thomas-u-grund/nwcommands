#!/usr/bin/env python3
"""check_buildplugin_lists.py -- the source-file lists of `nwinstall, buildplugin()` must match the native/ folders (exit 1 otherwise).

nwinstall_buildplugin.ado fetches the files named in `files_<pkg>` one by one; a C file that #includes a file missing from the list cannot
be compiled on the user's computer (nwsbm missed sbm_multidep2.inc and sbm_multip.inc at 3.53.0). This script follows the `#include "..."`
lines of the plugin's main C file (all of them, transitively), and fails when an included file is not in the list or a listed file
does not exist. The core is read from the working tree; the model packages from `git show <ref>:native/...` of their clones
(default ref origin/main, default clones next to this checkout, folder = package name), so a stale working tree cannot mislead it.
Usage: python3 tools/check_buildplugin_lists.py [--models-parent DIR] [--ref REF]
"""
import argparse, os, re, subprocess, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ap = argparse.ArgumentParser()
ap.add_argument("--models-parent", default=os.path.dirname(root))
ap.add_argument("--ref", default="origin/main")
a = ap.parse_args()
src = open(os.path.join(root, "nwinstall_buildplugin.ado"), encoding="utf-8").read()
plug = dict(re.findall(r'local plug_(\w+)\s+"(\w+)"', src))
lists = {k: v.split() for k, v in re.findall(r'local files_(\w+)\s+"([^"]*)"', src)}
bad, skipped = [], []
for pkg, main in plug.items():
    if pkg not in lists:
        bad.append(f"{pkg}: no files_{pkg} list"); continue
    if pkg == "nwcommands":
        d = os.path.join(root, "native")
        read = lambda f: open(os.path.join(d, f), encoding="utf-8", errors="replace").read() if os.path.exists(os.path.join(d, f)) else None
    else:
        clone = os.path.join(a.models_parent, pkg)
        if not os.path.isdir(os.path.join(clone, ".git")) and not os.path.isfile(os.path.join(clone, ".git")):
            skipped.append(pkg); continue
        def read(f, clone=clone):
            r = subprocess.run(["git", "-C", clone, "show", f"{a.ref}:native/{f}"], capture_output=True, text=True, errors="replace")
            return r.stdout if r.returncode == 0 else None
    listed = lists[pkg]
    for f in listed:
        if read(f) is None: bad.append(f"{pkg}: {f} is in files_{pkg} but not in native/ ({'working tree' if pkg == 'nwcommands' else a.ref})")
    seen, todo = set(), [main + ".c"]
    while todo:
        f = todo.pop()
        if f in seen: continue
        seen.add(f)
        t = read(f)
        if t is None: continue
        todo += re.findall(r'^\s*#\s*include\s+"([^"]+)"', t, re.M)
    for f in sorted(seen):
        if f == "stplugin.h": continue
        if f not in listed: bad.append(f"{pkg}: {f} is included by the plugin source but missing from files_{pkg}")
if bad:
    print("buildplugin list problems:"); print("\n".join("  " + b for b in bad)); sys.exit(1)
print("buildplugin lists match the native sources of: " + ", ".join(p for p in plug if p not in skipped) + (f" (skipped, no clone: {', '.join(skipped)})" if skipped else ""))
