#!/bin/sh
# Re-crawl the pages a Screaming Frog crawl failed to fetch (status 0, 429 or 5xx).
#
# Long crawls drop pages: a DNS hiccup, a rate limit, a server blip. Those pages come back
# with status 0 or 429 and look broken in your audit when they are not. This script pulls
# them out of your Internal:All export and crawls just those URLs again in list mode.
#
# usage:   sh recrawl-failed.sh path/to/internal_all.csv [output-folder]
# needs:   Screaming Frog SEO Spider (paid licence for headless mode), python3
# set SF_CLI_PATH if Screaming Frog is not at the default macOS path.
set -e

CSV="$1"
OUT="${2:-./recrawl}"
SF="${SF_CLI_PATH:-/Applications/Screaming Frog SEO Spider.app/Contents/MacOS/ScreamingFrogSEOSpiderLauncher}"

if [ -z "$CSV" ] || [ ! -f "$CSV" ]; then
  echo "usage: sh recrawl-failed.sh path/to/internal_all.csv [output-folder]" >&2
  exit 1
fi
if [ ! -x "$SF" ]; then
  echo "Screaming Frog not found at: $SF" >&2
  echo "Set SF_CLI_PATH to your ScreamingFrogSEOSpiderLauncher (macOS) or ScreamingFrogSEOSpiderCli.exe (Windows)." >&2
  exit 1
fi

# Screaming Frog stops with a FATAL error if the output folder does not exist yet.
mkdir -p "$OUT"
LIST="$OUT/failed_urls.txt"

python3 - "$CSV" "$LIST" <<'PY'
import csv, sys
src, dst = sys.argv[1], sys.argv[2]
with open(src, encoding="utf-8-sig", newline="") as f:
    rows = list(csv.DictReader(f))
def failed(code):
    code = (code or "").strip()
    return code in ("0", "429") or code.startswith("5")
urls = [r["Address"] for r in rows if failed(r.get("Status Code"))]
with open(dst, "w") as f:
    f.write("\n".join(urls) + ("\n" if urls else ""))
print(f"{len(urls)} of {len(rows)} URLs failed (status 0, 429 or 5xx)")
PY

if [ ! -s "$LIST" ]; then
  echo "Nothing to re-crawl."
  exit 0
fi

echo "Re-crawling them now. Close the Screaming Frog app first, it locks the crawl database."
"$SF" --headless --crawl-list "$LIST" --output-folder "$OUT" --overwrite --export-tabs "Internal:All" > "$OUT/recrawl.log" 2>&1 || true

if [ ! -f "$OUT/internal_all.csv" ]; then
  echo "Screaming Frog did not finish. Last lines of $OUT/recrawl.log:" >&2
  grep -E "FATAL|ERROR|Disk usage|Licence" "$OUT/recrawl.log" | tail -5 >&2
  exit 1
fi

echo "Done. Fresh results: $OUT/internal_all.csv"
echo "Pages that fail again are really broken (or the server is blocking the crawler)."
