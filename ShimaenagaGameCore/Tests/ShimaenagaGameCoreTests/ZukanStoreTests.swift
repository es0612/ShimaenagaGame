import Foundation
import Testing
@testable import ShimaenagaGameCore

@Suite("図鑑の保存")
struct ZukanStoreTests {

    private func temporaryFileURL() -> URL {
        FileManager.default.temporaryDirectory
            .appending(path: "zukan-store-tests-\(UUID().uuidString)", directoryHint: .isDirectory)
            .appending(path: "zukan.json")
    }

    @Test("保存して読み戻すと同じ状態になる")
    func roundTrip() throws {
        let url = temporaryFileURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var state = ZukanState.initial
        state.totalNakayoshi = 42
        state.todayNakayoshi = 12
        state.unlocked = [.preen, .nap, .snowPlay]
        state.firstPlayDay = DayStamp(year: 2026, month: 12, day: 1)
        state.currentDay = DayStamp(year: 2026, month: 12, day: 2)
        state.unlockedToday = 1
        state.saidSeeYouTomorrowToday = true

        let store = ZukanStore(fileURL: url)
        try store.save(state)
        #expect(ZukanStore(fileURL: url).load() == state)
    }

    @Test("ファイルがなければ最初の状態")
    func missingFileLoadsInitial() {
        #expect(ZukanStore(fileURL: temporaryFileURL()).load() == .initial)
    }

