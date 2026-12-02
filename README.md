# Elements

A native macOS chemistry app built with SwiftUI, SceneKit, and Liquid Glass styling.

## Features

- **Data Tables:** Interactive Periodic Table alongside IB Data Booklet property tables (Electronegativity; Melting & Boiling Points at 101.325 kPa; First Ionization Energy, Electron Affinity & Electronegativity; Atomic & Ionic Radii).
- **3D Molecule Builder:** Drag or click elements to construct 3D molecules with VSEPR geometry, CPK element colors, single/double/triple bonds, valence orbitals (`s`, `p`, `d`, `f`), and electron probability clouds.

## Download & Install (macOS 14+)

1. Download **`Elements-macOS.zip`** from the [Releases](../../releases) page.
2. Double-click `Elements-macOS.zip` to extract **`Elements.app`**, then drag **`Elements.app`** into your **Applications** folder.
3. **First launch:** Because the app is not notarized with a paid Apple Developer account, macOS will show a security warning the first time you open it:
   - Open `Elements.app` once and click **Done** on the warning dialog.
   - Open **System Settings → Privacy & Security**, scroll down, and click **Open Anyway**.
   - *(Alternative)* Run `xattr -cr /Applications/Elements.app` in Terminal.

## Build from Source

Requires macOS 14+ and Swift 6.0+ (Xcode Command Line Tools):

```bash
swift build -c release --arch arm64 --arch x86_64
```
