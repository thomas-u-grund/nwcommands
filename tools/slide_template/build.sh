#!/bin/sh
# builds .pptx and .pdf of all decks (or of those named) into website/book/teaching/slides/
set -e
cd "$(dirname "$0")"
OUT=../../website/book/teaching/slides
[ $# -gt 0 ] || set -- $(ls specs | sed 's/\.json$//')
for d in "$@"; do
    node build.js "specs/$d.json" "$OUT/$d.pptx"
    soffice --headless --convert-to pdf --outdir "$OUT" "$OUT/$d.pptx" >/dev/null
done
