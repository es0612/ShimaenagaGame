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

    @Test("木の実 2 個で羽づくろいの食べ物が新しく出る（まだ図鑑には載らない）")
    func berryTwiceQueuesNewFood() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        #expect(model.nextPerformance() == .newFood(.preen))
        #expect(model.newlyUnlocked == [])
    }

    @Test("食べ物を初めてあげると、図鑑に載る演出が出る")
    func firstFoodQueuesNewShigusa() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        _ = model.nextPerformance()
        model.perform(.food(.preen))
        #expect(model.nextPerformance() == .shigusa(.preen, isNew: true))
        #expect(model.newlyUnlocked == [.preen])
    }

    @Test("棚に出た食べ物は、その演出を取り出すまで pendingNewFoods に入っている")
    func pendingNewFoodsUntilPerformed() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        #expect(model.pendingNewFoods == [])
        model.perform(.berry)
        // 状態はもう棚に出ているが、ホームはこの間は棚に見せない
        #expect(model.state.unlocked == [.preen])
        #expect(model.pendingNewFoods == [.preen])
        #expect(model.nextPerformance() == .newFood(.preen))
        #expect(model.pendingNewFoods == [])
    }

    @Test("2 回目からは同じしぐさが isNew なしで出る")
    func secondFoodRepeatsShigusa() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        model.perform(.food(.preen))
        while model.nextPerformance() != nil {}
        model.perform(.food(.preen))
        #expect(model.nextPerformance() == .shigusa(.preen, isNew: false))
        #expect(model.nextPerformance() == nil)
    }

    @Test("まだあげていない食べ物の再生は何も積まない")
    func replayIgnoresUntasted() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        while model.nextPerformance() != nil {}
        let before = model.state
        model.requestReplay(.preen)
        #expect(model.nextPerformance() == nil)
        #expect(model.state.totalNakayoshi == before.totalNakayoshi)
        #expect(model.state.fed == before.fed)
    }

    @Test("12 個目を初めてあげるとお祝いが続く")
    func lastFirstTasteQueuesCelebration() throws {
        let store = try makeStore()
        var state = ZukanState.initial
        state.unlocked = Shigusa.allCases
        state.fed = Array(Shigusa.allCases.filter { $0 != .hiccup })
        try store.save(state)
        let model = makeModel(store: store)
        model.perform(.food(.hiccup))
        #expect(model.nextPerformance() == .shigusa(.hiccup, isNew: true))
        #expect(model.nextPerformance() == .allTasted)
        #expect(model.nextPerformance() == nil)
    }

    @Test("onEvent は record が返したイベントを順に受け取る")
    func onEventReceivesEventsInOrder() throws {
        let model = makeModel(store: try makeStore())
        var events: [ZukanEvent] = []
        model.onEvent = { events.append($0) }
        model.perform(.berry)
        model.perform(.berry)
        #expect(events == [.newFood(.preen)])
    }

    @Test("操作のたびに保存される")
    func savesAfterEveryPerform() throws {
        let store = try makeStore()
        let model = makeModel(store: store)
        model.perform(.berry)
        model.perform(.berry)
        model.perform(.food(.preen))
        let loaded = ZukanStore(fileURL: store.fileURL).load()
        #expect(loaded.unlocked == [.preen])
        #expect(loaded.fed == [.preen])
    }

    @Test("演出は積んだ順に 1 つずつ出てくる")
    func performancesQueueInOrder() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        _ = model.nextPerformance()
        model.perform(.food(.preen))
        model.requestReplay(.preen)
        #expect(model.nextPerformance() == .shigusa(.preen, isNew: true))
        #expect(model.nextPerformance() == .replay(.preen))
        #expect(model.nextPerformance() == nil)
    }

    @Test("図鑑からの再生は、なかよしも「あげた」も変えない")
    func replayChangesNeitherNakayoshiNorFed() throws {
        let store = try makeStore()
        let model = makeModel(store: store)
        model.perform(.berry)
        model.perform(.berry)
        model.perform(.food(.preen))
        while model.nextPerformance() != nil {}
        let before = model.state
        model.requestReplay(.preen)
        #expect(model.nextPerformance() == .replay(.preen))
        #expect(model.nextPerformance() == nil)
        #expect(model.state.totalNakayoshi == before.totalNakayoshi)
        #expect(model.state.fed == before.fed)
        #expect(model.newlyUnlocked == [.preen])
        // 保存されたものも変わらない
        let loaded = ZukanStore(fileURL: store.fileURL).load()
        #expect(loaded.totalNakayoshi == before.totalNakayoshi)
        #expect(loaded.fed == before.fed)
    }

    @Test("保存できなくても遊び続けられる")
    func saveFailureKeepsPlaying() {
        let unwritable = ZukanStore(fileURL: URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString)/zukan.json"))
        let model = makeModel(store: unwritable)
        model.perform(.berry)
        model.perform(.berry)
        #expect(model.state.unlocked == [.preen])
        #expect(model.nextPerformance() == .newFood(.preen))
    }

    @Test("図鑑を開いたら『新しく載った』は消える")
    func markZukanSeenClearsNew() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        model.perform(.food(.preen))
        #expect(!model.newlyUnlocked.isEmpty)
        model.markZukanSeen()
        #expect(model.newlyUnlocked.isEmpty)
    }

    @Test("集計は perform だけ数え、requestReplay は数えない。startForeground で新しくなる")
    func tallyCountsPerformButNotReplay() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        model.perform(.food(.preen))
        model.requestReplay(.preen)
        model.noteZukanOpened()
        #expect(model.tally.berry == 2)
        #expect(model.tally.foods[.preen] == 1)
        #expect(model.tally.zukanOpens == 1)
        // 再生はちゃんと積まれている（数えないのは、積まなかったからではない）
        #expect(model.nextPerformance() == .newFood(.preen))
        #expect(model.nextPerformance() == .shigusa(.preen, isNew: true))
        #expect(model.nextPerformance() == .replay(.preen))
        #expect(model.nextPerformance() == nil)
        model.startForeground()
        #expect(model.tally == PlayTally())
    }

    @Test("再生を続けて頼んでも、積まれるのは 1 つだけ。取り出した後はまた頼める")
    func replayQueuesAtMostOne() throws {
        let model = makeModel(store: try makeStore())
        for _ in 0..<22 { model.perform(.berry) }  // 羽づくろいとおひるねが棚に出る
        model.perform(.food(.preen))
        model.perform(.food(.nap))
        while model.nextPerformance() != nil {}

        // 1 周目: 速い 2 回タップや、別のマスのタップは積まない
        #expect(model.requestReplay(.preen))
        #expect(!model.requestReplay(.preen))
        #expect(!model.requestReplay(.nap))
        #expect(model.nextPerformance() == .replay(.preen))
        #expect(model.nextPerformance() == nil)

        // 2 周目: 取り出した後は、また 1 つだけ積める
        #expect(model.requestReplay(.nap))
        #expect(!model.requestReplay(.nap))
        #expect(model.nextPerformance() == .replay(.nap))
        #expect(model.nextPerformance() == nil)
    }

    @Test("再生が積まれたときだけ、記録の replays に数える")
    func replayCountedOnlyWhenQueued() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        model.perform(.food(.preen))
        while model.nextPerformance() != nil {}
        #expect(model.requestReplay(.preen))
        #expect(!model.requestReplay(.preen))
        #expect(model.tally.replays[.preen] == 1)
    }

    @Test("起きたことは tally.events に入る")
    func eventsGoIntoTally() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        #expect(model.tally.events == [.newFood(.preen)])
    }

    @Test("makeRecord は棚と食べた数と v1 の控えを持つ")
    func makeRecordCarriesShelfAndTasted() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        model.perform(.food(.preen))
        let start = fixedNow
        let record = model.makeRecord(start: start, seconds: 200, build: "4")
        #expect(record.shelf == model.state.unlocked.count)
        #expect(record.tasted == 1)
        #expect(record.v1Backup == false)
        #expect(record.seconds == 200)
        #expect(record.build == "4")
        #expect(record.start == start)
    }

    @Test("startForeground で再生とイベントの集計も空になる")
    func startForegroundClearsReplaysAndEvents() throws {
        let model = makeModel(store: try makeStore())
        model.perform(.berry)
        model.perform(.berry)
        model.perform(.food(.preen))
        while model.nextPerformance() != nil {}
        #expect(model.requestReplay(.preen))
        #expect(!model.tally.events.isEmpty)
        model.startForeground()
        #expect(model.tally.replays.isEmpty)
        #expect(model.tally.events.isEmpty)
    }

    @Test("ビルド 4 の端末のファイルから、つつくでは何も積まれず、1 回あげると新しい食べ物の演出が積まれる")
    func build4FileQueuesNewFoodOnFirstFeed() throws {
        let store = try makeStore()
        // 2026-12-12 に TestFlight 1.0 (4) の iPhone から読んだ zukan.json そのまま（進み 41・最後は 12-06）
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
}
