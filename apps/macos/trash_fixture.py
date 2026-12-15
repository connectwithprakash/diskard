"""Verify only disposable files on a hosted Mac, independently of the app."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import uuid
from xcode_fixture import build_fixture

if os.getenv("RUNNER_ENVIRONMENT") != "github-hosted" or os.getenv("RUNNER_OS") != "macOS":
    raise SystemExit("Requires hosted Mac")

with tempfile.TemporaryDirectory(dir="/private/tmp", prefix="diskard-trash.") as directory:
    root = Path(directory)
    home = root / "Fixture"
    downloads = home / "Downloads"
    downloads.mkdir(parents=True)
    token = str(uuid.uuid4())
    for name in ["approved", "changed", "untouched"]:
        (downloads / f"{name}.txt").write_text(token)
    (root / "denied.txt").write_text(token)
    cache = home / ".npm/_cacache/content-v2/sha512/aa/bb" / ("c" * 124)
    cache.parent.mkdir(parents=True)
    cache.write_text(token)
    os.utime(cache, (1000000000, 1000000000))
    originals = build_fixture(home)
    report = root / "report"
    subprocess.run(["open", "-n", "-g", "-W", "--stdout", report,
                    "--stderr", root / "errors", "-a", sys.argv[1], home],
                   check=True, timeout=60)
    print(report.read_text())
    if report.read_text().splitlines()[-1:] != ["PASS"]:
        raise RuntimeError((root / "errors").read_text()[:1200])
    for name in ["approved", "original", "untouched"]:
        assert (downloads / f"{name}.txt").read_text() == token
    for path, content in originals.items():
        assert path.read_bytes() == content
    assert cache.read_text() == token
    assert (root / "denied.txt").read_text() == token
    assert (downloads / "changed.txt").is_symlink()
