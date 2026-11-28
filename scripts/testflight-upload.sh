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
#   - Xcode → Settings → Accounts に Apple ID でログイン済みであること
#     （手元の API キーではクラウド署名の権限が足りない。2026-11-23 に確認）
#
# 環境変数:
#   WORK  ログと archive を置くディレクトリ（既定: 一時ディレクトリ）
#   SIM   アプリのテストに使うシミュレータ名（既定: iPhone 17）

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
    -derivedDataPath "$WORK/dd-archive" -archivePath "$WORK/app.xcarchive" -allowProvisioningUpdates archive \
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
    -exportPath "$WORK/export" -allowProvisioningUpdates > "$WORK/export.log" 2>&1; then
    if grep -q 'Failed to Use Accounts' "$WORK/export.log"; then
        fail "Xcode のアカウントが使えません。Xcode → Settings → Accounts で Apple ID にログインし直してから、もう一度実行してください（2026-11-28 はこれで通りました）"
    fi
    fail "アップロードに失敗しました（export.log）"
fi
grep -E 'Upload succeeded' "$WORK/export.log" | tail -1
grep -E 'warning:' "$WORK/export.log" | cut -c1-200

echo "OK: $version ($builds) をアップロードしました。Apple 側の処理（10 分前後）が終わると、内部グループ「shinya」に自動で配信されます"
echo "確認: $ASC_URL"
echo "次: CURRENT_PROJECT_VERSION を $((builds + 1)) に上げておくと、次のアップロードで番号の重複を防げます"
