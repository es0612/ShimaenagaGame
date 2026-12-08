# たべものを増やす v2 Implementation Plan

> **ステータス: validating（2026-12-05 PR #11 をマージし、ビルド 1.0 (3) を TestFlight にアップロード。観察〔§3.4 の物差し〕の結果待ち。12-08 に、締め方を日付から記録の量に変えた〔§3.4〕）**

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 落とす食べ物を選べ、食べ物ごとに鳥のしぐさが違う v2 を作り、#9 のログと一緒にビルド 3 として TestFlight に届ける。v1 で遊んだ分は失わない。

**Architecture:** 食べ物は `Shigusa` と 1 対 1 で、Core では `Shigusa` を食べ物の識別子として使う（食べ物の名前・絵はアプリ側）。ルール（棚に出す・初めてあげた・そろった）は `ZukanState.record` に置き、Swift Testing で TDD する。`record` はイベントの配列を返す（1 回の操作で「初めてあげた」と「新しい食べ物」が同時に起きうるため）。ログの集計は Core の小さな型、`Logger` への出力はアプリ側。

**Tech Stack:** Swift（コンパイラ 6.3、アプリ `SWIFT_VERSION = 5.0`、Core tools 5.9。変えない）/ SwiftUI / Swift Testing / ローカル SPM / `os.Logger` / xcodebuild

**Spec:** `docs/superpowers/specs/2026-12-05-shimaenaga-tabemono-v2-design.md`（前の版: `2026-11-28-shimaenaga-zukan-design.md`）

## Global Constraints

- iOS 18.5 以上・iPhone 縦向きが基準（v1 と同じ）。
- なかよしは減らない。失敗・弱る・上限のあと遊べなくなる、を入れない。文字が読めなくても遊べる（棚・図鑑は絵だけ）。きょうだいで競わせる表示なし。広告・課金なし。画像・音声ファイルは入れない（絵と音はコード）。
- 木の実（いつもの）+3、食べ物 +3（鳥が食べた瞬間）、なでる +1、つつく 0。
- 段の数字と 1 日の上限（初日 2・以降 1、持ち越しなし、またあしたね）は v1 のまま（`ZukanRules` を変えない）。
- 食べ物（＝しぐさ）は 12 組。新しい 4 組は `Shigusa` の**末尾**に足す。途中に入れない・並べ替えない。
- 保存の形: `unlocked` のキー名と値の形を変えない。足すのは省略可能な `fed` だけ。`ZukanStoreTests` の `v1ThreeUnlocked`・`v1WithoutDays` の JSON と、`loadsV1Format`・`loadsV1FormatWithoutDays` は**消さず書き換えず**通す。
- 「集めた」（図鑑の丸・お祝い・`isComplete`）は**初めてあげた数**で数える。図鑑のタップは再生だけで、なかよし・初めて・ログの「あげた回数」に数えない。
- ログは `Logger` の `notice`（保存の失敗だけ `error`）。補間する値はすべて `privacy: .public`（子どもの声・名前・写真は扱わない。もともと無い）。1 回ずつのタップは出さない。
- コミット前に Core テスト・アプリテストを通す。**例外: Task 1・2 は Core だけを変え、アプリはコンパイルが通らない状態でコミットする**（`record` の戻り値と `Shigusa` の 4 組が、アプリの `ZukanModel` と 3 か所の `switch shigusa`〔`HomeView.swift:313`、`ZukanView.swift:161・170`〕に効くため）。Task 3 でアプリをつなぎ直し、以後は両方を通す。ドキュメントは日本語。stage はパス指定。
- 作業ブランチ `feat/tabemono-v2`（`docs/v2-tabemono-design` から切る。設計書とこの計画のコミットを含む）。

## Review Focus

