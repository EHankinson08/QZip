# Packaging

Everything here installs the standalone **`qze`** engine (Quick, Fast and Deep; `qze c -2 in out`,
`qze d in out`) from the GitHub release assets, checked by SHA-256. The full Python CLI and web app (`qzip`) ship as
wheels on the release page, and on PyPI once it is published there (below).

| channel | file(s) | install command once live | status |
|---|---|---|---|
| GitHub Releases | `.github/workflows/release.yml` | download from the release page | **live**: pushing a `v*` tag builds the 5 binaries, 5 wheels, the sdist and `SHA256SUMS` and attaches them |
| Homebrew tap | `homebrew/qzip.rb` | `brew install EHankinson08/qzip/qzip` | copy lives in the tap repo [EHankinson08/homebrew-qzip](https://github.com/EHankinson08/homebrew-qzip) as `Formula/qzip.rb` |
| PyPI | `pyproject.toml`, `MANIFEST.in`, `release.yml` job `publish-pypi` | `pip install qzip` | needs a PyPI account and a trusted publisher (steps below) |
| Scoop | `scoop/qzip.json` | `scoop install https://raw.githubusercontent.com/EHankinson08/QZip/main/packaging/scoop/qzip.json` | works from this URL now; a bucket repo or the Extras bucket is optional |
| winget | `winget/manifests/e/EHankinson08/QZip/<version>/` | `winget install EHankinson08.QZip` | needs a PR to microsoft/winget-pkgs |
| AUR | `aur/PKGBUILD`, `aur/.SRCINFO` | `yay -S qzip-bin` | needs an AUR account |

After each new release: `python3 packaging/update_manifests.py <version>` rewrites the version and checksums in all
of these from the new `SHA256SUMS`; review the diff, then copy the files to the tap / AUR / winget-pkgs.

## PyPI (trusted publishing, no token in the repo)

The name `qzip` was free on PyPI on 28 Nov 2026 (`https://pypi.org/pypi/qzip/json` returned 404). An unrelated
company uses "qzip" as a brand, so confirm the name before the first upload.

1. Sign in to pypi.org (2FA on), then *Your projects → Publishing → Add a new pending publisher*:
   owner `EHankinson08`, repository `QZip`, workflow `release.yml`, environment `pypi`, project name `qzip`.
2. In the GitHub repo: *Settings → Environments → New environment* `pypi` (optionally require a reviewer), and
   *Settings → Variables → Actions → New repository variable* `PYPI_PUBLISH` = `true`.
3. Push the next version tag. The `publish-pypi` job uploads the five wheels and the sdist.

## winget

```bash
# from a fork of https://github.com/microsoft/winget-pkgs
cp -r packaging/winget/manifests/e/EHankinson08 manifests/e/
winget validate manifests/e/EHankinson08/QZip/1.2.1      # on Windows
```

Open the PR from that fork. Microsoft's bots install the portable `.exe` in a sandbox before merging.

## AUR

```bash
git clone ssh://aur@aur.archlinux.org/qzip-bin.git && cd qzip-bin
cp ../QZip/packaging/aur/PKGBUILD ../QZip/packaging/aur/.SRCINFO .
makepkg -si                       # on Arch: builds and installs locally as a check
makepkg --printsrcinfo > .SRCINFO && git add PKGBUILD .SRCINFO && git commit -m "qzip-bin 1.2.1" && git push
```

## macOS note

The macOS binaries are not signed or notarized (that needs a paid Apple Developer account). Homebrew installs them
without a Gatekeeper prompt; a direct download may need `xattr -d com.apple.quarantine qze` once.
