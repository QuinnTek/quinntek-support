#!/usr/bin/env bash
# QuinnTek: seals the unsigned Apple-chip Mac app, then checks that every part of it is for Apple chips.
#   quinntek-mac-finish.sh <QuinnTek.app> <entitlements file>
# We have no Apple certificate. build.py adds "service" after Xcode has sealed the app, which breaks the seal, and an
# Apple-chip Mac calls a downloaded app with a broken seal "damaged". A fresh seal avoids that. It is not a real
# signature, so a Mac still warns before opening the app for the first time.
set -euo pipefail
app=$1
entitlements=$2

echo "== Seal as built"
codesign --verify --deep --strict --verbose=2 "$app" 2>&1 || true
codesign --force --sign - "$app/Contents/MacOS/service"
codesign --force --sign - --entitlements "$entitlements" "$app"
echo "== Seal now"
codesign --verify --deep --strict --verbose=2 "$app"

echo "== Which chips each part is for, and the oldest macOS it runs on"
count=0
bad=0
while IFS= read -r -d '' file; do
  archs=$(lipo -archs "$file" 2>/dev/null) || continue
  count=$((count + 1))
  oldest=$(vtool -arch arm64 -show-build "$file" 2>/dev/null | awk '/minos/{print $2; exit}') || true
  echo "$archs | macOS ${oldest:-?} | ${file#"$app"/}"
  [[ " $archs " == *" arm64 "* ]] || bad=$((bad + 1))
done < <(find "$app" -type f -print0)
echo "$count parts, $bad not for Apple chips"
[[ "$count" -gt 5 && "$bad" -eq 0 ]]
