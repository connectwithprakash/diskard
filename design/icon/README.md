# Diskard app icon

Build 9 uses the dark segmented D. The SVG is the foreground. The renderer adds the tile and transparent macOS margins. The mark shifts ten units right on the 1024-unit grid and the stem is four units narrower than in the original study. Light and tinted treatments remain studies.

Run from the repository root on macOS to regenerate the artwork. Commit the compiled icon with its source. Normal app builds copy it before signing.

```sh
mkdir -p target/mac/IconQA
swiftc design/icon/render.swift -o target/mac/IconQA/render
target/mac/IconQA/render
iconutil -c icns target/mac/IconQA/Diskard.iconset -o apps/macos/Diskard.icns
bash apps/macos/build.sh --preview
```
