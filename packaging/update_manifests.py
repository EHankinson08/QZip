#!/usr/bin/env python3
"""Point every package manifest in packaging/ at a new GitHub release.

  python3 packaging/update_manifests.py 1.2.1

Reads the new release's SHA256SUMS from GitHub, swaps the version and every per-file SHA-256 in the Homebrew
formula, Scoop manifest, AUR PKGBUILD/.SRCINFO and winget manifests (moving the winget folder to the new version),
and prints what changed. Run it after the release workflow has attached the assets; review the diff before
copying the files to the tap / bucket / AUR / winget-pkgs.
"""
import hashlib, os, re, shutil, sys, urllib.request
from datetime import date

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = "EHankinson08/QZip"


def sums(version):
    url = f"https://github.com/{REPO}/releases/download/v{version}/SHA256SUMS"
    out = {}
    for line in urllib.request.urlopen(url, timeout=60).read().decode().splitlines():
        h, _, name = line.strip().partition("  ")
        if h and name:
            out[name.replace(version, "{V}")] = h
    return out


def license_sha(version):
    url = f"https://raw.githubusercontent.com/{REPO}/v{version}/LICENSE"
    return hashlib.sha256(urllib.request.urlopen(url, timeout=60).read()).hexdigest()


def main(new):
    import json
    old = json.load(open(os.path.join(HERE, "scoop", "qzip.json")))["version"]
    if old == new:
        sys.exit(f"manifests are already at {new}")
    a, b = sums(old), sums(new)
    swap = {a[k]: b[k] for k in a if k in b and k.startswith("qze-")}
    swap[license_sha(old)] = license_sha(new)
    wdir = os.path.join(HERE, "winget", "manifests", "e", "EHankinson08", "QZip")
    files = [os.path.join(HERE, p) for p in ("homebrew/qzip.rb", "scoop/qzip.json", "aur/PKGBUILD", "aur/.SRCINFO")]
    files += [os.path.join(wdir, old, f) for f in os.listdir(os.path.join(wdir, old))]
    for f in files:
        t = s = open(f).read()
        for o, n in swap.items():
            t = t.replace(o, n).replace(o.upper(), n.upper())
        t = t.replace(old, new)
        t = re.sub(r"^ReleaseDate: .*$", f"ReleaseDate: {date.today().isoformat()}", t, flags=re.M)
        t = re.sub(r"^pkgrel=\d+$", "pkgrel=1", t, flags=re.M)
        if t != s:
            open(f, "w").write(t); print("updated", os.path.relpath(f, HERE))
    shutil.move(os.path.join(wdir, old), os.path.join(wdir, new))
    print(f"winget manifests moved to {new}/")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1].lstrip("v"))
