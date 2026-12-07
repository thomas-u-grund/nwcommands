#!/usr/bin/env python3
"""Check that the native source lists are complete.

For every package: parse the #include "..." / include lines recursively from the plugin's C file, and compare the
resulting file set with (1) the files_<pkg> list in nwinstall_buildplugin.ado and (2) the native/ files of the package
manifest (.pkg; the core: nwcommands.pkg). Also report files in native/ (not test, not spi) that nobody lists.
Usage: check_build_lists.py CORE_DIR MODELS_DIR [REF]   (REF = git ref of the model repos, default origin/main,
'WORKTREE' reads the working trees). Exit status 1 on any missing file.
"""
import re, subprocess, sys, os

core = sys.argv[1]; models = sys.argv[2]; ref = sys.argv[3] if len(sys.argv) > 3 else "origin/main"
pk = {"nwcommands": "nwgraph.c", "nwsaom": "saom_sim.c", "nwergm": "ergm_mcmc.c", "nwdynam": "dynam_sim.c",
      "nwrem": "rem_sim.c", "nwalaam": "alaam_sim.c", "nwsbm": "sbm_vem.c", "nwlsm": "lsm_sim.c"}
bad = 0

def git(repo, *a):
    return subprocess.run(["git", "-C", repo] + list(a), capture_output=True, text=True)

def native_files(p):
    repo = core if p == "nwcommands" else os.path.join(models, p)
    if p == "nwcommands" or ref == "WORKTREE":
        out = []
        for r, d, f in os.walk(os.path.join(repo, "native")):
            for x in f:
                out.append(os.path.relpath(os.path.join(r, x), os.path.join(repo, "native")))
        return {x: open(os.path.join(repo, "native", x), errors="replace").read() for x in out if not x.startswith(("test", ".DS"))}
    names = git(repo, "ls-tree", "-r", "--name-only", ref, "native/").stdout.split()
    return {n[7:]: git(repo, "show", f"{ref}:{n}").stdout for n in names if not n.startswith("native/test")}

def pkg_manifest(p):
    if p == "nwcommands":
        t = open(os.path.join(core, "nwcommands.pkg")).read()
    else:
        t = git(os.path.join(models, p), "show", f"{ref}:{p}.pkg").stdout if ref != "WORKTREE" else open(os.path.join(models, p, p + ".pkg")).read()
    return {l[2:].strip()[7:] for l in t.splitlines() if l.startswith("f native/")}

ado = open(os.path.join(core, "nwinstall_buildplugin.ado")).read()
for p, main in pk.items():
    m = re.search(r'local files_%s\s+"([^"]*)"' % p, ado)
    lst = set(m.group(1).split()) if m else None
    nf = native_files(p)
    need, todo = set(), [main]
    while todo:
        f = todo.pop()
        if f in need: continue
        if f == 'stplugin.h' or f == 'spi/stplugin.h': continue  # compiled with -I spi, listed via the Makefile fetch
        if f not in nf:
            print(f"FAIL {p}: {f} is included but not in native/"); bad += 1; continue
        need.add(f)
        for inc in re.findall(r'^\s*#\s*include\s+"([^"]+)"', nf[f], re.M):
            todo.append(os.path.normpath(os.path.join(os.path.dirname(f), inc)))
    man = {x for x in pkg_manifest(p) if not x.startswith("spi/") and x != "Makefile"}
    print(f"{p}: needed by #include = {sorted(need)}")
    if lst is None: print(f"FAIL {p}: no files_{p} list in nwinstall_buildplugin.ado"); bad += 1; continue
    for label, s in (("buildplugin list", lst), (".pkg manifest", man)):
        miss = need - s
        if miss: print(f"FAIL {p}: {label} lacks {sorted(miss)}"); bad += 1
        extra = s - need
        if extra: print(f"note {p}: {label} has files not reached by #include from {pk[p]}: {sorted(extra)}")
    if main not in lst: print(f"FAIL {p}: main file not in list"); bad += 1
    # Makefile mentions
    mk = nf.get("Makefile", "")
    for f in need:
        if f != main and f not in mk: pass
    # native files nobody lists (excluding viewers and spi)
    unl = {x for x in nf if not x.startswith("spi/") and x != "Makefile" and not x.startswith("nwedit_viewer")} - lst - man
    if unl: print(f"note {p}: native/ files in neither list nor manifest: {sorted(unl)}")
    # files in list but missing from repo
    for f in lst:
        if f not in nf: print(f"FAIL {p}: listed file {f} not in native/ of {ref}"); bad += 1
    for f in man:
        if f not in nf: print(f"FAIL {p}: manifest file {f} not in native/"); bad += 1
print("RESULT:", "FAIL (%d)" % bad if bad else "all lists complete")
sys.exit(1 if bad else 0)
