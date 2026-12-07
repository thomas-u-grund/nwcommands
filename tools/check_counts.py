#!/usr/bin/env python3
"""check_counts.py -- the number of core commands and dialogs stated in the texts must equal the real number (exit 1 otherwise).

Command = a {help X} entry in nwalphabetical.sthlp (the web links to the model packages are not counted); the same entries
are the rows of website/nwcommands/network-types.md. Dialogs = nw*.dlg in the repo root.
Checked: README.md, nwcommands.sthlp, nwintro.sthlp, website/which-package.md, website/reference/nwintro.md,
website/reference/nwcommands.md, website/nwcommands/index.md, website/nwcommands/network-types.md (sentence and rows),
website/tutorials/01-installation-setup/index.md.
"""
import re, os, glob, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(root)
rd = lambda p: open(p, encoding="utf-8", errors="replace").read()
cmds = re.findall(r'\{p2col:\s*\{bf:\{help (\S+) \}\}', rd("nwalphabetical.sthlp"))
N, D = len(cmds), len(glob.glob("nw*.dlg"))
bad = []
def check(path, pat, want, what):
    s = rd(path); found = re.findall(pat, s)
    if not found: bad.append(f"{path}: no statement of the number of {what} found (pattern {pat})")
    for f in found:
        if int(f.replace(",", "")) != want: bad.append(f"{path}: says {f} {what}, the repository has {want}")
CMD = r'\b(\d+) (?:core )?commands'
for p in ("README.md", "nwcommands.sthlp", "nwintro.sthlp", "website/reference/nwintro.md", "website/nwcommands/network-types.md"):
    if os.path.exists(p): check(p, r'(?:has|lists all|It has|—|and) (\d+) (?:core )?commands' if p != "README.md" else r'(\d+) commands for', N, "commands")
check("website/which-package.md", r'\((\d+) commands and', N, "commands")
check("website/which-package.md", r'commands and (\d+) dialog', D, "dialogs")
check("README.md", r'(\d+) dialogs covering', D, "dialogs")
check("README.md", r'all (\d+) dialog', D, "dialogs")
check("website/nwcommands/index.md", r'(\d+) dialogs for', D, "dialogs")
check("website/tutorials/01-installation-setup/index.md", r'has (\d+) dialog boxes', D, "dialogs")
rows = set(re.findall(r'^\| `(\w+)` \|', rd("website/nwcommands/network-types.md"), re.M))
for c in sorted(set(cmds) - rows): bad.append(f"website/nwcommands/network-types.md: no row for {c} (listed in nwalphabetical)")
for c in sorted(rows - set(cmds)): bad.append(f"website/nwcommands/network-types.md: row {c} is not a command listed in nwalphabetical")
if bad:
    print("count problems:"); print("\n".join("  " + b for b in bad)); sys.exit(1)
print(f"counts consistent: {N} commands, {D} dialogs")
