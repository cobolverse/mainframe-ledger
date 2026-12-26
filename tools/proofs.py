#!/usr/bin/env python3
"""GnuCOBOL's run of every night, against cobgl's.

    python3 tools/proofs.py [--nights 366] [--out data/gnucobol.json]

Compiles LEDGER.cob and tools/DRIVER.cob with cobc, runs nights 1 to N under GnuCOBOL and
under cobgl's JavaScript back end (tools/run-js.mjs), and fails unless the two print exactly
the same lines. Then it writes the SHA-256 of each night's lines, which the page checks its
own run against.
"""
import argparse
import hashlib
import json
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent


def nights_of(text):
    """Split the printout at each NIGHT line: {night: its lines}."""
    out, now = {}, None
    for line in text.splitlines(keepends=True):
        if line.startswith("NIGHT "):
            now = int(line.split()[1])
            out[now] = ""
        out[now] += line
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--nights", type=int, default=366)
    ap.add_argument("--out", default=str(ROOT / "_proofs/gnucobol.json"))
    a = ap.parse_args()
    version = subprocess.run(["cobc", "--version"], capture_output=True, text=True, check=True).stdout.splitlines()[0]
    nights = [str(n) for n in range(1, a.nights + 1)]
    with tempfile.TemporaryDirectory() as tmp:
        exe = pathlib.Path(tmp) / "driver"
        subprocess.run(["cobc", "-x", "-I", str(ROOT / "cobol"), "-o", str(exe), str(ROOT / "tools/DRIVER.cob"), str(ROOT / "cobol/LEDGER.cob")],
                       check=True, capture_output=True)
        gnu = subprocess.run([str(exe), *nights], capture_output=True, text=True, check=True).stdout
    ours = subprocess.run(["node", str(ROOT / "tools/run-js.mjs"), *nights], capture_output=True, text=True, check=True).stdout
    g, c = nights_of(gnu), nights_of(ours)
    bad = [n for n in g if g[n] != c.get(n)]
    for n in bad[:5]:
        for i, (x, y) in enumerate(zip(g[n].splitlines(), c.get(n, "").splitlines())):
            if x != y:
                print(f"night {n}, line {i + 1}:\n  GnuCOBOL {x}\n  cobgl    {y}", file=sys.stderr)
                break
    unbalanced = [n for n in g if "T BALANCED           +000000001" not in g[n]]
    lines = sum(len(v.splitlines()) for v in g.values())
    print(f"{version}: {len(g)} nights, {lines} lines. cobgl differs on {len(bad)}; GnuCOBOL out of balance on {len(unbalanced)}.")
    if bad or unbalanced or len(g) != a.nights:
        sys.exit(1)
    out = pathlib.Path(a.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps({"gnucobol": version.replace("cobc (GnuCOBOL)", "GnuCOBOL").strip(), "tape": 240,
                               "nights": {n: hashlib.sha256(g[n].encode()).hexdigest() for n in g}}, separators=(",", ":")))
    print(f"wrote {out}")


if __name__ == "__main__":
    main()
