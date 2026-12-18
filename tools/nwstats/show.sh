#!/bin/sh
# ./show.sh : the totals of the anonymous install counter, by day, version, state (new or update), kind, system and Stata version.
# The token is read from $NWSTATS_TOKEN or from the file named in $NWSTATS_TOKEN_FILE (default: ~/FILES_NEW/SOFTWARE/nwstats-token.txt).
TOKEN="${NWSTATS_TOKEN:-$(cat "${NWSTATS_TOKEN_FILE:-$HOME/FILES_NEW/SOFTWARE/nwstats-token.txt}")}"
B=https://nwstats.knotly.workers.dev
for by in day version state kind os stata; do
  curl -s -H "Authorization: Bearer $TOKEN" "$B/stats?by=$by" | python3 -c '
import json, sys
d = json.load(sys.stdin); by = sys.argv[1]
if by == "day": print("Installs in total:", d["total"]); print()
print("By " + by + ":")
for r in d["rows"]: print("  %-12s %6d" % (r["key"], r["installs"]))
print()' $by
done
