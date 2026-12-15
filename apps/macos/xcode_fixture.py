"""Build a disposable Swift package. Age only its test outputs and records."""
import os
from pathlib import Path
import subprocess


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
    log, = list(project.glob("Logs/Build/*.xcactivitylog"))
    link, = list(obj.parent.glob("*.LinkFileList"))
    for path in [obj, log, link, project / "info.plist", log.parent / "LogStoreManifest.plist"]:
        os.utime(path, (1000000000, 1000000000))
    mixed = obj.parent / "Edited.swift"
    mixed.write_text("// local changes")
    return {path: path.read_bytes() for path in [obj, log, source, mixed, link]}
