#!/bin/bash
#
# TestFlight へアップロードする（テスト → archive → 署名してアップロード）。
#
# 使い方:
#   scripts/testflight-upload.sh            # テスト → archive → アップロード
#   scripts/testflight-upload.sh --dry-run  # テスト → archive まで（アップロードしない）
#
# 前提:
#   - CURRENT_PROJECT_VERSION を前回アップロードした番号より上げて、コミット済みであること
#   - 署名とアップロードに App Store Connect の API キー（アクセス: Admin）を使う。
#     ~/.private_keys/asc-upload.env（リポの外。権限 600）に次の 3 行を置く:
#       ASC_KEY_PATH=<AuthKey_XXXX.p8 の絶対パス>
#       ASC_KEY_ID=<キー ID>
#       ASC_ISSUER_ID=<ASC の「統合」の Issuer ID>
#     App Manager のキーでは Cloud signing permission error で失敗した（2026-11-23）。
#     Admin のキーで、Xcode にログインせずに通った（2026-12-06、1.0 (4)）。
#   - キーが無いときは、Xcode → Settings → Accounts の Apple ID を使う
#     （この Mac ではログインの 24 分後に壊れていたことがある。2026-12-05）
#
#   - Xcode 27 以降（iOS 27 SDK 以降）が入っていること。2027 年 4 月から、それより前の SDK で
#     作ったビルドは App Store Connect に上げられない（ITMS-90725。1.0 (5) で予告のメール。#23）。
#     xcode-select の Xcode が古いときは、/Applications の Xcode*.app から SDK のいちばん新しいものを使う
#
# 環境変数:
#   DEVELOPER_DIR  使う Xcode を決めるとき（例: /Applications/Xcode-27.2.app/Contents/Developer）。
#                  iOS 27 SDK より前なら止まる
#   WORK  ログと archive を置くディレクトリ（既定: 一時ディレクトリ）
#   SIM   アプリのテストに使うシミュレータ名（既定: iPhone 17）
#   ASC_ENV  API キーの設定ファイル（既定: ~/.private_keys/asc-upload.env）

set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
PROJ="$ROOT/ShimaenagaPetGame/ShimaenagaPetGame.xcodeproj"
PBX="$PROJ/project.pbxproj"
SCHEME=ShimaenagaPetGame
TEAM_ID=UUD4WPFJTD
ASC_URL=https://appstoreconnect.apple.com/apps/6838280940/testflight/ios
WORK=${WORK:-$(mktemp -d -t shimaenaga-upload)}
SIM=${SIM:-iPhone 17}
DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

fail() { echo "NG: $*" >&2; echo "ログ: $WORK" >&2; exit 1; }

