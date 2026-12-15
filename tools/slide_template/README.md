# Teaching decks

The decks in `website/book/teaching/slides/` are built from the files here; edit a deck's spec and rebuild
rather than editing the .pptx.

- `specs/<deck>.json`: the slides of one deck (text, notes, package colour). Paths are relative to the repository root.
- `img/`: pictures used by the specs.
- `build.js`: the template (heading, picture or output, a few sentences; section slides in the package colour).

Build all decks, or the ones named (needs node, LibreOffice):

    cd tools/slide_template && npm install
    ./build.sh [deck ...]

`tools/restyle_slides.py` and `tools/add_activity_slides.py` belong to the earlier design and are not run any more.
