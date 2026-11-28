# しぐさ図鑑 v1 Implementation Plan

> **ステータス: 7 タスクとも完了（2026-11-28、PR #3 でマージ。TestFlight 1.0 (2) で配信）。** 実装中の判断と最終レビューの結果は PR #3 の本文とコメントにある。

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** 木の実となでるで「なかよし」が貯まり、新しいしぐさが 1 日の上限つきで出て図鑑に載る v1 を作り、ビルド 2 として TestFlight に届ける。

**Architecture:** ルール（なかよし・段・1 日の上限・日付の区切り・保存）はすべて `ShimaenagaGameCore` に置き、Swift Testing で TDD する。アプリは `ZukanModel`（@Observable）が Core を呼んで毎回保存し、SwiftUI の `HomeView` と `ZukanView` が描く。絵と音はコードで作る（試作 `spike/touch-toy` の描き方を参考に書き直す）。

**Tech Stack:** Swift（コンパイラ 6.3、アプリの言語モードは `SWIFT_VERSION = 5.0`、Core は tools 5.9。どちらも変えない）/ SwiftUI / Swift Testing / ローカル SPM（`ShimaenagaGameCore`）/ xcodebuild

**Spec:** `docs/superpowers/specs/2026-11-28-shimaenaga-zukan-design.md`

## Global Constraints

- iOS 18.5 以上（`IPHONEOS_DEPLOYMENT_TARGET = 18.5` のまま）。iPhone 縦向きが基準、iPad は崩れない程度。
- なかよしは減らない。失敗・弱る・上限のあと遊べなくなる、を入れない。
- 文字が読めなくても進める（図鑑・ボタンは絵だけ）。きょうだいで競わせる表示は出さない。
- 広告・課金なし。ゲーム内の画像・音声ファイルは入れない（アプリアイコンは別）。
- 木の実 +3、なでる（指を離すまで 1 回）+1、つつく 0。
- 新しいしぐさは初日 2 つ・2 日目から 1 日 1 つまで。持ち越しなし（その日に貯めた分で判定）。1 回の操作で出るしぐさは最大 1 つ。日付は端末の地方時。
- しぐさは 8 個。
- コミット前にテストを通す（`.kiro/steering/rules.md`）。ドキュメントは日本語。
- 作業ブランチは `feat/zukan-v1`（main から切り、この計画のコミットを最初に含む）。stage はパス指定（`.DS_Store` を入れない）。

## Review Focus

1. 遊んでいる最中に日付が変わる（23:59 → 0:00）→ その操作から新しい日として数え、初日の上限 2 が 2 日目に持ち越されない。→ Task 2 のテスト `rollsOverAtLocalMidnight`
2. 端末の時計が過去に戻る → 今日の数をリセットせず（上限が復活して新しいしぐさが出ることはない）、集めたしぐさも消えず、落ちない。→ Task 2 のテスト `clockMovedBackKeepsCounters`
3. 保存ファイルがない・壊れている・書けない → 最初の状態で始まり、落ちない。書けないときも遊び続けられる。→ Task 3 のテスト `corruptFileLoadsInitial` / `missingFileLoadsInitial`、Task 4 のテスト `saveFailureKeepsPlaying`
4. 演出中に連打して次のイベントが出る、または図鑑から再生を頼む → イベントが消えず、順番に 1 つずつ演じられる。→ Task 4 のテスト `performancesQueueInOrder`
5. 8 個そろったあとも木の実・なでるは反応し、なかよしは増え続け、イベントは出ず落ちない。→ Task 2 のテスト `afterCompleteNoMoreEvents`

---

## File Structure