# 0. 署名に使う API キー（無ければ Xcode のアカウント）
ASC_ENV=${ASC_ENV:-$HOME/.private_keys/asc-upload.env}
AUTH=()
if [ -f "${ASC_ENV}" ]; then
    # shellcheck disable=SC1090
    . "${ASC_ENV}"
    [ -n "${ASC_KEY_PATH:-}" ] && [ -n "${ASC_KEY_ID:-}" ] && [ -n "${ASC_ISSUER_ID:-}" ] \
        || fail "${ASC_ENV} に ASC_KEY_PATH・ASC_KEY_ID・ASC_ISSUER_ID の 3 つがそろっていません"
    [ -r "${ASC_KEY_PATH}" ] || fail "API キーのファイルが読めません: ${ASC_KEY_PATH}"
    AUTH=(-authenticationKeyPath "${ASC_KEY_PATH}" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
    echo "署名: API キー（${ASC_ENV}）"
else
    echo "署名: Xcode のアカウント（${ASC_ENV} が無いため）"
fi

# 0.5. Xcode（iOS 27 SDK 以降。#23）
MIN_SDK_MAJOR=27
sdk_major() {
    local v
    v=$(DEVELOPER_DIR="$1" xcrun --sdk iphoneos --show-sdk-version 2>/dev/null | cut -d. -f1)
    echo "${v:-0}"
}
if [ -n "${DEVELOPER_DIR:-}" ]; then
    [ "$(sdk_major "$DEVELOPER_DIR")" -ge $MIN_SDK_MAJOR ] \
        || fail "DEVELOPER_DIR の Xcode の iOS SDK が ${MIN_SDK_MAJOR} より前です: $DEVELOPER_DIR"
else
    DEVELOPER_DIR=$(xcode-select -p)
    if [ "$(sdk_major "$DEVELOPER_DIR")" -lt $MIN_SDK_MAJOR ]; then
        best=""; best_major=0
        for app in /Applications/Xcode*.app; do
            dir="$app/Contents/Developer"
            [ -d "$dir" ] || continue
            m=$(sdk_major "$dir")
            if [ "$m" -gt "$best_major" ]; then best=$dir; best_major=$m; fi
        done
        [ "$best_major" -ge $MIN_SDK_MAJOR ] \
            || fail "iOS ${MIN_SDK_MAJOR} SDK 以降の Xcode が見つかりません（ITMS-90725。Xcode ${MIN_SDK_MAJOR} 以降を入れてください）"
        DEVELOPER_DIR=$best
    fi
fi
export DEVELOPER_DIR
echo "Xcode: $(xcodebuild -version | head -1)（iOS SDK $(xcrun --sdk iphoneos --show-sdk-version)、$DEVELOPER_DIR）"

# 1. バージョンとビルド番号
version=$(grep -m1 'MARKETING_VERSION = ' "$PBX" | sed -E 's/.*= ([^;]+);/\1/')
builds=$(grep 'CURRENT_PROJECT_VERSION = ' "$PBX" | sed -E 's/.*= ([^;]+);/\1/' | sort -u)
[ "$(echo "$builds" | wc -l | tr -d ' ')" = "1" ] || fail "CURRENT_PROJECT_VERSION がターゲットごとに違います: $(echo $builds)"
echo "== $version ($builds) をアップロードします（ログ: ${WORK}）"

# 2. 未コミットの変更（アップロードしたビルドのソースを git に残すため）
if [ -n "$(git -C "$ROOT" status --porcelain)" ]; then
    if [ $DRY_RUN -eq 1 ]; then
        echo "注意: 未コミットの変更があります（dry-run なので続けます）"
    else
        fail "未コミットの変更があります。コミットしてから実行してください"
    fi
fi

# 3. テスト
echo "-- Core のテスト"
(cd "$ROOT/ShimaenagaGameCore" && swift test) > "$WORK/core-test.log" 2>&1 || fail "Core のテストが通りません（core-test.log）"
grep -E 'Test run with' "$WORK/core-test.log" | tail -1

echo "-- アプリのテスト（${SIM}）"
xcodebuild test -project "$PROJ" -scheme "$SCHEME" -destination "platform=iOS Simulator,name=$SIM" \
    -derivedDataPath "$WORK/dd-test" -skip-testing:ShimaenagaPetGameUITests > "$WORK/app-test.log" 2>&1 \
    || fail "アプリのテストが通りません（app-test.log）"
grep -E 'TEST SUCCEEDED' "$WORK/app-test.log" | tail -1

# 4. archive
echo "-- archive"
xcodebuild -project "$PROJ" -scheme "$SCHEME" -destination 'generic/platform=iOS' \
    -derivedDataPath "$WORK/dd-archive" -archivePath "$WORK/app.xcarchive" -allowProvisioningUpdates ${AUTH[@]+"${AUTH[@]}"} archive \
    > "$WORK/archive.log" 2>&1 || fail "archive に失敗しました（archive.log）"
grep -E 'ARCHIVE SUCCEEDED' "$WORK/archive.log" | tail -1

if [ $DRY_RUN -eq 1 ]; then
    echo "dry-run のため、アップロードはしません（archive: $WORK/app.xcarchive）"
    exit 0
fi

# 5. 署名してアップロード
echo "-- アップロード"
cat > "$WORK/export.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>destination</key><string>upload</string>
<key>signingStyle</key><string>automatic</string>
<key>teamID</key><string>$TEAM_ID</string>
</dict></plist>
EOF
if ! xcodebuild -exportArchive -archivePath "$WORK/app.xcarchive" -exportOptionsPlist "$WORK/export.plist" \
    -exportPath "$WORK/export" -allowProvisioningUpdates ${AUTH[@]+"${AUTH[@]}"} > "$WORK/export.log" 2>&1; then
    if grep -q 'Failed to Use Accounts' "$WORK/export.log"; then
        fail "Xcode のアカウントが使えません。${ASC_ENV} に Admin の API キーを置くと、ログインせずに上げられます（上の「前提」を参照）"
    fi
    grep -q 'Cloud signing permission error' "$WORK/export.log" \
        && fail "API キーの権限が足りません（Cloud signing permission error）。アクセスが Admin のキーを使ってください"
    fail "アップロードに失敗しました（export.log）"
fi
grep -E 'Upload succeeded' "$WORK/export.log" | tail -1
grep -E 'warning:' "$WORK/export.log" | cut -c1-200

echo "OK: $version ($builds) をアップロードしました。Apple 側の処理（10 分前後）が終わると、内部グループ「shinya」に自動で配信されます"
echo "確認: $ASC_URL"
echo "次: CURRENT_PROJECT_VERSION を $((builds + 1)) に上げておくと、次のアップロードで番号の重複を防げます"