1. v1 の保存ファイル（途中まで集めた・8 個全部集めた）から始める → 集めた分はすべて棚に並び「あげた」扱い。途中の子は次にまだ棚に無い最初の食べ物が、8 個全部の子は 9 個目が、次の段で出る。→ Task 1 のテスト `v1PlayerKeepsShelfAsTasted` / `v1CompletePlayerGetsNinth`、Task 2 の `v1FileThenNewFoodSavesFed`
2. 新しい食べ物を初めてあげた操作で、その日のなかよしが次の段に届く → 「初めてあげた」と「新しい食べ物」の両方が順に出る（どちらも取りこぼさない）。→ Task 1 の `firstTasteAndNewFoodInOneAction`
3. 棚に出ていない食べ物で `record` が呼ばれる（画面の状態が古いなど）→ なかよしは +3 だが「初めて」にならず、`fed` に入らず、落ちない。→ Task 1 の `foodNotOnShelfIsNotFirstTaste`
4. 図鑑から、まだあげていない（棚にはある）食べ物の再生を頼む → 何も積まれず、なかよし・`fed` は変わらない。→ Task 3 の `replayIgnoresUntasted`
5. 毎日遊び続けて最後まで進む（2 周目以降の日も）→ 11 日目に棚が 12 個そろい、12 個目を初めてあげた操作で `isLast: true`。その後は木の実・食べ物とも反応し、なかよしは増え、`newFood`・`seeYouTomorrow` は出ない。保存→読み込みを毎日はさんでも同じ。→ Task 1 の `twelveFoodsUntilComplete` / `afterAllTastedNoMoreEvents`、Task 2 の `dailySaveLoadUntilComplete`

---

## File Structure

| ファイル | 変更 |
| --- | --- |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/Shigusa.swift` | 4 組を末尾に足す。`Interaction.food(Shigusa)` |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/ZukanState.swift` | `fed`、イベントの配列、棚と「集めた」の区別 |
| `ShimaenagaGameCore/Sources/ShimaenagaGameCore/PlayTally.swift` | 新規。前面にいたあいだの集計（ログ用） |
| `ShimaenagaGameCore/Tests/ShimaenagaGameCoreTests/ZukanStateTests.swift` ほか | 既存テストを新しいイベントに合わせ、足す |
| `ShimaenagaPetGame/ShimaenagaPetGame/ZukanModel.swift` | イベントの配列を演出に変える。再生の条件 |
| `ShimaenagaPetGame/ShimaenagaPetGame/FoodView.swift` | 新規。12 の食べ物の絵（いつもの木の実は `BerryView` のまま） |
| `ShimaenagaPetGame/ShimaenagaPetGame/HomeView.swift` | 食べ物の棚、選んだ食べ物を落とす、4 つの新しいしぐさ |
| `ShimaenagaPetGame/ShimaenagaPetGame/ZukanView.swift` | 12 マス・3 つの状態・丸 12 |
| `ShimaenagaPetGame/ShimaenagaPetGame/PlayLog.swift` | 新規。`Logger` への出力 |
| `ShimaenagaPetGame/ShimaenagaPetGame/ShimaenagaPetGameApp.swift` | `scenePhase` で前面・裏を受ける |

アプリのフォルダは同期フォルダなので、ファイルの追加で pbxproj を編集しない。テストの実行は v1 の計画と同じ「Core テスト」「アプリテスト」のコマンドを使う（`cd ShimaenagaGameCore && swift test`、`xcodebuild test … -destination 'platform=iOS Simulator,name=iPhone 17' -skip-testing:ShimaenagaPetGameUITests`）。

---

### Task 1: 食べ物のルール（`Shigusa`・`Interaction`・`ZukanState`）

**Files:**
- Modify: `Shigusa.swift`, `ZukanState.swift`
- Test: `ShigusaTests.swift`, `ZukanStateTests.swift`

**Interfaces:**
- Produces:
  - `Shigusa` の末尾に `case stretch, bathe, dance, hiccup`（のびをする・水あび・おどる・しゃっくり）。`allCases.count == 12`
  - `Interaction` に `case food(Shigusa)`。`nakayoshiPoints` は `.food` で 3
  - `public enum ZukanEvent: Equatable, Sendable { case newFood(Shigusa); case firstTaste(Shigusa, isLast: Bool); case seeYouTomorrow }`（`.none` と `.newShigusa` は無くす）
  - `ZukanState` に `public var fed: [Shigusa]?`（省略可能・初期値 nil）、`public var tasted: [Shigusa] { fed ?? unlocked }`、`public var untasted: [Shigusa]`（`unlocked` のうち `tasted` に無いもの、`unlocked` の順）、`public var isShelfFull: Bool { unlocked.count >= Shigusa.allCases.count }`、`isComplete` は `tasted.count >= Shigusa.allCases.count` に変える
  - `@discardableResult public mutating func record(_ interaction: Interaction, at now: Date, calendar: Calendar) -> [ZukanEvent]`

