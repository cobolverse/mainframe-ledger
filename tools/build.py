#!/usr/bin/env python3
"""Build the page: python3 tools/build.py [--out _site] [--proofs _proofs/gnucobol.json]

Copies the page, the COBOL, and cobgl as vendor/cobgl has it. With --proofs, the page also
gets GnuCOBOL's run of each night (tools/proofs.py) to check its own against.
"""
import argparse
import json
import pathlib
import shutil
import subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(ROOT / "_site"))
    ap.add_argument("--proofs")
    a = ap.parse_args()
    out = pathlib.Path(a.out)
    shutil.rmtree(out, ignore_errors=True)
    shutil.copytree(ROOT / "site", out, ignore=shutil.ignore_patterns("cobgl"))
    shutil.copytree(ROOT / "vendor/cobgl/src", out / "cobgl/src")
    shutil.copytree(ROOT / "cobol", out / "cobol")
    (out / "data").mkdir()
    if a.proofs:
        shutil.copy(a.proofs, out / "data/gnucobol.json")
    commit = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    cobgl = (ROOT / "vendor/cobgl/COMMIT").read_text().strip()
    (out / "data/site.json").write_text(json.dumps({"commit": commit, "cobgl": cobgl}))
    print(f"built {out}")


if __name__ == "__main__":
    main()
