# ビルド 5 なかよしの持ち越しと段 20 点 Implementation Plan

> **ステータス: validating（Task 1〜3 は PR #21 で 2026-12-13 にマージ。Task 4 は、アップロード・引き継ぎの読み取り・Issue #5 へのコメントまで済み。残りはアクセスガイドの確かめ〔次に子どもに渡すとき〕と、12-26 ごろの読み取り）**

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 届かなかったなかよしを次に遊ぶ日まで持ち越し、新しい食べ物が出る段を 20 点にしたビルド 5 を作り、今の iPhone の進み（棚 4 つ・41 点）を失わずに届ける。

**Architecture:** 変えるのは Core のルール 2 か所（`ZukanRules.threshold` と `ZukanState.record`）だけ。保存のキーと形は変えず、今の `todayNakayoshi` を「前の食べ物が出てからの進み」として読む。画面・記録（`PlayRecord`）・保存（`ZukanStore`）のコードは変えない。アプリはビルド番号だけ上げる。

**Tech Stack:** Swift（アプリ `SWIFT_VERSION = 5.0`、Core tools 5.9。変えない）/ SwiftUI / Swift Testing / ローカル SPM / xcodebuild

**Spec:** `docs/superpowers/specs/2026-12-13-shimaenaga-carryover-build5-design.md`

## Global Constraints

- `zukan.json` のキー名も値の形も変えない。新しいキーを足さない。Swift のプロパティ名 `todayNakayoshi` も変えない（説明のコメントだけ直す）。
- `ZukanStoreTests` の v1 の JSON（`v1ThreeUnlocked`・`v1WithoutDays`）、v2 の JSON（`v2FiveUnlockedFourFed`）、`loadsV1Format`・`loadsV1FormatWithoutDays`・`loadsV2Format`・`v2EncodeMatchesFixture` は消さず、書き換えずに通す。
- 段（前の食べ物が出てからの進み）: 2 日目以降は 20。初日は 1 つ目 6、2 つ目 60、「またあしたね」60。1 日に出るのは 1 つ（初日は 2 つ）。
- 新しい食べ物と「またあしたね」が出るのは、`.berry` か `.food` のときだけ。`.pet` の点は進みに入る。`.poke` は 0 点のまま。
- 新しい食べ物が出たら進みは 0。その日の上限まで出た日の進みは、次の日に 0 から数え直す。上限まで出ていない日の進みは、次の日に残す。
- なかよしの合計（`totalNakayoshi`）は減らさない。時計が過去に戻ったときは、進み・上限・棚を数え直さない（今のまま）。
- 画面（`HomeView`・`FoodView`・`ZukanView`）、`PlayRecord`、`PlayRecordStore`、`scripts/playlog-report.py` は変えない。
- コミット前に Core テスト（`cd ShimaenagaGameCore && swift test`）とアプリテスト（`xcodebuild test -project ShimaenagaPetGame/ShimaenagaPetGame.xcodeproj -scheme ShimaenagaPetGame -destination 'platform=iOS Simulator,name=iPhone 17' -skip-testing:ShimaenagaPetGameUITests`）を通す。コメントは日本語。stage はパス指定。Edit の後は `git diff | cat -e` で触っていない行が変わっていないかを見る。
- 端末の ID を、git に入るファイルに書かない。
- 作業ブランチ `feat/carryover-build5`（`docs/build5-carryover-design` から切る。設計書とこの計画のコミットを含む。PR #20 が先にマージされたら main に載せ直す）。

## Review Focus

1. 旧ルールで上限まで出た日のファイル（進みの値が大きい。例 `v1ThreeUnlocked` の 66）を読んで次の日に遊ぶ → 1 回目では出ず、0 から 20 点で出る。→ Task 1 の `v1FileThenNewFoodSavesFed`（直す）
2. 初日に 1 つだけ出て終わった（上限 2 に届いていない）→ 残った進みは次の日に生き、20 点以上なら 1 回あげると出る。→ Task 1 の `firstDayShortfallCarries`
3. 上限に届く前に時計が過去に戻る → 本当の次の日までに出るのは 1 つだけ。→ Task 1 の `clockBackBeforeLimitUnlocksAtMostOne`
4. なでるだけで 20 点を超える（食べ物が出る前も、出た後も）→ その場では何も出ず、次にあげたときに出る。→ Task 1 の `onlyFeedingUnlocks`
5. 何週間も空く・年をまたぐ → 届かなかった分は残る。→ Task 1 の `shortfallCarriesOver`

