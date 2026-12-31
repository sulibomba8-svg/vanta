"""Refresh the public homepage from the release notes used by GitHub."""
import argparse
from pathlib import Path
import plistlib

root = Path(__file__).resolve().parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--check", action="store_true")
args = parser.parse_args()
version = plistlib.loads((root / "Info.plist").read_bytes())["CFBundleShortVersionString"]
roadmap = (root / "ROADMAP.md").read_text()
current = roadmap.split("\n## ", 2)[1:2]
if (not current or current[0].splitlines()[0] != f"Current release · {version}"
        or f"](RELEASE-{version}.md)" not in current[0]):
    raise SystemExit("Refresh the current release, requests and evidence in ROADMAP.md.")
notes = (root / f"RELEASE-{version}.md").read_text()
highlights = "\n".join(line for line in notes.splitlines() if line.startswith("- "))
if not highlights.strip("- "):
    raise SystemExit("Add public highlights as bullet points to the release notes.")
base = "https://github.com/sulibomba8-svg/vanta/releases"
download = f"{base}/download/v{version}/Vanta-{version}"
page = root / "README.md"
original = page.read_text()
start = original.index("## Status\n")
end = original.index("## Getting started\n", start)
extra = ""
for title, prefix in (("Architecture", "ARCHITECTURE"), ("Repository audit", "AUDIT")):
    filename = f"{prefix}-{version}.md"
    if (root / filename).is_file():
        extra += f" · [{title}]({filename})"
block = f"""## Status

**[Vanta {version}]({base}/tag/v{version})** · macOS 14+ · Apple Silicon and Intel

## What's new in {version}

{highlights}

[Release notes](RELEASE-{version}.md) · [Test results and known limits](TESTING-{version}.md){extra}

## Install

[Download for Apple Silicon]({download}-arm64.zip) · [Download for Intel]({download}-x86_64.zip)

Extract the ZIP and move **Vanta.app** to Applications. Already installed? Open **Settings → About & updates** to check for updates.

GitHub builds are ad-hoc signed and aren't notarized by Apple. macOS may ask for permissions again after an update.

"""
updated = original[:start] + block + original[end:]
if args.check:
    if original != updated:
        raise SystemExit("Run python3 update-status.py and commit README.md before publishing.")
elif original != updated:
    page.write_text(updated)