**`record` の順序（v1 の 1〜3 は同じ）:**
1〜3. 日付・新しい日の数え直し・点を足す（v1 のまま）。
4. `.food(s)` で、`s` が `unlocked` にあり `tasted` に無いとき: `fed = tasted + [s]`、イベント `.firstTaste(s, isLast: isComplete)`。
5. `isShelfFull` なら、ここで返す。
6. v1 の 5〜6（段に届いたら次の 1 つ、上限のあと「またあしたね」1 回）。次の 1 つは「`allCases` のうち `unlocked` に無い最初のもの」（PR #10 のまま）。追加する前に `fed` が nil なら `fed = unlocked` を入れる（v1 で見たものを「あげた」として固定する）。イベントは `.newFood(next)`。
7. イベントは 4 → 6 の順で配列に入れる。何もなければ `[]`。

- [ ] **Step 1: 既存テストを新しいイベントに合わせる**: ヘルパー `repeatRecord` は `flatMap` で連結し、`newShigusa(in:)` を `newFoods(in:)`（`.newFood` を集める）に替える。`eighthIsLast` は「v1 の 8 番目 `.callFriend` が 7 日目に `.newFood` で出る」に、`afterCompleteNoMoreEvents` は下の `afterAllTastedNoMoreEvents` に置き換える。値（6・66・60・上限）を変えない
- [ ] **Step 2: 失敗するテストを足す**

```swift
@Test func twelveCases()                          // ShigusaTests: allCases.count == 12、先頭 8 つは v1 と同じ順、末尾が [.stretch, .bathe, .dance, .hiccup]
@Test func foodAddsThree()                        // record(.food(.preen)) の前後で totalNakayoshi が +3
@Test func newFoodIsNotTastedUntilFed()           // 初日 berry×2 → [.newFood(.preen)]、tasted == []、untasted == [.preen]、isComplete == false
@Test func firstTasteOnlyOnce()                   // その後 food(.preen) → [.firstTaste(.preen, isLast: false)]、もう一度 food(.preen) → []、fed == [.preen]
@Test func firstTasteAndNewFoodInOneAction()      // 初日 .preen が棚にあり未あげ・todayNakayoshi 63 の状態で food(.preen) → [.firstTaste(.preen, isLast: false), .newFood(.nap)]
@Test func foodNotOnShelfIsNotFirstTaste()        // unlocked == [.preen] で food(.sing) → firstTaste なし、fed は変わらない、totalNakayoshi +3
@Test func v1PlayerKeepsShelfAsTasted()           // fed == nil・unlocked == [.preen, .nap, .snowPlay] → tasted == unlocked、untasted == []。翌日 berry×20 で [.newFood(.hideBerry)] が出て、fed == [.preen, .nap, .snowPlay]
@Test func v1CompletePlayerGetsNinth()            // fed == nil・unlocked == v1 の 8 個 → isComplete == false、翌日 berry×20 で .newFood(.stretch)
@Test func twelveFoodsUntilComplete()             // 毎日「棚に出た新しい食べ物を 1 回あげ、berry を上限まで」を繰り返し、日付を 1 日ずつ進める。11 日目に isShelfFull、12 個目の food で .firstTaste(.hiccup, isLast: true)、isComplete。途中で同じ食べ物の .newFood は 2 回出ない
@Test func afterAllTastedNoMoreEvents()           // そろった後、別の日も含め berry×100・food(.preen)×10 → どれも []、totalNakayoshi は増える
@Test func clockMovedBackKeepsFed()               // 2 日目に food で fed が増えた後、時刻を 1 日目に戻して berry×20 → .newFood は出ない、fed・unlocked は減らない
```

- [ ] **Step 3: Core テストを実行し、落ちることを確かめる**（アプリ側はコンパイルが通らなくなるので、Task 3 まではアプリテストを回さない）
- [ ] **Step 4: 上の順序で実装する**
- [ ] **Step 5: Core テストを実行し、すべて通ることを確かめる**（`ZukanStoreTests` の v1 の 2 テストも、JSON を変えずに通ること）
- [ ] **Step 6: Commit** `feat(core): 食べ物としぐさを 1 対 1 にし、初めてあげたときに載せる`

### Task 2: 保存の互換（v2 の形式）

**Files:**
- Test: `ZukanStoreTests.swift`（`ZukanStore.swift` は変えない見込み。テストが落ちたときだけ直す）

