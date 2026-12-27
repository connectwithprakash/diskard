"""Only run against an ephemeral GitHub-hosted Mac. Never emit inventory paths."""
import os
from pathlib import Path
import subprocess
import sys

if os.getenv("RUNNER_ENVIRONMENT") != "github-hosted" or os.getenv("GITHUB_ACTIONS") != "true":
    sys.exit("Requires an isolated runner")

fixture = Path("/private/tmp/diskard-volume-check")
fixture.mkdir()
marker = fixture / "sample.gguf"
marker.write_bytes(b"x" * 65537)
home_fixture = Path.home() / "diskard-volume-home"
home_fixture.mkdir()
home_marker = home_fixture / "sample.gguf"
with home_marker.open("xb") as handle:
    handle.write(b"h" * 131071)
for label, directory in [("users", "/Users"), ("private", "/private"), ("tmp", "/private/tmp"), ("home", Path.home())]:
    print("METRIC", label, "same_device", os.stat(directory).st_dev == os.stat("/").st_dev, flush=True)
hidden = fixture / "denied"
hidden.mkdir()
(hidden / "hidden.txt").write_text("hidden")
for directory in (fixture, home_fixture):
    bundle = directory / "Duplicate.app" / "Contents"
    bundle.mkdir(parents=True)
    (bundle / "test").write_bytes(b"abc")
for i in range(125):
    directory = fixture / str(i)
    directory.mkdir()
    (directory / "sample.xyz").write_bytes(b"x" * (i+1))


def measure(version, app):
    print("METRIC version", version, flush=True)
    log = fixture / "metrics"
    log.write_text("")
    hidden.chmod(0)
    try:
        subprocess.run(
            ["open", "-n", "-g", "-W", "--stdout", log, "--stderr", fixture / "stderr",
             "-a", app, "/", home_fixture, fixture], check=True, timeout=1200)
    finally:
        hidden.chmod(0o700)
        lines = [s for s in log.read_text().splitlines() if s.startswith("METRIC ")]
        print(*lines, sep="\n", flush=True)
    if not lines or lines[-1] != "METRIC PASS":
        sys.exit("No validated result from sandbox")
    if (home_marker.stat().st_size != 131071 or marker.stat().st_size != 65537
            or (hidden / "hidden.txt").read_text() != "hidden"):
        sys.exit("Fixture changed")


candidate = ("candidate", sys.argv[1])
if len(sys.argv) == 3:
    baseline = ("baseline", sys.argv[2])
    order = os.environ["BENCHMARK_ORDER"]
    assert order in ("baseline-first", "candidate-first")
    pair = (candidate, baseline) if order == "candidate-first" else (baseline, candidate)
    # Optional same-host repeat keeps the existing short CI run unchanged.
    runs = pair + pair[::-1] if os.getenv("DISKARD_REPEAT_PAIR") == "1" else pair
    for run in runs:
        measure(*run)
else:
    measure(*candidate)
