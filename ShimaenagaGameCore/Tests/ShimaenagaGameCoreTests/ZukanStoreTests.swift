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
}
