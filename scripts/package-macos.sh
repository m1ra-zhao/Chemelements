#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

version=${1:-1.3.3}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Expected a version such as 1.3.3" >&2; exit 1; }
sdk=$(xcrun --sdk macosx --show-sdk-path)
sdkVersion=$(xcrun --sdk macosx --show-sdk-version)
if (( ${sdkVersion%%.*} < 26 )); then
    echo "Liquid Glass requires a macOS 26 or newer SDK." >&2
    exit 1
fi

# Swift's driver can pass only --sysroot at link time. Clang needs -isysroot
# too, or it may record the deployment target as the linked SDK.
args=(-c release --product Elements --scratch-path "$PWD/.build/macOS-build"
      --arch arm64 --arch x86_64 --sdk "$sdk"
      -Xswiftc -Xclang-linker -Xswiftc -isysroot
      -Xswiftc -Xclang-linker -Xswiftc "$sdk")
swift build "${args[@]}"
binary="$(swift build "${args[@]}" --show-bin-path)/Elements"
for arch in arm64 x86_64; do
    build=$(xcrun vtool -arch "$arch" -show-build "$binary")
    echo "$build"
    linked=$(awk '$1 == "sdk" {print $2}' <<< "$build")
    if [[ "$linked" != "$sdkVersion" ]]; then
        echo "Expected SDK $sdkVersion for $arch, found $linked. Skipping packaging." >&2
        exit 1
    fi
done

# File providers can add FinderInfo to app bundles on a synced Desktop.
# Sign and seal the image in temporary storage before copying it back.
stage=$(mktemp -d "${TMPDIR:-/tmp}/Elements.XXXXXX")
trap 'rm -rf "$stage"' EXIT
contents="$stage/image/Elements.app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
cp -X "$binary" "$contents/MacOS/Elements"
cat > "$contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>Elements</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleIdentifier</key><string>com.zmm.Elements</string>
    <key>CFBundleName</key><string>Elements</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$version</string>
    <key>CFBundleVersion</key><string>$version</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

icons="$stage/AppIcon.iconset"
mkdir "$icons"
for size in 16 32 128 256 512; do
    name="$icons/icon_${size}x${size}"
    sips -Z "$size" Icon/Elements-icon-1024.png --out "$name.png" >/dev/null
    sips -Z "$((size * 2))" Icon/Elements-icon-1024.png --out "$name@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$contents/Resources/AppIcon.icns"
codesign --force --sign - "$stage/image/Elements.app"
codesign --verify --strict --verbose "$stage/image/Elements.app"
ln -s /Applications "$stage/image/Applications"
hdiutil create -volname Elements -srcfolder "$stage/image" -format UDZO "$stage/Elements.dmg"
hdiutil verify "$stage/Elements.dmg"
mkdir -p dist
cp "$stage/Elements.dmg" dist/Elements.dmg
echo "Created $PWD/dist/Elements.dmg"
