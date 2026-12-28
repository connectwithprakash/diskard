"""Exercise the signed app in a logged-in Mac session, using two fresh grants."""

from pathlib import Path
import subprocess
import sys
import tempfile
import uuid


def verify(app, work, check_erasure=False):
    payload = str(uuid.uuid4()).upper()
    scopes = [work / "granted", work / "denied"]
    for scope in scopes:
        load = scope / "load"
        load.mkdir(parents=True)
        for i in range(1024):
            (load / str(i)).write_bytes(b"x")
        (scope / f"{payload}.txt").write_text(payload)

    launches = scopes.copy()
    if check_erasure:
        marker = work / "after-erasure"
        marker.mkdir()
        launches.append(marker)
    for scope in launches:
        report = scope.with_suffix(".report")
        log = scope.with_suffix(".log")
        subprocess.run(
            ["open", "-W", "-g", "-n", "--stdout", report, "--stderr", log,
             "-a", app, scope],
            timeout=45,
            check=True,
        )
        lines = report.read_text().splitlines()
        print(*lines, sep="\n")
        if not lines or lines[-1] != "PASS":
            raise RuntimeError(f"Probe failed. {log.read_text()[-800:]}")
        for folder in scopes:
            if (folder / f"{payload}.txt").read_text() != payload:
                raise RuntimeError("Fixture did not recover its original contents")
            if len(list((folder / "load").iterdir())) != 1024 or any(
                (folder / "load" / str(i)).read_bytes() != b"x" for i in range(1024)
            ):
                raise RuntimeError("Neighboring data changed")


if __name__ == "__main__":
    # Use the physical path. The inventory intentionally rejects symlink roots.
    with tempfile.TemporaryDirectory(prefix="diskard-probe.", dir="/private/tmp") as tmp:
        verify(Path(sys.argv[1]), Path(tmp), "--check-erasure" in sys.argv[2:])
