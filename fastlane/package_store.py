"""Sign an isolated Store copy of the reviewed binary. Never upload."""
import datetime as dt
import hashlib
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile

TEAM = "WMK84PPNJV"
BUNDLE = "org.diskard.Mac"
DIGEST = "5ed07e46c1e6ea96d09c207e30990b7b642759413e2ca8725510ae20ac93480e"
ROOT = Path(__file__).resolve().parents[1]


def require(condition, label):
    if not condition:
        raise ValueError(label)


def run(*args):
    return subprocess.check_output(args)


def validate(profile, identities):
    ent = profile["Entitlements"]
    require(profile["TeamIdentifier"] == [TEAM] and
            ent.get("com.apple.developer.team-identifier") == TEAM, "wrong team")
    require(ent.get("com.apple.application-identifier") == TEAM + "." + BUNDLE, "wrong app")
    require("OSX" in profile["Platform"] and not profile.get("ProvisionedDevices")
            and not profile.get("ProvisionsAllDevices") and not ent.get("get-task-allow")
            and not ent.get("com.apple.security.get-task-allow"), "not a Mac Store profile")
    require(profile["ExpirationDate"] > dt.datetime.now(dt.timezone.utc).replace(tzinfo=None),
            "expired profile")
    allowed = {hashlib.sha1(cert).hexdigest().upper() for cert in profile["DeveloperCertificates"]}
    def identity(types, allowed=None):
        matches = {key for key, name in re.findall(r'([A-F0-9]{40}) "([^"]+)"', identities)
                   if name.startswith(types) and name.endswith("(" + TEAM + ")")
                   and (allowed is None or key in allowed)}
        require(len(matches) == 1, "expected one matching " + types[0])
        return matches.pop()
    return (identity(("Apple Distribution:", "3rd Party Mac Developer Application:"), allowed),
            identity(("3rd Party Mac Developer Installer:", "Mac Installer Distribution:")))


def package(zipfile, profile_path, work):
    require(hashlib.sha256(zipfile.read_bytes()).hexdigest() == DIGEST, "archive changed")
    profile = work / "profile.provisionprofile"
    shutil.copyfile(profile_path, profile)
    app_id, installer_id = validate(plistlib.loads(run("security", "cms", "-D", "-i", profile)),
                                    run("security", "find-identity", "-v", "-p", "basic").decode())
    run("ditto", "-xk", zipfile, work / "original")
    original = work / "original/Diskard.app/Contents"
    app = work / "Diskard.app"
    contents = app / "Contents"
    contents.mkdir(parents=True)
    for folder in ("MacOS", "Resources"):
        shutil.copytree(original / folder, contents / folder)
    info = plistlib.loads((original / "Info.plist").read_bytes())
    info["LSApplicationCategoryType"] = "public.app-category.utilities"
    (contents / "Info.plist").write_bytes(plistlib.dumps(info))
    shutil.copyfile(profile, contents / "embedded.provisionprofile")
    ent = {"com.apple.security.app-sandbox": True,
           "com.apple.security.files.bookmarks.app-scope": True,
           "com.apple.security.files.user-selected.read-write": True,
           "com.apple.application-identifier": TEAM + "." + BUNDLE,
           "com.apple.developer.team-identifier": TEAM}
    rights = work / "store.plist"
    rights.write_bytes(plistlib.dumps(ent))
    run("codesign", "--force", "--options", "runtime", "--sign", app_id,
        "--entitlements", rights, app)
    run("codesign", "--verify", "--deep", "--strict", app)
    require(plistlib.loads(run("codesign", "-d", "--entitlements", "-", "--xml", app)) == ent,
            "unexpected entitlement")
    pkg = work / "Diskard-1.0.0-build31-MacAppStore.pkg"
    run("productbuild", "--component", app, "/Applications", "--sign", installer_id, pkg)
    signature = run("pkgutil", "--check-signature", pkg).decode()
    require(TEAM in signature and "Mac Developer Installer" in signature, "wrong installer")
    run("pkgutil", "--expand-full", pkg, work / "expanded")
    embedded, = (work / "expanded").glob("*/Payload/Diskard.app")
    run("diff", "-r", app, embedded)
    output = ROOT / "target/store"
    output.mkdir(parents=True, exist_ok=True)
    dest = Path(tempfile.mkdtemp(dir=output)) / pkg.name
    shutil.copyfile(pkg, dest)
    digest = hashlib.sha256(dest.read_bytes()).hexdigest()
    Path(str(dest) + ".sha256").write_text(f"{digest}  {dest.name}\n")
    print("Verified local installer", dest)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        package(Path(sys.argv[1]), Path(sys.argv[2]), Path(tmp))
