import Foundation
import Testing
@testable import ShimaenagaGameCore

@Suite("なかよしと 1 日の上限")
struct ZukanStateTests {

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return calendar
    }()

    /// 東京時間の日時を作る。
    private func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 10, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    /// 同じ時刻に同じ操作を n 回して、出たイベントを順に返す。
    @discardableResult
    private func repeatRecord(_ state: inout ZukanState, _ interaction: Interaction, times n: Int, at date: Date) -> [ZukanEvent] {
        (0..<n).map { _ in state.record(interaction, at: date, calendar: calendar) }
    }

    private func newShigusa(in events: [ZukanEvent]) -> [Shigusa] {
        events.compactMap { if case let .newShigusa(s, _) = $0 { s } else { nil } }
    }

    @Test("初日は木の実 2 個で 1 つ目（羽づくろい）が出る")
    func firstShigusaAfterTwoBerries() {
        var state = ZukanState.initial
        let events = repeatRecord(&state, .berry, times: 2, at: at(2026, 12, 1))
        #expect(events == [.none, .newShigusa(.preen, isLast: false)])
    }

    @Test("初日の上限は 2 つ")
    func firstDayLimitIsTwo() {
        var state = ZukanState.initial
        let first22 = repeatRecord(&state, .berry, times: 22, at: at(2026, 12, 1))
        #expect(newShigusa(in: first22) == [.preen, .nap])
        #expect(first22.last == .newShigusa(.nap, isLast: false))  // 22 個目で 66
        let next20 = repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 1))
        #expect(newShigusa(in: next20).isEmpty)
        #expect(next20.last == .seeYouTomorrow)  // 42 個目で 126
    }

    @Test("上限のあと、またあしたねは 1 日 1 回だけ")
    func seeYouTomorrowOnceAfterLimit() {
        var state = ZukanState.initial
        let events = repeatRecord(&state, .berry, times: 42, at: at(2026, 12, 1))
        #expect(events.filter { $0 == .seeYouTomorrow }.count == 1)
        #expect(events[41] == .seeYouTomorrow)  // 42 個目で今日のなかよしが 126
        let after = repeatRecord(&state, .berry, times: 30, at: at(2026, 12, 1))
        #expect(after.allSatisfy { $0 == .none })
    }

    @Test("2 日目は、その日のなかよし 60 で出る（持ち越しなし）")
    func secondDayNeedsSixtyTodayPoints() {
        var state = ZukanState.initial
        repeatRecord(&state, .berry, times: 80, at: at(2026, 12, 1))
        let nineteen = repeatRecord(&state, .berry, times: 19, at: at(2026, 12, 2))
        #expect(nineteen.allSatisfy { $0 == .none })
        let twentieth = state.record(.berry, at: at(2026, 12, 2), calendar: calendar)
        #expect(twentieth == .newShigusa(.snowPlay, isLast: false))
    }

    @Test("2 日目の上限は 1 つ")
    func secondDayLimitIsOne() {
        var state = ZukanState.initial
        repeatRecord(&state, .berry, times: 22, at: at(2026, 12, 1))
        let events = repeatRecord(&state, .berry, times: 40, at: at(2026, 12, 2))
        #expect(newShigusa(in: events) == [.snowPlay])
    }

    @Test("地方時の 0:00 で新しい日になる")
    func rollsOverAtLocalMidnight() {
        var state = ZukanState.initial
        let evening = repeatRecord(&state, .berry, times: 22, at: at(2026, 12, 1, 23, 59))
        #expect(newShigusa(in: evening) == [.preen, .nap])
        let midnight = repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 2, 0, 0))
        #expect(newShigusa(in: midnight) == [.snowPlay])
        #expect(state.unlocked == [.preen, .nap, .snowPlay])
    }

    @Test("時計が過去に戻っても、上限は復活せず、集めたものも消えない")
    func clockMovedBackKeepsCounters() {
        var state = ZukanState.initial
        repeatRecord(&state, .berry, times: 22, at: at(2026, 12, 1))
        repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 2))
        #expect(state.unlocked.count == 3)
        let todayBefore = state.todayNakayoshi
        let back = repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 1))
        #expect(newShigusa(in: back).isEmpty)
        #expect(back.filter { $0 == .seeYouTomorrow }.count <= 1)
        #expect(state.unlocked.count == 3)
        #expect(state.todayNakayoshi == todayBefore + 60)
    }

    @Test("つつくでは、なかよしは増えない")
    func pokeAddsNothing() {
        var state = ZukanState.initial
        let events = repeatRecord(&state, .poke, times: 50, at: at(2026, 12, 1))
        #expect(state.totalNakayoshi == 0)
        #expect(events.allSatisfy { $0 == .none })
    }

    @Test("なかよしの合計は減らない")
    func totalNeverDecreases() {
        var state = ZukanState.initial
        let steps: [(Interaction, Date)] = [
            (.berry, at(2026, 12, 1)), (.pet, at(2026, 12, 1)), (.poke, at(2026, 12, 2)),
            (.berry, at(2026, 12, 3)), (.pet, at(2026, 12, 2)), (.berry, at(2026, 11, 1)),
        ]
        var previous = state.totalNakayoshi
        for (interaction, date) in steps {
            state.record(interaction, at: date, calendar: calendar)
            #expect(state.totalNakayoshi >= previous)
            previous = state.totalNakayoshi
        }
        #expect(state.totalNakayoshi == 3 + 1 + 0 + 3 + 1 + 3)
    }

    @Test("7 日目の 1 つ目が 8 個目（最後）")
    func eighthIsLast() {
        var state = ZukanState.initial
        repeatRecord(&state, .berry, times: 22, at: at(2026, 12, 1))
        for day in 2...6 {
            repeatRecord(&state, .berry, times: 20, at: at(2026, 12, day))
        }
        #expect(state.unlocked.count == 7)
        #expect(!state.isComplete)
        let events = repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 7))
        #expect(events.last == .newShigusa(.callFriend, isLast: true))
        #expect(state.isComplete)
        #expect(state.unlocked == Shigusa.allCases)
    }

    @Test("集めたものが allCases の先頭からの並びでなくても、まだ無い最初のしぐさが出て、同じものは出ない (#8)")
    func nextShigusaSkipsAlreadyUnlocked() {
        // 以前の選び方（allCases[unlocked.count]）だと、ここで 2 番目の snowPlay をもう一度出していた
        var state = ZukanState.initial
        state.unlocked = [.preen, .snowPlay]
        state.firstPlayDay = DayStamp(year: 2026, month: 11, day: 30)
        state.currentDay = DayStamp(year: 2026, month: 11, day: 30)
        let firstDay = repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 1))
        #expect(newShigusa(in: firstDay) == [.nap])
        for day in 2...6 {
            repeatRecord(&state, .berry, times: 20, at: at(2026, 12, day))
        }
        #expect(state.unlocked == [.preen, .snowPlay, .nap, .hideBerry, .puffUp, .spin, .sing, .callFriend])
        #expect(Set(state.unlocked).count == state.unlocked.count)
        #expect(state.isComplete)
    }

    @Test("そろった後もなかよしは増え、イベントは出ない")
    func afterCompleteNoMoreEvents() {
        var state = ZukanState.initial
        repeatRecord(&state, .berry, times: 22, at: at(2026, 12, 1))
        for day in 2...7 {
            repeatRecord(&state, .berry, times: 20, at: at(2026, 12, day))
        }
        #expect(state.isComplete)
        let before = state.totalNakayoshi
        let events = repeatRecord(&state, .berry, times: 100, at: at(2026, 12, 8))
        #expect(events.allSatisfy { $0 == .none })
        #expect(state.totalNakayoshi == before + 300)
    }
}
