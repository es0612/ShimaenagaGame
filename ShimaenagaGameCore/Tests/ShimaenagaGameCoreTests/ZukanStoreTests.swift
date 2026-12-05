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