---

## File Structure

| ファイル | 変えること |
| --- | --- |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/ZukanRules.swift` | `threshold` の値と説明 |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/ZukanState.swift` | `record` の日またぎ・出る条件・出た後の 0 戻し。`todayNakayoshi` の説明 |
| `ShimaenagaGameCore/Tests/ShimaenagaGameCoreTests/ZukanStateTests.swift` | 新しいテスト 7 つ。旧ルール前提の 8 つを直す |
| `ShimaenagaGameCore/Tests/ShimaenagaGameCoreTests/ZukanStoreTests.swift` | 端末のファイルの受け入れテスト 1 つ。旧ルール前提の 1 つを直す |
| `ShimaenagaPetGame/ShimaenagaPetGameTests/ZukanModelTests.swift` | 端末のファイルから演出が積まれるテスト 1 つ |
| `ShimaenagaPetGame/ShimaenagaPetGame.xcodeproj/project.pbxproj` | `CURRENT_PROJECT_VERSION` 4 → 5（6 か所） |
| `docs/superpowers/specs/2026-12-13-…-build5-design.md`・この計画 | ステータス |

---

### Task 1: ルール（Core）

**Files:**
- Modify: `ShimaenagaGameCore/Sources/ShimaenagaGameCore/ZukanRules.swift`
- Modify: `ShimaenagaGameCore/Sources/ShimaenagaGameCore/ZukanState.swift`（`record`）
- Test: `ShimaenagaGameCore/Tests/ShimaenagaGameCoreTests/ZukanStoreTests.swift`、`ZukanStateTests.swift`

**Interfaces:**
- Produces: `ZukanRules.threshold(unlockIndexToday: Int, isFirstDay: Bool) -> Int`（名前と引数は今のまま。意味は「前の食べ物が出てから要る進み」。初日 index 0 → 6、初日 index 1 以上 → 60、初日でない → 20）。`ZukanState.record(_:at:calendar:) -> [ZukanEvent]`（名前と型は今のまま）。

- [x] **Step 1: 受け入れテストを書く**（`ZukanStoreTests`。12-12 にオーナーの iPhone から読んだ `zukan.json` そのまま）

```swift
/// 2026-12-12 に TestFlight 1.0 (4) の iPhone から読んだ zukan.json そのまま（v1 の形・進み 41・最後は 12-06）。
private static let build4Device1212 = """
    {"saidSeeYouTomorrowToday":false,"unlocked":["preen","nap","snowPlay","hideBerry"],"unlockedToday":0,\
    "todayNakayoshi":41,"totalNakayoshi":501,"currentDay":{"year":2026,"day":6,"month":12},\
    "firstPlayDay":{"year":2026,"day":29,"month":11}}
    """

@Test("ビルド 4 の端末のファイル: 何日空いても 41 点が残り、1 回あげると出る。翌日・翌々日は 0 から 7 回目で出る")
func build4DeviceFileCarriesOver() throws {
    let url = try writeFile(Self.build4Device1212)
    let calendar = TwelveFoodsPlay.calendar
    func day(_ d: Int) -> Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: 10))! }
    func reload(_ state: ZukanState) throws -> ZukanState {
        try ZukanStore(fileURL: url).save(state)
        return ZukanStore(fileURL: url).load()
    }
    var state = ZukanStore(fileURL: url).load()
    #expect(state.todayNakayoshi == 41)
    #expect(state.fed == nil)

    // 12-13: つつく・なでるでは出ない。1 回あげると出る
    #expect(state.record(.poke, at: day(13), calendar: calendar).isEmpty)
    #expect(state.record(.pet, at: day(13), calendar: calendar).isEmpty)
    #expect(state.record(.food(.preen), at: day(13), calendar: calendar) == [.newFood(.puffUp)])
    #expect(state.fed == [.preen, .nap, .snowPlay, .hideBerry])
    #expect(state.todayNakayoshi == 0)
    #expect(state.totalNakayoshi == 505)
    state = try reload(state)

    // 同じ日: 出た食べ物をあげる → 20 点で「またあしたね」が 1 回
    #expect(state.record(.food(.puffUp), at: day(13), calendar: calendar) == [.firstTaste(.puffUp, isLast: false)])
    #expect((0..<5).flatMap { _ in state.record(.berry, at: day(13), calendar: calendar) }.isEmpty)
    #expect(state.record(.berry, at: day(13), calendar: calendar) == [.seeYouTomorrow])
    #expect((0..<20).flatMap { _ in state.record(.berry, at: day(13), calendar: calendar) }.isEmpty)
    state = try reload(state)

    // 翌日・翌々日: 0 から。6 回は出ず、7 回目で出る
    for (d, food) in [(14, Shigusa.spin), (15, Shigusa.sing)] {
        #expect((0..<6).flatMap { _ in state.record(.berry, at: day(d), calendar: calendar) }.isEmpty)
        #expect(state.record(.berry, at: day(d), calendar: calendar) == [.newFood(food)])
        state = try reload(state)
    }
    #expect(state.unlocked.count == 7)
    #expect(state.tasted == [.preen, .nap, .snowPlay, .hideBerry, .puffUp])
}
```

