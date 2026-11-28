//
//  ZukanModelTests.swift
//  ShimaenagaPetGameTests
//

import Foundation
import Testing
import ShimaenagaGameCore
@testable import ShimaenagaPetGame

@MainActor
@Suite("ZukanModel")
struct ZukanModelTests {

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return calendar
    }()

    private var fixedNow: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 10))!
    }

    private func makeStore() throws -> ZukanStore {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "zukan-model-tests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return ZukanStore(fileURL: directory.appending(path: "zukan.json"))
    }

    private func makeModel(store: ZukanStore) -> ZukanModel {
        let now = fixedNow
        return ZukanModel(store: store, now: { now }, calendar: calendar)
    }

    @Test("木の実 2 個で羽づくろいが演出待ちに積まれる")
    func berryTwiceQueuesNewPreen() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        #expect(model.nextPerformance() == .shigusa(.preen, isNew: true))
        #expect(model.newlyUnlocked == [.preen])
    }

    @Test("操作のたびに保存される")
    func savesAfterEveryPerform() throws {
        let store = try makeStore()
        let model = makeModel(store: store)
        model.perform(.berry)
        model.perform(.berry)
        #expect(ZukanStore(fileURL: store.fileURL).load().unlocked == [.preen])
    }

    @Test("演出は積んだ順に 1 つずつ出てくる")
    func performancesQueueInOrder() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        model.requestReplay(.preen)
        #expect(model.nextPerformance() == .shigusa(.preen, isNew: true))
        #expect(model.nextPerformance() == .shigusa(.preen, isNew: false))
        #expect(model.nextPerformance() == nil)
    }

    @Test("保存できなくても遊び続けられる")
    func saveFailureKeepsPlaying() {
        let unwritable = ZukanStore(fileURL: URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString)/zukan.json"))
        let model = makeModel(store: unwritable)
        model.perform(.berry)
        model.perform(.berry)
        #expect(model.state.unlocked == [.preen])
        #expect(model.nextPerformance() == .shigusa(.preen, isNew: true))
    }

    @Test("図鑑を開いたら『新しく載った』は消える")
    func markZukanSeenClearsNew() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        model.markZukanSeen()
        #expect(model.newlyUnlocked.isEmpty)
    }
}
