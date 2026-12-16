"""Build a disposable Swift package. Age only its test outputs and records."""
import datetime
import gzip
import time
import os
import plistlib
from pathlib import Path
import subprocess


def completed_log(project: Path):
    # The build service may finish publishing records after xcodebuild exits.
    directory = project / "Logs/Build"
    manifest = directory / "LogStoreManifest.plist"
    deadline = time.monotonic() + 30
    previous = None
    while time.monotonic() < deadline:
        try:
            entries = plistlib.loads(manifest.read_bytes())["logs"]
            log, = directory.glob("*.xcactivitylog")
            record = entries[log.stem]
            if (record["fileName"] == log.name and record["timeStoppedRecording"] > 0
                    and gzip.decompress(log.read_bytes())):
                current = tuple(p.stat().st_mtime_ns for p in
                                (manifest, log, project / "info.plist"))
                if previous == current:
                    return log
                previous = current
        except (OSError, EOFError, KeyError, ValueError, plistlib.InvalidFileException):
            previous = None
        time.sleep(1)
    raise TimeoutError("Xcode did not finish writing a matching activity log and manifest")


def build_fixture(home: Path):
    package = home / "Source"
    sources = package / "Sources"
    sources.mkdir(parents=True)
    (package / "Package.swift").write_text(
        '// swift-tools-version: 6.0\nimport PackageDescription\n'
        'let package = Package(name:"Twin", targets:['
        '.executableTarget(name:"Twin", path:"Sources")])\n'
    )
    source = sources / "main.swift"
    source.write_text('print("fixture")\n')
    project = home / "Library/Developer/Xcode/DerivedData" / ("Twin-" + "a"*28)
    subprocess.run(["xcodebuild", "-scheme", "Twin", "-destination", "platform=macOS",
                    "-derivedDataPath", project, "-disableAutomaticPackageResolution",
                    "CODE_SIGNING_ALLOWED=NO", "build"], cwd=package,
                   stdout=subprocess.DEVNULL, timeout=180, check=True)
    obj, = list(project.glob("Build/Intermediates.noindex/*/Debug/*/Objects-normal/*/main.o"))
    log = completed_log(project)
    link, = list(obj.parent.glob("*.LinkFileList"))
    # Xcode abbreviates /private/tmp to /tmp. Normalize only the disposable
    # linker record, after proving there is just one object with that identity.
    entry, = link.read_text().splitlines()
    if not obj.samefile(entry) or Path(entry).resolve(strict=True) != obj:
        raise ValueError("Linker entry differs from the generated object")
    link.write_text(str(obj) + "\n")
    info = project / "info.plist"
    metadata = plistlib.loads(info.read_bytes())
    metadata["LastAccessedDate"] = datetime.datetime(2020, 1, 1)
    info.write_bytes(plistlib.dumps(metadata))
    manifest = log.parent / "LogStoreManifest.plist"
    entries = plistlib.loads(manifest.read_bytes())
    for record in entries["logs"].values():
        record["timeStartedRecording"] = 599529600.0
        record["timeStoppedRecording"] = 599529605.0
    manifest.write_bytes(plistlib.dumps(entries))
    for path in [obj, log, link, info, manifest]:
        os.utime(path, (1000000000, 1000000000))
    print("Object layout", obj.relative_to(project), obj.read_bytes()[:16].hex(),
          "linker record", link.name, "log", log.read_bytes()[:3].hex(),
          "domain", entries["logs"][log.stem].get("domainType"), flush=True)
    mixed = obj.parent / "Edited.swift"
    mixed.write_text("// local changes")
    return {path: path.read_bytes() for path in [obj, log, source, mixed, link]}