- [x] **Step 2: ルールのテストを書く**（`ZukanStateTests` の末尾。`afterFirstDay()` は「12-01 に木の実 42 個」をあげた状態を返す private の helper として足す）

```swift
@Test("2 日目以降は、20 点（あげる 7 回目）で出て、進みは 0 に戻る")
func secondDayNeedsTwenty() {
    var state = afterFirstDay()
    #expect(repeatRecord(&state, .berry, times: 6, at: at(2026, 12, 2)).isEmpty)
    #expect(state.record(.berry, at: at(2026, 12, 2), calendar: calendar) == [.newFood(.snowPlay)])
    #expect(state.todayNakayoshi == 0)
}

@Test("届かなかった分は、何日空いても残る（年をまたいでも）")
func shortfallCarriesOver() {
    var state = afterFirstDay()
    #expect(repeatRecord(&state, .berry, times: 5, at: at(2026, 12, 2)).isEmpty)
    #expect(state.record(.berry, at: at(2027, 1, 10), calendar: calendar).isEmpty)  // 18
    #expect(state.record(.berry, at: at(2027, 1, 10), calendar: calendar) == [.newFood(.snowPlay)])
}

@Test("出た日の残りは、翌日に持ち越さない")
func leftoverAfterUnlockIsDropped() {
    var state = afterFirstDay()
    repeatRecord(&state, .berry, times: 24, at: at(2026, 12, 2))  // 7 回目で出て、残り 17 回ぶん
    #expect(state.unlocked.count == 3)
    #expect(repeatRecord(&state, .berry, times: 6, at: at(2026, 12, 3)).isEmpty)
    #expect(state.record(.berry, at: at(2026, 12, 3), calendar: calendar) == [.newFood(.hideBerry)])
}

@Test("またあしたねは、出た後に 20 点で 1 日 1 回")
func seeYouTomorrowTwentyAfterUnlock() {
    var state = afterFirstDay()
    repeatRecord(&state, .berry, times: 7, at: at(2026, 12, 2))
    #expect(repeatRecord(&state, .berry, times: 6, at: at(2026, 12, 2)).isEmpty)
    #expect(state.record(.berry, at: at(2026, 12, 2), calendar: calendar) == [.seeYouTomorrow])
    #expect(repeatRecord(&state, .berry, times: 30, at: at(2026, 12, 2)).isEmpty)
}

@Test("なでる・つつくでは出ない。次にあげたときに出る（新しい食べ物も、またあしたねも）")
func onlyFeedingUnlocks() {
    var state = afterFirstDay()
    #expect(repeatRecord(&state, .pet, times: 25, at: at(2026, 12, 2)).isEmpty)
    #expect(repeatRecord(&state, .poke, times: 5, at: at(2026, 12, 2)).isEmpty)
    #expect(state.todayNakayoshi == 25)
    #expect(state.record(.berry, at: at(2026, 12, 2), calendar: calendar) == [.newFood(.snowPlay)])
    #expect(repeatRecord(&state, .pet, times: 25, at: at(2026, 12, 2)).isEmpty)
    #expect(state.record(.berry, at: at(2026, 12, 2), calendar: calendar) == [.seeYouTomorrow])
}

@Test("初日に 1 つだけ出て終わった分も、次の日に残る")
func firstDayShortfallCarries() {
    var state = ZukanState.initial
    repeatRecord(&state, .berry, times: 12, at: at(2026, 12, 1))  // 2 個目で 1 つ目。残り 10 個で 30 点
    #expect(state.unlocked == [.preen])
    #expect(state.todayNakayoshi == 30)
    #expect(state.record(.berry, at: at(2026, 12, 2), calendar: calendar) == [.newFood(.nap)])
}

@Test("上限に届く前に時計が過去に戻っても、本当の次の日までに出るのは 1 つ")
func clockBackBeforeLimitUnlocksAtMostOne() {
    var state = afterFirstDay()
    repeatRecord(&state, .berry, times: 5, at: at(2026, 12, 3))
    let back = repeatRecord(&state, .berry, times: 40, at: at(2026, 12, 2))
    #expect(newFoods(in: back) == [.snowPlay])
    #expect(state.currentDay == DayStamp(year: 2026, month: 12, day: 3))
    let next = repeatRecord(&state, .berry, times: 7, at: at(2026, 12, 4))
    #expect(newFoods(in: next) == [.hideBerry])
}
```

