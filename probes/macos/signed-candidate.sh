#!/bin/bash
# Only for clean, disposable hosted Macs. No user-selected file access or moves outside generated fixtures.
set -euo pipefail
[[ ${RUNNER_ENVIRONMENT:-} == github-hosted && ${RUNNER_OS:-} == macOS && $(uname -m) == arm64 ]]
[[ $1 == scan || $1 == migrate ]]
# Restrict only the test process. Keep the host and runner connection intact.
profile='(version 1)(allow default)(deny network-outbound (remote ip "*:*"))'
python3 - "$profile" <<'CONTROL'
import socket, subprocess, sys
with socket.socket() as s:
    s.bind(("127.0.0.1",0))
    s.listen()
    cmd=[sys.executable,"-c",f"import socket; socket.create_connection({s.getsockname()!r},2)"]
    subprocess.run(cmd,check=True)
    result=subprocess.run(["sandbox-exec","-p",sys.argv[1],*cmd],capture_output=True,text=True)
    assert result.returncode and "Operation not permitted" in result.stderr, result.stderr
    print("Control TCP connection succeeded unrestricted and denied under profile")
CONTROL
launch_restricted() {
  sandbox-exec -p "$profile" "$app/Contents/MacOS/Diskard" &
}
sw_vers
spctl --status
work=$(mktemp -d "$RUNNER_TEMP/diskard-signed.XXXXXXXX")
app="$work/Diskard.app"
container="$HOME/Library/Containers/org.diskard.Mac"
prefs="$container/Data/Library/Preferences/org.diskard.Mac.plist"
[[ ! -e "$container" ]] && ! pgrep -x Diskard >/dev/null || exit 1
swiftc probes/macos/FirstOpen.swift -o "$work/inspect"
install_build() {
  local build=$1 hash=$2 zip="$RUNNER_TEMP/b$1.zip"
  echo "$hash  $zip" | shasum -a 256 -c -
  [[ ! -e "$app" ]]
  ditto -xk "$zip" "$work"
  [[ $(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist") == "$build" ]]
  [[ $(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist") == "$3" ]]
  [[ $(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist") == org.diskard.Mac ]]
  [[ $(lipo -archs "$app/Contents/MacOS/Diskard") == arm64 ]]
  codesign --verify --deep --strict -R='anchor apple generic and certificate leaf[subject.OU] = "WMK84PPNJV" and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' "$app"
  xcrun stapler validate "$app"
  spctl --assess --type execute --verbose=4 "$app"
  echo "verified build $build"
}
check_pid() {
  pid=$(pgrep -x Diskard)
  local exe bundle
  exe=$(ps -p "$pid" -o comm=)
  [[ "$exe" == */Diskard.app/Contents/MacOS/Diskard ]]
  bundle=${exe%/Contents/MacOS/Diskard}
  if [[ "$bundle" != "$app" ]]; then
    echo "Checking relocated running bundle"
    codesign --verify --deep --strict "$bundle"
    cmp "$bundle/Contents/Info.plist" "$app/Contents/Info.plist"
    cmp "$exe" "$app/Contents/MacOS/Diskard"
  fi
}
focus_app() {
  check_pid
  # Finder owns focus after reveal. Never dispatch Command-Q to another app.
  osascript - "$pid" "$1" <<'APPLESCRIPT'
on run argv
  set targetPID to (item 1 of argv) as integer
  tell application "System Events"
    set candidate to first application process whose unix id is targetPID
    set frontmost of candidate to true
    repeat 30 times
      if frontmost of candidate then exit repeat
      delay 0.1
    end repeat
    if not (frontmost of candidate) then error "Diskard did not regain focus"
    if item 2 of argv is "quit" then
      tell candidate to keystroke "q" using command down
    end if
  end tell
end run
APPLESCRIPT
}
quit_app() {
  focus_app quit
  for _ in {1..30}; do if ! kill -0 "$pid" 2>/dev/null; then return; fi; sleep 0.2; done
  exit 1
}
demo() {
  launch_restricted --args --demo
  sleep 5
  check_pid
  "$work/inspect" demo
}
if [[ $1 == migrate ]]; then
  install_build 27 1846ea2000c41d47a4924c1f7522fa2cf6ec96bd59e042baaf81603a09212fec 0.9.0
  swiftc probes/macos/SignedScan.swift -o "$work/drive"
  fixture=$(mktemp -d /private/tmp/diskard-signed.XXXXXXXX)/Fixture
  mkdir "$fixture"
  touch "$fixture/a.txt" "$fixture/b.txt"
  launch_restricted
  sleep 4
  check_pid
  "$work/drive" "$fixture" grant
  quit_app
  mv "$app" "$work/previous.app"
  touch "$fixture/new.txt"
fi
if [[ $1 == upgrade ]]; then
  install_build 27 1846ea2000c41d47a4924c1f7522fa2cf6ec96bd59e042baaf81603a09212fec 0.9.0
  demo
  osascript -e 'tell application "System Events" to tell process "Diskard" to keystroke "o" using command down'
  sleep 4
  "$work/inspect" downloads
  quit_app
  for _ in {1..20}; do
    if [[ $(plutil -extract demoScope raw "$prefs" 2>/dev/null || true) == '/Sample Mac/Downloads' ]]; then break; fi
    sleep 0.25
  done
  [[ $(plutil -extract demoScope raw "$prefs") == '/Sample Mac/Downloads' ]]
  mv "$app" "$work/previous.app"
  echo "build 27 wrote sample Downloads scope"
fi
install_build 31 5ed07e46c1e6ea96d09c207e30990b7b642759413e2ca8725510ae20ac93480e 1.0.0
if [[ $1 == migrate ]]; then
  launch_restricted
  sleep 4
  check_pid
  "$work/drive" "$fixture" migrated
  quit_app
  exit 0
fi
if [[ $1 == stop ]]; then
  swiftc probes/macos/SignedScan.swift -o "$work/drive"
  fixture=$(mktemp -d /private/tmp/diskard-signed.XXXXXXXX)/Fixture
  mkdir "$fixture"
  demo
  "$work/drive" "$fixture" stop
  quit_app
  exit 0
fi
if [[ $1 == speech ]]; then
  demo
  open -a /System/Library/CoreServices/VoiceOver.app || true
  sleep 6
  if ! pgrep -x VoiceOver >/dev/null; then
    echo "::warning::VoiceOver unavailable. Speech verification still open."
    exit 0
  fi
  osascript -e 'tell application "Diskard" to activate'
  for i in {1..6}; do
    check_pid
    osascript -e 'tell application "System Events" to tell process "Diskard" to key code 48'
    sleep 2
    if ! osascript -e 'with timeout of 6 seconds' -e 'tell application "VoiceOver" to return content of last phrase' -e 'end timeout'; then
      echo "::warning::Speech observation unavailable. Do not rate traversal."
      exit 0
    fi
  done
  exit 0
fi
if [[ $1 == mixed ]]; then
  swiftc probes/macos/SignedScan.swift -o "$work/drive"
  fixture=$(mktemp -d /private/tmp/diskard-signed.XXXXXXXX)/Fixture
  mkdir "$fixture"
  launch_restricted
  sleep 4
  check_pid
  python3 - "$work/drive" "$fixture" <<'MIXED'
import os, pathlib, subprocess, sys
root = pathlib.Path(sys.argv[2])
deep = root / 'One/Two/Three/Four/Five/Six/Seven/Eight'
deep.mkdir(parents=True)
source = root / 'Keep.swift'
alias = deep / 'KeepAlias.swift'
source.write_bytes(b'retain')
os.link(source, alias)
docs = [deep / ('Quarterly-' * 12 + suffix) for suffix in ('Café-A.txt', 'Café-B.txt')]
for doc in docs:
    doc.write_bytes(b'hello')
def snapshot():
    return [(p.stat().st_ino, p.read_bytes()) for p in [source, alias, *docs]]
before = snapshot()
assert len(set(before)) == 3 and source.samefile(alias)
subprocess.run([sys.argv[1], str(root), 'mixed'], check=True)
assert before == snapshot() and source.samefile(alias)
print('Mixed fixture original identities and bytes preserved')
MIXED
  quit_app
  exit 0
fi
if [[ $1 == recovery || $1 == finder ]]; then
  [[ $HOME == /Users/runner && -d "$HOME/Downloads" && ! -L "$HOME/Downloads" ]]
  swiftc probes/macos/SignedScan.swift -o "$work/drive"
  fixture=$(mktemp -d "$HOME/Downloads/diskard-signed.XXXXXXXX")/Fixture
  mkdir "$fixture"
  launch_restricted
  sleep 4
  check_pid
  python3 - "$work/drive" "$fixture" "$1" <<'PY'
import hashlib, pathlib, subprocess, sys, uuid
folder = pathlib.Path(sys.argv[2])
assert folder.resolve() == folder and folder.parent.parent == pathlib.Path.home() / 'Downloads'
item = folder / (str(uuid.uuid4()) + '.txt')
keep = folder / 'keep.txt'
with item.open('xb') as f:
    for _ in range(101):
        f.write(b'fixture123' * 100000)
with keep.open('xb') as f:
    f.write(b'keep')
def identity(path):
    s = path.lstat()
    assert not path.is_symlink() and path.is_file()
    return s.st_dev, s.st_ino, hashlib.sha256(path.read_bytes()).digest()
before = identity(item), identity(keep)
subprocess.run([sys.argv[1], str(folder), 'recover', item.name, 'reveal' if sys.argv[3] == 'finder' else 'done'], check=True)
trash = pathlib.Path.home() / '.Trash' / item.name
assert not item.exists() and identity(keep) == before[1] and identity(trash) == before[0]
if sys.argv[3] == 'finder':
    import time
    time.sleep(2)
    subprocess.run(['/usr/bin/osascript', '-', str(trash), str(folder)], input="""
on run argv
    set destinationFolder to POSIX file (item 2 of argv) as alias
    tell application "Finder"
        if not frontmost then error "Show in Trash did not activate Finder"
        set chosen to selection
        if (count of chosen) is not 1 then error "Expected a single fixture"
        set actual to POSIX path of ((item 1 of chosen) as alias)
        if actual is not (item 1 of argv) then error "Wrong fixture selected"
        move (item 1 of chosen) to destinationFolder without replacing
    end tell
end run
""", text=True, check=True, timeout=25)
    for _ in range(30):
        if item.exists():
            break
        time.sleep(0.25)
    assert item.exists() and not trash.exists()
    print("Receipt reveal selected exact fixture and Finder restored original path")
else:
    subprocess.run(['/bin/mv', '-n', str(trash), str(item)], check=True)
assert before == (identity(item), identity(keep)) and not trash.exists()
print('Restored same inode and SHA256, unselected file unchanged')
PY
  if [[ $1 == finder ]]; then focus_app receipt; "$work/drive" "$fixture" dismiss; fi
  quit_app
  exit 0
fi
if [[ $1 == scan ]]; then
  swiftc probes/macos/SignedScan.swift -o "$work/drive"
  fixture=$(mktemp -d /private/tmp/diskard-signed.XXXXXXXX)/Fixture
  mkdir "$fixture"
  python3 - "$fixture" <<'PY'
import sys,pathlib
for i in range(100):
 d=pathlib.Path(sys.argv[1])/str(i)
 d.mkdir()
 for n in range(1000):
  (d/f"{n}.txt").write_bytes(b"x")
PY
  launch_restricted
  sleep 4
  check_pid
  python3 - "$pid" "$work/drive" "$fixture" <<'PY'
import subprocess,socket,os,sys,time
def sockets(pid):
 r=subprocess.run(['lsof','-nP','-a','-p',str(pid),'-i','-Ff'],capture_output=True,text=True,timeout=5)
 assert r.returncode in [0,1] and not r.stderr
 return sum(s.startswith('f') for s in r.stdout.splitlines())
with socket.socket() as s:
 s.bind(('127.0.0.1',0))
 s.listen()
 assert sockets(os.getpid())>0
p=subprocess.Popen(sys.argv[2:])
counts=[]
while p.poll() is None:
 counts.append(sockets(sys.argv[1]))
 time.sleep(.2)
print('Fixture socket samples',len(counts),'peak',max(counts,default=-1))
assert p.returncode==0 and len(counts)>4 and max(counts)==0
PY
  quit_app
  launch_restricted
  sleep 4
  check_pid
  "$work/drive" "$fixture" reopen
  quit_app
  exit 0
fi
if [[ $1 == clean ]]; then
  xattr -w com.apple.quarantine "0083;$(printf %x "$(date +%s)");DiskardQA;$(uuidgen)" "$app"
  xattr -p com.apple.quarantine "$app"
  osascript -e 'with timeout of 45 seconds' -e 'tell application "Finder" to open (POSIX file "'"$app"'" as alias)' -e 'end timeout' &
  for i in {1..12}; do
    sleep 3
    if "$work/inspect" launch; then
      check_pid
      echo "clean quarantined Finder welcome verified"
      exit 0
    fi
  done
  exit 1
fi
demo
"$work/inspect" downloads
quit_app
[[ $(plutil -extract demoScope raw "$prefs") == '/Sample Mac/Downloads' ]]
python3 - "$prefs" <<'PY'
import plistlib,sys
with open(sys.argv[1],'rb') as f: prefs=plistlib.load(f)
assert not prefs.get('sample.trash') and not prefs.get('folders')
print('signed upgrade preserved sample Downloads, no simulated moves or live grants')
PY
