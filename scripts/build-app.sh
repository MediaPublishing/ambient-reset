#!/bin/zsh
set -euo pipefail

PROJECT_ROOT="${0:A:h:h}"
APP_NAME="Ambient Reset"
APP_BUNDLE="$PROJECT_ROOT/dist/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"

cd "$PROJECT_ROOT"
BUILD_FLAGS=(-c release)
if [[ "${UNIVERSAL:-0}" == 1 ]]; then
  BUILD_FLAGS+=(--arch arm64 --arch x86_64)
fi
swift build "${BUILD_FLAGS[@]}" >&2
BIN_DIR="$(swift build "${BUILD_FLAGS[@]}" --show-bin-path)"

mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"
cp "$BIN_DIR/AmbientReset" "$CONTENTS/MacOS/AmbientReset"
cp "$PROJECT_ROOT/Support/Info.plist" "$CONTENTS/Info.plist"

ICON_WORK="$(mktemp -d)"
ICON_PNG="$ICON_WORK/AppIcon.png"
ICONSET="$ICON_WORK/AppIcon.iconset"
mkdir -p "$ICONSET"

if sips -s format png "$PROJECT_ROOT/Assets/AppIcon.svg" --out "$ICON_PNG" >/dev/null 2>&1; then
  :
else
  qlmanage -t -s 1024 -o "$ICON_WORK" "$PROJECT_ROOT/Assets/AppIcon.svg" >/dev/null 2>&1
  mv "$ICON_WORK/AppIcon.svg.png" "$ICON_PNG"
fi

for SIZE in 16 32 128 256 512; do
  sips -z "$SIZE" "$SIZE" "$ICON_PNG" --out "$ICONSET/icon_${SIZE}x${SIZE}.png" >/dev/null
  DOUBLE=$((SIZE * 2))
  sips -z "$DOUBLE" "$DOUBLE" "$ICON_PNG" --out "$ICONSET/icon_${SIZE}x${SIZE}@2x.png" >/dev/null
done

iconutil -c icns "$ICONSET" -o "$CONTENTS/Resources/AppIcon.icns"
plutil -lint "$CONTENTS/Info.plist" >/dev/null
codesign --force --deep --sign - "$APP_BUNDLE" >/dev/null

echo "$APP_BUNDLE"
