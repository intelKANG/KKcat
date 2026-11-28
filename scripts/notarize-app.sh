#!/usr/bin/env zsh
set -euo pipefail

ROOT="${0:A:h:h}"
cd "$ROOT"

SKIP_BUILD=0
for arg in "$@"; do
    case "$arg" in
        --skip-build) SKIP_BUILD=1 ;;
        *) print -u2 "Usage: $0 [--skip-build]"; exit 1 ;;
    esac
done

# Auto-adopt macOS system HTTPS proxy if active so Apple timestamp & notary servers stay reachable
if [[ -z "${https_proxy:-}" && -z "${HTTPS_PROXY:-}" ]] && command -v scutil >/dev/null 2>&1; then
    proxy_en="$(scutil --proxy | awk '/HTTPSEnable/ {print $3}')"
    proxy_host="$(scutil --proxy | awk '/HTTPSProxy/ {print $3}')"
    proxy_port="$(scutil --proxy | awk '/HTTPSPort/ {print $3}')"
    if [[ "$proxy_en" == "1" && -n "$proxy_host" && -n "$proxy_port" ]]; then
        export https_proxy="http://${proxy_host}:${proxy_port}"
        export http_proxy="http://${proxy_host}:${proxy_port}"
    fi
fi

# 1. Verify Developer ID Application certificate in Keychain
DEV_IDENTITY="${KKPAW_SIGN_IDENTITY:-${KKCAT_SIGN_IDENTITY:-}}"
if [[ -z "$DEV_IDENTITY" ]]; then
    DEV_IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Developer ID Application:/ {print $2; exit}')"
fi
if [[ -z "$DEV_IDENTITY" ]]; then
    print -u2 "Error: 未在钥匙串中找到 Developer ID Application 证书。"
    exit 1
fi

# 2. Resolve notarytool authentication (Keychain profile or Apple ID / API Key env vars)
typeset -a NOTARY_AUTH_ARGS
NOTARY_AUTH_ARGS=()
if [[ -n "${APPLE_API_KEY_PATH:-}" && -n "${APPLE_API_KEY_ID:-}" && -n "${APPLE_API_ISSUER:-}" ]]; then
    NOTARY_AUTH_ARGS=(--key "$APPLE_API_KEY_PATH" --key-id "$APPLE_API_KEY_ID" --issuer "$APPLE_API_ISSUER")
elif [[ -n "${APPLE_ID:-}" && -n "${APPLE_APP_PASSWORD:-}" ]]; then
    TEAM_ID="${APPLE_TEAM_ID:-AR7E4MUM8B}"
    NOTARY_AUTH_ARGS=(--apple-id "$APPLE_ID" --team-id "$TEAM_ID" --password "$APPLE_APP_PASSWORD")
