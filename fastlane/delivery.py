"""Manual macOS delivery. No upload or publication in check mode."""
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

REPO = "connectwithprakash/diskard"
TEAM = "WMK84PPNJV"
ZIP = "Diskard-1.0.0-build31-macOS-arm64.zip"
SHA = "5ed07e46c1e6ea96d09c207e30990b7b642759413e2ca8725510ae20ac93480e"
QA = 500702387
ASSET = 977394324
TAG = "mac-v1.0.0"
SOURCE = "15ad9a20108019a11b2653054af11d685290ba11"
API = f"repos/{REPO}/releases"


def require(ok, message):
    if not ok:
        raise ValueError(message)


def check_request(env):
    op = env["OPERATION"]
    require(env["GITHUB_REPOSITORY"] == REPO and env["GITHUB_REF"] == "refs/heads/main"
            and env["GITHUB_EVENT_NAME"] == "workflow_dispatch", "trusted main dispatch only")
    require(op in {"check", "match-setup", "store-validate", "store-upload",
                   "sign-next", "github-publish"}, "invalid operation")
    require(env["CONFIRM"] == op + " " + env["GITHUB_SHA"] and
            re.fullmatch("[a-f0-9]{40}", env["GITHUB_SHA"]), "confirm operation and commit")
    return op


def api(path, *args):
    return json.loads(subprocess.check_output(["gh", "api", path, *args]))


def check_source(data):
    require(data["id"] == QA and data["draft"] is True, "expected unpublished QA draft")
    asset, = [a for a in data["assets"] if a["id"] == ASSET]
    require(asset["name"] == ZIP and asset["digest"] == "sha256:" + SHA, "wrong candidate")


def download(asset, path):
    with path.open("xb") as out:
        subprocess.run(["gh", "api", f"{API}/assets/{asset}", "-H",
                        "Accept: application/octet-stream"], stdout=out, check=True)


def fetch(work):
    check_source(api(f"{API}/{QA}"))
    archive = work / ZIP
    download(ASSET, archive)
    require(hashlib.sha256(archive.read_bytes()).hexdigest() == SHA, "digest mismatch")
    subprocess.run(["bash", "apps/macos/distribute.sh", "verify", archive, SHA], check=True)
    (work / (ZIP + ".sha256")).write_text(f"{SHA}  {ZIP}\n")


def check_release(release):
    require(release["id"] != QA and release["draft"] is True and
            release["tag_name"] == TAG and release["target_commitish"] == SOURCE and
            release["prerelease"] is False, "unexpected release")
    require(sorted(a["name"] for a in release["assets"]) == [ZIP, ZIP + ".sha256"],
            "unexpected assets")


def publish(work):
    # Create a separate draft. Never edit or promote the QA draft.
    require(hashlib.sha256((work / ZIP).read_bytes()).hexdigest() == SHA and
            (work / (ZIP + ".sha256")).read_bytes() == f"{SHA}  {ZIP}\n".encode(),
            "staged content changed")
    require(api(f"repos/{REPO}/commits/{SOURCE}")["sha"] == SOURCE, "source mismatch")
    tags = api(f"repos/{REPO}/git/matching-refs/tags/{TAG}")
    require(not any(r["ref"] == f"refs/tags/{TAG}" for r in tags), "tag already exists")
    draft = api(API, "-X", "POST", "-f", "tag_name=" + TAG, "-f", "target_commitish=" + SOURCE,
                "-f", "name=Diskard for Mac 1.0.0", "-F", "draft=true", "-f", "make_latest=false",
                "-f", "body=Apple Silicon. Requires macOS 14 or later.")
    rid = int(draft["id"])
    require(rid != QA and draft["draft"] and draft["tag_name"] == TAG, "unexpected new draft")
    for name in (ZIP, ZIP + ".sha256"):
        api(f"https://uploads.github.com/repos/{REPO}/releases/{rid}/assets?name={name}",
            "-X", "POST", "-H", "Content-Type: application/octet-stream", "--input", str(work / name))
    release = api(f"{API}/{rid}")
    check_release(release)
    for asset in release["assets"]:
        path = work / ("check-" + asset["name"])
        download(asset["id"], path)
        require(path.read_bytes() == (work / asset["name"]).read_bytes(), "round trip failed")
    current = api(f"{API}/{rid}")
    check_release(current)
    def snapshot(data):
        return sorted((a["id"], a["name"], a["digest"]) for a in data["assets"])
    require(snapshot(current) == snapshot(release), "draft changed")
    result = api(f"{API}/{rid}", "-X", "PATCH", "-F", "draft=false", "-f", "make_latest=false")
    require(result["draft"] is False and result["tag_name"] == TAG, "check publication")
    check_source(api(f"{API}/{QA}"))
    for name in (ZIP, ZIP + ".sha256"):
        data = subprocess.check_output(["curl", "--fail", "--silent", "--show-error", "--location",
                                        "--retry", "3", f"https://github.com/{REPO}/releases/download/{TAG}/{name}"])
        require(data == (work / name).read_bytes(), "public download differs")
    print(result["html_url"])


