#!/usr/bin/env bash
# What CI runs: GnuCOBOL 3.2 against cobgl for a year of nights, then the page in Chrome.
set -euo pipefail
version=$(cobc --version | head -1)
echo "$version"
case "$version" in
  *" 3.2"*) ;;
  *) echo "::error::The proofs are GnuCOBOL 3.2's, and this runner has $version"; exit 1 ;;
esac
python3 tools/proofs.py --nights 366 --out _proofs/gnucobol.json
python3 tools/build.py --out _site --proofs _proofs/gnucobol.json
npm install --no-save --no-audit --no-fund playwright@1 >/dev/null
npx playwright install --with-deps chromium >/dev/null
SHOTS_TO_LOG=1 node tools/check.mjs _site _shots
