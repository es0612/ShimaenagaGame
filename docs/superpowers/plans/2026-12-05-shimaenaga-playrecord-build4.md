# ビルド 4 遊びの記録 Implementation Plan

> **ステータス: validating（2026-12-06 Task 1〜6 Step 5 まで済み: 実機チェック・PR #14 マージ・1.0 (4) を TestFlight にアップロード〔`Upload succeeded`。ASC の処理は未確認〕・Issue #5 にコメント。Step 7 の引き継ぎは 12-06 に確認した〔Issue #5〕。設計書 §7 の 1 つ目の物差しは 12-08 に成り立ち、2 つ目は測っていない。スイッチャーで閉じた回は 12-08 に実機で 1 行書かれた〔#17 は close〕）**

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 前面→背面の 1 回ごとに 1 行を、アプリの中のファイル `playlog.jsonl` に 30 日分残し、図鑑の丸の列を 3 秒長押しすると共有シートで書き出せるビルド 4 を作る。Claude がそのファイルから物差しの表を出せるようにする。

**Architecture:** 記録 1 行の形（`PlayRecord`）とファイルへの追記・古い行の削除（`PlayRecordStore`）は Core に置き、Swift Testing で TDD する。集計は今の `PlayTally` に「図鑑からもう一度」と「イベント」を足して使う。アプリは背面に回ったとき（今の `PlayLog.background` と同じ所）に 1 行を足し、図鑑の丸の列の長押しで共有シートを出す。表を出す道具は Python（標準ライブラリだけ）。

**Tech Stack:** Swift（アプリ `SWIFT_VERSION = 5.0`、Core tools 5.9。変えない）/ SwiftUI / Swift Testing / ローカル SPM / `UIActivityViewController` / Python 3（標準ライブラリ）/ xcodebuild

**Spec:** `docs/superpowers/specs/2026-12-05-shimaenaga-playrecord-build4-design.md`（前の版: `2026-12-05-shimaenaga-tabemono-v2-design.md`）

## Global Constraints

- iOS 18.5 以上・iPhone 縦向き。広告・課金なし。画像・音声ファイルは入れない（v2 と同じ）。
- 記録に名前・写真・位置など個人を特定する値を入れない。サーバーへ送らない。
- 図鑑の保存（`zukan.json`・`ZukanState` の形）を変えない。`ZukanStoreTests` の v1 の JSON と `loadsV1Format`・`loadsV1FormatWithoutDays`・`v1BackupIsNeverOverwritten` は消さず書き換えず通す。
- OS のログ（`PlayLog`・#9）は消さず、`PlayTally.summary` の形も変えない（`PlayTallyTests` の既存 4 つを書き換えない）。
- 記録のファイル: Application Support の `playlog.jsonl`。1 行 1 つの JSON（JSON Lines、UTF-8、行末 `\n`）。
- 1 行の JSON のキー（Swift と `playlog-report.py` で同じ）: `start`（ISO 8601、例 `"2026-12-06T09:30:00Z"`）・`seconds`・`build`・`berry`・`pet`・`poke`・`foods`（`{"<Shigusa の rawValue>": 回数}`、0 回は入れない）・`zukanOpens`・`replays`（`foods` と同じ形）・`events`（文字列の配列: `"newFood:<rawValue>"`・`"firstTaste:<rawValue>"`・`"seeYouTomorrow"`、起きた順）・`shelf`（`unlocked` の数）・`tasted`（`tasted` の数）・`v1Backup`（真偽）。
- 残すのは `start` が追記の時刻から 30 日（`30 * 86_400` 秒）以内の行。ちょうど 30 日は残す。`start` が追記の時刻より未来（時計を戻された）の行は消さない。読めない行は消さずにそのまま残す。
- 記録の追記・読み込みが失敗してもアプリは落ちない（`PlayLog.saveFailed` に残すだけ）。
- 書き出しは図鑑の丸の列（進み具合）を 3 秒長押し。「とじる」には付けない。記録のファイルがまだ無いときは何も出さない。
- コミット前に Core テスト（`cd ShimaenagaGameCore && swift test`）とアプリテスト（`xcodebuild test -project ShimaenagaPetGame/ShimaenagaPetGame.xcodeproj -scheme ShimaenagaPetGame -destination 'platform=iOS Simulator,name=iPhone 17' -skip-testing:ShimaenagaPetGameUITests`）を通す。ドキュメント・コメントは日本語。stage はパス指定（`git add -A` を使わない）。Edit の後は `git diff | cat -e` で触っていない行が変わっていないかを見る。
- 作業ブランチ `feat/playrecord-build4`（`docs/build4-playrecord-design` から切る。設計書とこの計画のコミットを含む）。

