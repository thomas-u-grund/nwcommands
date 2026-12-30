# Gotchas

The model families (nwergm, nwsaom, nwdynam, nwrem) moved to their own repositories; their gotchas
live there. Some entries below still mention them as historical examples.

Practical pitfalls specific to this repo, worth checking before you repeat them. Not a general
Stata reference — just things that have actually bitten someone working on this codebase.

## The public Mata API (`nwapi_*`, section at the end of `unw_core.do`): rules and the traps met while writing it (2026-11-13)

- Public functions are `nwapi_*`, internal helpers `_nwapi_*`; `cscripts/test_nwapi.do` fails when a signature (type, orientation, number of functions, return codes) changes. The classes stay internal: never return a class pointer, always a copy, and never mutate (no `get_modes()`, which fills the modes on a read; no `make_current`).
- The registry is the Mata global `__nw` of class `nws`; a library function reaches it with `findexternal("__nw")` (NULL after `nwclear`) and `pointer(class nws scalar) p = q`. The Mata class names in `unw_core.do` are the locals `` `NWs' `` (`nws`), `` `NWdef' `` (`nw_def`).
- Mata passes arguments by REFERENCE: assigning to an argument inside a helper changes the caller's variable (`name = nwapi_current()` altered the user's string). Copy to a local first.
- `->` cannot be applied to a function result (`f(x)->get_nodes()` is "invalid expression"): store the pointer first. A column vector with one element has orgtype `scalar`, so a signature test must check element type and `cols() == 1`, not orgtype. `x[i,j] = ...; mata drop x` on one `mata:` line is not accepted: use a `mata: ... end` block.
- `transmorphic scalar node` makes Mata reject a row vector with its own r(3200) before the function can answer 198: declare the argument `transmorphic matrix` and check the shape in the function.
- The stored matrix of a two-mode network has MISSING cells for dyads inside a mode (not only the diagonal); `nwtomata` returns them, `nwapi_matrix()` replaces all missing values by 0.
- `NWsdef::get_current_name()` tests `strpos(get_names(), current)`, a substring match: with networks `abc` and a deleted current `ab` it still reports `ab`. `nwapi_current()` compares exact names and falls back to the first network without changing the current network. Not fixed in the class.
- The 484 text of `ensure_dense_built()` contains a backtick-quote pair in its source (the message prints `` `big' ``); the new code keeps backticks out of its Mata strings (the do-file is macro-expanded).

## `nwinstall, buildmata()` rebuilds Mata libraries in the user's session: three traps (2026-11-03)

`nwinstall_buildmata.ado` compiles `unw_core.do`, `unw_saom.do` (+ `unw_saom_struct.do`), `unw_ergm.do`, `unw_dynam.do`, `unw_rem.do` with the Stata that runs, so a library built by a newer Stata can be replaced by one that loads.
- **A new or renamed Mata source file or library of any package must be added to `nwinstall_buildmata_tab`** (source file list, library names, and the `mata mlib add` patterns, which are copied from that package's `lib/build.do`). `unw_saom.do` does `do unw_saom_struct.do`: forgetting the second file gave "file unw_saom_struct.do not found" (r(601)) in the first end-to-end run. Keep `lib/build.do` and the table in step.
- **No `clear all` inside the build:** it drops every program, including the running `nwinstall_buildmata` and its helpers (they are not in files of their own). The build uses `clear` and `mata: mata clear` and refuses to start when data is in memory (error 4).
- **Order and class timestamps:** Mata classes carry their compile time, so nwsaom and nwergm are compiled against the finished NEW core library (`adopath ++` of the build folder, then `mata mlib index`), and rebuilding the core always rebuilds the installed nwsaom/nwergm too. The folders in which the libraries now live are found with `findfile` BEFORE the build adds its own folder to the ado path; the old file is kept as `.prev` and erased before the new one is copied. Test: `cscripts/test_buildmata.do` (core only, a few minutes) and, for the models, a build with `buildfrom()` followed by a fresh session that fits `nwsaom` and `nwergm` with only the new libraries on the ado path (done on 2026-11-03 with Stata 17).

## C source in a `.pkg`: `f` lines are ancillary by file extension, `net get` flattens and lower-cases (2026-10-31)

Stata decides from the extension whether an `f` line of a `.pkg` is installed by `net install` (`.ado`, `.sthlp`, `.dlg`, `.mlib`, `.plugin`, ...) or only offered by `net get` as an ancillary file (`.c`, `.h`, `.txt`, `.mm`, `.cpp`, `Makefile`, ...); no letter other than `f`/`g` is needed (an `F` line installs). `net get` copies every file into the **current directory by base name** and writes `Makefile` as `makefile`, so the layout `native/` + `native/spi/` is lost: every package ships a `*_native_readme.txt` that says how to rebuild it, and `nwinstall, buildplugin()` (`nwinstall_buildplugin.ado`) recreates the layout itself by fetching the files one by one with `copy`. A new C or header file must be added to the `f` list of the package (`_pkg_boot.txt` AND `nwcommands.pkg` for the core: the starter is not generated from the lists), to `files_<pkg>` in `nwinstall_buildplugin.ado` if the plugin needs it, and `tools/make_net_dir.sh` needs the `mkdir -p` it has. Basenames must stay unique within a package. `shell` does not return the exit code of the command in `_rc`: the build routine tests for marker files.

## `capture drop <name>` deletes a variable that merely STARTS with the name (found and fixed 2026-10-31, 3.12.2)

Stata's `drop` accepts unique abbreviations (`set varabbrev on`, the default). `capture drop `generate'` meant to clear an old result also deleted any variable the user owned of which the name is the only match for that prefix: `nwfactions, generate(fac)` removed `faction`. Never drop a user-named variable directly. Guard it:
```
capture confirm new variable `generate'
if _rc capture drop `generate'
```
`confirm new variable` fails only when a variable of exactly that name exists, so the following `drop` then hits exactly that variable (an exact name always wins over abbreviation). Applies to every `generate()`-style option and every `capture drop `x'`k''`. Test: `test_dropabbrev.do` (add new generating commands to it).

## Measure-suite fixes (fixes-xt, 2026-11-12): five traps worth knowing

Found with the extended tests `cscripts/xt_meas_*.do` (every check passes since):
- **`confirm variable x` without `exact` also matches abbreviations**: with a variable `dlong`, `confirm variable d` succeeds, so "already exists" guards stopped with a false r(99), and a following `capture drop d` dropped `dlong`. Always `confirm variable `v', exact` and drop only `if _rc == 0` after that check. And **`capture confirm variable , exact` with an EMPTY name returns 0** (without `exact` it fails): guard optional names with `"`generate'" != ""` (nwneighbor stopped every call without `generate()`).
- **Helper networks need temporary names** (`tempname`): fixed names (`_tempgeodesic`, `<net>_symmetrized`, `_tempexpand`, `same_<attr>`) collided with user networks, and every error exit between creating a helper and dropping it left it behind; do the option checks before the helper is made. Same for scalars (`clust_global`, `brk_pairs`, `nw_ncliques`) and `return matrix x = <plain name>`, which moves (deletes) a user matrix of that name.
- **A positional read of an attribute needs `_nwdatasync <net>` first.** `nwexpand` reads `st_data()` by row; after another network's sync the rows are not in node order (`nwqap y x g` gave other coefficients on a second identical call).
- **r() of an ado program that runs other commands afterwards** (`nwpath, generate()` runs `nwduplicate`): hold the results first (`_return hold`, `_return restore name, hold`) or they are gone. Mata `1..0` is `(1, 0)`, not an empty range: guard `k > 1` before `x[(1..k-1)]`.
- **A measure command must not move the random-number stream**: save `c(rngstate)` before a draw and `set rngstate` after it (`nwneighbor`'s `r(oneneighbor)`).

## No plain-named globals in Mata from ado code: tempname or `__nw` prefix, enforced by `test_mata_userspace.do`

Every `mata: x = ...` typed by an ado file at the top level creates a GLOBAL Mata variable, in the same name space as the user's own Mata session. Plain names (`Coord`, `M`, `temp`, `reach`, `far`, `comm_id`, `onenet`, `plotmat` ...) overwrote the user's variables of the same name, and the usual `mata: mata drop x` at the end then deleted the user's variable. Found 2026-10 (56 assignment sites in 23 commands, `nwplot` the largest). The rule:
- Name a temporary Mata variable with `tempname` (the name is `__000001`), or with the prefix `__nw<command>_` (for example `__nwplot_Coord`), never with a short name. A name that an option passes on (`nwtomata, mat()`, `nwset, mat()`, `putmata`, `getmata`) follows the same rule. Functions defined in a `mata:` block have their own local variables; only what the ado code types at the top level is global. `external` declarations in function bodies must use the same private name.
- Drop what you create, on every exit of the program: the last line of the main program drops the whole family (`capture mata: mata drop __nwplot_*`; the wildcard works). `mata drop a b c` stops at the first name that does not exist and drops nothing (`capture` hides this), and `mata drop a, b` with commas never works: drop one name per `capture` or use the wildcard. A `tempname` is not removed by Stata, drop it before every `exit` too (`_nwdatasync`'s early `exit` left one behind).
- State kept on purpose is named `__nw...` and listed in the test (`__nwqapfit`, the fitted values for `predict` after `nwqap`; `nwg_comb_state`, a plug-in check of the library).
- `test_mata_userspace.do` defines about 100 common user names (real, string, struct), runs about 70 commands and checks after each that every name still has its value and that no new global Mata variable remains. Add every new command or option that creates a Mata variable to it. Stata matrices, scalars and variables are a separate name space, covered by `test_stata_userspace.do` (see the next entry).
- **Known gap: an error path skips the end-of-program wildcard drop.** If a command stops with an error in the middle (for example a bad option detected after the first `mata:` assignments), the `__nw<command>_*` Mata variables stay behind until the next successful run of the same command or `mata: mata clear`. They carry private names, so no user variable is touched; only memory is held. A full cure needs a wrapper per command (`capture noisily _nwX_main ...`, drop, `exit _rc`); it was judged not worth 90 wrappers. New code: create the variables as late as possible, after the checks that can stop the command, and use `tempname` where cheap.

## Stata matrices, scalars and variables with plain names: tempname too, enforced by `test_stata_userspace.do`

Same trap as the Mata names, in the Stata name space (found 2026-10-27 after 3.11.0): `tab x, matrow(comp_id) matcell(comp_freq)`, `matrix comp_sizeid = ...`, `scalar components = ...`, `return matrix comp_sizeid = comp_sizeid` (which MOVES, i.e. deletes, the matrix) and the `capture matrix drop nsizerow ...` at the end of `nwplot` overwrote and deleted the user's matrices and scalars of the same name (`nwcomponents`, `nwkcore`, `nwconcor`, `nwcommunity`, `nwmodularity`, `nwplot`, `nwqap`). Use `tempname` for every matrix and scalar a command creates (`return matrix r = \`tm'` works with a tempname) or the prefix `__nw<command>_`, and never `gen _id` in the user's data (use `tempvar`). `nwkcomponents`, `nwkplex`, `nwnclan`, `nwnclique` and `nwfactions` use tempnames since the release after 3.20.1 (their `nw_*` scalars and matrices were never documented; the documented results are the r() results); `nw_cliquematrix` and other `nw_*` of the rest of the clique family are left as they are. Leftovers seen in a test after `nwrandom`/`nwset`: scalars `__nwg_*` and `__nwset_mat_rows/cols` (prefixed names, harmless).

## `nwplot, components()` failed with r(3301) when the data set and the network differ in size (fixed 2026-10-27)

The component loop built a copy of the network, dropped nodes with `nwdrop ... if`, and read the node numbers from a row-number variable of the DATA SET; with more or fewer data rows than nodes the numbers no longer matched the nodes and `Coord[ids,.] = ...` stopped with "subscript invalid". The node numbers now come from the component vector itself (`selectindex(component :== id)`) and the sub-matrix from one `nwtomata` of the network; the data set is not touched.

## The registry of networks is the Mata global `__nw` (not `nw`)

Until 3.10.0 it was called `nw`, so a user variable `nw` in a Mata session replaced the registry ("type mismatch: exp.exp: transmorphic found where struct expected"; `A`, `D`, `p` are harmless). The ado files take the name from `unw_defs` (`` `nw' ``, `` `nws' ``); a few files spell `__nw.nws` out. Never reintroduce a short global name for package state. The Mata library source (`unw_core.do`) only mentions it in comments, which is why the rename needed no library rebuild.

## `nwset, mat(<expression>)` evaluates the expression four times

`nwset` reads its `mat()` argument as a Mata expression and uses it for the row count, the column count, the number of modes and the copy. An expensive expression such as `netobj->correlate_nodes(1)` (2.5 seconds at 5,000 nodes) ran four times: `nwcorrelate` took 10.3 seconds instead of 2.7. Form the matrix once in a Mata variable (a `tempname`) and pass its name. The native similarity kernels (plugin generation 12) return a matrix from a base matrix plus the cells that differ; the global `NW_SIMMODE` (`dense` or `sparse`) forces one of the two ways for the tests.

## Mata cannot broadcast a column against a row, and `max()` is not Stata's

`a :+ a'` raises conformability error 3200 for a column `a` (build the outer sum as `(a, J(n,1,1)) * (J(n,1,1), a)'`, one BLAS call). In a Stata `local x = max(...)` the function takes plain arguments (`max(1, 5*scalar(s))`); the Mata form `max((1, x))` gives "invalid name".

## Mata variables that a function fills must exist before the call

`mata: myfun(netobj, T, K, M)` with `T` not yet defined stops with 3499 `__000002 not found`: define the output arguments first (`mata: T = J(0,3,.)`). Also: `cat > /tmp/x` without input hangs a shell tool call (it reads stdin).

## Mata libraries must be built with the OLDEST supported Stata (Stata 17), never a newer one

The 2026-10-25 releases (core 3.5.0, nwsaom 1.0.7, nwergm 1.2.0, nwdynam 1.1.0, nwrem 1.0.5) shipped `.mlib` files built with Stata 18.
A Stata 17 user got `nwwebuse florentine` -> `<istmt>: 3499 nws_create() not found`, even from a clean install: Stata 17 lists the
library (`mata mlib query`, `mata describe using lnwcommands` work) but silently ignores its contents. The only trace is
`mata which nws_create()`: "(nws_create() in lnwcommands, compiled by Stata 18.0, is too new to be run by this version of Stata and so
was ignored)". The reverse is fine: Stata 18 reads libraries built by Stata 17. So build with the oldest supported Stata (currently 17).
`lib/build.do` of every package stops when `c(stata_version)` is higher than 17 (`NW_ALLOW_NEWER_STATA=1` overrides, for libraries that
are never released). The only reliable check of a release candidate is to run a
command in Stata 17 against the built library. The core has `_nwlibcheck.ado` (called by `unw_defs` and the commands that do not call it) which turns the
failure into a readable message with exit 3499. An OLD library in the user's PLUS folder (for example from a Sep 2026 install, which was also built with Stata 18) can shadow
the new one (the adopath order decides): in Stata 17 it is ignored like any Stata-18 library; in Stata 18 it works but lacks newer
functions, which gave a raw `get_nodenames_from_vector() not found`. `_nwlibcheck` also looks for one function of the current
library (sentinel `get_nodenames_from_vector()`, change it when a release needs a newer sentinel) and then says that an OLD copy is in use
and to `ado uninstall nwcommands` and reinstall.

## `https://nwcommands.org/net/` is built by the deploy workflow, not by Jekyll

GitHub Pages cannot redirect, so the short install address serves a copy of the starter package (`stata.toc` reduced to the starter, `nwcommands.pkg` and the files it lists) that `tools/make_net_dir.sh` puts into `website/_site/net/` after `jekyll build`. A copy placed in `website/` would be processed by Jekyll, which drops underscore-prefixed files and rewrites front-matter-like text. The step runs only on pushes to `main` that touch the trigger `paths` of `.github/workflows/deploy-site.yml`; a starter file missing from that list goes stale. `net install` needs every file of the `.pkg`: check with `tools/test_net_dir.sh`.

## `nwsave` of a large two-mode network writes every within-mode dyad (gigabytes)

`nwsave` stores a network as an edge list made with `nwtoedge ..., ignore2mode compress`. For a two-mode network that lists all pairs of nodes *inside* each mode as well (with value 0), so `davis` (32 nodes) is 365 rows but a 5,092 x 455 network came to 2.6 GB. `ftdirectors_se.nwdta` was therefore written with a copy of `nwsave.ado` that adds `keep if <network> == 1` right after the `nwtoedge` line; `nwuse` reads such a file fine (it only needs the tie rows). Do the same when you rebuild a large two-mode data file, or fix `nwsave` to skip the zero rows of two-mode networks.

## The interactive page flips y; the JSON and the CSV keep Stata's orientation

Cytoscape draws y downward, Stata upward. `nwplot_template.html` (and `nwmovie_template.html`) negate y when placing nodes (`y: -n.y * 1000`) and `saveNodeEdits()` negates it back, so the JSON written by `nwplot.ado`, `movieexport()` and the saved CSV all stay in Stata orientation. Do not flip in `nwplot.ado`. Also: cytoscape's arrow size is `max((13.37*w)^0.9, 29) * arrow-scale`, so it never gets smaller than for a 3 px line; the template's `arrowFit()` corrects the scale per edge. A page built from degree-scaled `nodexy()` data (usair, `Lon Lat`) is still unusably tiny at default factors (coordinates are not rescaled to 0-1.5 as `layout()` results are).

## The interactive pages save files through a native bridge, one per platform (2026-11-05)

A bare web view (WKWebView, WebView2, WebKitGTK) ignores a blob + `<a download>` click, so the Save/Export
buttons of `nwplot_template.html` and `nwmovie_template.html` call `nativeSaver()` instead whenever the
viewer registered a bridge: `window.webkit.messageHandlers.nwedit` on macOS and Linux (payload
`{filename, dataBase64}`), `window.chrome.webview.postMessage` on Windows (a plain string
`"<filename>\n<base64>"`, or `"\x01error\n<message>"`, so the C++ side needs no JSON parser). A new
button must go through `downloadBase64()`/`downloadText()`, never an anchor of its own. With a second
command-line argument the viewer writes the posted file to that path without a dialog and quits
(`nwmovie, export()`); a failed export is written to `<path>.error`. Only the macOS viewer can be built
locally; the Windows and Linux ones are built by `build-plugins.yml`, so test those on a real machine.
In C++, `L"\x01error"` is wrong: the hex escape swallows the `e`.

## MP4 from WebKit's encoder is labelled full range but is not (2026-11-05)

WebCodecs on macOS (WKWebView) encodes limited-range BT.709 H.264 but reports sRGB full range in
`decoderConfig.colorSpace`; mp4-muxer copies that into the `colr` box and players show white as 234
gray. `encodeMp4WebCodecs()` overrides the colour space before the chunk is muxed. Check an export
with `ffprobe -show_entries stream=color_range` (should be `tv`) and a white pixel of a decoded frame.

## Package manifests (`nwcommands*.pkg`) are generated — don't hand-edit them

`nwcommands-ado1.pkg`/`-ado2.pkg`/`-ado3.pkg`, `nwcommands-hlp1.pkg`/`-hlp2.pkg`,
`nwcommands-dlg1.pkg`/`-dlg2.pkg` and `stata.toc` are all **regenerated by
`deploy.sh`** (via `deploy_nw_build.do`) from three real source lists: `_pkg_ado.txt`,
`_pkg_hlp.txt`, `_pkg_boot.txt`. A direct edit to a `.pkg` file works *until the next `deploy.sh`
run*, which silently overwrites it from the `.txt` source list — so if you only touched the `.pkg`
file, your change quietly disappears and the real source list is left out of sync, ready to
reintroduce the exact bug you thought you'd fixed.

**When adding a new `.sthlp`/`.ado`/`.dlg` file that should ship in the public package**: add it to
`_pkg_hlp.txt`/`_pkg_ado.txt`/`_pkg_boot.txt` (whichever applies), not directly to any
`nwcommands*.pkg` file. `deploy.sh --check-only` (steps 1–3 only, no git) will tell you if
something's missing or a manifest entry points at a file that no longer exists.

Found 2026-09-05: after splitting `nwsaom.sthlp` into `nwsaom.sthlp` + `nwsaom_remarks.sthlp` (see
commit `f4e348c`), the new file was first added directly to `nwcommands-hlp2.pkg` by hand — caught
before it shipped by actually reading `deploy.sh`'s own doc comment, which names this exact failure
mode as the reason the script exists (`unw_dynam.do` missing from `lib/build.do`; `nw_syntax` and 9
other documented commands missing from every manifest — both pre-dating this file, both the kind of
drift a generated-from-source-of-truth pipeline is meant to make structurally impossible). Fixed by
adding the entry to `_pkg_hlp.txt` instead, which is what actually feeds `nwcommands-hlp2.pkg`.

This generalizes: **a companion/secondary `.sthlp` file with no matching `.ado`** (like
`nwsaom_estat.sthlp`, `nwsaom_remarks.sthlp`) is *not* caught by `deploy.sh`'s own consistency check
either — that check only flags a `.ado`/`.sthlp` pair where one half is missing from the manifests,
so a doc-only file with no `.ado` counterpart can go missing from `_pkg_hlp.txt` without the script
ever noticing. Double-check these by hand; don't rely on `--check-only` alone for a pure-doc file.

## Help index (`nwtopical.sthlp`, `nwalphabetical.sthlp`) is generated by `tools/make_help_index.py`

The two lists are written by `python3 tools/make_help_index.py` (not by the deploy) from two lines of every help file:
the section, in the line after `{marker topic}` (`{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}`), and the
description, in the title line (`{p2col :nwdegree {hline 2}}Degree centrality and distribution{p_end}`). To move a command
to another section or change its description, edit its help file and rerun the script, then `tools/check_help_index.py`.
Never edit the two lists by hand. Each command has exactly one section. A new section needs a new marker and number; the
sections are ordered by number, `[NW-2.6.x]` are the subsections of Analysis. `nwcommands.sthlp`, `nwintro.sthlp`,
`nwstart.sthlp` and `nwprogramming.sthlp` are written by hand. In a contents list, do not end a line with `{...}`: it joins
the next line onto it, which is why the old lists needed a blank line between entries.

## Stata's interactive help Viewer has an undocumented size limit `type` doesn't share

**Superseded (2026-11-12):** the real causes are listed under "Help files that render as one block" below; splitting the file only removed one of them by chance.

`help <cmd>` (the real interactive Viewer window) and `type <file>.sthlp, smcl` (a batch/console
SMCL dump) use different rendering code paths. A `.sthlp` file large enough (`nwsaom.sthlp` hit
this at ~79KB / 1,016 lines — `nwergm.sthlp` at ~49KB did not) can render perfectly via `type` while
genuinely corrupting in the real Viewer: paragraph-boundary directives (`{p_end}`, `{pstd}`,
`{synopt:}`) start printing as literal text from a fixed point onward, and everything after it in
the document is affected, not just the section that "broke." Confirmed to be a real content-level
corruption, not just a redraw glitch — copying the garbled text out of the Viewer into a plain text
editor reproduces the same corruption verbatim.

Splitting a single huge `{synoptset}` table into several smaller ones did **not** fix this
(commit `9c208fa` — kept as a harmless structural cleanup, but confirmed by testing to be
unrelated to the actual cause). What did fix it: reducing the **whole file's total size**, by
moving long narrative/appendix material into a separate, cross-linked `.sthlp` file (commit
`f4e348c`, splitting `nwsaom.sthlp` into itself + `nwsaom_remarks.sthlp`). If a future help file
grows large and something in it starts rendering strangely in the real Viewer only, suspect total
document size before suspecting the specific content near the break point — `type`-based testing
alone will not reveal this bug at all, since it never reproduces there.

Diagnostic recipe that actually worked here (batch-mode Stata can't open the interactive Viewer at
all, so this needs a human with a real Stata session): (1) confirm `type file.sthlp, smcl` renders
clean (rules out a real markup error you could just fix); (2) have the reporter copy the garbled
Viewer text into a plain editor to confirm it's not a visual-only glitch; (3) compare total file
size against a same-package sibling that renders fine; (4) build a truncated test copy ending right
at the break point and have the reporter `view "path/to/test.sthlp"` it — if that renders clean,
it's a total-length trigger, not a content bug.

## Attaching a covariate to an `eventtime()`-declared network needs `_nwnode`, not a fresh merge

After `nwset sender receiver, eventtime(t) name(netname)` declares an event network (found while
building the `socialevolution` example dataset, 2026-09-12), the dataset left in memory is **not**
the original sender/receiver/t rows anymore — it's one row per actor who appears in at least one
event, with columns `_nwnode` (the actor's own label) and `_nwinclude`. A `merge 1:1 label using
covariates.dta` fails outright (`variable label not found`) because there is no `label` variable to
merge on at that point; the actor identifier is `_nwnode`.

The fix is a rename-merge-rename:

```
rename _nwnode label
merge 1:1 label using covariates.dta, keep(master match) nogen
rename label _nwnode
```

This is unrelated to how covariates work on an already-`nwsave()`d panel dataset (`glasgow`, `s50`,
etc.), where attributes like `smoke1`/`alcohol1` are baked into the saved network file itself and
just show up as ordinary variables on load — no merge needed there at all. The rename-merge-rename
dance is specific to attaching a covariate *after the fact* onto a freshly `nwset`-declared event
network built from a plain, not-pre-declared dataset.

## `nwset`'s own `directed` option was a complete no-op (fixed 2026-09-12)

Found while building the Stata Press book's DyNAM chapter: `nwset sender receiver, eventtime(t)
directed name(mynet)` silently produced an **undirected** network regardless of the `directed`
flag. `nwsummarize` reported `Directed: false` even though `directed` was given explicitly, no
error, no warning — `nwdynam` then rejected the resulting network outright (`nwdynam` requires a
directed network for `submodel(choice)`/`submodel(rate)`), which is what surfaced this.

Root cause: `nwset.ado`'s own `syntax` line declares `directed` as an option (alongside
`undirected`), but the local macro `` `directed' `` was never actually consumed anywhere in the
file — grep for it and it appears exactly once, in the syntax declaration, nowhere else.
Directedness for a varlist/edgelist declaration was decided **solely** by whether `undirected` was
given, forwarded to `nwfromedge` at two call sites (`nwfromedge \`varlist', ... \`undirected' ...`);
`nwfromedge` itself auto-detects directedness from the data's own reciprocity pattern whenever
neither `directed` nor `undirected` is passed to it — which is exactly what silently happened here,
since `directed` was never forwarded at all. On a small reciprocal-heavy toy event log this bit
unpredictably: a 3-row prefix of the same data correctly came out directed, but the full 10-row
version (which happens to have every dyad reciprocated at least once) auto-detected as undirected,
`directed`'s own presence in the command making no difference either way.

**Fixed** by forwarding `` `directed' `` alongside `` `undirected' `` in both `nwfromedge` call
sites in `nwset.ado` (the plain-edgelist path and the `time()`/`interval()`/`eventtime()` temporal
path). `nwfromedge` itself already had real, working logic for an explicit `directed` option — it
just never received it. Verified: explicit `directed` now sticks regardless of the data's own
reciprocity pattern; the no-flag auto-detect default and explicit `undirected` are both unchanged
(no regression) — checked against `test_nwset.do`, `test_nwset_temporal.do`,
`test_nwset_twomode.do`, `test_nwfromedge.do`, `test_nwuse.do`, `test_nwrem_ado.do`,
`test_nwdynam_ado.do`, and `test_nwsaom_ado.do`, all clean.

**Lesson**: an option present in a command's own `syntax` line is not evidence it does anything —
grep for where the resulting local macro is actually *read*, not just declared, especially for an
option that silently degrades to "no error, wrong default" rather than failing loudly.

## `nwdyadprob, undirected` doubled the tie probability (fixed 2026-09-30)

The mat()/probability-network path drew from the full matrix *before* applying `undirected`, and
the final `nwsym` OR-ed i->j with j->i, so each tie appeared with probability 1-(1-p)^2 (p = .1 gave
density .188 on 200 nodes). One draw per unordered pair now; the `density()` path was already right.

## `lib/build.do` and `deploy_nw_build.do` must be run from the repository root

Fixed in the split of the model families: both now work relative to the current directory. Run
them from the repository root (`do lib/build.do`); `lib/build.do` stops with an error if
`unw_core.do` is not found there.

## `nwmixing` on undirected networks: one-sided table and a wrong E-I index (fixed 2026-09-30)

`nwtoedge` lists each undirected edge once, so `nwmixing`'s table counted every edge in one
arbitrary stored orientation. The table was asymmetric, could drop a category entirely, and
contradicted its own "two entries for each edge" header. Worse, the E-I index summed internal
ties with `diagonal()`, which silently pairs *different* categories whenever the table is not
square (faux.mesa.high race: .025 instead of the correct -.015). The fix asks `nwtoedge` for both
orientations (`full`) when the network is undirected, and matches row and column *values*
rather than positions. The permutation p-value (`rep_EIvar()`) was never affected.

## `nwset, mat()` re-sorted the dataset under existing networks (found 2026-10-01, fixed 2026-10-01)

After `nwwebuse glasgow`, the data rows are in the networks' node order (n1, n10, n11, ...).
`nwset, mat(...) name(new)` then re-sorted the rows into n1, n2, n3, ... while the existing
networks kept their node order. Every command that reads a node attribute by row position
(`st_data(1::nodes, var)`: nwsaom `ratecov()`/`nodematch()`/`behavior()`/`present()`, nwergm
`nodematch()`/`nodecov()`, ...) then paired actors with other actors' values: `ratecov(smkc)` on
glasgow gave 0.90 before such an `nwset` and 0.12 after it.

Cause: an unlabelled network got the default labels n1, n2, ..., nN (`get_node_suffix()`), i.e.
node i of the matrix was *named* "n`i`" instead of being identified with observation i. On
glasgow those names exist but in another row order, so `_nwdatasync` (merge by `_nwnode`, then
`gsort` into the new network's node order) moved the row of "n2" (observation 12) to row 2. On
datasets whose labels are not n1..nN (gang: g1, g10, ...; s50: v1, v10, ...) the names did not
match at all and the data grew to 2N rows. The same happened with `labs()` listing the existing
nodes in another order, and with every command that declares networks through `nwset, mat()`
(nwrandom, nwring, nwsmall, nwlattice, nwexpand, nwhomophily, nwdyadprob, ...). `nwdyadprob,
density()` additionally decoded node positions from the labels ("n12" -> 12) and declared its
result on the edge list it had preserved, so its result was re-sorted on `restore`.

Fix:
- `nwset` gives an unlabelled network (no `labs()`, `labsfromvar()`, `nodenames()`, one-mode)
  of N nodes the labels of rows 1..N in row order (`nw_rowlabels_or()` in `unw_core.do`): node i
  is observation i. Otherwise the defaults n1..nN remain. (The first version of this fix required the data to have
  exactly N labelled rows; further rows may belong to networks over other nodes.)
- A new network whose labels are a permutation of the existing node set is reordered into the row
  order of the data before `_nwdatasync` (`nw_align_to_rows()`): its edge matrix, node names and
  node variable names are permuted together, so no tie changes and nothing is re-sorted.
- Both apply only while the rows are in the node order of some network in memory
  (`nw_rows_follow_net()`). After a network over a different node set has re-sorted them, the rows
  follow no network and a new network is synced as before; e.g. `nwgen x = net if _n >= 2` then
  still re-sorts the rows into `net`'s order before applying `if` (`cscripts/test_nwgenerate.do`).
- `nwdyadprob, density()` maps labels to positions through the network's node names and declares
  its result after `restore`.
- A network over a *different* node set still re-sorts (and extends) the data, as documented for
  datasync. nwsaom and nwergm now call `_nwrowalign` first: it refuses waves that list their
  nodes in different orders, and if the rows are not in the (first) network's node order it
  re-syncs them to it (attributes move with their labels) with a note
  "(data sorted into the node order of network ...)".

Test: `cscripts/test_nwset_alignment.do` (glasgow, gang, s50, lazega; every network-creating
command; nwsaom and nwergm estimates identical before and after declaring new networks).
Other commands that read attributes by row position were not audited; after declaring a network
over a different node set, `_nwdatasync netname` puts the rows back into `netname`'s node order.

## Work on `develop`, not on whatever branch is checked out (check first!)

Feature work (nwsaom, nwergm, nwrem, nwdynam, native plugins, tests, help files) happens on
**`develop`**, which the owner later merges into `main` (the release branch; `master` is an automatically synced copy kept for older links). Other branches
(for example `website-docs`) are task branches that can be many commits BEHIND `develop`.
On 2026-10-21 a whole session of nwsaom work was done on `website-docs`, 38 commits behind
`develop`, and mostly had to be discarded because `develop` already had it (varlist covariates,
native endow/creation, a much larger plugin, joint rate estimation).

Before the first edit of a session:
1. Run `git branch --show-current` and `git log --oneline HEAD..develop | wc -l`. If the current
   branch is not `develop` and `develop` is ahead, do not edit here: use a worktree of `develop`
   (`git worktree prune`, then `git worktree add <dir> develop`) or switch branches if the tree
   is clean.
2. Docs under `docs/` are gitignored and shared, so they describe `develop`'s state even when your
   checkout is older. If they name a function, option or commit that `grep`/`git cat-file` cannot
   find in your checkout, you are on the wrong branch.
3. Commit to `develop` only. Never commit to or merge into `main` (or `master`) unless explicitly asked; the release is done with `promote.sh`.
4. A stale plugin in Stata's PLUS folder shadows the repo build (see GOTCHA.md): test a rebuilt
   plugin through a scratch `adopath`.

## Mata: `A[., c + (1..p)]` is a conformability error

Inside a subscript the `..` range binds in a way that makes `A[., blk + (1..p)]` fail with 3200. Build the index
first (`ic = blk :+ (1..p)`; `A[., ic]`).

## Mata: `C.x[pd] = &(local)` stores a pointer to the variable, not to a copy

In a loop, `ptrs[k] = &(evp)` makes every pointer point at the same variable `evp`, which holds only the last value after the loop
(the symptom: the join/leave event lists of all periods were empty, the fit ran without any events and still looked plausible).
Use `&(evp :+ 0)` (an expression is copied) or a function result. Same family: an optional class argument cannot be declared
`class X scalar` (error 3000 "class scalars may not be received as optional arguments"); declare it `| class X Gout`.

## Stata: `"$NAME"` does not read an environment variable inside a do-file run with `-e`

Use `local v : environ NAME` to read an environment variable (e.g. to parameterise a dev script from the shell).

## Stata `syntax` flag options that start with "no" lose the prefix

`syntax [, NOMPLECHECK]` creates the local `mplecheck`, not `nomplecheck`; testing `"`nomplecheck'" == ""` is then always true.
Use a string option (`mplecheck(on|off)`) or a name that does not start with "no".


## Neighbor order depended on the session: Mata `order()` is not stable (fixed 2026-10-24)

`set_edge_from_triplets()` (used by `nwfromedge`, `nwset` with an edge list, `nw2project`, `nwattime`) built the CSR with
`order(ego, 1)`. Mata's `order()` does not keep the input order of tied keys, and the tie order varied with the session
(memory/sort state, e.g. after another network had been loaded), so `neighbors(i)` returned a node's neighbors in a
different order from session to session. `build_reverse_index()` had the same problem (`order(colidx, 1)`). It changed
the starting edge list of seeded MCMC fits (nwergm `seed()`). The dense path (`build_sparse_index()`) was always sorted.
Fix: sort by one combined key `ego*(n+1)+alter` (and `target*(n+1)+source` for in-neighbors), so every adjacency list is
ascending with no per-call sort. **Lesson:** never rely on the tie order of `order()`/`sort()`; add the tie-breaking
column to the key. Test: `cscripts/test_core_neighbor_order.do`.


## nwinstall deleted profile.do: `c(adopath)` contains quotes, never put it in a `shell` line (fixed 2026-10-24)

`nwinstall, remove` (also `gui`/`permanently` with an existing profile.do) erased the user's profile.do, then ran
`shell export PATH="...`c(adopath)'..."; mv ...` to put the edited copy back. After `adopath ++ "dir"` the macro
`c(adopath)` holds compound-quoted entries (`"dir";BASE;SITE;...`), so the shell saw an unbalanced quote
(`zsh: unmatched "`, `parse error in command substitution`), `mv` never ran, and the original was already gone.
`shell` does not return the command's exit code, so Stata reported rc=0. `cscripts/test_nwinstall.do` failed only
because it ran with such an adopath entry. Fix: no `shell` for file edits; write a temp file, verify it, back up, replace
with Stata's `copy`, restore on failure. **Lesson:** never erase a file before its replacement is verified in place,
never interpolate `c(adopath)`/`c(pwd)`/paths into a shell string, and prefer Stata's `copy`/`erase`/`mkdir` over `shell`.
Also: subprograms of an ado-file are not callable from a do-file (the test defines its own line counter).

## Big networks: never put per-node lists in a Stata macro, and "sparse-native" ends where a helper touches the dense matrix (fixed 2026-10-24)

`nwfromedge` was documented as proven at 100,000 nodes / 1,000,000 ties, but in Stata/BE it failed with
`r(920)` (macro substitution results in line that is too long) from about 40,000 nodes and with the
dense-matrix refusal `r(484)` at 25,000. The Mata construction (`create_by_name_sparse` +
`set_edge_from_triplets`) was never the problem; everything *around* it was:

- **BE's maximum macro length is 264,408 characters.** Any `st_local`/`st_global` of "all node labels"
  (`_nwsyntax`'s `labs`, `nwname`'s `r(labs)`, `nwsync`'s `r(vars)`, a `forvalues` loop that appends a
  label per node) breaks the first time a later line expands it. Pass lists through Mata variables
  (`putmata`/`getmata`) and use `nw_labs_string()` where a macro is unavoidable (it returns "" above
  200,000 characters; callers that need a label read it from Mata).
- **A single helper can silently turn a sparse network dense.** The usual suspects were `isview(*get_matrix())`
  in `nwload`, `check_symmetry()`/`symmetrize()` (auto-symmetrize in `nwfromedge`), `get_missing_edges()`
  and `get_selfloops_number()` (called by every `nwname`). Test with `p->is_dense_built()` after the
  command: it must still be 0. `cscripts/test_nwfromedge_large.do` does this.
- **Quadratic Mata idioms hide in small-network tests**: `result = result + ...` string building
  (`get_modes_labeled_string`, 1.5 s per `nwname` call at 40,000 nodes), `queue = queue[2::n]` as a BFS
  pop (`calculate_components`, 27 s at 100,000 nodes), all-pairs duplicate-label checks. Profile with
  `timer on/off` around stages and Mata `timer_on()`, not by reading the code.
- `selectindex()` of a 1x1 or empty condition returns a ROW vector, `1::0` is the vector (1,0), and Mata
  passes arguments by reference (assigning to a function argument changes the caller's variable).
  All three bit the sparse `symmetrize` while it was written.
- In a git worktree `lib/lnwcommands.mlib` is not on the adopath of a plain Stata session; load the core
  with `do unw_core.do` from the worktree root (what every cscript does) and put the worktree on the
  adopath explicitly. Parallel test runs that share one PLUS directory can collide while an ado such as
  `gsample` is being installed (a one-off `r(499)` in `test_nwhomophily`); rerun before suspecting code.
- `nwtoedge` built the full N x N list of dyads in `get_edgelist()` even with `compress` (so `nwsave` was
  refused above 20,000 nodes, after a minute or two). `nwtoedge, compress` of ONE network now uses
  `get_edgelist_sparse()`, which must list exactly the non-zero cells of `get_edgelist()`: that is only
  true if the dense matrix holds no missing cell besides the blanked diagonal (a cleaned two-mode network
  does), which `edgelist_sparse_ok()` checks. Several networks at once need the zero cells for the merge
  and still go through the dense list. Other limits met on the way: a Stata characteristic holds at most
  67,784 characters (the isolate list in `_dta[nwtoedge_nodes]`), `st_sdata()`/`st_sstore()` and strL are
  the way to move long strings, and `set_modes_from_labeled_string()` was O(n^2).
- An `.ado` file's extra programs (`_nwimport_edgelist` in `nwimport.ado`) are private to that file: a
  cscript cannot call them directly, only through the command.

## Scaling audit harness (`tools/scale_audit/`): three measurement traps

- **An empty scratch PLUS used to make some commands download packages (fixed).** `nwdyadprob` (and
  `nwhomophily` through it) `ssc install`ed gsample and moremata, `nwplot` labellist, `nwtabulate` tabplot, on
  first use (about 20 s, needs internet, wrote to the user's PLUS). Gone: `gsample` is replaced by the built-in
  `_nwgsample.ado` (same algorithm and same random-number stream as `gsample ..., wor`: random order via
  `uniform(N,2)`, then systematic sampling along the cumulated weights; verified identical samples, errors and
  RNG state against the real package on 300 random inputs), the `labellist` call in `nwplot`'s
  `_getvaluelabel` is a direct `st_vlload()` lookup, and `tabplot` is replaced by the built-in `_nwtabplot.ado` (the same `twoway scatter || rbar` construction; PNG and SVG exports byte-identical to the real tabplot in 24 random cases; by(), separate(), frame(), recast(), bar#() are not supported and give a clear error). Exporting a graph from a batch do-file needs an absolute path: the relative path is resolved against the log directory (`PWD`), and a failed PNG export shows as `--Break--`. `cscripts/test_no_ssc_install.do` fails if a new `ssc install` sneaks in. The harness no longer needs the
  seeded PLUS for these commands (it is harmless). Do not reintroduce `ssc install` in core code. Mata trap met
  on the way: a one-line `mata: for (...) { ... }` is "invalid expression" in Stata (braces need separate
  lines), so loops inside an ado must be vectorised or live in a compiled function.
- **`quietly` hides `display as error` messages**, so `capture quietly cmd` leaves rc 999 with no explanation
  in the log. The harness times `capture quietly cmd` and, only for a quick failure, reruns it with output on
  to read the message. `set output error` is not a substitute (it changed timings).
- **Stata `-e` puts the batch log in the directory named by the `PWD` environment variable**, not the process
  cwd. Launching from Python with `cwd=d` but an inherited PWD wrote `audit.log` into the repo root and the
  do-file was not found. Set `env PWD=d` as well.

## Native combinatorial kernels (`native/nwcomb.h`, `nwcomb2.h`): things that cost time to find

- **Mata `sort()` on one key breaks ties at random**, using the random-number stream, so the result depends on
  the RNG state at that moment (confirmed: the same 12 numbers sorted after `rseed(1)`, `rseed(2)` and after
  100 x 100 `runiform()` give three different orders of the tied rows). `Factions()` seeded its partition from
  `sort((1::n, deg), -2)`, so `nwfactions` gave different partitions on identical calls whenever two nodes had
  the same degree, and no old-vs-new comparison could be exact. Sort with a second key (`(-2,1)`: node number)
  whenever ties are possible and the order matters.
- **`_nwsyntax` clears `r()`.** In a cscript, read `r(...)` into a local or Mata variable before the next
  `_nwsyntax`; `st_numscalar("r(x)")` then returns a 0x0 void and the assertion fails far from the cause.
- **`st_numscalar()` of a scalar that does not exist returns a void, not a missing**: assigning it to a vector
  element is a conformability error. `nwg_scalar()` wraps it.
- **`strofreal(x)` without a format keeps 9 significant digits** (`nwmotifs` cut every count above 999,999,999,
  i.e. from about 800 nodes on, when it passed them through `st_local`). Use `strofreal(x, "%21.0g")`.
- **Stata's `comb(n,k)` is not exact** (floating point via gamma functions); compare counts with an integer
  product in a cscript. A network built with `nwfromedge` has as many nodes as distinct ids in the edge list,
  not the largest id you meant.
- **A Stata session keeps the plugin it loaded first.** `nwg_comb_ok()` probes the plugin once per session
  (external scalar `nwg_comb_state`: `.` = not probed, 1 = kernels available, 0 = use the Mata code); a
  cscript sets it to 0 to run the Mata reference and back to `.` afterwards. After rebuilding the plugin start
  a new Stata process (`rm` the file first, never `cp` over a loaded one). A stale `nwgraph_macos.plugin` in
  PLUS shadows the repo's one (the probe then finds no kernels and silently uses the slow Mata path).
- **Why the cohesion kernel may reorder flows but not change results:** the value of a maximum flow and the set of
  nodes reachable from the source in its residual graph do not depend on the order of the augmenting paths, so
  the C search (bidirectional BFS, early stop at the current minimum) returns the same minimum, witness pair and
  cutset as the Mata one; what does depend on order is only *which* equal-valued pair is found first, and the
  loops visit the pairs in the Mata order. A block certified by the parent's `k`-component step carries its exact
  connectivity and witness pair into the next level (the target search that ran to the end is the same query
  sequence as the plain connectivity search).
- **The n-clan search prunes**, it does not enumerate-then-filter: a branch is dropped when a member of `R` is
  farther than `n` steps from the newest member inside `R` + candidates (distances only grow in the subsets a
  clan below the branch can be). The scratch distance array must be all `-1` between uses; `clan_ok()` once left
  it dirty and the pruned search lost clans (found by the exact old-vs-new comparison, not by the size tests).

## Equality tests against an old implementation: set the sort seed, and do not trust `merge` order

Stata's `sort` (and so `merge`) breaks ties in a random order controlled by `set sortseed`. Two runs of the same
command can list rows with equal keys in a different order, which made old-versus-new comparisons of
`nwtoedge` with node attributes and of the Pajek/UCINET/GML exports look like failures. Set `set sortseed` before each
network in a comparison script, and where the order of a file matters sort explicitly (the exports now sort by alter
label, then ego label). Also: a native-plugin kernel that must reproduce Mata arithmetic bit for bit needs
`-ffp-contract=off` (see `native/Makefile`), otherwise fused multiply-adds change the last digits.

## Native plugin algorithm codes: keep the ranges apart

`native/nwgraph.c` dispatches on the first number of the argument string. 1-2 are betweenness and BFS distances,
3-9, 22-31, 34-39 and 99-100 belong to the combinatorial kernels (`comb_handles()`; use 40 and up for the next kernel), 20 is the vertex-connectivity search
(nwkcomponents) and 21 the Kamada-Kawai iterations (nwplot layout(kk)). A range test such as 3..100 in one
feature swallows the codes of another; when adding a kernel, pick a code outside every existing range.
A Mata `v[p] = vals[g]` with a single distinct value fails (a 1 x 1 matrix cannot be indexed by a vector): guard the scalar case.

## Stata inserts a blank into long option values: never pass node labels through an option string

`syntax ..., labs(string)` (and any `command, opt(`longmacro')`) cuts a value longer than 5,292 characters: a blank is
inserted into every 5,292nd character, so a label list for 900+ nodes ("n1,n2,...") comes out with names such as
`n1 067`. The symptom is not an error: the new network has nodes the dataset does not know, `_nwdatasync` merges
and APPENDS rows (a 5,000-node network gives _N = 5,004), and a later command that needs `_N == nodes` fails
(`nwhierarchy`: "number of selected observations must match dimension of mymat"). Found at 5,000 nodes; the same
bug sat in every command that forwarded `r(labs)`/`labs` to `nwset`. Pass the names in a Mata variable instead:
`nwset ..., nodenames(<mata vector>)`; `nwrandom ..., nodenamesmata()`, `nwreplacemat ..., labsmata()` are the
forwarding options. Test: `cscripts/test_scale5k.do`. Remaining paths that still use `labs()` with a macro:
`nwexpand, network()`, `nw2set`, `nwimport` (user supplied lists; keep them below 5,000 characters or call `nwfromedge`).

## Algorithm codes 22 and 23 (triad balance, bipartite matching); kernel version 3

`native/nwcomb2.h` has `comb_balance()` (code 22) and `comb_matching()` (code 23); `comb_handles()` lists them and
`NWCOMB_VERSION` is 3. Mata asks `nwg_comb_version()`: a plugin older than 3 (Linux and Windows until CI rebuilds them)
keeps the older Mata code of `calculate_balance()` / `calculate_bipartite_matching()`. `comb_matching()` is an exact
port of the dense Edmonds-Karp (residual arcs visited in ascending node number, the augmenting path ends at the first
discovery of the sink), so it returns the same matching, not just the same size. To force the Mata path in a test,
set the external `nwg_comb_state` to 0 (see `cscripts/test_scale5k.do`).

## Equality checks of `nwdropnodes` / `nwkeepnodes`: the order of the dropped rows is not stable

The rows of dropped nodes stay at the end of the data (attributes missing) and their order depends on `set sortseed`
state, i.e. on how many sorts ran before. Compare the first `r(nodes)` rows by position and the rest as a sorted set.

## Algorithm code 24 (Louvain communities); kernel version 4; Louvain bug that hid from small networks

`native/nwcomb2.h` has `comb_louvain()` (code 24; `NWCOMB_VERSION` 4, `nwg_comb_version() >= 4` in Mata). It is an exact port of
the corrected Mata `Louvain()`: same visiting order, candidates in ascending community number, a move needs a gain larger by
more than 1e-12, communities numbered in ascending order of their old numbers. The old Mata code counted the node's own
loop (the weight inside a super-node, present from the second level on) as a tie to its own community, so super-nodes never
moved and the aggregation levels merged nothing: modularity was fine for ~1,000 nodes (the first level alone found 30
communities) and collapsed above ~1,500 (3,000 nodes: 1,311 communities, Q 0.07; the right answer is ~14 communities,
Q 0.18). No small-network test could see it because the first level already looked plausible. When you write a graph
algorithm that aggregates, check the number of communities and Q at 3,000+ nodes against an independent computation.
`cscripts/test_scale10k_louvain.do` compares native and Mata on 40 random networks and recovers a planted partition.

## `tabulate` and `matrix rownames` stop at about 1,000 groups

`tab x, matrow() matcell()` fails with r(134) ("too many values") above 1,000 distinct values in Stata/BE, and a row-name
list of thousands of tokens exceeds the command-line limit. `nwcomponents` (sparse networks have thousands of components) and
`nwcommunity` failed that way after the result was computed. Count in Mata (`sort`, `panelsetup`) and set row names with
`st_matrixrowstripe()`; tabulate for display only when there are at most 1,000 groups. Mata `sort(x, -1)` of a size table breaks ties
randomly: sort by `(-1, 2)`.

## Mata traps met in stage 2

- A function that declares `external real scalar x` CREATES x (as a missing value) when it does not exist: test existence with
  `findexternal()` first (a threshold function returned `.` and silently switched an optimization off).
- `colvector :+ rowvector` is a conformability error in Mata (only vector with matrix broadcasts): build the matrix with `J()`.
- `v[a][b]` (chained subscripts) is not allowed; a one-line `{ ...; ... }` inside `mata ... end` of a do-file is "invalid expression".
- The harness runs the checks after `quietly timer list`, which replaces `r()`: the command's results are kept with `_return hold`
  and put back with `_return restore, hold` before each check line.
- `strofreal(x)` of exact counts: compare with integer arithmetic (6 * C(n,4) = (n(n-1)/2)((n-2)(n-3)/2)), a division by 24 is not exact.

## Two-mode networks are dense by definition: 15,000 nodes cost 7 GB

`clean_matrix_2mode()` used to compare an n x n STRING matrix of modes (10 GB at 15,000 nodes); it blanks the same-mode cells in place
now. The cleaned two-mode matrix still holds missing cells, so every two-mode command works on the dense matrix (10,000 + 5,000 nodes
peak at 7 GB). `nw2toedge` without `compress` lists every pair of nodes of the two modes and is refused above 50,000,000 rows.

## The audit recipes of stages 0 and 1 measured the wrong thing in two places

`nwset from to, name(x)` is the MATRIX form (two variables = a 2 x 2 matrix) and took 0.05 s at every size; the edge-list form is
`nwset from to, edgelist name(x)`. `nw2fromedge` was fed `to` in 1..N, i.e. N + N nodes, not N + N/2. Both recipes are corrected in
`tools/scale_audit/spec.py` (a recipe that "passes" at every size deserves a look at what network it actually built).


## Scaling audit, stage 3 (20,000 nodes): what cost time to find

- **The peak memory of a harness row includes the correctness check.** `/usr/bin/time` measures the whole Stata process: the
  generator, the timed command and the check that follows. Several rows of the first 20,000-node run said MEMORY_KILLED for
  commands that had finished (`nwgeodesic` 49 s, `nwreplacemat`, `nwtranspose`): the check built the tie index of a dense
  3.2 GB result. The harness now prints `NWAUDIT_CMD_RC` when the command returns, reports a kill after that as OK with
  `correct = UNCHECKED (the check exceeded the memory cap)`, and `nwa_net()` counts the ties of a big dense result row by row.
  A kill before `NWAUDIT_SECS` is a real kill of the command.
- **Mata `sum(M :== .)`, `sum(M :!= 0 :& M :!= .)`, `edge' ...` on an n x n matrix each hold one n x n temporary per operator**
  (8 bytes a cell: 3.2 GB at 20,000 nodes). `missing(M)` counts the missing cells without a temporary; a row-by-row loop
  (`for (i...) sum(M[i,.] :== ...)`) replaces the others. `x = y` of an n x n matrix is a copy: `swap(x, y)` moves it
  (`ensure_dense_built()`, new `set_edge_take()` used by `nwset`). The old dense `build_sparse_index()` held the matrix, its
  copy, a mask and two more temporaries (four matrices) just to find the non-zero cells.
- **`selectindex(col :== j)` without a match is a 0 x 1 matrix, so `cols(idx) > 0` is true.** `edge_weight(i, j)` indexed
  `idx[1]` of it and stopped with a subscript error (swallowed by a `capture`: `nwvalue` returned `.` for every pair without a
  tie once it used the sparse index). Test `rows(idx) * cols(idx) > 0`.
- **A Mata function that assigns to its argument changes the caller's variable.** `rep_EIvar()` of `nwmixing` did
  `net1 = (net1 :!= 0)` on `*netobj->get_matrix()`: after `nwmixing, permutations()` a valued network held only its 0/1
  pattern. The same file's `rep_EIattr()` read `net1 != .` (no colon: ONE comparison, true) so the missing diagonal counted
  as ties in every permutation of `nwtabulate, attribute()`. Both fixed; every `:`-less comparison in a Mata one-liner is
  worth a look.
- **`rdiscrete()` accepts at most 10,000 probabilities** ("exceeded maximum table size of 10000", r(3300)); `nwpref` used it
  with a vector of n probabilities and stopped above 10,000 nodes. Above that size a pick proportional to the degrees is a
  uniformly chosen end point of the ties made so far.
- **Quadratic code that looked like bookkeeping**: `update_nodesvar()` compared all pairs of variable names (9 s at 10,000
  nodes, on every `nwnoderename`), `build_edge_value_matrix()` searched the list of all nodes for every tie
  (`nwset, time()` did not finish at 20,000 nodes), `nw_community_denserelabel()` searched all communities for every node,
  `nwattime` walked all n^2 cells in Mata. A run of "OK slow" rows that quadruple from 10,000 to 20,000 nodes is the
  signature.
- **A command that builds its result with `nwset, mat()` holds three n x n matrices at once** (the caller's, the copy for the
  network, the one inside `set_edge()`); now two. `nwsym`/`symmetrize()` of a dense matrix held five; it works pair by pair
  above 2,000 nodes. `nwname` called `sum(M :== .)`, which held a third.
- **Random generators**: `runiform(r, c)` fills row by row, so drawing the rows in blocks gives the numbers of one big call
  (this keeps `nwrandom, prob()` identical to the matrix version at any size). `nwrandom, density()` shuffled all n^2 cells;
  above 5,000 nodes the positions of the ties are drawn directly (a different stream, the same distribution); up to 5,000
  nodes the old shuffle runs, so earlier seeds still give the same networks.
- **A prefix `external` declaration creates the external** (see stage 2): `nw_sparse_min_nodes()` reads the test switch
  through `findexternal()` and a pointer, without declaring it.
- **`nwclique` stored every maximal clique, size 1 and 2 included**, as a row of n zeros and ones: a sparse network has about
  as many maximal 2-cliques as ties, 100,000 rows of 20,000 numbers (77 s at 10,000 nodes, killed at 20,000). Only the
  cliques of the asked size are kept now (0.9 s and 2.9 s).
- **A Mata `sort()` / `uniqrows()` / `order()` advances the state that breaks ties in the Stata sorts that follow** (the random-number stream
  itself is not touched: `runiform()` after it is the same). The visible effect is the order of the data rows that belong to no node
  (the leftover rows when a smaller network follows a larger one): the old-versus-new comparison of `nwrandom` and `nwnoderename` differed
  in `_nwnode[10..22]` after `update_nodesvar()` got a `uniqrows()`; the hash version of the duplicate test leaves them identical. In a
  comparison script compare those rows as a sorted set (see the `nwdropnodes` entry) or avoid a sort on a path every command takes.
- **The generator `nwpref` picks from the ties made before the new node**: a stub list that grows while the node picks lets the node pick itself
  (found by `test_scale20k.do` counting the ties of a 12,000-node network).
- **Plugin and Mata must agree on the call**: the block call of the distance kernel (`2 n directed nties source nblock`) is used only when
  `nwg_comb_version() >= 5`; an older plugin ignores the extra number and would fill one column only, silently. Rebuild the plugin
  (`rm`, then `make -C native macos-nwgraph`) BEFORE running anything that loads the new `unw_core.do`; the harness picks up files the moment they
  are edited, so do not edit the worktree while an audit runs (a run in the window between the edit and the rebuild had to be discarded).

## Scaling audit, stage 4 (100,000 nodes): what cost time to find

- **`encode` stops at 65,536 distinct strings.** `nwcompressobs` tried `encode` on every variable and, when it failed, compared the
  variable with `.`: for the node labels of a network with more than 65,536 nodes that is a string compared with a number
  (r(109) "type mismatch"). `nwdropnodes`, `nwkeepnodes`, `nwdrop`, `nwkeep`, `nwsubset` and `nwreplace` all end in
  `nwcompressobs`; none of them worked above 65,536 nodes, and the audit showed the failure only as "OTHER_ERROR" with a late
  re-run message ("Network dn already exists"): the first run had created the network, the second showed the error that does not
  say what failed. Test strings with `confirm string variable`, never with `encode`. Look for the same pattern in `nwexpand`
  (`encode` of a string attribute) before trusting it above 65,536 distinct values.
- **A quiet re-run hides the first error, a noisy one can hide the message of a guard.** `display "{err}..."` inside `quietly` prints
  nothing (the guards of stage 3 were called outside `quietly`); `display as error "..."` always prints. `_nwdenseguard` and
  `_nwtimeguard` use `display as error`.
- **`nwset, time()` and `interval()` built n x n matrices of times** (80 GB each at 100,000 nodes; killed at 20 GB before the
  command even started, so the audit row of `nwattime` said MEMORY_KILLED for a recipe whose *pre* step was the culprit). Above
  2,000 nodes the times are kept as a list (ego, alter, value) sorted by ego and alter (`build_edge_value_triplets()`,
  `nw_triplet_values()`, flag `timesparse`); `get_edge_time()`/`get_edge_start()`/`get_edge_end()` then return that list, not a
  matrix. Any new reader of those three getters must test `get_time_sparse()` first. Two-mode temporal networks keep the matrices.
- **A Mata function that uses a class must come after the class definition in `unw_core.do`** ("function ... not declared in
  class" otherwise); `nw_set_temporal_values()` therefore sits next to `nw_ties_only()`, not next to `build_edge_value_matrix()`.
- **`keep_nodes()`/`drop_nodes()` called `ensure_dense_built()`**, so every `nwdrop ... if` of a large network failed with the dense
  refusal; a network held as stored ties is now renumbered tie by tie. Compare with the dense route by calling `get_matrix()` first
  (it makes `edge_dense_built` true).
- **`value_counts_to_vars()` has a 2,147,483,647 limit that only `tabulate [fweight=]` needs.** `nwrecode` only sums the counts and
  passes `fwlimit = 0`; `nwtabulate` writes the table itself above the limit. Do not move the check back into the Mata function.
- **Time guards use measured rates, not a theory.** `_nwtimeguard` (model `bfs`: seconds = nodes x 2 x ties / rate; model `power`:
  seconds = base x (nodes/20000)^exponent). The rates come from the 20,000-node run (closeness 8.1e8 tie visits per second) corrected
  by the single 100,000-node run that was allowed 1,500 seconds (302 s, rate 6.6e8: cache misses). If a command gets faster, change
  the rate in the command's `_nwtimeguard` call, nowhere else. Limit: `nw_max_seconds` in `unw_defs.ado` (120).
- **A recipe whose argument is the n x n matrix cannot be guarded** (`nwdyadprob, mat(J(N,N,.01))`: Mata builds 80 GB before the command
  starts); the recipe is capped at 20,000 in `spec.py`.
- **`pgrep -f run_audit` finds the shells that wait for it.** A wait loop `until ! pgrep -f run_audit...` never ends while another
  session's wait loop (whose command line contains the same words) exists; match `ps aux | grep "[r]un_audit.py --sizes N" | grep -v zsh`.

## `mata mlib index` does not persist: a library installed by net install can be missing from a session's Mata library list

Stata builds its list of Mata libraries (.mlib) once, early in a session; `mata mlib index` rebuilds it for the running session only
and nothing is saved. A library that `net install` put into PLUS/l/ can be absent from the list (`mata mlib query` shows `lnwcommands`
but not `lnwsaom1, lnwergm, ...`). The first Mata call then stops with r(3499) "<function>() not found", and a Mata block that mentions a class of
the library stops the whole ado file with r(3000) "class ... undefined (error occurred while loading ...)". Running `mata mlib index`
by hand "fixes" it for that session only, which hid the bug in every manual test.
- Every entry program of the model packages starts with `_<pkg>_libcheck` (which runs `mata mlib index` once when a library function is not visible); do not
  call Mata before it.
- A **file-scope** `mata:` block in an .ado file is compiled when the file is auto-loaded, i.e. before any program of the file runs:
  `_<pkg>_libcheck` is therefore also called at file scope (`capture quietly ...`) in front of such a block.
- Reproduce: `SMOKE_STALE=1 tools/smoke_fresh_install.sh [core_dir model_parent_dir]` builds exactly this state (the session's Mata
  index is made while only the core library is visible). Without `SMOKE_STALE` a plain new session usually finds all libraries,
  which is why a simple "install, restart, run" test passes.
- `nwinstall, all` and `nwinstall, models` run `mata mlib index` after installing; the model packages do not rely on it.

## Algorithm codes 26-28 (clustering, triad census, eigenvector centrality); kernel version 6; wired from the ado files

`native/nwfast.h` (included by `nwcomb.h`, `NWCOMB_VERSION 6`) hosts the kernels of `nwclustering` (26), `nwtriads` (27) and `nwevcent` (28).
- **The glue lives in the .ado files, not in the Mata library** (kept so for these kernels; since the "matafast" work the library may change, but every change forces new nwsaom and nwergm
  releases, see RELEASING.md "Whenever the core Mata library changes"). Each ado has a file-scope `mata:` helper (`nw_fastclust()`, `nw_fasttriads()`, and a branch in `nw_evcentrality()`) that calls the public
  `nwg_comb_version()` / `nwg_comb()` of the library and returns an empty matrix when the kernel is missing (plugin generation < 6, status != 0, wrong shape);
  the ado then runs the old Mata method. Mata functions defined in an ado file are private to that file (`mata which nw_fastclust()` says "not found" from
  outside; `program dir` lists them as `nwclustering.nw_fastclust()`), so a test cannot call them: call `nwg_comb(26, ...)` directly or compare through the command.
- **`global NW_NOFASTKERNELS 1` forces the Mata route** (empty = native). The helpers read it with `st_global()` on every call; `cscripts/test_fastkernels.do` uses it to compare both routes.
- **`generate()` variables of `nwclustering` and `nwevcent` are floats by default**: an old-versus-new test that compares them only compares to about 1e-7. Pre-create a `double` variable and pass `replace` (nwevcent keeps its type), or compare the kernel output.
- **The Mata triad census is not defined for self-loops** (the loop makes a node its own connected neighbour): `nw_fasttriads()` hands such networks to the Mata census and the results stay as they were. Its 003 count is `n(n-1)(n-2)/6 - sum`, which can be off by one unit in the last place; the kernel's is the exact integer, so compare with a tolerance of 1e-6, not `==`.
- **Equality of nwevcent with the Mata iteration is bit for bit** because the C kernel sums in the same order and `-ffp-contract=off` forbids fused multiply-adds (largest difference measured over 80 networks: 0).

## A Stata option declared as lowercase `noxxx` in `syntax` sets the local `xxx`, not `noxxx`

`syntax ..., noopen` makes Stata treat `noopen` as the negation of an option `open`: the local `open` is set (to `open`) when the option is absent and cleared when it is given, and the local `noopen` is always empty. `nwmovie` tested `"`noopen'" == ""` and so opened the viewer even with `noopen`. Declare it as `NOOpen` (capital letters mark the minimal abbreviation and keep `noopen` as the option name) as `nwplot` does.

## Two-mode networks in edge lists: `nwtoedge, compress` used to keep the missing within-mode cells

The cleaned matrix of a two-mode network holds a missing value for every pair of nodes of the same mode; the generic `nwtoedge, compress` code drops zero rows only (`abs(.)` is missing, not 0), so it kept all of them. `nwtoedge` now hands a single two-mode network with `compress` to `nw2toedge` (between-mode ties only), and `nwsave` makes the tie list of each network separately when the file holds a two-mode network (stacked, a row carries the value of its own network only; `nwuse` uses the value variable as the weight and ignores missing). The `_dta[nwtoedge_nodes]` isolate list must be cleared when several networks are stacked, or `nwuse` adds the other network's nodes to each network.


## Algorithm codes 29-31 (nwburt, nwconstraint, nwsimmelian); kernel version 7; `native/nwbrokerage.h`

Same pattern as 26-28 (glue in the .ado files, `NW_NOFASTKERNELS`, empty matrix = fall back). Things that were not obvious:
- **A static helper name in a new header can clash with `nwcomb2.h`** (`cmp_long` is already there): prefix helpers (`brk_`) so that several kernel headers can be merged.
- **The big cost of `nwconstraint` at 100,000 nodes was not the kernel** (0.9 s) but `_nwsetsparse` / `set_edge_from_triplets()` in the Mata library (10 s for 11 million cells: two key sorts and, for the directed network, the sort for the in-neighbour index). Since the matafast change the kernel's ascending list is not sorted again and the in-neighbour index is built when something asks for it (see "Mata library speed-ups" below).
- **Mata's `order()` is not stable** (see the comment in `set_edge_from_triplets()`), so the Mata `calculate_constraint_triplets()` adds equal cells in an unspecified order; the kernel adds them in the order of the tie list. Differences are 1e-16 relative, never more.
- **A kernel result of 0 rows is legitimate** (`pub_result(0, 0, c)`): `nwg_comb()` then returns `J(0, c, .)`; the failure signal is `J(0, 0, .)` (zero columns). Test `cols()`, not only `rows()`.
- **Kernels that return fewer rows than allocated** must set `g_res_rows` to the real count before the fetch call (it copies `g_res_rows` rows).
- The `nwburt` hierarchy is missing for a node without ties and 1 for degree 1 (log 1 = 0); the kernel returns a missing flag in column 5 because plugin results are plain doubles.

## nwburt on valued networks: kernel 40, plugin generation 9 (2026-10-25)

- Before this change a valued network went through the formulas of a binary network with the weights inserted (kernel 29 / `calculate_burt()` / the dense `dyadicredundancy()`), giving negative effective sizes (note that Burt's constraint itself can legitimately exceed 1 for a node with strong indirect paths; igraph agrees). Kernel 29 and the Mata routines are unchanged and are still the route for networks that are not valued (so every number printed for an unvalued network is byte-identical) and for `nwburt, binary`, which first keeps the positive ties and sets them to 1.
- Weighted means "the network has the Valued flag" (the rule of all commands with a weighted form in R; `binary` ignores it), not a property of the values; `nw_burtkind()` in `nwburt.ado` only refuses negative or missing values and decides the `binary` clean-up. Negative or missing values are refused.
- Kernel 40 (`native/nwburtw.h`) follows Burt and igraph: a_ij = z_ij + z_ji over all contacts, so a directed valued network is symmetrized, but a directed network that is not valued is still computed from outgoing ties (kernel 29, the old documented convention; igraph differs for it). Do not "fix" one without the other: it changes the printed numbers of the directed Lazega networks in the book. Contacts are the nodes with a_ij > 0, the sums run over contacts only (influenceR::constraint also sums over non-contacts and differs), isolates give 0 (igraph: NaN), degree 1 gives hierarchy 1.
- Weights are stored in single precision by `nwset`: a test fixture with weights like 5.552 differs from R in the 9th digit; use multiples of 1/64 (tools/verify_burt.R does).
- No Mata fallback by design: with `NW_NOFASTKERNELS` or a plugin older than generation 9 a valued network is an error. Linux and Windows plugins of generation 9 come from CI; until then `test_burt_valued.do` skips (prints SKIPPED).
- `nwconstraint` (kernel 30, dyadic constraint network) still takes the tie values as they are; it was not part of this change.

## Algorithm codes 34-35 (PageRank, maximal cliques) and the k = 2 block search; kernel version 8

`native/nwfast2.h` (included by `nwcomb.h`, `NWCOMB_VERSION 8`) hosts the kernels of `nwpagerank` (34) and `nwclique` (35); the glue is a file-scope Mata helper
in each ado (`nw2_fastpr()`, `nw2_fastcliq()`), the same pattern as codes 26-28 (`NW_NOFASTKERNELS`, empty answer = old Mata route).
- **`st_matrix()` is quadratic in the number of columns**: storing a matrix of any number of rows costs 0.15 s at 10,000 columns, 0.7 s at 20,000, 3.4 s at 40,000 and about 45 s at
  100,000 (measured with `J(1, c, 0)` and `J(10, c, 0)`, the same time). `nwclique` and `nwkcomponents` store one column per node (`r(clique_matrix)`, `r(kcomp_matrix)`), so
  at 100,000 nodes that call is the whole running time once the search is native. It cannot be avoided without changing the result matrices (a transposed or one-row matrix costs the same); do not look for the time in the kernels. Both commands have the option `nomatrix` (as `nwnclique`): no matrix is built or stored, the per-node variable and the count are the same, and `nwclique` then gets them from the kernel's (clique, node) list without the cliques-by-nodes matrix.
- **Algorithm 20 (`kconn_search()` in `nwgraph.c`) has a second route for target 2** (`kconn2_search()` in `nwfast2.h`): for target 2 the flow of a non-adjacent pair is 0 (different
  components), 1 (no common biconnected block) or 2 (a common block), so one depth-first search with an edge stack answers all n queries; the queries are walked in the order of the flow
  search (node order for v0, then the pairs of the neighbours of v0 in list order) and the first below 2 is reported, so `(minflow, best_s, best_t)` is identical when the connectivity is
  below 2. It is inside the plugin, so `NW_NOFASTKERNELS` does not switch it off; compare with `fast_min_cut_search_edges()` (Mata) or with the generation 6 plugin. A self-loop in the arc
  list sends the call to the flow search.
- **The cliques kernel returns (clique number, node) pairs, not a dense matrix**; the helper builds the K x n matrix of 0/1. Order of the rows = order of `BronKerboschSparse()`, because the
  pivot (first node of P then X with the most neighbours in P), P (ascending), X (insertion order) and the branch order are reproduced. P is kept ascending with tombstones and X by insertion
  position (a stamp array with an undo log), so intersections with N(v) walk the shorter side: the top level of a sparse graph is O(sum of degrees), not O(n^2) as in Mata.
  A stored self-loop is handed to Mata (status 3).
- **The random generators were looked at and left alone**: `nwrandom prob()` draws n^2 uniforms to keep the seed-to-network mapping (66 s at 100,000 nodes, all drawing), `nwsmall`
  interleaves the draws with the rewiring (4.9 of 7.4 s at 100,000 nodes), `nwring` and `nwpref` draw almost nothing (0.02 and 0.06 s of 1.4 and 1.2 s: the rest is building the network).

## Mata library speed-ups ("matafast"): things that cost time to find

Measured first (Mata timer, 100,000 nodes, 1 million ties): the loops over the nodes (row pointers, `csr_rows()`) cost 0.03-0.07 s each; what costs is `order()` (0.25-0.6 s per million keys, 7 s for 11 million), `asarray` (0.5 s for 100,000 names), Stata-side `merge`/`stack`/`egen group`, and `preserve`/`merge`/`gsort` in `_nwdatasync`.
- **`set_edge_from_triplets()` skips the sort when the key (ego, alter) is strictly ascending** (the kernels, `nw_triplets_lastwins()` and `symmetrize_sparse()` hand over such lists); a strictly ascending list has no duplicates and the sort would return the identity. The row pointers come from `nw_rowptr()` (panelsetup, no loop; a list that is not ascending keeps the loop).
- **The in-neighbour index of a directed network is built on demand** (`rev_pending`, `ensure_reverse_built()`), because it needs one more sort of all ties. Code that reads `rowptr_in`/`colidx_in`/`edgeid_in` directly must call `ensure_reverse_built()` first (or go through `neighbors_in()`, `degree_in()`, `get_indegree()`); `build_sparse_index()` still builds it at once.
- **`panelsum()` does not skip missing values, `sum()` does**: `get_outdegree()`/`get_indegree()` use panel sums only when `cweight` has no missing value (the sums are then bit-identical to the loop of `sum()` calls: checked on 20,000 random groups).
- **`_nwdatasync` was a no-op fast path for years**: the early `check_signatures()` call compared `is_2mode()` (the string "false", never empty) with "" and so never exited. Now the two cases that make the merge pointless are handled directly: the data hold exactly the node names in node order, or the dataset is empty (what `nwfromedge`, `nwset` and the generators leave): the indicator variable is created, nothing else changes. Everything else (other row counts, blank or long names, two-mode, a sorted dataset, `force`) still takes the preserve/merge/gsort route, because the order of rows that belong to no node is decided there. `_rc` is reset by a succeeding `capture confirm number 0` (neither `set more off`, `gen` nor `count` resets it at the top level of a do-file).
- **`nwfromedge` builds the node dictionary in Mata** when the identifiers are integers within +-16,777,216 without missing values (table lookup, no sort); the Stata route (stack, egen group, collapse, two merges) stays for anything else and for `noclear`. A row with one missing identifier declares the other one as a node without a tie (an isolate row, since 3.19.0; before, the Stata route kept it as a corrupt tie with a missing end, which gave wrong arc counts, `r(3200)` in the dense build, `r(3301)` in `nwconstraint` and plugin crashes). A missing identifier sends the whole list to the Stata route, which drops missing ids from the dictionary and rows with a missing end after the merges (`test_edgelist_isolates`).
- **Mata `order()` ties are not reproducible** (two identical calls give different orders), so only tie-free outputs can be compared bit for bit between old and new library; the equality harness compares lists of unique keys.
- `update_nodesvar()` uses one `sort()` of the names for networks of more than 5,000 nodes (the hash costs 0.5 s at 100,000); small networks keep the hash on purpose (a Mata sort advances the state that breaks ties in later sorts).


## Every Mata `sort()` / `order()` on a key with ties, and Stata's `sort`, breaks ties by the random-number state (audit 2026-10-25)

Tested: Mata `sort(M, -1)` / `order(x, 1)` on equal keys and Stata `sort g` / `gsort -g` give a different order of the tied rows under each `set seed`. Whenever the order of the tied rows reaches a result, a stored matrix, a file or a plot, add the row number (or the id) as a last key: `order((x, (1::rows(x))), (1, 2))`, `sort(M, (-1, 2))`, `sort a b _n`-style with a stored running number, or Stata's `sort ..., stable`. The sorts of a value column alone, sorts whose tied rows are identical, and sorts followed by `panelsetup()`/`uniqrows()` need nothing. Fixed in 3.4.x: the size tables of `nwkcore`, `nwmodularity`, `nwconcor`, the component order of `nwplot`, the layered layouts of `nwplot`, `nwmovie` events, `nwspectral` repeated eigenvalues, `nwplotmatrix, group()`. Test: `cscripts/test_ordfix.do`. The same hazard sits in `unw_core.do` at no place found (all 75 calls checked, list in the book notes).
## Undirected signed networks: list each tie once and let nwfromedge add the other direction (fixed after 3.4.0)

`nwsym` mode `max` treats "no tie" as 0, so -1 loses against the absent direction. Up to 3.4.0 that made `nwsave` then `nwuse` (and `nwfromedge ..., undirected` or `nwimport` with `forceundirected` on a list with each tie once) turn all negative ties into 0, and `nwbalance` reported everything as balanced. Now `nwfromedge` with `undirected`/`forceundirected` first adds the missing reverse direction with the tie's own value (`nw_fromedge_mirror()` in `nwfromedge.ado`), `nwuse` passes `undirected` for undirected networks and `nwimport type(edgelist) forceundirected` does too; no change in the Mata library. `nwsym` itself is unchanged on purpose (a directed matrix symmetrised with `max` still compares -1 with 0), and `nwimport` of a matrix with `forceundirected` uses that same `nwsym`. `nwimport type(gml)` does not read tie values at all (separate limitation). The data files of `senate93`, `senate114`, `gahuku` hold each tie once; older files with both directions load identically (`cscripts/test_signfix.do`).

## The Valued flag is set at creation; do not re-derive it from the values

A network is valued because of how it was created (`nwfromedge` with a value variable, an import with tie values, `nwset` from a matrix with a value other than 0 and 1, `nwset, valued`, a saved flag read by `nwuse`), not because of its values. In `unw_core.do` `build_sparse_index()` therefore only turns the flag ON (a network with a value other than 0 and 1 cannot be binary) and never off; `set_valued()` is the only way back, used by `nwdichotomize` and `unvalued`. A command that builds a network from edge-list variables with a value variable (as `nwcollapse` does internally) must set the flag itself afterwards (source flag, or `check_valued()` if values were created), otherwise `nwfromedge` marks the result valued. Defaults of the measures that have a weighted form in R follow the flag (`binary` ignores it); internal callers that need the binary measure (`nwplot`, `nwsummarize`, `nwreach`, `nwutility`, `nwkatz` without `walks`) pass `binary` explicitly. Strengths are stored as double (`nwdegree`, `nw2degree`) only on a valued network; a binary network keeps float. Mata names are limited to 32 characters (`calculate_bipartite_matching_weighted` does not compile, `calculate_matching_maxweight` does).

## The two-mode flag is set by declaration only, and `nwreplacemat` does not carry it (twomodesupport)

A two-mode network is two-mode because it was declared (`nwset, twomode|bipartite`, `nw2fromedge`, `nwfromedge, twomode`, `nwimport` of a file with modes, `nwuse`). Nothing works the flag out from the ties. Three traps that cost time:

- **`nwreplacemat` rebuilds a network and sets neither the flag nor the modes.** `nwdropnodes` (and so `nwkeepnodes`) went through it and returned a one-mode network for years, while the help said "mode assignments are preserved". Any new command that rebuilds a network with `nwreplacemat` or `_nwsetsparse` must put back `set_2mode(1)`, `set_modes(...)` and the level labels (`set_description_mode1/2`) afterwards, as `nwdropnodes.ado` does. `NWsdef::duplicate`, `extract_subgraph` and `copy_subgraph_into` copy the labels; `set_2mode()` itself cannot check anything because it runs before the matrix is set (use `count_samemode_ties()` afterwards).
- **The commands that cannot work on a two-mode network refuse through `_nw2guard`, never with their own message.** Call `_nw2guard <net>, cmd(<name>)` right after `_nwsyntax` (inside a `quietly` loop write `noi _nw2guard`, or the message is swallowed). A command that offers `onemode` calls it with `allowone `onemode'` and works on the one-mode copy `__nw1m` the helper returns (drop it at the end; `r(copied)` says so). Keep the four fixed wordings of the help files (`Two-mode: yes - / delegated to / same as for the bipartite graph read as a one-mode network / not supported - error 6088`).
- **Mata: `:==` and the other colon operators do not broadcast a column against a row.** `(c :== c')` is a conformability error (3200); build the matrices with `c * J(1, n, 1)` and `J(n, 1, 1) * c'`. A bare expression statement inside a Mata function prints its value (`get_modes()` on its own line in `set_modes_from_labeled_string()` shows the row of modes), so call such methods with `qui mata:`.

Other small ones from the same work: a `syntax` option written `nocheck` becomes the macro `check` (use another name, `skipcheck`); inside an r-class program `return scalar` is not readable as `r()` until the program ends (keep a local); `sna::sedist`, `stats::cor` and `stats::dist` on the incidence matrix are the R references for `nwsimilar`/`nwdissimilar` on two-mode data; the edge list of a two-mode network written by `nwtoedge`/`nw2toedge` is the ties only (`allpairs` for the earlier one row per pair), so tests that count 55 rows for 10 nodes need `allpairs`; `deploy.sh` rebuilds the Mata library with Stata 18, so it must not be used to build (the library is built with Stata 17 by `lib/build.do`).

## `lib/build.do` stopped with r(3499) when no usable library existed (fixed in 3.6.0)

`unw_core.do` calls `unw_defs`, which calls `_nwlibcheck`; with no library on the adopath (a clean checkout, or a library that Stata 17 ignores) the build died in its first line with "The nwcommands Mata library is missing" although it is the build that creates the library. `lib/build.do` now sets `NW_LIBCHECK_OK` for the duration of the build (and clears it at the end). A build of a model package is not affected: it adopts the core library first.

## Plugin generation 10: dispatch lives in the ado files, tests need `asdouble`, no braces in one-line `mata:`

The kernels 43..47 are called from small Mata functions at the end of `nwcommunity.ado`, `nwpagerank.ado`, `nwmatching.ado`, `nwpermute.ado` and `nwbetween.ado` (`nw2_fastbip()`, `nw2_fastprw()`, `nw2_fastmatch()`, `nw2_swap()`, `nw2_fastbtw()`), not from `unw_core.do`: the Mata library did not change, so no lockstep rebuild of the models. Each returns an empty result when `NW_NOFASTKERNELS` is set, when `nwg_comb_version() < 10` or when the kernel fails, and the caller then runs the old Mata method. Keep it so; a gate inside `unw_core.do` would force the lockstep release (C3).
- The native two-mode search and the Mata search cannot give the same partition for the same seed (different generators; the neighbour order of Mata's `order()` is unspecified for equal keys). Test Barber's Q and determinism under `set seed`, not partition equality, except where the optimum is unique (Southern women).
- Tests that read R reference values with `import delimited` get single precision unless `asdouble` is given (a PageRank of 0.118466493568929 came back 4e-9 off). `nwset, mat()` and the variables `nwbetween`/`nwpagerank` generate are single precision too: use multiples of 1/64 as tie values and compare variables with a relative tolerance of 1e-6.
- A one-line `mata: for (...) { a; b }` fails with "invalid expression" (the braces); define a Mata function in a `mata:` ... `end` block of the do-file.
- `nwclear` clears the data in memory as well; build the data after it, and `set obs` after `nwfromedge` (it leaves an empty data set) before a command stores node variables.
- `nwgeodesic` on a valued network above 100 nodes used to fall back to the unvalued search silently (and `nwcloseness` did not pass `force` on). Fixed in generation 10 (kernels 48, 49); an old plugin stops with r(198). An error raised inside `nwgeodesic` after `nwduplicate`/`nwsym` must drop those networks again (the tempname is reused by the next call and fails with a bare r(483)).

## A documented requirement that the code does not enforce: check the help file against the code (nwshared, 3.7.0)

The help file of `nwshared` said "Directed: requires `undirected` to symmetrize first, else an explicit error", but 3.6.0 ran on a directed network without the option and without any message (the type table of the book listed this as a deviation). Since 3.7.0 the command stops with error 198. When a network-types table (website `network-types.md`, the book's `NETWORK_TYPES_TABLE.csv`) says "error" for a case, test the case: `capture noisily cmd ...; assert _rc == N` belongs in the command's test.

## `nw2motifs`: the numbering of motifs and positions is bmotif's, not a canonical one; the dictionary is generated

The ids of the 44 motifs and the 148 node positions are those of `bmotif` 2.0.2, and they are not what one would
derive (for example position 1 is the *column* of the single-tie motif, position 2 the row; motif 2 is one row with two
columns, motif 3 two rows with one column; the motifs of the same size are ordered by the bmotif authors). The table the
kernel uses (`native/nwbmotif_dict.h`) is therefore generated from the R package by `tools/gen_bmotif_dict.R` (it builds
every connected bipartite graph up to six nodes, asks `mcount` which motif it is and `node_positions` which positions its
nodes hold), never typed in. The same ranges of positions per motif are repeated in the Mata block at the end of
`nwmotifs.ado` (`nw2m_dict()`, used for the frequencies, the normalisations and the labels): change both together; the
test compares every motif and every node against the R values, so a mismatch shows. Rows of `bmotif` = mode 1 of the
network. `bmotif` counts *induced* connected subgraphs (a 2 x 2 path and a four-cycle are different motifs, and a set of
nodes is exactly one motif). `bmotif::node_positions` normalises "position" over all nodes of the matrix it is given:
with `level = "all"` that is rows and columns together, which is what `posnorm(position)` does (a position belongs to
rows or to columns only, so the result is the same as per level). `mcount` needs `normalisation`, `mean_weight` and
`standard_dev` given (no defaults in 2.0.2), and its six-node mode needs memory of the order of n^3: the fixture uses a
10-firm subsample of the directors for the six-node comparison.

Two traps met while adding it. (1) `nw2set, mat(A)` takes the *columns* of `A` as mode 1 (the variables of the help file's
"level 1") and the rows as mode 2; to get the rows of a biadjacency matrix as mode 1 pass its transpose (the test does).
`nw2fromedge ego alter` has the ego variable as mode 1. (2) `_nwdeploy` (the manifest generator) rewrites more than the new
command: it re-chunks the `.pkg` files and, because `_nwsyncrows.ado` and `nwqap_p.ado` were in the `.pkg` files but not in
`_pkg_ado.txt`, dropped both (the installed command `nw2degree` needs `_nwsyncrows`). Both are now in `_pkg_ado.txt`; for a
small addition the `.pkg` lines were added by hand, in the order the generator uses, and `versionlog.sh` (rewritten with a timestamp for every file by every run) was left alone.

## Two-mode dispatch (3.8.0): the main command holds the two-mode code, the nw2* name is a thin alias

A command that has a two-mode form of the same concept (`nwdegree`, `nwclustering`, `nwmotifs`, `nwcloseness`, `nwbetween`; `nwcommunity`, `nwmodularity`, `nwsimilar`, `nwdissimilar` already did) uses it on a network declared two-mode; `onemode` forces the one-mode computation. The two-mode code of the first three lives in the main ado file as a second program (`_nwdegree_two`, `_nwclustering_two`, `_nwmotifs_two`, with the Mata block of `nw2m_*` at the end of `nwmotifs.ado`); `nw2degree`, `nw2clustering` and `nw2motifs` check for a two-mode network (error 198 otherwise, as always), keep their old option lists and call the main command. Traps met:
- **`_nwsyntax` overwrites the local `netname` of the caller.** A pre-loop over a netlist that calls `_nwsyntax` (to ask whether all networks are two-mode) must save and restore the list (`local __netlist "`netname'"` ... `local netname "`__netlist'"`), or the main loop sees only the last network (`test_nwdegree` caught it).
- **A dispatching `exit` must reset `_rc`.** The tests assert `_rc == 0` after the command; the stale non-zero `_rc` of an earlier `capture` leaks out of a path that ends with `exit`. End the dispatch (and the alias) with `capture confirm number 1`.
- **`nwbetween` centralisation is computed from the raw scores** (`tempvar __rawbtw`), whatever standardisation the stored variable got; an earlier version divided the scores by the largest possible value first (`twomode`) and then computed the centralisation from them.
- **`onemode` of `nwdegree`/`nwmotifs`/`nwclustering` runs the old one-mode code on the bipartite matrix** (no copy of the network is made, unlike `_nw2guard ..., allowone`): `nwdegree` then counts the ties, `nwmotifs` gives the 4-node census, `nwclustering` 0. `test_dispatch380` compares them with `cscripts/dispatch380_fixture.dta`, made by `dispatch380_makefixture.do` in a tree without the dispatch (3.7.0 plus `nw2motifs`); re-make it there, never in a tree with the dispatch.
- The old note "using nw2degree instead" is gone; the only note left names the options that have no two-mode form and were ignored.
- The help files: the second of the four fixed wordings is now "Two-mode: two-mode form by default ... `onemode` ..." (was "delegated to ..."). The type tables (`website/nwcommands/network-types.md`, the book's `NETWORK_TYPES_TABLE.csv` and `app_network_types.tex`) give these commands the code `N`; the code `D` for two-mode is not used any more.

## `syntax` names the macro of an option `noXXX` after `XXX`

`nwplot` declares `binary nosign`; inside the program the option `nosign` arrives in the local `sign` (value "nosign"), not in `nosign`, so `if "`nosign'" == ""` was always true and the option did nothing (found 2026-10-26 with `r(signcolor)` in `cscripts/test_plotfix.do`). `nwplot.ado` and `nwmovie.ado` combine both (`local nosign "`nosign'`sign'"`). A new option must not start with `no` unless you want this rule.

## `nwplot` sign colours: an undirected tie is in the plot's tie list twice (3.9.0)

The tie list that `nwplot` draws holds both (i,j) and (j,i) of an undirected tie. Solid lines hide that (the same pixels twice), but a dashed line drawn twice with opposite phases looks solid, so the negative ties of a signed network were drawn as a mix of dashed and solid lines. The sign-colour path now draws every undirected tie once (`__nwp_drawonce`, both `pcspike` calls of the edge loop). Anything new that draws a pattern (dash, dot) per tie has to do the same.

## `nwgeodesic ... force` on an unvalued network was 1000 times slower than without it (fixed 2026-10-26)

`force` only waives the 100-node refusal for VALUED networks without the plugin; the unvalued branch tested `nodes > 100 & force == ""`, so with `force` it fell through to the Mata `"dijkstra"` routine (37 s at 600 nodes) while the default path used the native hop-count routine. Time the same command with and without each option before blaming the result network: the distance call was the whole cost, `nwduplicate`/`set_edge` take milliseconds.


## nwinstall: `all` already sets up the menu; an option called `nogui` is swallowed by `gui`; the menu is "cleared, then built" (3.9.2)

- `nwinstall, all` (and so `everything`) has always set `permanently`, i.e. it writes `nwinstall, usermenu` to profile.do and builds the menu. Older README/website texts said "add `gui` to also get the menu"; that was wrong. `models`/`modelpkg()` alone never touch the menu. `nogui` (3.9.2) turns it off for `all`/`everything`.
- With the option `gui` declared in `syntax`, Stata reads a typed `nogui` as the negation of `gui` and sets nothing, no error. `nwinstall` therefore reads `nogui` from the raw `0` and removes it before `syntax`. Do not declare an option whose name is `no` + another option.
- The menu is built after `window menu clear` inside `nwinstall_menu`; Stata has no listing of menu items, so tests check the structure of the program statically (no title appended twice) and the profile.do lines. In `-e` batch mode `window menu` prints "request ignored because of batch mode" and returns 0.
- The profile.do line has existed in four spellings: `run nwinstall_dlg.do` (1.1.x), `nwinstall, downloadoff` (1.2 to 2.x), `nwinstall, usermenu` (3.x). `nwinstall_classify` recognises them; anything else that looks like a menu line is "foreign" and is never deleted.
- `nwinstall, remove` used to try `ado uninstall nwcommands-ado` etc. only; the files live in the numbered packages (`-ado1`, `-hlp1`, `-dlg1`, ...), so nothing was removed.
- In a macro, `findfile name, all` returns r(fn) as a list of quoted paths (plain path with one hit). Reading source files that contain backticks into a macro needs them replaced first (`filefilter`), or the line breaks the quote balance (test_nwinstall_gui.do).


## Native kernels: `long` is 32 bits under MSVC; no `long` for sizes (2026-10-26)

- The Windows plugin is built with `cl` (MSVC), where `long` has 32 bits (macOS and Linux: 64). Nothing showed the difference because the CI builds only compiled the plugin and no test ran on Windows or Linux. All kernels now use `nwint` (`int64_t`, `native/nwtypes.h`) for indices, counters, offsets and products; `size_t` for byte counts with EACH factor cast before the multiplication (`(size_t)a * (size_t)b * sizeof(x)`); `uint64_t` for bit sets and generator state. Never write a plain `long` in `native/` and never print a 64-bit value with `%ld` (cast to `long long`, `%lld`).
- The old code was less wrong than feared: the authors had kept sums in `double` and used `int64_t` in the motif census, so compiling the OLD sources with `long` forced to 32 bits (`-Dlong=int`, the harness supports `-DNW_EMULATE_LONG32`) and running all 88 cases plus a 3,500-node dense stress run under UBSan found no overflow. What remains with 32-bit `long` are latent cases beyond the documented limits (diagnostic counters of very long searches, bit-set offsets above about 370,000 nodes). Do not take the old harness result as proof for new code: write the new kernel with `nwint` from the start.
- `native/test/test_kernels.c` compiles `nwgraph.c` itself against `native/test/stub/stplugin.h`, so it tests the shipped kernels but not Stata's plugin interface, the ado/Mata glue, the GUI or the codesign step. The golden file is the macOS plugin's answer: when a kernel changes ON PURPOSE (new `NWCOMB_VERSION`), regenerate it with `native/test/tools/make_golden_fixtures.do` (README in that folder) and read the diff.
- The harness defines the missing value as 2^1023 (`SV_missval`) and treats NaN as missing, as Stata does when a plugin stores a NaN. Results from `long double` code (the dangling-node sum of PageRank) can differ in the last bits between Linux/Intel (80-bit), Windows and Apple silicon (64-bit): the harness compares floating-point results with 1e-9 relative tolerance, integer-valued results exactly.
- The Windows plugin line in `build-plugins.yml` (`cl /LD /DSYSTEM=STWIN32 ...`) has no `/O2`: `cl` without an optimisation option does not optimise. Not changed here; the optimised build is what `test-kernels.yml` times. Consider `/O2` at the next plugin rebuild.
- The time limit of the n-clique/n-clan/k-plex searches uses `clock()`: CPU time on macOS and Linux, wall-clock time on Windows.


## Mata functions defined in an ado file are gone after the program has run (`_nwwlayout.ado`)

The weighted layouts (`kk`, `frucht` with tie values) are Mata functions in `_nwwlayout.ado`, not in `unw_core.do`, so adding them needed no Mata-library change and no rebuild of the four model packages. Mata functions defined below `end` of an ado program exist only while the program runs: `mata: mata which nw_wkklayout()` (or a direct call from a do-file) afterwards says "not found". Call them through the program (`_nwwlayout, pmat() method() iterations() out() [start()]`, which hands the coordinates back in a Mata matrix of the name you give) and test them through `nwplot`/`nwmovie`. The program returns `r(weighted)` = 0 when the values cannot be used (signed network, all ties equal, fewer than two nodes), and the caller then runs the old unweighted code unchanged: that is how unvalued networks stay bit-identical. Speed: the compiled `kk` kernel (`ALG_KK_STRESS` in `native/nwgraph.c`) takes only a 0/1 network; a weighted kernel (Dijkstra distances, then the same sweeps) would make the weighted `kk` about 15 times faster.

## `net install` skips .html, .js and extensionless files: nwinstall copies them itself (2026-11-06)
`net install` installs a file of a `.pkg` only when Stata knows its type (`.ado`, `.sthlp`, `.dlg`, `.mlib`, `.plugin`, `.scheme`, ...). The page templates (`nwmovie_template.html`, `nwplot_template.html`), `lib/vendor/*.js` and the viewer binaries (`nwedit_viewer_*`) are ancillary to Stata: with the option `all` they were dropped, flattened, into the current working directory, while `nwmovie`/`nwplot` look for them under the folder of `nwset.ado` (`PLUS/n`) with their `lib/` paths (`NativeGraphInstallDir()`, `NweditViewerPath()`). So `nwmovie` failed on every installation from GitHub up to 3.16.0; tests run from the repository never saw it. Since 3.16.1 `nwinstall_ancillary` (in `nwinstall.ado`) copies them one by one from the source into `PLUS/n/<path>` and `nwinstall, remove` erases them; the ado packages are installed without `all`. A new file of such a type in `_pkg_ado.txt` must be added to the list in `nwinstall_ancillary` (`cscripts/test_nwinstall_ancillary.do` checks the two lists and runs `nwmovie`/`nwplot, interactive` from an installed copy). Test fresh installs with the ado path cleared of the repository: `findfile` otherwise finds the repository's files first.

## Help file option text "wraps strangely": a new `{synopt:}` inserted inside another entry (2026-11-12)

Looks like the Viewer size bug (see the help Viewer size-limit entry), but it is a content error and shows in `type ..., smcl` too. A multi-line `{synopt:}` entry runs until its `{p_end}`; a new option added "after the line of the previous option" lands in the middle of that entry when the entry spans several lines, and the Viewer then mixes the two texts. Found in `nwsaom.sthlp` (`uncentered()` inside `nocenter`) and the core's `nwkatz.sthlp` (`force` inside the `geodesic_options` entry). Insert a new option after the `{p_end}` of the previous entry, never after its first line. Check all help files with:

```
python3 - *.sthlp <<'PY'
import sys
for f in sys.argv[1:]:
    o=None
    for i,l in enumerate(open(f,encoding='utf-8',errors='replace'),1):
        if l.startswith(('{synopt:','{p2col:')):
            if o: print(f"{f}:{o}: entry not closed before line {i}")
            o=i
        elif l.startswith('{') and not l.startswith(('{opt','{cmd','{it','{bf','{help','{c ')): o=None
        if o and ('{p_end}' in l or not l.strip()): o=None
PY
```

## Help files that render as one block, print markup literally or lose text (2026-11-12)

Symptoms: from some point on a help file runs together, `{p_end}`, `{pstd}` or `{synopt:` appear as text, titles and examples merge into one paragraph, or words are missing from long option texts (Viewer only). The causes found, each confirmed by rendering variants in Stata 17:
- **A paragraph directive right after an open paragraph.** `{pstd}` (or `{phang}`, `{p ...}`) on the line directly after a paragraph without `{p_end}` or a blank line: from there on Stata no longer ends paragraphs at blank lines, so the rest of the file is one block. End the paragraph with `{p_end}` (only when it is a paragraph: after raw text a `{p_end}` is printed literally). 11 core files and nwergm were affected.
- **A directive argument over a line break** (`{it:Sociological Methods` / `& Research}`, a long `{bf:...}` sentence): printed literally. Close it at the end of the line and reopen it on the next.
- **`{help a}/{help b}`**: the second link is printed literally (also with `{c 47}`); write `{help a} / {help b}`.
- **`{opt name(}`** with an unbalanced parenthesis and `{opt:x}` are printed literally; use `{cmd:name(}` and `{opt x}`.
- **Source lines over 230 characters** (limit lowered 2026-12-08: the `nwupdate` synopt of 251 characters lost its `{p_end}` and the rest of the table ran together): the interactive Viewer drops text in them (characters missing from about column 245; `tools/wrap_long_sthlp.py` breaks them), `type` and `translate` do not. Keep help source lines below 256 characters; SMCL joins the lines of a paragraph, so breaking at a space outside braces changes nothing (do not break right after `.`, `:`, `?`, where SMCL then puts two spaces).
- **Tab-indented lines** (old-style stored-results tables, "See also" lines) and text after a blank line without `{pstd}` are raw lines: they do not wrap. Use `{synoptset W tabbed}`, `{p2col 5 W W+4 2: Scalars}{p_end}` and `{synopt:{cmd:e(x)}}...{p_end}` as Stata's own help files do.
- An option name wider than its `{synoptset}` column moves the text to the next line (normal for very long names; widen the column up to about 28).

`python3 tools/check_help_smcl.py <dir>` checks all of these statically (it found nothing in 171 files after the 3.20.1 cleanup); run it before every release, for the model packages too. To see the console rendering: `set linesize 80` and `type file.sthlp, smcl` in a batch run; a line starting with `> ` is a line that did not wrap. The earlier explanation "the Viewer has a size limit" (entry above) was not the cause: nwsaom.sthlp renders at 92 KB.

## `nwfromedge` checks the network name only after it has replaced the data (found 2026-11-12)

With string ids (the non-fast path) `nwfromedge` stacks the id variables and drops the data before it finds that `name()` is already in use and stops with r(483); the user's edge list is then gone. A wrapper that should leave the data alone on error has to check the name itself before calling it, as `nw2fromedge` does now (`nwvalidate`, error 483 unless `replace`). `nw2fromedge` also works on copies (`clonevar` tempvars) of the id variables for the mode-2 shift and the `m1_`/`m2_` prefixes; the `if` condition is evaluated on the original variables. `nwfromedge` itself now checks an explicit `name()` (without `replace`) before it touches the data, and passes `replace` on to `nw2fromedge`; `cscripts/test_nwfromedge_namecheck.do`.

## Data-handling traps found by the xt_data suite (fixed 2026-11-12)

- **Check, then replace.** Commands with `replace`/`generate()` (nwset, nwduplicate, nwsubset, nwtranspose, nwpermute, nwgenerate, nwdropnodes) dropped the target first. When the target is the source, or the request is refused later, the network is lost. Pattern now: every check first; build under a `tempname` network; drop the old one; `mata: <nws>.rename(tmp, name)`. nwgenerate's function branch "parks" an existing target under a temporary name and puts it back on error.
- **Registry pointers are positions.** `netobj` from `_nwsyntax` is `__nw.nws.pdefs[i]`; after `nwdrop` of an earlier network it points at another network (nwtranspose transposed the wrong one). Re-run `_nwsyntax` after any drop.
- **No nested `preserve`.** nwfromedge preserves internally, so callers (nwimport edgelist, nwfromedge `noclear`) cannot `preserve`; they `save` a tempfile and `use` it afterwards.
- **`syntax ... labs(string)` strips quotes** inside the value; pass label lists with quoted labels as `labs(string asis)`. Labels go to nwset/nwfromedge comma-separated; `_nwimpdl_comma` converts a blank list (quotes respected).
- **One-line `mata:` cannot hold `for (...) if (...) stmt`** ("unexpected end of line"); use `selectindex()` or a function. Mata does not allow `f(x)[1]`: write `(f(x))[1]`.
- **`selectindex()` of a 1x1 argument returns a row vector**; `nw_realstr()` in unw_core.do then fails for a single value (`rows(bad)` is 1 for J(1,0)). nwtoedge avoids the sparse listing for 1-node networks. Fixed in the library (fixes-xt): `nw_realstr()` uses `select((1::rows(x)), ...)`; GML export of a network with exactly one tie went through it too.
- **nwfromedge self-loops:** `set_edge_from_triplets()` drops the diagonal unless `set_selfloop(1)` was called before it.
- **Two-mode node order:** since fixes-xt, `nw2fromedge` (so `nwset ..., twomode`) puts the mode-1 nodes first (`nw_modes_first()` in unw_core.do) also for string ids. `nwuse` restores a two-mode network in the node order of its saved `label=mode` list (`nw_reorder_to_labels()`), so old files stay alphabetical and new ones are mode-1 first. Networks from older files or other routes may still be alphabetical: use `get_modes()` per node, not `get_nodes_mode1()` as an index cut, in new code.
- **`version 9` programs** cannot use group `rename (a b) (c d)`.

## Core traps found while testing the model packages (fixed 2026-11-12, branch fixes-xt)

- **A network name is a Stata name.** `nwunab` (behind `_nwsyntax`) resolves network lists by creating one variable per network name in an empty dataset and calling `unab`. A registered name of 33 characters (or `1abc`, `int`) makes that fail for every lookup: "Network _all not found", all networks unreachable. `nwvalidate` only *suggests* a name (`strtoname()`); callers use the name they were given. Guard: `nw_assert_netname()` (Mata, `st_isname()`) in `NWsdef::add()`/`rename()` and up front in nwset, nwfromedge, nw2fromedge, `_nwsetsparse`, `_nwname`, nwgenerate, nwtranspose/nwpermute `generate()`. `get_valid_name()` shortens the base so that `_1` suffixes stay within 32.
- **Node labels from numeric ids must use `%18.0g` everywhere.** nwfromedge labels nodes `"n" + strofreal(id, "%18.0g")`; nwset's temporal/two-mode branches and nw2fromedge's mode split mirrored the labels with plain `strofreal()` (`%9.0g`: 10000001 -> "1.00e+07"), so label lookups failed from 10^7 on (event index 0, all nodes mode 2). Any code that rebuilds labels from ids must use the same format. Offsets of ids go to a `double` (`gen double`, `recast double`): a float is exact only to 16,777,216.
- **`build_eventlist()` refuses index 0 and missing times** (r(416)); nwset checks the data first (`_nwset_eventcheck` in nwset.ado) so that nothing is changed. A static edge list keeps the "missing id = isolate" rule.
- **`_nwsyntax ..., max(1)` with two existing networks** used to fall through to "Network g h not found"; it now resolves the list without `max()` and says "too many networks" (r(198)). Callers that wrap `_nwsyntax` in `capture` and print their own "not found" hide this (`_nwtomata` did).
- **`nwuse` and direction:** nwfromedge declares a symmetric list undirected unless told `directed`; nwuse now always passes the saved direction. A data file that saved an undirected network as directed (baerveldt's `class<k>_ethn`, created with `nwset, mat()`, whose default is directed) must be re-saved with the network made undirected (`nwsym`), not worked around in nwuse. Audit: load every `data/*.nwdta` and list directed networks with a symmetric matrix (2026-11-12: only baerveldt, plus the unused scratch file `data/thomas.nwdta`; `data/bla.nwdta` does not load at all).


## Windows: Stata crashes at exit after many nwcommands dialogs in a batch run (found 2026-11-13, not fixed)
- **Symptom:** `StataMP-64.exe /e do ...` (StataNow 19.5 MP, Windows 11) exits with -1073740771 (0xC000041D, preceded by an access violation 0xC0000005 inside StataMP-64.exe itself, never in a plugin) after a do-file that loads a network and then opens about 20 nwcommands dialogs with `capture db <cmd>`. Tests that do this (test_leftovers, test_native390, test_pkgfix2, test_twomodesupport, test_weightedsupport) run to their PASS line first; the results are valid.
- **Not new:** the released core 3.21.0 crashes the same way (2 of 3 runs). No single dialog crashes it, 21 times the built-in `db regress` does not, and without a loaded network or without the test's opening lines (`version 15`, `clear all`, tempfiles) it does not show. Closing graphs, dialogs or windows at the end does not help. macOS shows nothing of this.
- **Consequence for test runners:** a runner that classifies only from the log misses crashes (a nested do-file's "end of do-file" line also fooled the macOS runner, hiding a real nwsaom plugin crash). Record the exit code: on Windows treat -1073740771 after a complete log in these five tests as this known issue; anything else is a real crash.

## A helper ado file missing from `_pkg_ado.txt` is missing from every install (found at 3.23.0)

The `nwcommands-ado*.pkg` chunks are generated from `_pkg_ado.txt`; a command or helper that exists only in the repo and in the committed `.pkg` files (added by hand once) is dropped at the next regeneration, and one that is in the repo but in neither list is never installed. At 3.23.0 `_nwstrcat.ado` (used by `nwbrokerage`, `nwmodularity`, `nwtabulate`) was in no `.pkg`, and `_nwcensusplot.ado` (used by `nwdyads`, `nwtriads`) was only in the hand-edited `.pkg`. Both are in `_pkg_ado.txt` now. To regenerate without `deploy.sh`: copy the tracked files to a scratch directory, run `do "_nwdeploy.ado"` and `_nwdeploy, version("X.Y.Z")` there with Stata 17, compare the sets of `f` lines of the old and new `.pkg` files (`sort`, `diff`: only the new commands should differ) and copy the `.pkg` files and `stata.toc` back. New `.dlg` files are picked up by the glob; the menu entry is a line in `nwinstall.ado`.

## Temporal networks in files and copies: where the temporal fields live and what keeps them (event-io work)

- **The temporal data are NOT in the tie matrix.** An event network has the aggregated matrix (made by `nwfromedge` inside `nwset`) plus `eventlist`; a snapshot/interval network has the matrix plus the lists `edgetime` / `edgestart`+`edgeend` (always lists, `timesparse = 1`). Any command that builds a network from the matrix (`nwfromedge`, `nwreplacemat`, the `generate()` family, `nwsym`, `nwtranspose`...) gives a network that is not temporal unless it copies the fields. `nwduplicate` used to drop them (so `nworder`, which duplicates, dropped them too); `nwdropnodes` drops them through `nwreplacemat`.
- **Node numbers inside the lists change when nodes are dropped or reordered, so copy by labels.** `_nwtemporal stash` reads the temporal data of a network into Mata globals `__nwt_*` with the node LABELS; `_nwtemporal put net [, filter]` writes them into another network (or the same one after the nodes changed) through `build_eventlist()` / `nw_set_temporal_values()`. Use this pair, not a direct copy of the index matrices. The Mata library is not touched (no lockstep rebuild), all work is Mata one-liners in `_nwtemporal.ado`; the library functions it calls (`build_eventlist`, `nw_set_temporal_values`, the getters) are the same ones `nwset` uses.
- **`.nwdta` extension.** Only a file with a temporal network has the extra columns `_nw_ttype`, `_nw_tvars` (one row per network: type, and `timevar|startvar|endvar|eventtimevar`) and `_nw_tnet`, `_nw_tego`, `_nw_talter`, `_nw_tt1`, `_nw_tt2`, `_nw_tval` (temporal rows, in their own row range, merged on `_nw_running` like the edge list). Old readers ignore unknown `_nw_*` columns and load the aggregated tie list, which a new writer still writes. A file of static networks is identical to the old one (`cf` and `datasignature` equal). Do not add the columns for static networks.
- **`gettoken sub 0 : 0` keeps a trailing comma on the subcommand** (`take,` is not `take`): use `parse(" ,")`. And `gen _nw_tvars = ""` makes a str1 variable that cuts `|||t` to `|`: give the width (`str244`).
- **Internal callers of `nwtoedge` pass `aggregate`** (nwsave, nwexport, nwmixing, nwtabulate, nwdyadprob, nwcollapse): without it a temporal network prints the aggregation note in the middle of their output.
- **`nwimport` reads a three-column list as `ego alter value`** whether or not the third column is a time: a temporal file written by `nwexport` is read as a valued static network unless `eventtime`, `time` or `interval` is given (only the four-column case is refused). The file does not hold the direction; import with `directed` / `undirected`.
- **Derived networks stay static on purpose.** `nwsym`, `nwtranspose`, `nwdichotomize`, `nwpermute`, `nwtomata`, `nwreplacemat`... use the aggregated ties; they were not changed (their output for a temporal input is as before).

## nwburt on directed networks and the Mata method calculate_burt() (3.33.0)

- **`nwburt` on a directed binary network does not use kernel 29 or `calculate_burt()` any more.** Both use the out-ties only. Since 3.33.0 a directed network (binary, or valued with `binary`) goes through the weighted kernel 40 on the ties set to 1 (both directions, z_ij + z_ji, as `igraph::constraint()`), and there is no Mata route for it: without the plugin the command stops with r(198). `calculate_burt()` and kernel 29 stay for undirected networks (and are what `cscripts/test_brokerage_kernels.do` compares). The Mata library was not changed for this. The dense route (`dyadredundancy`, `dyadconstraint`) has its own directed functions `dyadicredundancy_dir()` / `dyadicconstraint_dir()` in `nwburt.ado`; its node summaries come from kernel 40, so the two routes agree.
- **`_constraint` and the other Burt variables are `float`**: compare them with 1e-6, not 1e-12, against a double precision hand computation.

## nwbetween / nwcloseness / nwevcent: `sym` and `nosym` in one syntax line
`syntax` cannot declare both `sym` and `nosym` (both would fill the local `sym`). The three commands declare `SYMmetrize nosym`: the option `sym` (abbreviation of `symmetrize`) fills the local `symmetrize`, the old `nosym` fills the local `sym` with the text "nosym". Since 3.35 (unreleased) `nosym` is the default and only accepted for old scripts; the symmetrizing branch runs only when `symmetrize` is given AND the network is directed (an undirected network is never copied). A test of the form `if "`sym'" == ""` from before this change means the opposite of what it reads. `nwevcent` follows the in-ties of a node by default (`A' x = lambda x`, as igraph's `eigen_centrality(directed = TRUE)`; changed in the coercion sweep, before 3.35 it was the out-ties); option `out` gives the out-ties (`A x = lambda x`).

## Coercion sweep (2026-11): helpers and traps

- Shared helpers: `_nwsymguard` (directed asymmetric network without `sym` is error 198; reciprocated directed network runs as undirected with a note; returns `r(msg)`), `_nwmissnote` (returns `r(nmissing)`, prints "(N missing ties treated as 0)" only when N > 0; sparse-safe for one-mode networks), `_nwdirnote`.
- Helpers are rclass and overwrite `r()`: call them before setting results, copy values into locals.
- `noisily di` inside a helper called under `quietly` prints nothing: return the text in `r(msg)` and print it in the caller.
- `_nwsyntax` clobbers caller locals named `valued`, `directed`, `nodes`: copy option flags to other names first.
- `if cond di ...` on one line is unreliable; use `{ }` blocks.
- Mata: a nested subscript `lab[comp[v]]` is "invalid expression" (use a temporary); `x[vec]` on a 1x1 matrix returns a rowvector; avoid one-line `if (...) {a; b}`.
- Tests that build a symmetric matrix with `nwset, mat()` get a DIRECTED network (all ties reciprocated): fine for the cohesion family (runs as undirected), but directed-default commands (nwcomponents strong, nwassortativity, nwkatz) now need `weak` / `sym` in tests that want the old result.
- `nwevcent` default on a directed network is the in-tie centrality (igraph); `out` is the former default.

## Lists of networks and save() (nwgeodesic, nwclustering; 3.35 unreleased)

- `nwgeodesic` and `nwclustering` are thin wrappers now: the old command bodies are `_nwgeodesic_single` and `_nwclustering_single`. One network without `save()` is passed through untouched (output, `r()` and variables byte-identical to before: check with a before/after diff of a log). The wrappers loop over the network list, collect the numbers in a Stata matrix (exact doubles), `_return hold` the last network's `r()` and restore it at the end. `noisily` in the single commands overrides `quietly` from the caller: the list mode passes `silent` (clustering) or runs the single command under `capture quietly` and reruns it noisily only to show an error.
- `postfile` stores numeric variables as `float` unless they are declared `double`: a `save()` file with default types differs from `r()` in the 8th digit.
- `nwclustering` of a two-mode network stores into the data set by position (`st_store(., ...)`): it fails with r(3200) when the data in memory do not have exactly one row per node (for example after appending the data of several networks). The list mode avoids it with a one-row-per-node copy of the data (`preserve`) and calls `_nw2c_run` directly; the single call keeps its old limit.
- `_nwmissnote` on a two-mode network read the cells between the two modes as the first block of mode 1 by the second block: wrong when the nodes of the modes are interleaved (`davis` is alphabetical). It selects by node mode now.
- `nwmixing` takes one network only (`max(1)`), hence no list and no `save()` for the E-I index.

## nwnetworkdata (Schoch reader): shell safety and file layout (2026-11-22)
- It is the only place in the core that starts a program (`Rscript`) from Stata with `shell`. Rules: a name is checked (letters, digits, `_`, `.`) and looked up in the catalogue before anything is downloaded or started (`_nwnd_checkname`, also in `_nwnd_prepare`); `from()` / `nwnetworkdata source` accept only `https://raw.githubusercontent.com/schochastics/networkdata/` or an existing local folder (`_nwnd_checksrc`); every path in the shell line (R, script, `.rda`, output folder, log) passes `_nwnd_checkpath` (no `"`, back quote, `$`, `%`, `^`, `&`, `|`, `<`, `>`, line breaks, and on Unix no `\`). Do not add a path or option to that line without it. `cscripts/test_nwnetworkdata_security.do` uses a canary file.
- `nwnetworkdata_catalogue.ado` and `nwnetworkdata_convert.ado` are data/R text between `/*` and `*/` (not commands), because `net install` only installs files with Stata extensions; `nwnetworkdata.ado` writes them out with Mata (`nwnd_extract`). The `_nwdeploy` version line is appended after the `*/` and does no harm. Keep these files LF-only (a CRLF copy from Windows makes the `*/` test fail).
- The per-data-set documentation (728 KB help file) is NOT in the core: it is the website page `website/datasets/schoch.md` (permalink `/datasets/schoch/`): our own overview (own wording, structure facts from the catalogue, links to the upstream pkgdown pages, no text copied from the package documentation: do not paste his descriptions back in); `nwnetworkdata describe` links to its per-data-set anchors (`#<name>`, kept for all 990 objects).
- **The reader without R (`nwnetworkdata_rda.ado`, since the next release).** It is the default; `withr` and the 9001 fallback use the R converter. It is a Mata block inside an ado file, NOT in `lib/lnwcommands.mlib` / `unw_core.do` (so no lockstep rebuild of the models). Its functions are named `nwrd_*` (the name checks of `nwnetworkdata.ado` are `nwnd_*`; `mata drop nwrd_*()` at the top of the file must not touch them). Return codes: 9001 = valid file, something not handled (R fallback), 9002 = damaged or over a limit (r(610) from `nwnetworkdata`). It writes the same four csv files as the R script and the index file LAST (its presence says the conversion is complete); `<obj>.how` in the conv folder says "without R" or "with R". Traps found while writing it: Mata has no bit operators (CRC-32 is done with byte tables and 1024 parallel pieces), no `\n` escape in strings (use `char(10)`), `for (;;)` is a syntax error (use `while (1)`), a one-line `{ ...; stmt }` needs the `;` before `}`, `selectindex()` of a scalar returns a 1 x 0 matrix (use `length()`, not `rows()`), `order()` with one key is NOT stable (give the row number as second key: this broke the bzip2 inverse BWT), `ustrregexra()` does not vectorize, `colshape(x, 1)` instead of `vec()`, class members cannot be assigned element-wise through a pointer (`(*p).str[i] = ...` is "invalid lval"), a `:-` between a column and a row vector is a conformability error, and an ado-file's Mata block is gone after the command ends when the file was only autoloaded (tests that call the helpers directly `run` the file). Accented letters: R's `iconv(..., "ASCII//TRANSLIT")` gives different labels on macOS (`'e`), glibc (`e`) and Windows; the native reader strips the accent everywhere, so `nd_label` of 3 data sets (`covert_18`, `covert_33`, `euroroad`) differs from the macOS R result by that.
- `nwnetworkdata source set default` is not "reset": the reset is `nwnetworkdata source default`.

## A test must never write into the real personal directory
`cscripts/test_localcopy.do` ran `nwinstall, localcopy` with the real personal directory, which wrote `profile.do` with `nwinstall, usermenu` there (seen on Linux, `~/ado/personal`). Every later Stata start with the same home then failed with r(199) in the startup profile before `nwinstall` was on the adopath, which made a whole suite run look broken. The test now sets a scratch `sysdir PERSONAL`. When a whole suite shows r(199) "nwinstall unrecognized" at startup, look for a `profile.do` in the personal directory first. A suite runner should give each test a private home.

## A `_nwsyntax` local goes stale when the network is rebuilt
After a command that removes and re-creates a network (nwreplacemat with a new size), `netobj' points at another
registry position; call `_nwsyntax netname, max(1)' again before any further `netobj'-> call.

## A program that changes data before it can fail needs `preserve'
nwfromedge and nwhierarchy do their work in a sub-program that a wrapper calls between `preserve' and `restore, not'.

## Only variables with the characteristic [nwload] belong to nwload
nwload and nwsync drop or rewrite no other variable, whatever its name. Do not decide by the name.

## Changing ties in place must call `_nwdetemporal'
The times, events and intervals are not rebuilt; commands that keep them (nwdropnodes) set the flag off around
nwreplacemat and put the data back with _nwtemporal.

## `global S_FN ""' empties c(filename)
Used by nwuse so that `save, replace' cannot overwrite the .nwdta file (checked in Stata 17 only so far).

## Mata `:-` and `:*` do not broadcast a column against a row (nwplot layouts)
`X[.,1] :- X[.,1]'` (an n-by-1 column and a 1-by-n row) stops with a conformability error (r(3200)); a column or row broadcasts only against a matrix. Make the outer product explicit: `X[.,1]*J(1,n,1) :- J(n,1,1)*X[.,1]'`. Also: a 1-by-1 result cannot be indexed with a vector (`ang[axis]` fails when there is one axis). And a `program` below the main program of an ado file (a sub-program) is private to the file (`nwplot._nwplotcurves`): a test cannot call it, so a helper that a test must reach is its own ado file (`_nwplotcurves.ado`, listed in `_pkg_ado.txt`).

## nwtpath: what tsna does and what the tests do about it
- `tPath()` of tsna with `graph.step.time > 0` compares the elapsed time since `start` with the ABSOLUTE end of a spell, so at small times (start near 0) short spells and all point spells are refused. The fixtures of `cscripts/tsna_fixture/` (made by `make_tsna_fixture.R`) therefore put all times beyond 100; with them tsna and `nwtpath` agree for every pair. Do not "fix" `nwtpath` towards the quirk. `tReach(direction = "bkwd")` of tsna misses paths with several ties at one time; `nwtpath` defines the backward set as the transpose of the forward relation (tested against the transposed `tPath()`).
- tsna's default observation period ends at the last time and leaves out the contacts at that time (`tiedDuration()`); `nwtpath, duration` without `end()` counts them, the test passes `end()` for the comparison.
- `steps` of `tPath()` is the first earliest path tsna finds; `nwtpath` gives the fewest steps among the earliest paths (12 of 4,800 cells differ, never more steps than tsna).
- `import delimited` makes a non-integer column a float: `set type double` before reading fixtures, or 1e-9 comparisons fail at 1e-7.
- A one-line `mata: for (...) { ... }` in a do-file fails with "illegal arglist" (r(3000)); put loops into a function in a `mata:` block.
- The search runs in the core plugin (kernel 56, `native/nwtemporal.h`, generation 14), called from `nwtpath.ado` itself (`_nwtpath_plugin`, a frame with the contacts in variables 1..4, the end of an interval in variable 4 = one value per TIE, unlike the per-node variable 4 of the other kernels). Nothing was added to `unw_core.do`, so no lockstep release. `test_kernels.c` has the hand-computed chain (`tpath_chain`). A platform whose plugin is older than generation 14 gets an error from `nwtpath` (no Mata fallback), until CI has built the binaries.
- tsna's `tPath(direction = "bkwd")` is not the reverse of the forward search (end of a spell counts as a departure, same-time chains are missed, a step time is handled differently), so latest-departure times are not provided; the backward sets are the transpose of the forward relation.

## Exchange formats (GraphML, GEXF, DOT, VNA and the older text formats): traps found by the edge tests (2026-12-07)

- **Stata writes `.5`, not `0.5`.** `strofreal(x, "%21.15g")` and `%18.0g` leave out the zero; igraph's GML and Pajek readers (and some GraphML readers) refuse `.71522`. All writers use `nwxc_num()` (nwexport.ado), which adds the zero and writes 17 digits where 15 do not read back exactly. `nw_exp_ties()` / `nw_exp_gml_edges()` of the Mata library still write `%18.0g` and `nw_realstr()`; nwexport calls its own `nwx_exp_ties()` / `nwx_exp_gml_edges()` instead, so the library stays unchanged (no lockstep).
- **A `selectindex()` / `1::ne` with one element or none is a row vector / `(1, 0)`.** Fixed again in the XML reader (`nwxc_scan()` with a file without ties: `es[1::0]`), in `nwxc_finish()` (a directed file with one tie) and in `nw_fromedge_mirror()` of nwfromedge.ado (a list of one row: `nwuse` of a saved one-node network failed with r(3200)). Use `length()`, not `rows()`, on a `selectindex()` result.
- **`gen _value = .` is a float.** Four importers made the tie values float (0.1 came back as 0.10000000149); `insheet` reads a column of values like 0.1 as float too, so the edge list reader sets `set type double` while it reads.
- **`st_isname("if")` is 1.** A GraphML key named like a reserved word (`if`, `_n`, `_all`, `str5`, ...) needs its own list (`nwxc_reserved()`); `strtoname()` does not rename them. The name variable of the data is `_nwnode`, not the literal `nw_nodename`.
- **`strtrim()` does not trim line breaks or tabs.** An XML tag with its attributes on several lines lost every attribute but the first (the node id, so the node got the name `_`); `nwxc_tag()` turns line breaks and tabs into blanks first.
- **`ustrsplit(s, "&")` keeps a leading empty piece**, so a text that starts with an entity got a spurious `&` (`&lt;` became `&<`). `nwxc_dec()` scans with `strpos()` now.
- **Messages displayed by a subprogram of nwimport are lost** (everything runs under `capture`/`qui` in frames); an error text must go into `$NWIMPORT_error` (the 459 refusal of a tie inside a mode printed nothing before).
- Not fixed, by design: an undirected tie that a file lists several times is read with the last value; an igraph GraphML edge with `NA` weight has no `<data>` and so value 1; igraph's DOT, yEd's node labels (`y:NodeLabel`, the key becomes a text variable) are not read; the packages `xucinet` and graphviz were not available to test against.

## Missing values count as "large" in Mata and Stata comparisons: a missing compatibility score is "compatible" (edge bundling, 2026-12-07)

`ang * sc * pos * vis >= thr` is TRUE when the product is missing (0/0 for a tie of length zero), whereas the C++ code of R's `edgebundle` gets NaN and `NaN >= thr` is false. Ties of length zero or of nodes without coordinates therefore became "compatible with everything" and their missing points spread into the forces on the other ties. Guard such comparisons with an explicit `ok :& (...)`. Also: `selectindex()` of a 1x1 argument returns a ROW (1x0 when nothing is selected, so `rows(sel)` is 1): wrap it in `vec()` when the argument can be a scalar; a one-line `mata: for (...) {...}` in a do-file fails with "illegal arglist" (r(3000)): write a Mata function. `bundleopt(save())` and `nwplot ... generate()` work on node variables that belong to the CURRENT network: build a network and then its node variables (`nwset`/`nwrandom` reset the data rows).

## Mata `atan2(x, y)` takes the arguments in this order; `syntax` shares one macro for `foo` and `nofoo`

`atan2(x, y)` in Mata is the arctangent of y/x (the opposite of C's `atan2(y, x)`): `atan2(dx, dy)` is the usual angle from the x axis, `atan2(dy, dx)` the angle from the top, clockwise. Swapping them silently turns a horizontal axis into a vertical one (found in the hive label thinning and the chord clock positions of `nwplot`). Two options declared as `AUTOsize NOAUTOsize` in one `syntax` line share the macro `autosize`, so only one of them can be seen; `nwplot` takes `autosize` and `noautosize` out of the command line itself. Also: the helper programs and Mata functions defined after the main program of an ado file are dropped when the command ends, so a test that wants them calls the ado by `run` first.

## Mata code that must not go into the library (nw2level)

A `mata: ... end` block after the program in an `.ado` file is NOT executed when Stata loads the ado (the functions never exist, r(3499)).
Mata code outside `lnwcommands.mlib` lives in a `.do` file that the command runs with `findfile` + `run` when `mata which <fn>()` fails
(`nw2level.ado`, `_nw2level_mata.do`); `nwclear`/`clear mata` removes the functions, hence the check at every call. Mata reserved words
(for example `throw`) cannot be variable names; a matrix cannot be indexed by one subscript (`X[k]`, use `X[i, j]`); a matrix literal of
about 250 numbers is too many tokens, fill it row by row.

## Registry cost: what counts per stored network, and traps of the bulk functions (2026-12-08)
- **Every live class or struct instance counts, member by member.** An interactive Mata statement that names a non-builtin symbol resolves it against all live instances: about 10 ns per declared member per instance (1,000 networks x 39 members of `nw_def` = 0.4 ms per statement). Moving members into a struct that every network points to does NOT help when the struct is allocated for every network (measured: same cost as the members); `nw_def` therefore holds one `pointer(struct nw_defx scalar) scalar ext` that stays NULL until a rare member (label, caption, descriptions, provenance, temporal data) is set. New code that stores such a member calls `make_ext()` first; getters return the default when `ext == NULL`. A struct member inside the class (not a pointer) costs its fields.
- **`&(x)` of a variable is `&x`**: in a loop `pm[j] = &(adj)` makes every pointer point to the same matrix. A pointer to a new object needs an expression that is not a bare variable (`&(f(...))`, `&(M[rows, .])`). `nwf_create_many()` copies the matrices it is given; `NWdef::set_edge_take()` swaps with the caller's variable (the caller's matrix is empty afterwards).
- A new compiled registry function must be reachable only after the registry exists (`__nw`): `nwf_create_many()` returns 9 without it; the caller makes it with `nws_create()` as `nwset` does.
- `nwduplicate` of a network that was marked temporal by hand (`set_temporal(1)` with no events) stops with r(3301) (existing behaviour, not caused by the struct).
- `nwf_unab_miss()` decides "no such network" without unab only for a plain Stata name (no wildcard, `-`, `~`, `$`, not `_all`) that no stored name begins with; everything else still goes through unab (abbreviations, ranges).
- **A new command that is in the repo but in no `.pkg` is never installed** (nwplotevents, nw2level, nwtseries at 3.50.0 to 3.52.0): tests run from the repo folder and the smoke test from local folders did not notice. After adding a command regenerate the manifests through `_nwdeploy` (copy the tracked files to a scratch directory, run it with Stata 17, copy the `.pkg` files and `stata.toc` back); `tools/check_pkg_complete.py` (in the preflight) fails when a root `.ado`, `.dlg`, `.sthlp` or `_*.do` is in no `.pkg`. After a release `net install nwcommands, from(https://nwcommands.org/net/)` plus `nwinstall, everything` into an empty PLUS and a call of each new command is the real test.
- **`net install` does not install `.do` files** (found on Windows after 3.52.4: `nw2level` and `nwplotevents` stopped with r(601) for `_nw2level_mata.do`): a helper that is run with `run`/`do` must be named `.ado` (as `_nw2level_mata.ado`) to be in the `.pkg`; `check_pkg_complete.py` fails on a `.do` in a `.pkg`. A test from the repository folder never shows it: after a release call every new command once from a fresh install, including its options that load helper files.
- **Stata 18 draws `twoway line ..., cmissing(n)` polylines in minutes** (3,000 separate polylines in one plot: 104 s; Stata 17 and 19 take well under a second). `nwplot` draws the ties of a large network as such polylines (and, for a directed network, the arrowheads) only when `c(stata_version)` is below 18 or at least 19; under 18 it keeps `pcspike`/`pcarrow` and only draws each tie once. Do not use missing-value separators in a plot that Stata 18 must draw.
- **`nwplot` above 4,000 tie rows draws differently** (the fast path of `nwplot`, switched off by `nofast`): ties once, polylines, arrowheads as lines in data units (calibrated for the default scheme `s1network`, aspect ratio .67, no `xsize()`/`ysize()`, legend or not), empty node layers left out. A test that compares pictures of large networks with the old drawing must use `nofast`.

## The plugin source lists of `nwinstall, buildplugin()` and the Linux glibc (2026-12-10)

- `nwinstall_buildplugin.ado` fetches the source files named in `files_<pkg>` one by one; a file missing from the list is a compile error on the user's computer, not here (nwsbm lacked `sbm_multidep2.inc` and `sbm_multip.inc` at 3.53.0). `tools/check_buildplugin_lists.py` follows the `#include "..."` lines of each package's plugin source in `origin/main` of the model clones and fails on a missing file; the preflight runs it. A new C, header or include file of any package goes into its list in the same release.
- The CI job that builds the Linux plugin runs on `ubuntu-22.04` (glibc 2.35) and fails when the plugin needs a GLIBC symbol above 2.34. On `ubuntu-latest` (glibc 2.39 at 3.53.0) the plugin needed GLIBC_2.38 and did not load on Ubuntu 22.04. Do not move the job back to `ubuntu-latest`.

## _nwsyntax (and nwfromedge) overwrite the caller's local labs

`_nwsyntax` returns `directed`, `labs`, `nodes`, ... with `c_local`, and commands that call it last (nwfromedge) pass them on to
their caller. A program that keeps its own `labs` across such a call gets the network's node order instead: the two-mode
importers gave the wrong modes (r(459)) when another network in memory changed the node order. Copy the local first.

## Mata subscripts on large matrices

A list subscript (`x[(a::b),c]`, `v[idx]`) costs time on every call that depends on the size of `x` (about 7 to 20
microseconds for a few hundred thousand to a million elements, against 0.1 for a range subscript). In a loop over nodes or
ties, read and write a contiguous block as `x[|a,c \ b,c|]`. A range with `b` = `a` - 1 is not empty but an error
(r(3301)): guard it (no ties, one row). `a::a-1` is not empty either: it is the two numbers a, a-1.

## Mata: a 1x1 matrix subscripted by a vector, and selectindex() of one element

When a vector has one element only, `x[ir]` with a vector `ir` and `selectindex()` with a false condition can give a row
where a column is expected (`rows()` is then 1, not 0). Small networks reach this (nwbackbone, the bipartite
configuration model). Subscript with both indices (`x[ir, 1]`) and select positions with a helper that returns a
0 x 1 column when nothing is true (`nw_bb_which()`).

## Mata: `J(..)`/argument lists with a ternary: `(a < 0 ? b : c, d)` is not `((a < 0 ? b : c), d)`

In a vector such as a plugin parameter list, a ternary followed by a comma takes the comma into its last branch, so the parameters after it
silently vanish when the condition is true (VoteRank was run with average degree 0 and returned a plausible, wrong ranking). Assign the
result of the ternary to a variable first.

## NetworkX 3.7 is not a reference for group betweenness or for omega

In NetworkX 3.7, `group_betweenness_centrality` can give different values for the same group listed in another order, and differs from a direct
count of the shortest paths on some graphs (fixed on NetworkX `main` for 3.8); compare with enumeration (`cscripts/sna1_fixture`). `lattice_reference` (used by `omega`) accepts a
swap a-b, c-d -> a-d, c-b by comparing with the lengths of a-c and b-d, not of the new ties, so its omega does not match the ring rule of
`nwsummarize, smallworld`. Sigma and the random reference graphs do agree.