| ファイル | 役割 |
| --- | --- |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/Shigusa.swift` | しぐさ 8 個（出る順）と操作の種類・点数 |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/DayStamp.swift` | 地方時の日付（年月日）。比較できる |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/ZukanRules.swift` | 段の値と 1 日の上限 |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/ZukanState.swift` | 進み具合と `record`（1 回の操作の判定） |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/ZukanStore.swift` | JSON の読み書き |
| `ShimaenagaGameCore/Tests/ShimaenagaGameCoreTests/*Tests.swift` | 上の各ファイルのテスト |
| `ShimaenagaPetGame/ShimaenagaPetGame/ZukanModel.swift` | 画面と Core をつなぐ。保存・演出の待ち行列 |
| `ShimaenagaPetGame/ShimaenagaPetGame/HomeView.swift` | ホーム画面（背景・木の実・操作・図鑑ボタン） |
| `ShimaenagaPetGame/ShimaenagaPetGame/BirdView.swift` | 鳥の描画と、しぐさ・食べる・うとうとの動き |
| `ShimaenagaPetGame/ShimaenagaPetGame/ZukanView.swift` | 図鑑（2×4 のマス・そろった数の丸・お祝い） |
| `ShimaenagaPetGame/ShimaenagaPetGame/ChirpPlayer.swift` | 合成した鳴き声 |
| `ShimaenagaPetGame/ShimaenagaPetGameTests/ZukanModelTests.swift` | `ZukanModel` のテスト |

消すもの: Core の `GameLogic.swift` `GrowthRules.swift` `GrowthStage.swift` `ShimaenagaPet.swift` と、テスト `GameLogicTests.swift` `GrowthRulesTests.swift` `ShimaenagaPetTests.swift`。アプリの `ContentView.swift` `Item.swift` `ShimaenagaPetGameTests/ShimaenagaPetGameTests.swift`（ひな形の example）。

アプリのフォルダは Xcode の同期フォルダ（`PBXFileSystemSynchronizedRootGroup`）なので、ファイルの追加・削除で pbxproj を編集しなくてよい。

テストの実行コマンド（以下「Core テスト」「アプリテスト」と呼ぶ）:

```bash
# Core テスト
cd ShimaenagaGameCore && swift test 2>&1 | tail -5
# アプリテスト（UI テストは今回対象外）
cd ShimaenagaPetGame && xcodebuild test -project ShimaenagaPetGame.xcodeproj -scheme ShimaenagaPetGame \
  -destination 'platform=iOS Simulator,name=iPhone 17' -skip-testing:ShimaenagaPetGameUITests 2>&1 | tail -15
```

---

### Task 1: 旧ルールを消し、しぐさ・操作・日付の型を作る

**Files:**
- Delete: Core の旧 4 ファイルと旧テスト 3 ファイル（上の表）
- Create: `Shigusa.swift`, `DayStamp.swift`
- Test: `Tests/ShimaenagaGameCoreTests/ShigusaTests.swift`, `DayStampTests.swift`

**Interfaces:**
- Produces:
  - `public enum Shigusa: String, Codable, CaseIterable, Sendable { case preen, nap, snowPlay, hideBerry, puffUp, spin, sing, callFriend }`（この順で出る。羽づくろい・おひるね・雪あそび・木の実を隠す・ふくらむ・くるっと回る・歌う・仲間を呼ぶ声）
  - `public enum Interaction: Sendable { case berry, pet, poke }` と `public var nakayoshiPoints: Int`
  - `public struct DayStamp: Codable, Comparable, Hashable, Sendable { public let year, month, day: Int; public init(date: Date, calendar: Calendar) }`

- [x] **Step 1: `feat/zukan-v1` にいることを確かめ、旧ファイルを消す**

```bash
git branch --show-current   # feat/zukan-v1
git rm ShimaenagaGameCore/Sources/ShimaenagaGameCore/{GameLogic,GrowthRules,GrowthStage,ShimaenagaPet}.swift \
       ShimaenagaGameCore/Tests/ShimaenagaGameCoreTests/{GameLogicTests,GrowthRulesTests,ShimaenagaPetTests}.swift
```

- [x] **Step 2: 失敗するテストを書く**

```swift
@Test func eightShigusaInUnlockOrder() {
    #expect(Shigusa.allCases == [.preen, .nap, .snowPlay, .hideBerry, .puffUp, .spin, .sing, .callFriend])
}
@Test func points() {
    #expect(Interaction.berry.nakayoshiPoints == 3)
    #expect(Interaction.pet.nakayoshiPoints == 1)
    #expect(Interaction.poke.nakayoshiPoints == 0)
}
// DayStampTests: calendar は TimeZone "Asia/Tokyo" 固定
@Test func dayStampUsesLocalTimeZone() // 2026-11-28T15:30:00Z → DayStamp(2026, 11, 29)
@Test func dayStampOrdersByDate()      // (2026,11,30) < (2026,12,1)、(2026,12,31) < (2027,1,1)
```

- [x] **Step 3: Core テストを実行し、コンパイルエラーで落ちることを確かめる**

- [x] **Step 4: `Shigusa.swift` と `DayStamp.swift` を実装する**（`DayStamp` の比較は (year, month, day) のタプル比較）

- [x] **Step 5: Core テストを実行し、すべて通ることを確かめる**

- [x] **Step 6: アプリのビルドが通ることを確かめる**（旧型をアプリが使っていないこと。`xcodebuild build ... -destination 'generic/platform=iOS Simulator'` が `BUILD SUCCEEDED`）

- [x] **Step 7: Commit** `feat(core): 旧ルールを消し、しぐさと日付の型を追加`

### Task 2: なかよしと 1 日の上限の判定（`ZukanState.record`）

**Files:**
- Create: `ZukanRules.swift`, `ZukanState.swift`
- Test: `Tests/ShimaenagaGameCoreTests/ZukanStateTests.swift`

**Interfaces:**
- Consumes: Task 1 の `Shigusa`, `Interaction`, `DayStamp`
- Produces:
  - `public enum ZukanRules { public static func dailyLimit(isFirstDay: Bool) -> Int; public static func threshold(unlockIndexToday: Int, isFirstDay: Bool) -> Int }`
  - `public enum ZukanEvent: Equatable, Sendable { case none; case newShigusa(Shigusa, isLast: Bool); case seeYouTomorrow }`
  - `public struct ZukanState: Codable, Equatable, Sendable` — `totalNakayoshi: Int`, `todayNakayoshi: Int`, `unlocked: [Shigusa]`, `firstPlayDay: DayStamp?`, `currentDay: DayStamp?`, `unlockedToday: Int`, `saidSeeYouTomorrowToday: Bool`, `static let initial`, `var isComplete: Bool`, `mutating func record(_ interaction: Interaction, at now: Date, calendar: Calendar) -> ZukanEvent`

**値（設計書 §7 の「初回 1 分以内・以降 1〜2 分」から決めた）:**
- 初日: 1 つ目は今日のなかよし 6（木の実 2 個）、2 つ目は 66。上限 2。
- 2 日目以降: 1 つ目は 60（木の実 20 個・約 1 分）。上限 1。
- 「またあしたね」: 上限まで出たあと、今日のなかよしが `threshold(unlockIndexToday: 上限, ...)`（初日 126・以降 120）に届いた操作で 1 回だけ出す。
- 2026-11-28 実装後の最終レビューで変更: 当初は段の幅 30 としていたが、木の実 1 個は約 2.5 秒で 30 は約 30 秒にしかならず設計書 §7（1〜2 分）に届かないため 60 にした。下のテストの個数も 60 に合わせて実装済み（`ZukanStateTests.swift` が正）。

**`record` の順序:**
1. `today = DayStamp(date: now, calendar:)`。`firstPlayDay` が nil なら today を入れる。
2. `currentDay` が nil か `today > currentDay` なら新しい日: `currentDay = today`、`todayNakayoshi = 0`、`unlockedToday = 0`、`saidSeeYouTomorrowToday = false`。`today < currentDay`（時計が戻った）は何もしない。
3. 点を `totalNakayoshi` と `todayNakayoshi` に足す。
4. `isComplete` なら `.none`。
5. `isFirstDay = currentDay == firstPlayDay`。`unlockedToday < dailyLimit` かつ `todayNakayoshi >= threshold(unlockIndexToday: unlockedToday, ...)` なら、次のしぐさ（`Shigusa.allCases[unlocked.count]`）を足して `.newShigusa(_, isLast: unlocked.count == 8)`。1 回で 1 つだけ。
6. 上限に達していて、`!saidSeeYouTomorrowToday` かつ今日のなかよしが「またあしたね」の値以上なら、フラグを立てて `.seeYouTomorrow`。
7. それ以外は `.none`。

- [x] **Step 1: 失敗するテストを書く**（calendar は "Asia/Tokyo"、日付は `Date` を固定で作るヘルパー `at(_ y:_ m:_ d:_ h:_ min:)`）

```swift
@Test func firstShigusaAfterTwoBerries()      // 初日 berry×2 → 2 回目が .newShigusa(.preen, isLast: false)
@Test func firstDayLimitIsTwo()               // 初日 berry×12（=36）で 2 つ目 .nap、さらに berry×10 の間に .newShigusa は出ない（66 に届く 22 個目は .seeYouTomorrow）
@Test func seeYouTomorrowOnceAfterLimit()     // 初日 66 到達の操作で .seeYouTomorrow、その後の操作は .none
@Test func secondDayNeedsThirtyTodayPoints()  // 初日に berry×40 遊んでも、翌日 berry×9 は .none、10 個目で .snowPlay（持ち越しなし）
@Test func secondDayLimitIsOne()              // 翌日 berry×20 で新しいしぐさは 1 つだけ
@Test func rollsOverAtLocalMidnight()         // 初日 23:59 に 2 つ出た後、0:00 の berry×10 で 3 つ目が出る（JST）
@Test func clockMovedBackKeepsCounters()      // 2 日目に 1 つ出た後、時刻を 1 日目に戻して berry×20 → どれも .newShigusa ではない（.seeYouTomorrow は 1 回まで出てよい）、unlocked.count は 3 のまま、todayNakayoshi は増え続ける
@Test func pokeAddsNothing()                  // poke×50 → totalNakayoshi == 0、イベントなし
@Test func totalNeverDecreases()              // どの操作列でも totalNakayoshi は単調増加
@Test func eighthIsLast()                     // 7 日目の 1 つ目が .newShigusa(.callFriend, isLast: true)、isComplete == true
@Test func afterCompleteNoMoreEvents()        // そろった後の berry×100 → すべて .none、totalNakayoshi は増える
```

- [x] **Step 2: Core テストを実行し、落ちることを確かめる**
- [x] **Step 3: `ZukanRules` と `ZukanState` を上の値と順序で実装する**
- [x] **Step 4: Core テストを実行し、すべて通ることを確かめる**
- [x] **Step 5: Commit** `feat(core): なかよしと 1 日の上限の判定`

### Task 3: 保存（`ZukanStore`）

**Files:**
- Create: `ZukanStore.swift`
- Test: `Tests/ShimaenagaGameCoreTests/ZukanStoreTests.swift`

**Interfaces:**
- Consumes: Task 2 の `ZukanState`
- Produces: `public struct ZukanStore: Sendable { public init(fileURL: URL); public func load() -> ZukanState; public func save(_ state: ZukanState) throws; public static func defaultFileURL() throws -> URL }`
  - `defaultFileURL()` は Application Support の `zukan.json`（ディレクトリがなければ作る）
  - `save` は `.atomic` で書く。`load` はファイルがない・デコードできないとき `ZukanState.initial`

- [x] **Step 1: 失敗するテストを書く**（一時ディレクトリを使う）

```swift
@Test func roundTrip()               // 3 つ集めた状態を save → load で == になる
@Test func missingFileLoadsInitial() // 存在しないパス → .initial
@Test func corruptFileLoadsInitial() // "not json" を書いたファイル → .initial
```

- [x] **Step 2: Core テストを実行し、落ちることを確かめる**
- [x] **Step 3: 実装する**（`JSONEncoder`/`JSONDecoder` を使う。日付型は持たないので戦略の指定は不要）
- [x] **Step 4: Core テストを実行し、すべて通ることを確かめる**
- [x] **Step 5: Commit** `feat(core): 図鑑の進み具合を JSON で保存`

### Task 4: アプリの `ZukanModel` と SwiftData の撤去

**Files:**
- Delete: `ShimaenagaPetGame/ShimaenagaPetGame/ContentView.swift`, `Item.swift`, `ShimaenagaPetGameTests/ShimaenagaPetGameTests.swift`
- Create: `ShimaenagaPetGame/ShimaenagaPetGame/ZukanModel.swift`
- Modify: `ShimaenagaPetGame/ShimaenagaPetGame/ShimaenagaPetGameApp.swift`（SwiftData を外し、`HomeView(model:)` を出す。`HomeView` は Task 5 で作るので、この Task では `Text("")` を置いた仮の `HomeView` を作ってよい）
- Test: `ShimaenagaPetGame/ShimaenagaPetGameTests/ZukanModelTests.swift`

**Interfaces:**
- Consumes: Task 2・3 の `ZukanState`, `ZukanEvent`, `ZukanStore`
- Produces:
  - `enum Performance: Equatable { case shigusa(Shigusa, isNew: Bool); case seeYouTomorrow }`
  - `@MainActor @Observable final class ZukanModel` — `init(store: ZukanStore, now: @escaping () -> Date = Date.init, calendar: Calendar = .current)`、`private(set) var state: ZukanState`、`private(set) var newlyUnlocked: Set<Shigusa>`（保存しない。図鑑を開いたら空）、`func perform(_ interaction: Interaction)`、`func requestReplay(_ shigusa: Shigusa)`、`func nextPerformance() -> Performance?`（待ち行列の先頭を取り出す）、`func markZukanSeen()`
  - `perform` は `state.record` → 結果を待ち行列に積む → すぐ `store.save`。保存に失敗しても例外を外に出さず、遊びを続ける（`print` でログのみ）

- [x] **Step 1: 失敗するテストを書く**（一時ファイルの `ZukanStore`、`now` は固定の日時を返す）

```swift
@Test func berryTwiceQueuesNewPreen()   // perform(.berry)×2 → nextPerformance() == .shigusa(.preen, isNew: true)、newlyUnlocked == [.preen]
@Test func savesAfterEveryPerform()     // perform(.berry)×2 の後、同じ fileURL の別 ZukanStore.load().unlocked == [.preen]
@Test func performancesQueueInOrder()   // .preen が出た後に requestReplay(.preen) → nextPerformance() が .shigusa(.preen,isNew:true)、次が .shigusa(.preen,isNew:false)、次が nil
@Test func saveFailureKeepsPlaying()    // 書けないパス（存在しないディレクトリの下）でも perform が落ちず、state は進む
@Test func markZukanSeenClearsNew()     // markZukanSeen() → newlyUnlocked が空
```

- [x] **Step 2: アプリテストを実行し、落ちることを確かめる**
- [x] **Step 3: `ZukanModel` を実装し、`ShimaenagaPetGameApp` から SwiftData を外す**（App は `ZukanStore(fileURL: (try? ZukanStore.defaultFileURL()) ?? FileManager.default.temporaryDirectory.appending(path: "zukan.json"))` で model を作る）
- [x] **Step 4: アプリテストを実行し、すべて通ることを確かめる**（`CorePackageTests` も通ること）
- [x] **Step 5: Commit** `feat(app): ZukanModel を追加し SwiftData のひな形を外す`

### Task 5: ホーム画面と鳥の動き

**Files:**
- Create: `HomeView.swift`, `BirdView.swift`, `ChirpPlayer.swift`（仮の `HomeView` を置き換える）
- 参考: `git show spike/touch-toy:ShimaenagaPetGame/ShimaenagaPetGame/SpikeToyView.swift`（`BirdView`・`BerryView`・`ChirpPlayer`・つつく/なでる/木の実の動き。コピーではなく、この計画のインターフェースに合わせて書き直す）

**Interfaces:**
- Consumes: Task 4 の `ZukanModel`（`perform`, `nextPerformance`, `newlyUnlocked`）
- Produces: `struct HomeView: View { init(model: ZukanModel) }`。図鑑ボタン（📖 の絵、右上）で `ZukanView` をシートで開く（Task 6）。シートを閉じたら `nextPerformance()` を取り出して演じる

**振る舞い（設計書 §3.2）:**
- 雪や空をタップ → 木の実が落ち、鳥が近づいて食べた瞬間に `perform(.berry)`
- 鳥の上をなぞる → 指を離したときに `perform(.pet)`（1 回のなぞりで 1 回）。つつく → 反応して `perform(.poke)`
- 演出中でなければ、毎操作の後に `nextPerformance()` を取り出して演じる。演出中に積まれた分は、演出が終わってから順に演じる（取りこぼさない）
- `.shigusa(s, isNew: true)` → そのしぐさを演じ、図鑑ボタンを跳ねさせる（`newlyUnlocked` が空でない間は光らせる）。`.seeYouTomorrow` → あくび→うとうと
- 8 個のしぐさそれぞれに 2〜3 秒の動きを付ける（中身は作る人に任せる）

- [x] **Step 1: 実装する**
- [x] **Step 2: アプリテストとビルドが通ることを確かめる**
- [x] **Step 3: シミュレータで起動し、ホーム画面のスクリーンショットを撮って鳥・雪・図鑑ボタンが出ていることを見る**（`ios-simulator-app-verification` スキル。タップはできないので、操作の確認は Task 7 の実機で行う）
- [x] **Step 4: Commit** `feat(app): ホーム画面と鳥のしぐさ`

### Task 6: 図鑑画面

**Files:**
- Create: `ZukanView.swift`

**Interfaces:**
- Consumes: `ZukanModel`（`state.unlocked`, `state.isComplete`, `newlyUnlocked`, `requestReplay`, `markZukanSeen`）
- Produces: `struct ZukanView: View { init(model: ZukanModel, onClose: () -> Void) }`

**振る舞い（設計書 §3.2）:**
- 上に、そろった数を丸 8 つで出す（●=集めた、○=まだ）
- 2×4 のマス。集めたしぐさはそのポーズの小さな鳥の絵、まだのものは「？」のシルエット。文字は出さない
- `newlyUnlocked` のマスはきらきらさせる。開いたときに `markZukanSeen()`
- 集めたマスをタップ → `requestReplay(s)` → 閉じる（ホームで演じる）
- `isComplete` のとき、開くたびにハートが舞うお祝いを出す

- [x] **Step 1: 実装する**
- [x] **Step 2: アプリテストとビルドが通ることを確かめる**
- [x] **Step 3: シミュレータで確認する**: 保存ファイルに 3 つ集めた状態の JSON を `simctl` で置き、図鑑を開いた状態を出すため、Debug ビルドだけ起動引数 `-openZukan` で最初から図鑑を開く（`#if DEBUG`）。スクリーンショットで ●●●○○○○○ と 3 マスの絵・5 つの「？」を見る
- [x] **Step 4: Commit** `feat(app): しぐさ図鑑の画面`

### Task 7: 配信用の設定を持ってきて、ビルド 2 を TestFlight へ

**Files:**
- Add（spike から）: `ShimaenagaPetGame/ShimaenagaPetGame/Assets.xcassets/AppIcon.appiconset/AppIcon.png`, `Contents.json`
- Modify: `ShimaenagaPetGame/ShimaenagaPetGame.xcodeproj/project.pbxproj`（アプリターゲットの Debug/Release に `INFOPLIST_KEY_CFBundleDisplayName = "ふわふわシマエナガ";` と `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO;`。`CURRENT_PROJECT_VERSION = 1;` をすべて `2` に）

- [x] **Step 1: アイコンを持ってくる** `git checkout spike/touch-toy -- ShimaenagaPetGame/ShimaenagaPetGame/Assets.xcassets/AppIcon.appiconset/`
- [x] **Step 2: pbxproj を編集し、`git diff | cat -e` で意図した行だけが変わったことを見る**（spike の差分 `git diff main spike/touch-toy -- '*.pbxproj'` と同じ 4 行＋ビルド番号）
- [x] **Step 3: Core テスト・アプリテストを実行し、すべて通ることを確かめる**
- [x] **Step 4: Commit** `chore: 配信用の表示名・アイコン・ビルド 2`
- [x] **Step 5: push して PR を作る**（本文は `Refs`。受け入れは実機で確かめるため `Closes` は書かない）
- [x] **Step 6: archive してアップロードする**（オーナーの OK を得てから。ビルド 1 と同じ手順）

```bash
SP=<scratchpad>
xcodebuild -project ShimaenagaPetGame/ShimaenagaPetGame.xcodeproj -scheme ShimaenagaPetGame \
  -destination 'generic/platform=iOS' -archivePath "$SP/Shimaenaga.xcarchive" -allowProvisioningUpdates archive
# export.plist: method=app-store-connect, destination=upload, signingStyle=automatic, teamID=UUD4WPFJTD
xcodebuild -exportArchive -archivePath "$SP/Shimaenaga.xcarchive" -exportOptionsPlist "$SP/export.plist" \
  -exportPath "$SP/export" -allowProvisioningUpdates
```

Expected: `** EXPORT SUCCEEDED **`。ASC の TestFlight でビルド 1.0 (2) が「処理中」→「テスト中」になり、内部グループ「shinya」に自動配信される（Chrome で確認）。

- [x] **Step 7: 実機の確認を 3 つに分ける**（`ios-device-check` スキル）。Claude が回すもの（起動・見た目・図鑑の表示）と、オーナーに渡すもの（鳴き声・子どもの反応）を分け、オーナーへはスマホで答えられるチェック表 1 枚にする。物差し 3 つ（3 分以上・翌日に自分から・図鑑を自分から開いたか）の 1 週間の記録のお願いもここに入れる