## Review Focus

1. 端末の時計を戻した後に追記する（前の行の `start` が今より未来）→ その行は消えない。→ Task 2 の `futureStartIsKept`
2. ファイルの途中に読めない行がある（書きかけで落ちた等）→ 読み込みは他の行を全部返し、次の追記でもその行は消えない。→ Task 2 の `unreadableLineIsSkippedAndKept`
3. 一度も背面に回っていない（初めて起動してすぐ図鑑を開いた）ときに丸の列を長押し → 共有シートは出ず、落ちない。→ Task 2 の `exportURLIsNilWithoutFile`、Task 4 の Step 3
4. 子どもが「とじる」を 3 秒押し続ける → 図鑑が閉じるだけで、共有シートは出ない。→ Task 6 の実機チェック `testHoldCloseDoesNotShare`
5. 図鑑からもう一度を速く 2 回タップ（2 回目は積まれない）→ 記録の `replays` は 1。→ Task 3 の `replayCountedOnlyWhenQueued`

---

## File Structure

| ファイル | 変更 |
| --- | --- |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/PlayTally.swift` | `replays`・`events` と、それを数えるメソッドを足す |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/PlayRecord.swift` | 新規。記録 1 行の形 |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/PlayRecordStore.swift` | 新規。追記・30 日・読み込み・書き出し用の URL |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/ZukanStore.swift` | `hasV1Backup` を足す（保存の形は変えない） |
| `ShimaenagaGameCore/Tests/ShimaenagaGameCoreTests/PlayRecordTests.swift`・`PlayRecordStoreTests.swift` | 新規 |
| `ShimaenagaPetGame/ShimaenagaPetGame/ZukanModel.swift` | 再生とイベントを数える。`makeRecord` |
| `ShimaenagaPetGame/ShimaenagaPetGame/ShimaenagaPetGameApp.swift` | 背面に回ったら 1 行足す |
| `ShimaenagaPetGame/ShimaenagaPetGame/ZukanView.swift` | 丸の列の長押しで共有シート |
| `ShimaenagaPetGame/ShimaenagaPetGame/ActivityView.swift` | 新規。`UIActivityViewController` を包む |
| `scripts/playlog-report.py`・`scripts/test_playlog_report.py` | 新規。物差しの表 |

アプリのフォルダは同期フォルダなので、ファイルの追加で pbxproj を編集しない。

---

### Task 1: 記録 1 行の形（`PlayTally` を足し、`PlayRecord`）

**Files:**
- Modify: `PlayTally.swift`、`Tests/.../PlayTallyTests.swift`（足すだけ）
- Create: `PlayRecord.swift`、`Tests/.../PlayRecordTests.swift`

**Interfaces:**
- Produces:
  - `PlayTally` に `public private(set) var replays: [Shigusa: Int]`・`public private(set) var events: [ZukanEvent]`・`public mutating func countReplay(_ shigusa: Shigusa)`・`public mutating func note(_ event: ZukanEvent)`。`summary` は変えない
  - `public struct PlayRecord: Codable, Equatable, Sendable`（プロパティは Global Constraints のキーと同じ名前・`foods`/`replays` は `[String: Int]`・`events` は `[String]`・`start` は `Date`）
  - `public init(tally: PlayTally, start: Date, seconds: Int, build: String, shelf: Int, tasted: Int, v1Backup: Bool)`
  - `public static func encoder() -> JSONEncoder`（`.iso8601`・`.sortedKeys`）と `public static func decoder() -> JSONDecoder`（`.iso8601`）

- [ ] **Step 1: 失敗するテストを書く**