else
    PROFILE=""
    for candidate in "${NOTARY_PROFILE:-}" "AppleNotary" "kkPawNotary" "KKcatNotary" "KKvoiceNotary"; do
        [[ -z "$candidate" ]] && continue
        if xcrun notarytool history --keychain-profile "$candidate" >/dev/null 2>&1; then
            PROFILE="$candidate"
            break
        fi
        if xcrun notarytool history --keychain-profile "$candidate" --keychain "$HOME/Library/Keychains/login.keychain-db" >/dev/null 2>&1; then
            NOTARY_AUTH_ARGS=(--keychain-profile "$candidate" --keychain "$HOME/Library/Keychains/login.keychain-db")
            PROFILE="$candidate"
            break
        fi
    done
    if [[ -z "$PROFILE" ]]; then
        print -u2 "Error: 未找到可用的 notarytool 凭据配置（如 AppleNotary）。"
        print -u2 "请在本机终端执行一次保存凭据："
        print -u2 "  xcrun notarytool store-credentials \"AppleNotary\" --apple-id \"你的AppleID邮箱\" --team-id \"AR7E4MUM8B\" --password \"App专用密码\" --keychain \"$HOME/Library/Keychains/login.keychain-db\""
        exit 1
    fi
    if [[ ${#NOTARY_AUTH_ARGS[@]} -eq 0 ]]; then
        NOTARY_AUTH_ARGS=(--keychain-profile "$PROFILE")
    fi
fi

# 3. Build Universal (arm64 + x86_64) Hardened Runtime + Timestamped kkPaw.app
if [[ "$SKIP_BUILD" -eq 1 && -d "$ROOT/kkPaw.app" ]]; then
    print "==> Reusing existing Universal bundle and applying official Apple timestamp..."
    env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
        codesign --force --options runtime --timestamp --sign "$DEV_IDENTITY" --identifier "com.kang.kkpaw" "$ROOT/kkPaw.app" \
        || codesign --force --options runtime --timestamp --sign "$DEV_IDENTITY" --identifier "com.kang.kkpaw" "$ROOT/kkPaw.app"
    codesign --verify --deep --strict "$ROOT/kkPaw.app"
else
    KKPAW_SIGN_IDENTITY="$DEV_IDENTITY" KKPAW_CODESIGN_TIMESTAMP=1 "$ROOT/build.sh" --universal
fi

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$ROOT/kkPaw.app/Contents/Info.plist")"
DIST_DIR="$ROOT/dist"
mkdir -p "$DIST_DIR"

STAGE_APP="$DIST_DIR/kkPaw.app"
rm -rf "$STAGE_APP"
ditto "$ROOT/kkPaw.app" "$STAGE_APP"

SUBMIT_ZIP="$DIST_DIR/kkPaw-notarize-upload.zip"
rm -f "$SUBMIT_ZIP"
ditto -c -k --sequesterRsrc --keepParent "$STAGE_APP" "$SUBMIT_ZIP"

print "==> Submitting $SUBMIT_ZIP to Apple Notarization Service..."
xcrun notarytool submit "$SUBMIT_ZIP" "${NOTARY_AUTH_ARGS[@]}" --wait
rm -f "$SUBMIT_ZIP"

print "==> Stapling notarization ticket to kkPaw.app..."
xcrun stapler staple "$STAGE_APP"
xcrun stapler validate "$STAGE_APP"
spctl -a -vvv -t exec "$STAGE_APP"

# 4. Sync stapled bundle back to repo root kkPaw.app (and /Applications if installed)
rm -rf "$ROOT/kkPaw.app"
ditto "$STAGE_APP" "$ROOT/kkPaw.app"
if [[ -d "/Applications/kkPaw.app" ]]; then
    rm -rf "/Applications/kkPaw.app"
    ditto "$STAGE_APP" "/Applications/kkPaw.app"
    print "==> Updated /Applications/kkPaw.app with stapled notarized build."
fi

# 5. Package friend-ready ZIP and drag-to-Applications DMG (also signed + notarized + stapled)
FINAL_ZIP="$DIST_DIR/kkPaw-v${VERSION}-macOS-Universal.zip"
rm -f "$FINAL_ZIP"
ditto -c -k --sequesterRsrc --keepParent "$STAGE_APP" "$FINAL_ZIP"

DMG_STAGE="$(mktemp -d)"
trap 'rm -rf "$DMG_STAGE"' EXIT
ditto "$STAGE_APP" "$DMG_STAGE/kkPaw.app"
ln -s /Applications "$DMG_STAGE/Applications"

FINAL_DMG="$DIST_DIR/kkPaw-v${VERSION}-macOS-Universal.dmg"
rm -f "$FINAL_DMG"
hdiutil create -volname "kkPaw" -srcfolder "$DMG_STAGE" -ov -format UDZO "$FINAL_DMG"
env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
    codesign --force --timestamp --sign "$DEV_IDENTITY" "$FINAL_DMG" \
    || codesign --force --timestamp --sign "$DEV_IDENTITY" "$FINAL_DMG"

print "==> Notarizing & stapling DMG ($FINAL_DMG)..."
xcrun notarytool submit "$FINAL_DMG" "${NOTARY_AUTH_ARGS[@]}" --wait
xcrun stapler staple "$FINAL_DMG"
xcrun stapler validate "$FINAL_DMG"

print "==> Done! Friend-ready notarized packages:"
print "  1) DMG: $FINAL_DMG"
print "  2) ZIP: $FINAL_ZIP"