**Interfaces:**
- Consumes: Task 1 の `ZukanState`（`fed`）

- [ ] **Step 1: テストを足す**（既存の `v1ThreeUnlocked`・`v1WithoutDays` と 2 つのテストはそのまま残す）

```swift
// v2 の形式（fed のキーあり）を文字列で固定する
private static let v2FiveUnlockedFourFed = """
    {"totalNakayoshi":400,"todayNakayoshi":60,"unlocked":["preen","nap","snowPlay","hideBerry","puffUp"],\
    "fed":["preen","nap","snowPlay","hideBerry"],\
    "firstPlayDay":{"year":2026,"month":11,"day":28},"currentDay":{"year":2026,"month":12,"day":8},\
    "unlockedToday":1,"saidSeeYouTomorrowToday":false}
    """
@Test func loadsV2Format()                  // 上の JSON → unlocked 5 つ、fed 4 つ、untasted == [.puffUp]
@Test func v2EncodeMatchesFixture()         // 同じ値を JSONEncoder で書き、JSONSerialization で辞書にしたものが、上の JSON の辞書と ==（NSDictionary で比べる）。手書きの JSON が本物の書き出しとずれていないことを確かめる
@Test func v1FileHasNoFedKeyAfterSave()     // v1 の JSON を load → そのまま save → 書いた JSON に "fed" のキーが無い（nil は書かない）
@Test func v1FileThenNewFoodSavesFed()      // v1ThreeUnlocked を load → 翌日 berry×20 → save → load で fed == [.preen, .nap, .snowPlay]、unlocked.count == 4
@Test func dailySaveLoadUntilComplete()     // Task 1 の twelveFoodsUntilComplete と同じ遊び方を、毎日 save → 新しい ZukanStore で load してから続ける。結果が保存なしのときと == になる
```

- [ ] **Step 2: Core テストを実行し、結果を見る**（Task 1 の実装で通る見込み。通らなければ原因を直す。`v1FileHasNoFedKeyAfterSave` は自動の Codable が nil を書かないことを確かめるもの）
- [ ] **Step 3: Commit** `test(core): v2 の保存形式と、v1 からの引き継ぎを固定する`

### Task 3: `ZukanModel` を食べ物に合わせる

**Files:**
- Modify: `ZukanModel.swift`
- Test: `ShimaenagaPetGameTests/ZukanModelTests.swift`

**Interfaces:**
- Consumes: Task 1 の `ZukanEvent`、`Interaction.food`、`ZukanState.tasted`
- Produces:
  - `enum Performance: Equatable { case shigusa(Shigusa, isNew: Bool); case newFood(Shigusa); case seeYouTomorrow; case allTasted }`（`allTasted` は 12 個目を初めてあげたときのお祝い。設計書 §3.2「最後の 1 つを初めてあげたときに、お祝いを出す」）
  - `newlyUnlocked: Set<Shigusa>` は「初めてあげて図鑑に載り、まだ図鑑を開いていないもの」の意味にする（`.firstTaste` で入れる）
  - `perform(_:)` の変換: `.firstTaste(s, isLast)` → `.shigusa(s, isNew: true)`、`isLast` なら続けて `.allTasted`、`.newFood(s)` → `.newFood(s)`、`.seeYouTomorrow` → `.seeYouTomorrow`。加えて、`.food(s)` で `s` が操作の前から `tasted` にあったとき、先頭に `.shigusa(s, isNew: false)` を積む（2 回目からも同じしぐさ）
  - `requestReplay(_:)` は `state.tasted.contains(s)` のときだけ積む
  - `var onEvent: ((ZukanEvent) -> Void)?`（Task 6 のログが受ける。保存しない）

- [ ] **Step 1: 既存テストを新しい演出に合わせ、失敗するテストを足す**

```swift
@Test func berryTwiceQueuesNewFood()        // 既存の berryTwiceQueuesNewPreen を置き換え: perform(.berry)×2 → nextPerformance() == .newFood(.preen)、newlyUnlocked == []
@Test func firstFoodQueuesNewShigusa()      // 続けて perform(.food(.preen)) → .shigusa(.preen, isNew: true)、newlyUnlocked == [.preen]
@Test func secondFoodRepeatsShigusa()       // もう一度 perform(.food(.preen)) → .shigusa(.preen, isNew: false)
@Test func replayIgnoresUntasted()          // .preen が棚にあり未あげ → requestReplay(.preen) → nextPerformance() == nil、totalNakayoshi・fed は変わらない
@Test func lastFirstTasteQueuesCelebration() // 11 個あげ済み・.hiccup が棚にある状態で perform(.food(.hiccup)) → .shigusa(.hiccup, isNew: true)、次が .allTasted
@Test func performancesQueueInOrder()       // 既存を合わせる: 初めてあげた後に requestReplay(.preen) → isNew: true、次が isNew: false、次が nil
```