```swift
// PlayTallyTests に足す
@Test func countsReplaysAndEvents()   // countReplay(.dance)×2・note(.newFood(.bathe))・note(.firstTaste(.preen, isLast: false)) → replays[.dance] == 2、events == [.newFood(.bathe), .firstTaste(.preen, isLast: false)]、summary(foregroundSeconds: 1) は足す前と同じ文字列
// PlayRecordTests
@Test func buildsFromTally()          // food(.nap)×3・berry・countZukanOpen・countReplay(.dance)・note(.newFood(.bathe))・note(.firstTaste(.nap, isLast: false))・note(.seeYouTomorrow) → foods == ["nap": 3]、replays == ["dance": 1]、events == ["newFood:bathe", "firstTaste:nap", "seeYouTomorrow"]、berry 1、zukanOpens 1、seconds・build・shelf・tasted・v1Backup は渡した値
@Test func jsonKeysAreFixed()         // encoder() で 1 件を JSON にし、JSONSerialization で読んだキーの集合 == ["start","seconds","build","berry","pet","poke","foods","zukanOpens","replays","events","shelf","tasted","v1Backup"]、start は "2026-12-06T09:30:00Z"
@Test func roundTrips()               // encoder() → decoder() で == 
```

- [ ] **Step 2: Core テストを実行し、落ちることを確かめる**
- [ ] **Step 3: 実装し、Core テストがすべて通ることを確かめる**（アプリはこの Task では触らない。アプリテストも通ること）
- [ ] **Step 4: Commit** `feat: 遊びの記録 1 行の形を足す`

### Task 2: 記録のファイル（`PlayRecordStore`）と控えの有無

**Files:**
- Create: `PlayRecordStore.swift`、`Tests/.../PlayRecordStoreTests.swift`
- Modify: `ZukanStore.swift`（`hasV1Backup`）、`Tests/.../ZukanStoreTests.swift`（足すだけ）

**Interfaces:**
- Consumes: Task 1 の `PlayRecord`・`encoder()`・`decoder()`
- Produces:
  - `public struct PlayRecordStore: Sendable { public let fileURL: URL; public init(fileURL: URL); public func append(_ record: PlayRecord, now: Date) throws; public func load() -> [PlayRecord]; public func exportURL() -> URL?; public static func defaultFileURL() throws -> URL }`
  - `append`: 今の行を読み、30 日より前の行を除き（Global Constraints の規則）、新しい行を末尾に足して `.atomic` で書く。`exportURL`: ファイルがあれば `fileURL`、無ければ nil。`defaultFileURL`: Application Support（無ければ作る）の `playlog.jsonl`
  - `ZukanStore` に `public var hasV1Backup: Bool`（同じフォルダの `<名前>.v1-backup.json` があるか）

- [ ] **Step 1: 失敗するテストを書く**（一時フォルダのファイルで。日付は `Date(timeIntervalSince1970:)` の固定値）

```swift
@Test func appendKeepsEarlierLines()        // 2 回 append → load() が 2 件、1 件目が先
@Test func thirtyDayBoundary()              // 1 件目 start=t0 で append(now: t0)。その後 now を t0+29日・t0+30日・t0+31日 と進めて 1 件ずつ append。29日・30日の追記の後は 1 件目が残り、31日の追記の後は 1 件目だけが消える（2〜4 件目は残る）
@Test func futureStartIsKept()              // start=t0+10日 の行がある状態で append(now: t0) → その行は残る
@Test func unreadableLineIsSkippedAndKept() // ファイルに「正しい行・"{broken" ・正しい行」を書く → load() は 2 件。append の後も "{broken" の行がファイルに残り、load() は 3 件
@Test func startsWithoutFile()              // ファイル無しで load() == []、append 1 回で load() 1 件
@Test func exportURLIsNilWithoutFile()      // ファイル無しで nil、append の後は fileURL
@Test func fileIsJSONLines()                // 2 回 append → 中身を "\n" で分けると空でない行が 2 つ、それぞれ decoder() で読める
// ZukanStoreTests に足す
@Test func hasV1BackupAfterLoadingV1File()  // v1 の形（unlocked あり）を書く → load() の前は false、後は true
```

- [ ] **Step 2: Core テストを実行し、落ちることを確かめる**
- [ ] **Step 3: 実装し、Core テスト・アプリテストがすべて通ることを確かめる**
- [ ] **Step 4: Commit** `feat: 遊びの記録をファイルに 30 日分残す`

### Task 3: アプリで 1 行を足す（`ZukanModel`・App）

**Files:**
- Modify: `ZukanModel.swift`、`ShimaenagaPetGameApp.swift`、`ShimaenagaPetGameTests/ZukanModelTests.swift`（足すだけ）

