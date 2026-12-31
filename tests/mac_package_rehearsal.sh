#!/bin/bash
# Exercise productbuild without installer credentials, installation or upload.
set -euo pipefail
cd "$(dirname "$0")/.."
zip=${1:?Absolute path to the frozen ZIP}
bash tests/launch_rehearsal.sh "$zip"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
ditto -xk "$zip" "$work"
app="$work/Diskard.app"
pkg="$work/unsigned-rehearsal.pkg"
productbuild --component "$app" /Applications "$pkg"
pkgutil --expand-full "$pkg" "$work/expanded"
python3 - "$work" <<'PY'
from pathlib import Path
import sys, xml.etree.ElementTree as ET
root = Path(sys.argv[1])
info, = (root / "expanded").rglob("PackageInfo")
assert ET.parse(info).getroot().get("install-location") == "/Applications"
app, = (root / "expanded").glob("*/Payload/Diskard.app")
def contents(folder):
    return {p.relative_to(folder): p.read_bytes() for p in folder.rglob("*") if p.is_file()}
assert contents(app) == contents(root / "Diskard.app")
print("Matched all packaged files. Unsigned installer rehearsal only.")
PY
