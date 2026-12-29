"""Check the Rust release boundary without creating a tag or using credentials."""
import argparse
import json
import pathlib
import plistlib
import re
import subprocess
import tomllib

PUBLIC = {"diskard", "diskard-core", "diskard-tui"}
PRIVATE = {"diskard-mac", "diskard-scope-probe"}
ALLOWED = {
    ".release-please-manifest.json", "CHANGELOG.md", "cli-version.txt", "Cargo.lock",
    "Cargo.toml", "crates/diskard-core/Cargo.toml", "crates/diskard-tui/Cargo.toml",
}


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def check(root, tag=None, base=None):
    def read(path):
        return (root / path).read_bytes()

    version = json.loads(read(".release-please-manifest.json"))["."]
    require(re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version), "Expected a stable Rust version")
    require(read("cli-version.txt").decode().strip() == version, "CLI version mismatch")
    if tag is not None:
        require(tag == "v" + version, "Tag does not match Rust release")
    if base:
        changed = subprocess.check_output(
            ["git", "diff", "--no-renames", "--name-only", base, "HEAD"], cwd=root, text=True
        ).splitlines()
        require(set(changed) == ALLOWED, f"Unexpected release diff: {set(changed) ^ ALLOWED}")
    packages = json.loads(subprocess.check_output(
        ["cargo", "metadata", "--locked", "--no-deps", "--format-version", "1"], cwd=root
    ))["packages"]
    require({p["name"] for p in packages if p["publish"] is None} == PUBLIC,
            "Unexpected public package set")
    require({p["name"] for p in packages if p["publish"] == []} == PRIVATE,
            "Unexpected private package set")
    require(len(packages) == len(PUBLIC | PRIVATE), "Unexpected workspace member")
    # Offline version fixtures contain only stubs. Audit Cargo's file selection
    # in real checkouts, including detached release proposal worktrees.
    if (root / ".git").exists():
        files = set(subprocess.check_output(
            ["cargo", "package", "--locked", "--list", "--allow-dirty", "-p", "diskard"],
            cwd=root, text=True
        ).splitlines())
        required = {"Cargo.toml", "Cargo.lock", "src/main.rs", "LICENSE-APACHE",
                    "LICENSE-MIT", "README.md", "CHANGELOG.md", "tests/integration.rs"}
        allowed = required | {"Cargo.toml.orig", ".cargo_vcs_info.json"}
        unexpected = {f for f in files - allowed if not re.fullmatch(r"src/(?:[\w-]+/)*[\w-]+\.rs", f)}
        require(not unexpected, f"Unexpected CLI package files: {unexpected}")
        require(required <= files, f"Missing CLI package files: {required - files}")
    mac = plistlib.loads(read("apps/macos/Info.plist"))["CFBundleShortVersionString"]
    lock = tomllib.loads(read("Cargo.lock").decode())["package"]
    for p in packages:
        name = p["name"]
        if name in PUBLIC:
            require(p["version"] == version, f"Wrong public version for {name}")
            for dep in p["dependencies"]:
                if dep["name"] in PUBLIC:
                    require(dep["req"] == "^" + version, f"Stale workspace dependency in {name}")
        if name == "diskard-mac":
            require(p["version"] == mac, "Mac bridge and Info.plist disagree")
        locked = [entry["version"] for entry in lock if entry["name"] == name and "source" not in entry]
        require(locked == [p["version"]], f"Stale lock entry for {name}")
    print(f"Rust v{version} (three public crates), Mac {mac} (private), probe private")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=pathlib.Path, default=pathlib.Path("."))
    parser.add_argument("--base")
    parser.add_argument("--tag")
    args = parser.parse_args()
    check(args.root, args.tag, args.base)