**Interfaces:**
- Consumes: Task 1・2 のすべて
- Produces:
  - `ZukanModel.perform` の中で、`onEvent?(event)` と並べて `tally.note(event)`
  - `ZukanModel.requestReplay` が true を返すときだけ `tally.countReplay(shigusa)`
  - `ZukanModel` に `var hasV1Backup: Bool`（`store.hasV1Backup`）と `func makeRecord(start: Date, seconds: Int, build: String) -> PlayRecord`（`shelf = state.unlocked.count`・`tasted = state.tasted.count`・`v1Backup = hasV1Backup`）
  - App: `.active` で新しい 1 回を始めたときに `Date()` を覚える。`.background` で `seconds` が返ったら `PlayRecordStore(fileURL: (try? PlayRecordStore.defaultFileURL()) ?? temporaryDirectory/playlog.jsonl).append(model.makeRecord(start:seconds:build:), now: Date())`。`build` は `Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"`。失敗は `PlayLog.saveFailed`。`PlayLog.background` はそのまま残す

- [ ] **Step 1: 失敗するテストを書く**（アプリテスト）

```swift
@Test func replayCountedOnlyWhenQueued()  // 羽づくろいをあげた後、requestReplay(.preen) を 2 回続けて呼ぶ（2 回目は false）→ tally.replays[.preen] == 1
@Test func eventsGoIntoTally()            // 木の実 2 回で newFood が出る流れ（既存テストと同じ手順）→ tally.events に .newFood が入る
@Test func makeRecordCarriesShelfAndTasted() // 羽づくろいを 1 回あげた状態で makeRecord(start: t, seconds: 200, build: "4") → shelf == state.unlocked.count、tasted == 1、v1Backup == false、seconds 200、build "4"
```

- [ ] **Step 2: アプリテストを実行し、落ちることを確かめる**
- [ ] **Step 3: 実装し、Core テスト・アプリテストがすべて通ることを確かめる**
- [ ] **Step 4: シミュレータで 1 行できることを確かめる**: 起動 → 別のアプリを起動して裏に回す → `xcrun simctl get_app_container booted com.asapapalab.ShimaenagaPetGame data` の `Library/Application Support/playlog.jsonl` に 1 行あり、`build` が `"3"`（この Task ではまだ 3）
- [ ] **Step 5: Commit** `feat: 背面に回るたびに遊びの記録を 1 行足す`

### Task 4: 書き出し（丸の列の 3 秒長押し）

**Files:**
- Create: `ShimaenagaPetGame/ShimaenagaPetGame/ActivityView.swift`
- Modify: `ZukanView.swift`

**Interfaces:**
- Consumes: Task 2 の `PlayRecordStore.defaultFileURL()`・`exportURL()`
- Produces: `struct ActivityView: UIViewControllerRepresentable { let items: [Any] }`。`ZukanView` の `progressDots` に `.onLongPressGesture(minimumDuration: 3)` と `.accessibilityIdentifier("progressDots")`。長押しで `exportURL()` が nil でなければ `.sheet` で `ActivityView(items: [url])` を出す。「とじる」ボタンは変えない

- [ ] **Step 1: 実装する**（長押しで出した後、共有シートを閉じれば図鑑に戻る。`PlayLog.zukan("export")` を 1 行出す）
- [ ] **Step 2: Core テスト・アプリテストがすべて通ることを確かめる**
- [ ] **Step 3: シミュレータで確かめる**（XCUITest を scratchpad に書いて一時的に足す。コミットしない）: ① 起動直後（記録なし）に丸の列を 3 秒長押し → 共有シートが出ない ② 裏に回して戻り、図鑑を開いて丸の列を 3 秒長押し → 共有シートが出る（`app.otherElements["ActivityListView"]` か共有シートのボタンがある）③ 閉じて図鑑に戻れる。スクリーンショットを 1 枚残す
- [ ] **Step 4: Commit** `feat: 図鑑の丸の列を長押しして遊びの記録を書き出す`

### Task 5: 物差しの表を出す道具（`scripts/playlog-report.py`）

**Files:**
- Create: `scripts/playlog-report.py`、`scripts/test_playlog_report.py`

**Interfaces:**
- Consumes: Global Constraints の JSON のキー
- Produces: `python3 -I scripts/playlog-report.py <playlog.jsonl>` が、日本時間の日ごとに 1 行の Markdown の表を出す。列: `日付 | 回数 | 合計 | 3分以上 | ビルド | 食べ物 | 新しい食べ物→あげた | 図鑑 | もう一度`。読めない行は飛ばし、最後に `読めない行: N` を出す（0 のときも出す）
  - `合計` は `m分s秒`。`3分以上` は `seconds >= 180` の回の数。`食べ物` は `rawValue×回数` を多い順。`新しい食べ物→あげた` は、その日の `newFood:X` ごとに、同じ回か後の回で `foods[X] >= 1` なら `X○`、なければ `X×`。`図鑑` は `zukanOpens` の合計。`もう一度` は `replays` の合計