- [x] **Step 3: 落ちることを確かめる**

Run: `cd ShimaenagaGameCore && swift test 2>&1 | tail -30`
Expected: Step 1・2 の 8 つが失敗（`afterFirstDay()` 以外のコンパイルエラーは無い）。

- [x] **Step 4: `ZukanRules.threshold` の値を変える**

`isFirstDay ? (unlockIndexToday == 0 ? 6 : 60) : 20`。説明のコメントを「前の食べ物（か、その日の始め）からの進みに要る点」に直す。

- [x] **Step 5: `ZukanState.record` を直す**

決めること（体は任せる）:
- 新しい日になったとき（`today > currentDay`）: 前の日が上限まで出ていたら（`unlockedToday >= ZukanRules.dailyLimit(isFirstDay: 前の日が初日か)`）`todayNakayoshi = 0`。出ていなければ残す。`currentDay` が nil（初めて）のときは今のまま。`unlockedToday`・`saidSeeYouTomorrowToday` は今までどおり戻す。
- 点を足した後、`firstTaste` の判定は今のまま。棚がいっぱいなら今のまま返す。
- 新しい食べ物と「またあしたね」の判定に進むのは、`interaction` が `.berry` か `.food` のときだけ。
- 新しい食べ物を出したら `todayNakayoshi = 0`。
- 「またあしたね」は、上限まで出た後に `todayNakayoshi >= ZukanRules.threshold(unlockIndexToday: limit, isFirstDay:)` で 1 日 1 回（式は今のまま）。
- `todayNakayoshi` の説明のコメントを「前の食べ物が出てからの進み。キー名は v1 のまま」に直す。

- [x] **Step 6: 旧ルール前提のテストを直す**（意味を変えず、数字だけ新ルールに合わせる）

| テスト | 直すところ |
| --- | --- |
| `seeYouTomorrowOnceAfterLimit` | `todayNakayoshi == 123` → `== 57`（22 個目で 0 に戻り、19 個で 57） |
| `secondDayNeedsSixtyTodayPoints` | 消す（`secondDayNeedsTwenty` が置き換える） |
| `clockMovedBackKeepsCounters`・`clockMovedBackKeepsFed` | 最後の 12/3: 19 個 → 6 個は出ず、7 個目で `.hideBerry`。`todayNakayoshi == 60` → `== 0` |
| `eighthIsNewFood` | `events == [.newFood(.callFriend)]` → `newFoods(in: events) == [.callFriend]`（同じ日の「またあしたね」が入るため） |
| `firstTasteAndNewFoodInOneAction` | `todayNakayoshi == 63` → `== 57`（2 個目で 0 に戻る） |
| `v1PlayerKeepsShelfAsTasted`・`v1CompletePlayerGetsNinth` | `events == [...]` → `newFoods(in: events) == [...]` |
| `ZukanStoreTests.v1FileThenNewFoodSavesFed` | 木の実 20 個 → 「6 個は出ない、7 個目で `[.newFood(.hideBerry)]`」。保存と読み戻しの確かめは変えない（Review Focus 1） |
| `ZukanStoreTests.v1FileDailySaveLoadUntilComplete` | コメントの「その日 120」だけ直す。確かめは変えない |