（`savesAfterEveryPerform`・`saveFailureKeepsPlaying`・`markZukanSeenClearsNew` は、出てくるしぐさの前提が変わる分だけ合わせて残す）

- [ ] **Step 2: アプリテストを実行し、落ちることを確かめる**
- [ ] **Step 3: 実装する**。アプリのコンパイルを戻すため: `HomeView` の `play(_ performance:)` に `.newFood`・`.allTasted` を足して、ひとまず何もしない。`play(_ shigusa:)` と `ShigusaIcon` の 2 つの `switch` に 4 つの新しいしぐさを足し、ひとまず v1 の動き・絵を借りる（本物は Task 4・5）
- [ ] **Step 4: Core テスト・アプリテストを実行し、すべて通ることを確かめる**
- [ ] **Step 5: Commit** `feat(app): 食べ物の演出を ZukanModel に積む`

### Task 4: ホームの食べ物の棚と、新しい 4 つのしぐさ

**Files:**
- Create: `FoodView.swift`
- Modify: `HomeView.swift`

**Interfaces:**
- Consumes: Task 3 の `ZukanModel`（`state.unlocked`・`state.untasted`・`state.isShelfFull`、`perform(.food(_:))`、`.newFood`）
- Produces: `struct FoodView: View { init(food: Shigusa, size: CGFloat) }`（12 の食べ物を SwiftUI の図形で描く。Task 5 の図鑑も使う）

**振る舞い（設計書 §3.2）:**
- 画面の下に棚: 左から「いつもの木の実」（`BerryView`）、`state.unlocked` の順の食べ物、`!isShelfFull` なら最後に「？」1 つ。1 つ 44pt 以上、文字なし。選んでいるものを縁取る。起動時は「いつもの木の実」
- **棚は最大 13 個（木の実＋12）になり、1 段では幅に入らない**（44pt で約 570pt）。横スクロールで隠すと 4〜5 歳が見つけられないので、**2 段に折り返し、1 段 7 個まで**にする。全部が常に見える
- `untasted` の食べ物は棚で光らせる（まだあげていない合図）
- 棚の上のタップは選ぶだけで、食べ物を落とさない。棚より上の雪・空のタップで、選んでいる食べ物が落ちる（今の `dropBerry` を、落とす物を引数に取る形にする）。鳥が食べた瞬間に、いつもの木の実なら `perform(.berry)`、それ以外は `perform(.food(s))`
- `.newFood(s)`: 棚の「？」の位置に `s` が現れる演出（光る・跳ねる、1 秒前後）。**出たら、選んでいるものを `s` に自動で切り替える**（次の雪・空のタップで `s` が落ちる。あげるのは子どもの手のまま。オーナーが 12-05 に選択。理由: v1 の 1 日目、光って跳ねる図鑑ボタンは押されなかった）
- `.allTasted`: ホームでハートが舞うお祝い（v1 の図鑑のお祝いと同じ絵）
- `.shigusa(s, isNew: false)` は短め（目安 1 秒前後）。`isNew: true` は v1 の長さ
- `play(_ shigusa:)` に 4 つ（`stretch`・`bathe`・`dance`・`hiccup`）の動きを足す。12 の食べ物の種類と絵、8 つとの組み合わせは作る人に任せる（設計書 §7。食べ物と動きにつながりがあるとよい）

- [ ] **Step 1: 実装する**
- [ ] **Step 2: Core テスト・アプリテストとビルドが通ることを確かめる**
- [ ] **Step 3: シミュレータで確かめる**（`ios-simulator-app-verification` スキル）: v2 の形式で 5 つ棚・4 つあげた JSON（Task 2 の `v2FiveUnlockedFourFed`）を `simctl` で Application Support の `zukan.json` に置いて起動し、スクリーンショットで「いつもの木の実＋5 つ＋？」が棚に並び、1 つが光っていることを見る。v1 の `v1ThreeUnlocked` の JSON でも起動し、3 つが光らずに並ぶことを見る。さらに 12 個すべて棚にある JSON で、`xcrun simctl list devices available` のうち幅がいちばん狭い iPhone でも撮り、13 個が 2 段で切れずに並び、雪・空のタップできる場所が残ることを見る
- [ ] **Step 4: Commit** `feat(app): 食べ物の棚と、新しい 4 つのしぐさ`