def apple(action):
    key_id = os.environ["ASC_KEY_ID"]
    issuer = os.environ["ASC_ISSUER_ID"]
    require(re.fullmatch("[A-Z0-9]{10}", key_id) and
            re.fullmatch("[a-fA-F0-9-]{36}", issuer), "invalid API key identifiers")
    require(os.environ.get("APP_STORE_CONNECT_API_KEY"), "missing signing API key")
    with tempfile.TemporaryDirectory() as directory:
        key = Path(directory) / f"AuthKey_{key_id}.p8"
        key.write_bytes(base64.b64decode("".join(os.environ.pop("APP_STORE_CONNECT_API_KEY").split()), validate=True))
        if action == "match-setup":
            config = Path(directory) / "api.json"
            config.write_text(json.dumps(dict(key_id=key_id, issuer_id=issuer,
                                              key=key.read_text(), in_house=False)))
            subprocess.run(["bundle", "exec", "fastlane", "mac", "bootstrap"], check=True,
                           env=dict(os.environ, APP_STORE_CONNECT_API_KEY_PATH=str(config),
                                    DISKARD_BOOTSTRAP="org.diskard.Mac"))
        elif action == "sign-next":
            subprocess.run(["xcrun", "notarytool", "store-credentials", "diskard-notary",
                            "--key", key, "--key-id", key_id, "--issuer", issuer], check=True)
            subprocess.run(["bash", "apps/macos/distribute.sh", "release"], check=True)
        else:
            pkg, = Path("target/store").glob("*/*.pkg")
            auth = ["--apiKey", key_id, "--apiIssuer", issuer]
            env = dict(os.environ, API_PRIVATE_KEYS_DIR=directory)
            subprocess.run(["xcrun", "altool", "--validate-app", pkg, *auth], check=True, env=env)
            if action == "store-upload":
                subprocess.run(["xcrun", "altool", "--upload-app", "-f", pkg, *auth],
                               check=True, env=env)


if __name__ == "__main__":
    op = check_request(os.environ)
    work = Path(os.environ["RUNNER_TEMP"])
    step, = sys.argv[1:]
    if step == "fetch" and op in {"store-validate", "store-upload", "github-publish"}:
        fetch(work)
    elif step == "publish" and op == "github-publish":
        publish(work)
    elif step == "apple" and op in {"match-setup", "store-validate", "store-upload", "sign-next"}:
        apple(op)
    elif step == "guard":
        if op == "sign-next":
            import plistlib
            info = plistlib.loads(Path("apps/macos/Info.plist").read_bytes())
            require(int(info["CFBundleVersion"]) > 31, "build 31 is frozen")
    else:
        raise ValueError("unexpected step")