- [ ] **Step 1: 失敗するテストを書く**（`unittest`。一時ファイルに 3 行: 12-06 に 2 回〔200 秒・60 秒、1 回目に `newFood:bathe`、2 回目に `foods.bathe=1`〕、12-07 に 1 回、それと `{broken` の 1 行）

```python
def test_one_row_per_day(self)      # 表の本文が 2 行（12-06・12-07）
def test_totals_for_dec06(self)     # 12-06 の行に "2 | 4分20秒 | 1 |" と "bathe○" が含まれる
def test_unreadable_count(self)     # 最後の行が "読めない行: 1"
def test_utc_start_becomes_jst_day(self)  # start "2026-12-06T16:00:00Z" は 12-07 の行に入る
```

- [ ] **Step 2: `python3 -I scripts/test_playlog_report.py` で落ちることを確かめる**
- [ ] **Step 3: 実装し、テストが通ることを確かめる**（標準ライブラリだけ。`zoneinfo` の `Asia/Tokyo`）
- [ ] **Step 4: Task 3 のシミュレータの `playlog.jsonl` に通し、表が出ることを見る**
- [ ] **Step 5: Commit** `feat: 遊びの記録から物差しの表を出す道具を足す`

### Task 6: ビルド 4 を届ける

**Files:**
- Modify: `project.pbxproj`（`CURRENT_PROJECT_VERSION = 3;` の 6 か所を `4` に。`MARKETING_VERSION` は 1.0 のまま）、設計書と計画のステータス行

- [ ] **Step 1: pbxproj を編集し、`git diff | cat -e` で 6 行だけが変わったことを見る**
- [ ] **Step 2: Core テスト・アプリテスト・`test_playlog_report.py` を実行し、すべて通ることを確かめる**
- [ ] **Step 3: Commit** `chore: ビルド 4`
- [ ] **Step 4: 実機チェック**（`ios-device-check` スキル。ロック解除のお願いはビルドの後に 1 回）: `.dev` アプリで、1 つの検査ごとに 1 つのテストメソッドにする。`testHoldCloseDoesNotShare`（「とじる」を 3 秒押す → 図鑑が閉じ、共有シートが出ない）、`testTwoSessionsThenExport`（遊ぶ → ホームへ → もう一度開く → 図鑑の丸の列を 3 秒長押し → 共有シートが出る）。その後、hosted unit test で `.dev` の `playlog.jsonl` を読み、2 行あって `build` が `"4"` であることを確かめる
- [ ] **Step 5: push して PR を作る**（オーナーの OK を得てから。本文は `Refs #5 #9`）。CI の `test` が一覧に出て pass になったのを読んでからマージを聞く
- [ ] **Step 6: `scripts/testflight-upload.sh` でアップロードする**（オーナーの OK を得てから）。ASC で 1.0 (4) が配信できる状態になったことを Chrome で確かめる
- [ ] **Step 7: 引き継ぎの確認をオーナーに頼む**（子どもが遊ぶ前に 1 回だけ）: TestFlight で 4 に更新 → 開く → ホームに戻る → もう一度開いて図鑑の丸の列を 3 秒長押し → AirDrop で Mac へ。Claude がその 1 行目の `build`・`shelf`・`tasted`・`v1Backup` を読む（`build` が `"4"`、`shelf`・`tasted` が 1.0 (2) で集めた数と同じ、`v1Backup` が true なら引き継げた）。iPhone のビルドは `xcrun devicectl device info apps --device <id> --bundle-id com.asapapalab.ShimaenagaPetGame` でも確かめる
- [ ] **Step 8: 記録を直す**: Issue #5 の 12-05 のコメントに返信し、OS ログの取り出し（12-07〜08・12-12）をやめてビルド 4 の書き出しに変えたこと、観察週はビルド 4 を入れた日から数えることを書く（投稿はオーナーの OK を得てから）。v2 の設計書 §3.4 の「ログで裏づける」の行に、ビルド 4 の記録に変えたことを 1 行足す
