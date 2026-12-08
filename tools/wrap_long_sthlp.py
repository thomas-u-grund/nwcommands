#!/usr/bin/env python3
"""wrap_long_sthlp.py [--limit N] files... -- break help source lines longer than N (default 200) at a space outside braces.

The Viewer drops text from about column 245 of a source line (nwupdate, 2026-12-08); SMCL joins the lines of a paragraph, so the break changes
nothing. Never breaks right after . : ? ; (SMCL would put two spaces). Lines that cannot be broken are reported."""
import re, sys
lim = 200; args = sys.argv[1:]
if args and args[0] == "--limit": lim = int(args[1]); args = args[2:]
bad = 0
for p in args:
    L = open(p, encoding="utf-8").read().split("\n"); out = []; ch = False
    for ln in L:
        while len(ln) > lim:
            depth = 0; cut = -1
            for i, c in enumerate(ln[:lim + 1]):
                if c == "{": depth += 1
                elif c == "}": depth -= 1
                elif c == " " and depth == 0 and i > 40 and ln[i-1] not in ".:?;" and not ln.startswith("\t") and not ln.endswith("{...}"):
                    cut = i
            if cut < 0: print(f"{p}: cannot break: {ln[:70]}..."); bad += 1; break
            out.append(ln[:cut]); ln = ln[cut+1:]; ch = True
        out.append(ln)
    if ch: open(p, "w", encoding="utf-8").write("\n".join(out))
sys.exit(1 if bad else 0)