- [x] **Step 7: 全部通ることを確かめる**

Run: `cd ShimaenagaGameCore && swift test 2>&1 | tail -15`
Expected: `Test run with N tests … passed`（失敗 0）。初日のテスト（`firstShigusaAfterTwoBerries`・`firstDayLimitIsTwo`）と `twelveFoodsUntilComplete`・`dailySaveLoadUntilComplete`・v1／v2 の形のテストは、書き換えずに通っていること。

- [x] **Step 8: Commit**

```bash
git add ShimaenagaGameCore/Sources/ShimaenagaGameCore/ZukanRules.swift ShimaenagaGameCore/Sources/ShimaenagaGameCore/ZukanState.swift ShimaenagaGameCore/Tests/ShimaenagaGameCoreTests/ZukanStateTests.swift ShimaenagaGameCore/Tests/ShimaenagaGameCoreTests/ZukanStoreTests.swift
git commit -m "feat: 届かなかったなかよしを持ち越し、段を 20 点にする"
```

---

### Task 2: アプリ（ビルド 5）

**Files:**
- Modify: `ShimaenagaPetGame/ShimaenagaPetGame.xcodeproj/project.pbxproj`（`CURRENT_PROJECT_VERSION = 4;` → `5;` の 6 か所）
- Test: `ShimaenagaPetGame/ShimaenagaPetGameTests/ZukanModelTests.swift`

**Interfaces:**
- Consumes: Task 1 の `ZukanState.record`（`ZukanModel.perform` から呼ばれる。アプリのコードは変えない）。

- [x] **Step 1: 端末のファイルから演出が積まれるテストを足す**（Task 1 が済んでいれば、アプリのコードを変えずに通る。画面まで届くことの確かめ）

```swift
@Test("ビルド 4 の端末のファイルから、つつくでは何も積まれず、1 回あげると新しい食べ物の演出が積まれる")
func build4FileQueuesNewFoodOnFirstFeed() throws {
    let store = try makeStore()
    let json = """
        {"saidSeeYouTomorrowToday":false,"unlocked":["preen","nap","snowPlay","hideBerry"],"unlockedToday":0,\
        "todayNakayoshi":41,"totalNakayoshi":501,"currentDay":{"year":2026,"day":6,"month":12},\
        "firstPlayDay":{"year":2026,"day":29,"month":11}}
        """
    try Data(json.utf8).write(to: store.fileURL)
    let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 10))!
    let model = ZukanModel(store: store, now: { now }, calendar: calendar)
    model.perform(.poke)
    #expect(model.nextPerformance() == nil)
    model.perform(.food(.preen))
    #expect(model.nextPerformance() == .shigusa(.preen, isNew: false))
    #expect(model.nextPerformance() == .newFood(.puffUp))
    #expect(model.tally.events == [.newFood(.puffUp)])
    #expect(ZukanStore(fileURL: store.fileURL).load().unlocked.count == 5)
}
```

- [x] **Step 2: ビルド番号を 5 にする**。`grep -c 'CURRENT_PROJECT_VERSION = 5;' ShimaenagaPetGame/ShimaenagaPetGame.xcodeproj/project.pbxproj` が 6、`= 4;` が 0。

- [x] **Step 3: アプリテストを通す**

Run: Global Constraints のアプリテストのコマンド
Expected: `** TEST SUCCEEDED **`。`ZukanModelTests` の既存のテストは書き換えずに通る（どれも初日の中の動きで、初日の段は変えていないため。落ちたら、直す前に理由を報告する）。