### Task 5: 図鑑を 12 マスにする

**Files:**
- Modify: `ZukanView.swift`

**Interfaces:**
- Consumes: `ZukanModel`（`state.tasted`・`state.untasted`・`state.isComplete`、`requestReplay`、`newlyUnlocked`、`markZukanSeen`）、Task 4 の `FoodView`

**振る舞い（設計書 §3.2）:**
- 上の丸は 12 個。●は `tasted` の数
- マスは `Shigusa.allCases` の順に 12 個（4×3）。3 つの状態: あげた＝食べ物とそのしぐさの鳥の絵／棚にあるがまだ＝食べ物だけ、鳥は「？」／まだ棚に無い＝「？」
- あげたマスのタップ → `requestReplay(s)` → 閉じる。まだのマスはタップで少し揺れるだけ
- `ShigusaIcon` に 4 つのしぐさの絵を足す。`isComplete` のときのお祝いは v1 のまま
- 12 マスと丸が iPhone の縦画面（iPhone 17・SE 相当）でスクロールなしに収まる

- [ ] **Step 1: 実装する**
- [ ] **Step 2: Core テスト・アプリテストとビルドが通ることを確かめる**
- [ ] **Step 3: シミュレータで確かめる**: Task 4 と同じ JSON を置き、Debug の起動引数 `-openZukan`（v1 で作ったもの）で図鑑を開いた状態を撮る。●●●●○○○○○○○○、あげた 4 マス・鳥が「？」の 1 マス・「？」の 7 マスを見る
- [ ] **Step 4: Commit** `feat(app): 図鑑を 12 マスにし、あげた・まだを分ける`

### Task 6: 遊んだ様子のログ（#9 の案 (a)）

**Files:**
- Create: `ShimaenagaGameCore/Sources/ShimaenagaGameCore/PlayTally.swift`, `Tests/ShimaenagaGameCoreTests/PlayTallyTests.swift`, `ShimaenagaPetGame/ShimaenagaPetGame/PlayLog.swift`
- Modify: `ShimaenagaPetGameApp.swift`（`scenePhase`）、`ZukanModel.swift`（保存の失敗を `print` から `PlayLog` へ）、`ZukanView.swift`（開いた・閉じた・タップ）

**Interfaces:**
- Produces:
  - `public struct PlayTally: Equatable, Sendable { public init(); public mutating func count(_ interaction: Interaction); public mutating func countZukanOpen(); public var berry: Int; public var pet: Int; public var poke: Int; public var foods: [Shigusa: Int]; public var zukanOpens: Int; public func summary(foregroundSeconds: Int) -> String }`
  - `summary` の形（1 行・固定の並び）: `"fg=<秒> berry=<n> pet=<n> poke=<n> zukan=<n> food=<rawValue>:<n>,…"`（`food` は `allCases` の順で 1 以上のものだけ。無ければ `food=-`）
  - `enum PlayLog`（`Logger(subsystem: "com.asapapalab.ShimaenagaPetGame", category: "play")`）: `foreground()`、`background(_ tally: PlayTally, seconds: Int)`、`event(_ e: ZukanEvent)`、`zukan(_ action: String)`（"open"・"close"・"replay:<rawValue>"）、`saveFailed(_ error: Error)`（`error` レベル）。それ以外は `notice`。補間はすべて `privacy: .public`
  - 集計は `ZukanModel` が持つ: `private(set) var tally = PlayTally()`、`func startForeground()`（`tally` を新しくする）、`func noteZukanOpened()`（`tally.countZukanOpen()`）。`perform(_:)` の中で `tally.count(interaction)`。`requestReplay` では数えない
  - アプリテストに 1 つ足す: `@Test func tallyCountsPerformButNotReplay()` — `perform(.berry)`×2・`perform(.food(.preen))`・`requestReplay(.preen)` → `tally.berry == 2`、`tally.foods[.preen] == 1`。`startForeground()` の後は `PlayTally()` と ==