    @Test("ファイルが壊れていれば最初の状態")
    func corruptFileLoadsInitial() throws {
        let url = temporaryFileURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)
        #expect(ZukanStore(fileURL: url).load() == .initial)
    }

    // MARK: - v1 の保存形式との互換 (#8)
    //
    // TestFlight 1.0 (2)（2026-11-28〜）が実際に書いている形式を文字列で固定したもの。
    // ZukanState を変える PR は、このテストを消したり JSON を書き換えたりせずに通すこと
    // （通らないなら、v1 のファイルを読めるように decode 側を直す。例: 新しい項目は decodeIfPresent で既定値）。

    /// 3 つ集めた・2 日目・またあしたね済み。
    private static let v1ThreeUnlocked = """
        {"totalNakayoshi":150,"todayNakayoshi":66,"unlocked":["preen","nap","snowPlay"],\
        "firstPlayDay":{"year":2026,"month":11,"day":28},"currentDay":{"year":2026,"month":11,"day":29},\
        "unlockedToday":1,"saidSeeYouTomorrowToday":true}
        """

    /// 日付がまだ無い（任意の項目のキーが無い）状態。
    private static let v1WithoutDays = """
        {"totalNakayoshi":0,"todayNakayoshi":0,"unlocked":[],"unlockedToday":0,"saidSeeYouTomorrowToday":false}
        """

    @Test("v1 の形式で保存されたファイルを、同じ値に読み戻せる")
    func loadsV1Format() throws {
        let url = temporaryFileURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(Self.v1ThreeUnlocked.utf8).write(to: url)

        var expected = ZukanState.initial
        expected.totalNakayoshi = 150
        expected.todayNakayoshi = 66
        expected.unlocked = [.preen, .nap, .snowPlay]
        expected.firstPlayDay = DayStamp(year: 2026, month: 11, day: 28)
        expected.currentDay = DayStamp(year: 2026, month: 11, day: 29)
        expected.unlockedToday = 1
        expected.saidSeeYouTomorrowToday = true
        #expect(ZukanStore(fileURL: url).load() == expected)
    }

    @Test("v1 の形式で日付のキーが無いファイルも読める")
    func loadsV1FormatWithoutDays() throws {
        let url = temporaryFileURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(Self.v1WithoutDays.utf8).write(to: url)
        #expect(ZukanStore(fileURL: url).load() == .initial)
        // 読めたファイルは退避しない
        #expect(try FileManager.default.contentsOfDirectory(atPath: url.deletingLastPathComponent().path(percentEncoded: false))
            == ["zukan.json"])
    }

    // MARK: - v2 の保存形式 (fed)

    /// v2 の形式（fed のキーあり）を文字列で固定する。5 つ集めて、4 つ食べた状態。
    private static let v2FiveUnlockedFourFed = """
        {"totalNakayoshi":400,"todayNakayoshi":60,"unlocked":["preen","nap","snowPlay","hideBerry","puffUp"],\
        "fed":["preen","nap","snowPlay","hideBerry"],\
        "firstPlayDay":{"year":2026,"month":11,"day":28},"currentDay":{"year":2026,"month":12,"day":8},\
        "unlockedToday":1,"saidSeeYouTomorrowToday":false}
        """

    private func v2ExpectedState() -> ZukanState {
        var state = ZukanState.initial
        state.totalNakayoshi = 400
        state.todayNakayoshi = 60
        state.unlocked = [.preen, .nap, .snowPlay, .hideBerry, .puffUp]
        state.fed = [.preen, .nap, .snowPlay, .hideBerry]
        state.firstPlayDay = DayStamp(year: 2026, month: 11, day: 28)
        state.currentDay = DayStamp(year: 2026, month: 12, day: 8)
        state.unlockedToday = 1
        state.saidSeeYouTomorrowToday = false
        return state
    }

    /// JSON の文字列をファイルに書いて、そのファイルの URL を返す。
    private func writeFile(_ json: String) throws -> URL {
        let url = temporaryFileURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(json.utf8).write(to: url)
        return url
    }

    @Test("v2 の形式（fed あり）を読める")
    func loadsV2Format() throws {
        let state = ZukanStore(fileURL: try writeFile(Self.v2FiveUnlockedFourFed)).load()
        #expect(state.unlocked.count == 5)
        #expect(state.fed?.count == 4)
        #expect(state.untasted == [.puffUp])
        #expect(state == v2ExpectedState())
    }

    @Test("v2 の書き出しは、手書きの固定 JSON と同じ内容になる")
    func v2EncodeMatchesFixture() throws {
        let written = try JSONEncoder().encode(v2ExpectedState())
        let writtenObject = try JSONSerialization.jsonObject(with: written) as? NSDictionary
        let fixtureObject = try JSONSerialization.jsonObject(with: Data(Self.v2FiveUnlockedFourFed.utf8)) as? NSDictionary
        #expect(writtenObject != nil)
        #expect(writtenObject == fixtureObject)
    }

    @Test("v1 のファイルを読んで、そのまま保存しても、fed のキーは書かれない")
    func v1FileHasNoFedKeyAfterSave() throws {
        let url = try writeFile(Self.v1ThreeUnlocked)
        let store = ZukanStore(fileURL: url)
        try store.save(store.load())
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let keys = try #require(object).keys
        #expect(!keys.contains("fed"))
        #expect(keys.contains("unlocked"))
    }

    @Test("v1 のファイルから新しい食べ物が出ると、fed に今までの 3 つが入って保存される")
    func v1FileThenNewFoodSavesFed() throws {
        let url = try writeFile(Self.v1ThreeUnlocked)
        let store = ZukanStore(fileURL: url)
        var state = store.load()
        #expect(state.fed == nil)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        let nextDay = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 10))!
        // v1 のファイルは「上限まで出た日」の進み（66）を持つ。次の日は 0 から数え、1 回目では出ない
        let six = (0..<6).flatMap { _ in state.record(.berry, at: nextDay, calendar: calendar) }
        #expect(six.isEmpty)
        let seventh = state.record(.berry, at: nextDay, calendar: calendar)
        #expect(seventh == [.newFood(.hideBerry)])
        try store.save(state)

        let reloaded = ZukanStore(fileURL: url).load()
        #expect(reloaded.fed == [.preen, .nap, .snowPlay])
        #expect(reloaded.unlocked.count == 4)
        #expect(reloaded == state)
    }

    @Test("毎日 保存して読み戻しながら 12 個そろえても、保存なしと同じ結果になる")
    func dailySaveLoadUntilComplete() throws {
        let url = temporaryFileURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        // 1 日が終わるたびに保存し、新しい ZukanStore で読み戻してから続ける
        let carry: (ZukanState) throws -> ZukanState = { state in
            try ZukanStore(fileURL: url).save(state)
            return ZukanStore(fileURL: url).load()
        }

        var plain = TwelveFoodsPlay()
        var saved = TwelveFoodsPlay(betweenDays: carry)
        for day in 1...11 {
            try plain.playDay(day)
            try saved.playDay(day)
            #expect(saved.state == plain.state)
        }
        #expect(try saved.tasteRemaining(day: 11) == plain.tasteRemaining(day: 11))
        #expect(saved.state.isComplete)
        let plainAfter = try plain.playDayAfterComplete(day: 12)
        let savedAfter = try saved.playDayAfterComplete(day: 12)
        #expect(savedAfter.berries == plainAfter.berries && savedAfter.foods == plainAfter.foods)
        #expect(saved.state == plain.state)
        #expect(saved.events == plain.events)
    }

    @Test("v1 のファイルから、毎日 保存して読み戻しながら 12 個そろえる（2 周目: v1 の人の続き）")
    func v1FileDailySaveLoadUntilComplete() throws {
        let url = try writeFile(Self.v1ThreeUnlocked)
        let carry: (ZukanState) throws -> ZukanState = { state in
            try ZukanStore(fileURL: url).save(state)
            return ZukanStore(fileURL: url).load()
        }
        let v1Items: [Shigusa] = [.preen, .nap, .snowPlay]
        var play = TwelveFoodsPlay(state: ZukanStore(fileURL: url).load(), betweenDays: carry)
        #expect(play.state.fed == nil)

        // 12/1 から毎日遊ぶ（v1 の最後の日は 11/29）。毎朝 v1 の 3 つもあげて、初めて扱いにならないことを見る
        var day = 0
        while !play.events.contains(.firstTaste(.hiccup, isLast: true)) {
            day += 1
            try #require(day <= 20)
            for item in v1Items {
                #expect(play.give(.food(item), day: day).isEmpty)
            }
            try play.playDay(day)
            // 最初の新しい食べ物のあとは、fed が v1 の 3 つから始まる
            #expect(play.state.fed.map { Array($0.prefix(3)) } == v1Items)
        }
        // 棚は 1 日 1 つずつ 9 日でいっぱいになり、10 日目に 12 個目をあげてそろう
        #expect(day == 10)
        #expect(play.state.isComplete)

        let foods = play.events.compactMap { if case let .newFood(s) = $0 { s } else { nil } }
        #expect(Set(foods).count == foods.count)
        #expect(foods == Array(Shigusa.allCases.dropFirst(3)))
        let tasted = play.events.compactMap { if case let .firstTaste(s, _) = $0 { s } else { nil } }
        #expect(tasted == Array(Shigusa.allCases.dropFirst(3)))
        #expect(tasted.allSatisfy { !v1Items.contains($0) })
        #expect(play.state.fed == Shigusa.allCases)

        // そろった次の日は、新しい食べ物も「またあしたね」も出ない。
        // 「またあしたね」の段（進み 20）を超えるよう、先に木の実を 10 個あげておく
        let extra = (0..<10).flatMap { _ in play.give(.berry, day: day + 1) }
        let after = try play.playDayAfterComplete(day: day + 1)
        #expect(play.state.todayNakayoshi >= ZukanRules.threshold(unlockIndexToday: 1, isFirstDay: false))
        let afterEvents = extra + after.berries + after.foods
        #expect(!afterEvents.contains { if case .newFood = $0 { true } else { false } })
        #expect(!afterEvents.contains(.seeYouTomorrow))
        #expect(play.state.isComplete)
    }

    // MARK: - ビルド 5: 持ち越しと段 20 点（設計書 2026-12-13）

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

    // MARK: - v1 のファイルの控え（ビルド 1.0 (2) に戻したときに図鑑を戻せるように）

    private func v1BackupURL(for url: URL) -> URL {
        url.deletingLastPathComponent().appending(path: "zukan.v1-backup.json")
    }

    @Test("v1 のファイルを初めて読んだとき、同じ中身の控えを zukan.v1-backup.json に残す")
    func v1FileIsBackedUpOnFirstLoad() throws {
        let url = try writeFile(Self.v1ThreeUnlocked)
        let state = ZukanStore(fileURL: url).load()
        #expect(state.unlocked == [.preen, .nap, .snowPlay])
        #expect(try Data(contentsOf: v1BackupURL(for: url)) == Data(Self.v1ThreeUnlocked.utf8))
        // 元のファイルはそのまま
        #expect(try Data(contentsOf: url) == Data(Self.v1ThreeUnlocked.utf8))
    }

    @Test("控えは一度作ったら上書きしない（v1 の形のまま別の中身になっても、v2 になっても）")
    func v1BackupIsNeverOverwritten() throws {
        let url = try writeFile(Self.v1ThreeUnlocked)
        let original = Data(Self.v1ThreeUnlocked.utf8)
        let store = ZukanStore(fileURL: url)
        var state = store.load()

        // 2 回目: まだ v1 の形（fed なし）で、中身だけ違うファイル
        state.totalNakayoshi += 9
        state.todayNakayoshi += 9
        try store.save(state)
        #expect(try Data(contentsOf: url) != original)
        #expect(ZukanStore(fileURL: url).load() == state)
        #expect(try Data(contentsOf: v1BackupURL(for: url)) == original)

        // 3 回目: 新しい食べ物が出て v2 の形（fed あり）になったファイル
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        let nextDay = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 10))!
        (0..<20).forEach { _ in state.record(.berry, at: nextDay, calendar: calendar) }
        #expect(state.fed != nil)
        try store.save(state)
        #expect(ZukanStore(fileURL: url).load() == state)
        #expect(try Data(contentsOf: v1BackupURL(for: url)) == original)
    }

    @Test("v1 の形のファイルを読むと控えができ、hasV1Backup が true になる")
    func hasV1BackupAfterLoadingV1File() throws {
        let url = try writeFile(Self.v1ThreeUnlocked)
        let store = ZukanStore(fileURL: url)
        #expect(!store.hasV1Backup)
        _ = store.load()
        #expect(store.hasV1Backup)
    }

    @Test("ファイルが無いとき・v2 のファイルのときは、控えを作らない")
    func noV1BackupWithoutV1File() throws {
        let missing = temporaryFileURL()
        try FileManager.default.createDirectory(at: missing.deletingLastPathComponent(), withIntermediateDirectories: true)
        #expect(ZukanStore(fileURL: missing).load() == .initial)
        #expect(!FileManager.default.fileExists(atPath: v1BackupURL(for: missing).path(percentEncoded: false)))

        let v2 = try writeFile(Self.v2FiveUnlockedFourFed)
        #expect(ZukanStore(fileURL: v2).load() == v2ExpectedState())
        #expect(!FileManager.default.fileExists(atPath: v1BackupURL(for: v2).path(percentEncoded: false)))
    }

    // MARK: - 読めないファイルの退避 (#8)

    @Test("読めないファイルは日時つきの名前で残し、最初の状態で始める。その後の保存でも消えない")
    func unreadableFileIsMovedAside() throws {
        let url = temporaryFileURL()
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)
        let now = Date(timeIntervalSince1970: 1_764_727_200)  // 2025-12-03 02:00:00 UTC

        let store = ZukanStore(fileURL: url)
        #expect(store.load(now: now) == .initial)

        let aside = directory.appending(path: "zukan.unreadable-20251203-020000.json")
        #expect(try Data(contentsOf: aside) == Data("not json".utf8))
        #expect(!FileManager.default.fileExists(atPath: url.path(percentEncoded: false)))

        var state = ZukanState.initial
        state.totalNakayoshi = 3
        try store.save(state)
        #expect(store.load(now: now) == state)
        #expect(try Data(contentsOf: aside) == Data("not json".utf8))
    }

    @Test("同じ時刻に 2 回読めなくても、前に退避したファイルを上書きしない")
    func unreadableFilesAreAllKept() throws {
        let url = temporaryFileURL()
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let now = Date(timeIntervalSince1970: 1_764_727_200)
        let store = ZukanStore(fileURL: url)

        try Data("first".utf8).write(to: url)
        #expect(store.load(now: now) == .initial)
        try Data("second".utf8).write(to: url)
        #expect(store.load(now: now) == .initial)

        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false))
        #expect(names.count == 2)
        #expect(names.allSatisfy { $0.hasPrefix("zukan.unreadable-20251203-020000") && $0.hasSuffix(".json") })
        let contents = try Set(names.map { try Data(contentsOf: directory.appending(path: $0)) })
        #expect(contents == [Data("first".utf8), Data("second".utf8)])
    }

    @Test("ファイルが無いときは何も退避しない")
    func missingFileCreatesNothing() throws {
        let url = temporaryFileURL()
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        #expect(ZukanStore(fileURL: url).load() == .initial)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false)).isEmpty)
    }
}
