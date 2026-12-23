#!/bin/bash
# nwglobe_video.sh page.html out.mp4 seconds fps size
# Draws the globe page frame by frame in headless Chrome and joins the frames with ffmpeg (used by nwglobe, video()).
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
page="$1"; out="$2"; secs="$3"; fps="$4"; size="$5"
chrome=""
for c in "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" "/Applications/Chromium.app/Contents/MacOS/Chromium" \
         "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" "$(command -v google-chrome)" "$(command -v chromium)" "$(command -v chromium-browser)"; do
  if [ -n "$c" ] && [ -x "$c" ]; then chrome="$c"; break; fi
done
[ -z "$chrome" ] && { echo "nwglobe: Chrome or Chromium not found" >&2; exit 2; }
ff="$(command -v ffmpeg)"; [ -z "$ff" ] && { echo "nwglobe: ffmpeg not found" >&2; exit 3; }
tmp="$(mktemp -d)"; n=$((secs * fps))
export chrome page size tmp n
frame() {
  i="$1"
  tt=$(awk -v i="$i" -v n="$n" 'BEGIN{printf "%.3f", 10.4*i/n}')
  lon=$(awk -v i="$i" -v n="$n" 'BEGIN{printf "%.2f", 10 + 360*i/n}')
  "$chrome" --headless=new --user-data-dir="$tmp/prof$i" --disable-gpu --hide-scrollbars --window-size="$((size + 40)),$((size + 200))" \
    --virtual-time-budget=4000 --dump-dom "file://$page?still&bare&lon=$lon&lat=18&t=$tt&sq=$size&cx=.5&rs=.42" 2>/dev/null \
    | grep -o 'data:image/png;base64,[^<]*' | sed 's/.*base64,//' | base64 -d > "$tmp/f$(printf %05d "$i").png"
  rm -rf "$tmp/prof$i"
}
export -f frame
seq 0 $((n - 1)) | xargs -P 4 -I{} bash -c 'frame {}'
"$ff" -y -loglevel error -framerate "$fps" -i "$tmp/f%05d.png" -c:v libx264 -pix_fmt yuv420p -crf 18 -movflags +faststart "$out"
rc=$?
rm -rf "$tmp"
exit $rc
