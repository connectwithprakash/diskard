"""Measure only disposable GitHub-hosted synthetic fixtures. Times include UI settling."""
import os
from pathlib import Path
import socket
import statistics
import subprocess
import sys
import time

if not (os.getenv("GITHUB_ACTIONS") == "true" and os.getenv("RUNNER_OS") == "macOS"
        and os.getenv("RUNNER_ENVIRONMENT") == "github-hosted"):
    sys.exit("Requires a disposable macOS runner")

base = Path("/private/tmp/diskard-b8-interaction")
base.mkdir()
for scope, count in (("small", 200), ("large", 100_000)):
    folder = base / scope
    folder.mkdir()
    for i in range(count):
        sub = folder / str(i // 1000)
        if i % 1000 == 0:
            sub.mkdir()
        (sub / f"{i}.txt").touch(exist_ok=False)

apps = dict(zip(("baseline", "candidate"), sys.argv[1:], strict=True))
samples = {version: [] for version in apps}
for phase, scope in enumerate(["small"] * 4 + ["large"] * 12):
    order = list(apps.items())
    if scope == "large":
        order.reverse()
    if phase >= 12:
        order = [("control-" + name, apps["candidate"]) for name, _ in order]
    for version, app in order:
        log = base / f"{version}-{scope}-{phase}"
        start = time.monotonic()
        subprocess.run(["open", "-W", "-n", "--stdout", log, "--stderr", str(log)+".err",
                        "-a", app, base / scope], check=True, timeout=140)
        records = [x.split() for x in log.read_text().splitlines()
                   if x.startswith(("READY ", "SCAN ", "STOP ", "SCROLL ", "ENERGY_NJ ", "PASS"))]
        print(version, scope, records, flush=True)
        assert records[-1] == ["PASS"]
        if scope == "small":
            # Darwin monotonic and ProcessInfo systemUptime are boot-relative.
            launch = float(records[0][1]) - start
            assert 0 < launch < 120
            samples[version].append((launch, float(records[1][2])))
    apps = dict(reversed(list(apps.items())))
for version, values in samples.items():
    for key, times in zip(("launch", "scan"), zip(*values)):
        print(version, key, "median", statistics.median(times), "worst", max(times))

# Sample separately so the observer cannot distort the paired timings.
# Only count Internet sockets on the fixture PID. Never print network endpoints.
def socket_count(pid):
    result = subprocess.run(
        ["lsof", "-nP", "-a", "-p", str(pid), "-i", "-Ff"],
        capture_output=True, text=True, timeout=5)
    if result.returncode not in (0, 1) or result.stderr:
        raise RuntimeError("Socket observer unavailable")
    return sum(line.startswith("f") for line in result.stdout.splitlines())


with socket.socket() as control:
    control.bind(("127.0.0.1", 0))
    control.listen()
    if not socket_count(os.getpid()):
        raise RuntimeError("Observer failed loopback control")

log = base / "candidate-observed"
with subprocess.Popen(["open", "-W", "-n", "--stdout", log, "--stderr", str(log)+".err",
                       "-a", apps["candidate"], base / "large"]) as launch:
    deadline = time.monotonic() + 140
    counts = []
    while launch.poll() is None and time.monotonic() < deadline:
        if log.exists():
            for line in log.read_text().splitlines():
                if line.startswith("READY "):
                    counts.append(socket_count(int(line.split()[2])))
                    break
        time.sleep(0.1)
    assert launch.wait(timeout=5) == 0 and "PASS" in log.read_text().splitlines()
    assert len(counts) >= 3
    print("Socket samples", len(counts), "peak Internet sockets", max(counts))
    assert max(counts) == 0
