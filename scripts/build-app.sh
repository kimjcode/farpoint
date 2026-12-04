#!/usr/bin/env bash
# Builds Farpoint.app from the Swift package, signs it with the
# sandbox entitlements and the hardened runtime, then verifies both.
#
# Usage: scripts/build-app.sh [--debug]
#   --debug            debug build with the Debug menu (build/debug/Farpoint.app)
#   CODESIGN_IDENTITY  signing identity (default "-" = ad-hoc, local use only)
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="Farpoint"
ENTITLEMENTS="Support/${APP_NAME}.entitlements"
CONFIG="release"
OUT_DIR="build"
case "${1:-}" in
    "") ;;
    --debug) CONFIG="debug"; OUT_DIR="build/debug" ;;
    *) echo "usage: $0 [--debug]" >&2; exit 2 ;;
esac
APP="${OUT_DIR}/${APP_NAME}.app"
IDENTITY="${CODESIGN_IDENTITY:--}"

# Every entitlement must be listed here. Adding one is a security decision:
# update this list, SECURITY.md and the README in the same change.
ALLOWED_ENTITLEMENTS="com.apple.security.app-sandbox"

echo "==> Checking entitlements allowlist"
plutil -convert json -o - "$ENTITLEMENTS" | /usr/bin/python3 -I -c '
import json, sys
allowed = set(sys.argv[1].split())
ents = json.load(sys.stdin)
extra = sorted(set(ents) - allowed)
if extra:
    sys.exit("error: entitlements not in the allowlist: " + ", ".join(extra))
if ents.get("com.apple.security.app-sandbox") is not True:
    sys.exit("error: App Sandbox must be enabled")
' "$ALLOWED_ENTITLEMENTS"

echo "==> Building ${CONFIG} binary"
swift build -c "$CONFIG"
BIN_DIR=$(swift build -c "$CONFIG" --show-bin-path)

echo "==> Assembling ${APP}"
rm -rf "$APP"
mkdir -p "${APP}/Contents/MacOS"
cp "${BIN_DIR}/${APP_NAME}" "${APP}/Contents/MacOS/${APP_NAME}"
cp Support/Info.plist "${APP}/Contents/Info.plist"

echo "==> Signing (identity: ${IDENTITY})"
codesign --force --options runtime \
    --entitlements "$ENTITLEMENTS" \
    --sign "$IDENTITY" \
    "$APP"

echo "==> Verifying signature, hardened runtime and entitlements"
codesign --verify --strict --verbose=2 "$APP"
sig_info=$(codesign --display --verbose=2 "$APP" 2>&1)
if ! grep -q "flags=.*runtime" <<<"$sig_info"; then
    echo "error: hardened runtime is not enabled" >&2
    exit 1
fi
signed=$(codesign --display --entitlements - --xml "$APP" 2>/dev/null | plutil -convert json -o - -)
expected=$(plutil -convert json -o - "$ENTITLEMENTS")
if [[ "$signed" != "$expected" ]]; then
    echo "error: signed entitlements differ from ${ENTITLEMENTS}" >&2
    exit 1
fi

echo "==> Done: ${APP}"
