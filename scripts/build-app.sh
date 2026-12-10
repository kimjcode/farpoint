#!/usr/bin/env bash
# Builds Farpoint.app from the Swift package, signs it with the
# sandbox entitlements and the hardened runtime, then verifies both.
#
# Usage: scripts/build-app.sh [--debug]
#   (no option)        release build, universal (Apple silicon and Intel): build/Farpoint.app
#   --debug            debug build with the Debug menu, this Mac only (build/debug/Farpoint.app)
#   CODESIGN_IDENTITY  signing identity (default "-" = ad-hoc, local use only)
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="Farpoint"
ENTITLEMENTS="Support/${APP_NAME}.entitlements"
CONFIG="release"
OUT_DIR="build"
ARCHS=(--arch arm64 --arch x86_64)
case "${1:-}" in
    "") ;;
    --debug) CONFIG="debug"; OUT_DIR="build/debug"; ARCHS=() ;;
    *) echo "usage: $0 [--debug]" >&2; exit 2 ;;
esac
APP="${OUT_DIR}/${APP_NAME}.app"
IDENTITY="${CODESIGN_IDENTITY:--}"

# Every entitlement must be listed here. Adding one is a security decision:
# update this list, SECURITY.md and both READMEs in the same change.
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

echo "==> Checking localizations"
/usr/bin/python3 -I - Support/Localization Sources <<'PY'
import json, pathlib, re, subprocess, sys
loc_dir, src_dir = map(pathlib.Path, sys.argv[1:3])
langs = {}
for f in sorted(loc_dir.glob("*.lproj/Localizable.strings")):
    out = subprocess.run(["plutil", "-convert", "json", "-o", "-", str(f)], capture_output=True, text=True)
    if out.returncode != 0:
        sys.exit(f"error: {f} is not a valid .strings file: {out.stderr.strip()}")
    langs[f.parent.stem] = json.loads(out.stdout)
if set(langs) != {"en", "zh-Hant"}:
    sys.exit(f"error: expected en and zh-Hant, found {sorted(langs)}")
used = set()
for f in src_dir.rglob("*.swift"):
    used |= set(re.findall(r'\bL\("([^"]+)"\)', f.read_text(encoding="utf-8")))
spec = re.compile(r"%(?:\d+\$)?[@dfs]")
errors = []
for lang, table in langs.items():
    errors += [f"{lang}: missing key {k}" for k in sorted(used - set(table))]
    errors += [f"{lang}: unused key {k}" for k in sorted(set(table) - used)]
for k in sorted(used & set(langs["en"]) & set(langs["zh-Hant"])):
    if sorted(spec.findall(langs["en"][k])) != sorted(spec.findall(langs["zh-Hant"][k])):
        errors.append(f"format specifiers differ for {k}")
if errors:
    sys.exit("error: " + "\n       ".join(errors))
print(f"    {len(used)} keys, languages: {', '.join(sorted(langs))}")
PY

echo "==> Building ${CONFIG} binary"
swift build -c "$CONFIG" ${ARCHS[@]+"${ARCHS[@]}"}
BIN_DIR=$(swift build -c "$CONFIG" ${ARCHS[@]+"${ARCHS[@]}"} --show-bin-path)

echo "==> Assembling ${APP}"
rm -rf "$APP"
mkdir -p "${APP}/Contents/MacOS"
cp "${BIN_DIR}/${APP_NAME}" "${APP}/Contents/MacOS/${APP_NAME}"
cp Support/Info.plist "${APP}/Contents/Info.plist"
mkdir -p "${APP}/Contents/Resources"
cp -R Support/Localization/*.lproj "${APP}/Contents/Resources/"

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

if [[ "$CONFIG" == "release" ]]; then
    archs=$(lipo -archs "${APP}/Contents/MacOS/${APP_NAME}")
    if [[ "$archs" != *arm64* || "$archs" != *x86_64* ]]; then
        echo "error: release binary must be universal, got: ${archs}" >&2
        exit 1
    fi
    echo "    universal binary: ${archs}"
fi

echo "==> Done: ${APP}"