- [x] **Step 4: Simulator で引き継ぎを見る**（`ios-simulator-app-verification` スキル）。Step 1 と同じ JSON を `xcrun simctl get_app_container <udid> com.asapapalab.ShimaenagaPetGame data` の `Library/Application Support/zukan.json` に置いて起動し、スクリーンショットで棚に「いつもの木の実＋ 4 つ＋？」が並ぶことを見る。その後、UI テストに座標タップ 1 回（空の中央）と 6 秒待ちを足して手元で 1 回だけ流し、同じ `zukan.json` の `unlocked` が 5 つ・`todayNakayoshi` が 0 になり、スクリーンショットの棚に 5 つ目が出ていることを見る（UI テストは CI では回さない。入れ物が消えないよう、`build-for-testing` → `simctl install` → JSON を置く → `test-without-building` の順にする）。

- [x] **Step 5: `scripts/testflight-upload.sh --dry-run` を通す**（archive まで。アップロードはしない）。

- [x] **Step 6: Commit**

```bash
git add ShimaenagaPetGame/ShimaenagaPetGame.xcodeproj/project.pbxproj ShimaenagaPetGame/ShimaenagaPetGameTests/ZukanModelTests.swift ShimaenagaPetGame/ShimaenagaPetGameUITests/ShimaenagaPetGameUITests.swift
git commit -m "chore: ビルド 5（端末のファイルからの引き継ぎのテストつき）"
```

---

### Task 3: PR

- [x] **Step 1**: 設計書とこの計画のステータスを直す（設計書は in-progress のまま、計画は in-progress に）。
- [x] **Step 2**: PR を作る。本文に「変えたルール・直したテストの一覧・Simulator のスクリーンショット 2 枚・確かめていないこと（実機・アクセスガイド）」を書く。`Refs #5 #13`（`Closes` は使わない。#13 の 1 項目目〔0 点の操作で次の食べ物が出る〕は、この PR で起きなくなることを本文に書く）。
- [x] **Step 3**: `gh pr checks` で `test` が一覧に出て pass になっているのを読む。マージはオーナーに選択式で確認してから。

---

### Task 4: 配信と引き継ぎの確かめ（マージの後・オーナーの確認の後）

- [ ] **Step 1: アクセスガイドの確かめ（ビルド 4 のままでもできる）**。（2026-12-13 変更: 大人だけの確かめはせず、次に子どもに渡すときに試す。旧の手順は次のとおり）オーナーが、アクセスガイドでシマエナガを開き、**鳥に触らずに**時間制限が切れるまで待つ。Claude が Mac から `playlog.jsonl` を読み、行が 1 つ増えたか・`seconds` が制限の長さに近いかを見る。設定できる最短の時間と、5 分に設定できるかも、このとき画面で確かめる。行が増えなければ、設計書 §6 の物差し 3 を「`zukan.json` の更新日」で数えると書き直す。
- [x] **Step 2: アップロード**（2026-12-13 08:51 に `Upload succeeded`。ASC の画面は見ていない: Chrome が未ログイン。iPhone に入ったことは記録の `build` "5" で確かめた）。旧の手順: （オーナーに選択式で確認してから）。`scripts/testflight-upload.sh`。`Upload succeeded` を読み、ASC で 1.0 (5) が内部グループ「shinya」に届いたことを Chrome で確かめる。スクリプトの本番モード（API キー）は初めてなので、結果を memory（`testflight-upload-api-key`）に書く。
- [x] **Step 3: 引き継ぎ**（2026-12-13 09:33 に読んだ。`build` "5"・`shelf` 4・`tasted` 4。進みは 10 点: 12-12 17:54 に子どもがビルド 4 で遊び、41 点が 0 に戻っていた。直していない）。旧の手順: オーナーが 1.0 (5) を入れ、**開いて閉じるだけ**（鳥に触らない）。Claude が Mac から読み、最後の行の `build` が `"5"`、`shelf` 4・`tasted` 4、`zukan.json` の `todayNakayoshi` が 41 のままかを確かめる。41 でなければ（ビルド 4 で触って 0 に戻っていた等）、そのまま報告する（直さない）。
- [x] **Step 4**（Issue #5 に 12-13 にコメントした。設計書と計画を validating にした）: 結果を Issue #5 にコメントで足す（オーナーに選択式で確認してから）。設計書と計画を validating にする。次の読み取りは 12-26 ごろ（設計書 §6）。