- [ ] **Step 1: 失敗するテストを書く**（Core）

```swift
@Test func countsByKind()            // berry×2・pet・poke・food(.nap)×3・countZukanOpen() → berry 2, pet 1, poke 1, foods[.nap] 3, zukanOpens 1
@Test func summaryFormat()           // 上の値で summary(foregroundSeconds: 185) == "fg=185 berry=2 pet=1 poke=1 zukan=1 food=nap:3"
@Test func summaryWithoutFood()      // PlayTally() の summary(foregroundSeconds: 0) == "fg=0 berry=0 pet=0 poke=0 zukan=0 food=-"
```

- [ ] **Step 2: Core テストを実行し、落ちることを確かめる**
- [ ] **Step 3: `PlayTally` を実装し、Core テストが通ることを確かめる**
- [ ] **Step 4: アプリにつなぐ**（先に `tallyCountsPerformButNotReplay` を書いて落ちることを見てから）: App が `scenePhase` で `.active` になったら `model.startForeground()` と時刻の記録・`PlayLog.foreground()`、`.background` になったら `PlayLog.background(model.tally, seconds:)`。`onEvent` で `PlayLog.event`。図鑑を開いたら `model.noteZukanOpened()` と `PlayLog.zukan("open")`、閉じたら `"close"`、再生のタップで `"replay:<rawValue>"`
- [ ] **Step 5: シミュレータで出ることを確かめる**: 起動 → 木の実を落とす操作は simctl でできないので、前面→ホームへ戻す（`xcrun simctl launch` → `xcrun simctl terminate` ではなく、別アプリを起動して裏に回す）で `foreground`・`background` の 2 行を `xcrun simctl spawn booted log show --last 5m --predicate 'subsystem == "com.asapapalab.ShimaenagaPetGame"' --info` で読む。値が `<private>` になっていないこと
- [ ] **Step 6: Core テスト・アプリテストを実行し、すべて通ることを確かめる**
- [ ] **Step 7: Commit** `feat: 遊んだ様子を端末のログに残す (#9)`

### Task 7: ビルド 3 を TestFlight へ

**Files:**
- Modify: `project.pbxproj`（`CURRENT_PROJECT_VERSION = 2;` の 6 か所を `3` に。`MARKETING_VERSION` は 1.0 のまま）、設計書と計画のステータス行

- [ ] **Step 1: pbxproj を編集し、`git diff | cat -e` で 6 行だけが変わったことを見る**
- [ ] **Step 2: Core テスト・アプリテストを実行し、すべて通ることを確かめる**
- [ ] **Step 3: Commit** `chore: ビルド 3`
- [ ] **Step 4: push して PR を作る**（オーナーの OK を得てから。本文は `Refs #5 #9`。受け入れは実機と観察で確かめるので `Closes` は書かない）。CI の `test` が一覧に出て pass になったのを読んでからマージを聞く
- [ ] **Step 5: `scripts/testflight-upload.sh` でアップロードする**（オーナーの OK を得てから。本番モードは初めて。Xcode に Apple ID がログインしていないと `Failed to Use Accounts` で止まりうる）。ASC で 1.0 (3) が「テスト中」になり、内部グループ「shinya」に届いたことを Chrome で確かめる
- [ ] **Step 6: 実機の確認を分ける**（`ios-device-check` スキル）: Claude が回すもの（起動・棚と図鑑の見た目・v1 からの引き継ぎで棚に並ぶか）と、オーナーに渡すもの（鳴き声・子どもの反応）を分け、オーナーへはスマホで答えられるチェック表 1 枚にする。ログが端末に残るかは、オーナーに `! sudo log collect --device --last 1h --output <scratchpad>/shimaenaga.logarchive` を頼み、Claude が `log show --archive … --predicate 'subsystem == "com.asapapalab.ShimaenagaPetGame"'` で `notice` の行を読む（残るかは未確認。ここで初めて確かめる）。1 週間の観察を裏づけられるかを見るため、取り出しは 2 回お願いする: 配信の 2〜3 日目（`--last 3d`）と 7 日目（`--last 7d`）。2 回目に 1 日目の行が残っていなければ、ログは「直近の数日だけ」と設計書に書き、観察の裏づけには使わない
- [ ] **Step 7: 観察のお願い**: 設計書 §3.4 の物差し 5 つを 1 週間。記録は Issue #5 にコメントで足す
