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
        (0..<n).flatMap { _ in state.record(interaction, at: date, calendar: calendar) }
    }

    private func newFoods(in events: [ZukanEvent]) -> [Shigusa] {
        events.compactMap { if case let .newFood(s) = $0 { s } else { nil } }
    }

    @Test("初日は木の実 2 個で 1 つ目（羽づくろい）が出る")
    func firstShigusaAfterTwoBerries() {
        var state = ZukanState.initial
        let one = repeatRecord(&state, .berry, times: 1, at: at(2026, 12, 1))
        #expect(one.isEmpty)  // 1 個目は 3 で、段（6）に届かない
        let two = repeatRecord(&state, .berry, times: 1, at: at(2026, 12, 1))
        #expect(two == [.newFood(.preen)])  // 2 個目で 6
    }

    @Test("初日の上限は 2 つ")
    func firstDayLimitIsTwo() {
        var state = ZukanState.initial
        var perCall: [[ZukanEvent]] = []
        for _ in 0..<42 {
            perCall.append(state.record(.berry, at: at(2026, 12, 1), calendar: calendar))
        }
        #expect(perCall.flatMap { $0 }.filter { if case .newFood = $0 { true } else { false } } == [.newFood(.preen), .newFood(.nap)])
        #expect(perCall[1] == [.newFood(.preen)])  // 2 個目で 6
        #expect(perCall[21] == [.newFood(.nap)])  // 22 個目（1 つ目が出てから 60）
        #expect(perCall[..<41].allSatisfy { !$0.contains(.seeYouTomorrow) })
        #expect(perCall[41] == [.seeYouTomorrow])  // 42 個目（2 つ目が出てから 60）
    }

    @Test("上限のあと、またあしたねは 1 日 1 回だけ")
    func seeYouTomorrowOnceAfterLimit() {
        var state = ZukanState.initial
        let before = repeatRecord(&state, .berry, times: 41, at: at(2026, 12, 1))
        #expect(!before.contains(.seeYouTomorrow))  // 41 個目まで（2 つ目が出てからの進み 57）は出ない
        #expect(state.todayNakayoshi == 57)
        let last = repeatRecord(&state, .berry, times: 1, at: at(2026, 12, 1))
        #expect(last == [.seeYouTomorrow])  // 42 個目で、2 つ目が出てからの進みが 60
        let after = repeatRecord(&state, .berry, times: 30, at: at(2026, 12, 1))
        #expect(after.isEmpty)
    }

    @Test("2 日目の上限は 1 つ")
    func secondDayLimitIsOne() {
        var state = ZukanState.initial
        repeatRecord(&state, .berry, times: 22, at: at(2026, 12, 1))
        let events = repeatRecord(&state, .berry, times: 40, at: at(2026, 12, 2))
        #expect(newFoods(in: events) == [.snowPlay])
    }

    @Test("地方時の 0:00 で新しい日になる")
    func rollsOverAtLocalMidnight() {
        var state = ZukanState.initial
        let evening = repeatRecord(&state, .berry, times: 22, at: at(2026, 12, 1, 23, 59))
        #expect(newFoods(in: evening) == [.preen, .nap])
        let midnight = repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 2, 0, 0))
        #expect(newFoods(in: midnight) == [.snowPlay])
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
        #expect(newFoods(in: back).isEmpty)
        #expect(back.filter { $0 == .seeYouTomorrow }.count <= 1)
        #expect(state.unlocked.count == 3)
        #expect(state.todayNakayoshi == todayBefore + 60)

        // 本当の次の日（これまでで一番新しい 12/2 の翌日）まで進めると、進みは 0 から数え直し、次の食べ物が 1 つ出る
        let six = repeatRecord(&state, .berry, times: 6, at: at(2026, 12, 3))
        #expect(six.isEmpty)
        let seventh = state.record(.berry, at: at(2026, 12, 3), calendar: calendar)
        #expect(seventh == [.newFood(.hideBerry)])
        #expect(state.unlocked == [.preen, .nap, .snowPlay, .hideBerry])
        #expect(state.currentDay == DayStamp(year: 2026, month: 12, day: 3))
        #expect(state.todayNakayoshi == 0)
        #expect(state.unlockedToday == 1)
        #expect(!state.saidSeeYouTomorrowToday)
    }

    @Test("つつくでは、なかよしは増えない")
    func pokeAddsNothing() {
        var state = ZukanState.initial
        let events = repeatRecord(&state, .poke, times: 50, at: at(2026, 12, 1))
        #expect(state.totalNakayoshi == 0)
        #expect(events.isEmpty)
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

    @Test("v1 の 8 番目（仲間を呼ぶ声）は 7 日目に新しい食べ物として出る")
    func eighthIsNewFood() {
        var state = ZukanState.initial
        repeatRecord(&state, .berry, times: 22, at: at(2026, 12, 1))
        for day in 2...6 {
            repeatRecord(&state, .berry, times: 20, at: at(2026, 12, day))
        }
        #expect(state.unlocked.count == 7)
        let events = repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 7))
        #expect(newFoods(in: events) == [.callFriend])  // 同じ日の「またあしたね」も入るので、新しい食べ物だけを見る
        #expect(state.unlocked.count == 8)
        #expect(!state.isComplete)
    }

    @Test("集めたものが allCases の先頭からの並びでなくても、まだ無い最初のしぐさが出て、同じものは出ない (#8)")
    func nextShigusaSkipsAlreadyUnlocked() {
        // 以前の選び方（allCases[unlocked.count]）だと、ここで 2 番目の snowPlay をもう一度出していた
        var state = ZukanState.initial
        state.unlocked = [.preen, .snowPlay]
        state.firstPlayDay = DayStamp(year: 2026, month: 11, day: 30)
        state.currentDay = DayStamp(year: 2026, month: 11, day: 30)
        let firstDay = repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 1))
        #expect(newFoods(in: firstDay) == [.nap])
        for day in 2...6 {
            repeatRecord(&state, .berry, times: 20, at: at(2026, 12, day))
        }
        #expect(state.unlocked == [.preen, .snowPlay, .nap, .hideBerry, .puffUp, .spin, .sing, .callFriend])
        #expect(Set(state.unlocked).count == state.unlocked.count)
    }

    @Test("食べ物をあげると、なかよしが 3 増える")
    func foodAddsThree() {
        var state = ZukanState.initial
        let before = state.totalNakayoshi
        state.record(.food(.preen), at: at(2026, 12, 1), calendar: calendar)
        #expect(state.totalNakayoshi == before + 3)
    }

    @Test("棚に出た食べ物は、あげるまで「あげた」にならない")
    func newFoodIsNotTastedUntilFed() {
        var state = ZukanState.initial
        let events = repeatRecord(&state, .berry, times: 2, at: at(2026, 12, 1))
        #expect(events == [.newFood(.preen)])
        #expect(state.tasted.isEmpty)
        #expect(state.untasted == [.preen])
        #expect(!state.isComplete)
    }

    @Test("初めてあげたときだけ firstTaste が出る")
    func firstTasteOnlyOnce() {
        var state = ZukanState.initial
        repeatRecord(&state, .berry, times: 2, at: at(2026, 12, 1))
        let first = state.record(.food(.preen), at: at(2026, 12, 1), calendar: calendar)
        #expect(first == [.firstTaste(.preen, isLast: false)])
        let second = state.record(.food(.preen), at: at(2026, 12, 1), calendar: calendar)
        #expect(second.isEmpty)
        #expect(state.fed == [.preen])
    }

    @Test("初めてあげた操作で次の食べ物も出るときは、firstTaste のあとに newFood")
    func firstTasteAndNewFoodInOneAction() {
        var state = ZukanState.initial
        repeatRecord(&state, .berry, times: 2, at: at(2026, 12, 1))  // preen が棚に出て、進みは 0 に戻る
        repeatRecord(&state, .pet, times: 57, at: at(2026, 12, 1))   // 進み 57（次にあげると 60）
        #expect(state.todayNakayoshi == 57)
        let events = state.record(.food(.preen), at: at(2026, 12, 1), calendar: calendar)
        #expect(events == [.firstTaste(.preen, isLast: false), .newFood(.nap)])
    }

    @Test("棚にない食べ物は、初めてあげたことにならない")
    func foodNotOnShelfIsNotFirstTaste() {
        var state = ZukanState.initial
        state.unlocked = [.preen]
        let events = state.record(.food(.sing), at: at(2026, 12, 1), calendar: calendar)
        #expect(!events.contains { if case .firstTaste = $0 { true } else { false } })
        #expect(state.fed == nil)
        #expect(state.totalNakayoshi == 3)
    }

    @Test("v1 の人の棚は「あげた」として固定される")
    func v1PlayerKeepsShelfAsTasted() {
        var state = ZukanState.initial
        state.unlocked = [.preen, .nap, .snowPlay]
        state.firstPlayDay = DayStamp(year: 2026, month: 11, day: 30)
        state.currentDay = DayStamp(year: 2026, month: 11, day: 30)
        #expect(state.fed == nil)
        #expect(state.tasted == state.unlocked)
        #expect(state.untasted.isEmpty)
        let events = repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 1))
        #expect(newFoods(in: events) == [.hideBerry])
        #expect(state.fed == [.preen, .nap, .snowPlay])
    }

    @Test("v1 で 8 個そろえた人も、9 個目が出て、まだ「そろった」ではない")
    func v1CompletePlayerGetsNinth() {
        var state = ZukanState.initial
        state.unlocked = Array(Shigusa.allCases.prefix(8))
        state.firstPlayDay = DayStamp(year: 2026, month: 11, day: 30)
        state.currentDay = DayStamp(year: 2026, month: 11, day: 30)
        #expect(!state.isComplete)
        let events = repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 1))
        #expect(newFoods(in: events) == [.stretch])
        // v1 の 8 つは「あげた」として固定され、9 個目だけが「まだ」
        #expect(state.fed == Array(Shigusa.allCases.prefix(8)))
        #expect(state.untasted == [.stretch])
    }

    @Test("12 個の食べ物を毎日 1 つずつ出してあげると、11 日目に棚がいっぱいになり、12 個目をあげてそろう")
    func twelveFoodsUntilComplete() throws {
        // 遊び方は ZukanStoreTests（毎日 保存して読み戻す）と共通
        var play = TwelveFoodsPlay()
        for day in 1...11 {
            try play.playDay(day)
            #expect(play.state.unlocked.count == min(day + 1, 12))
        }
        #expect(play.state.isShelfFull)
        #expect(!play.state.isComplete)
        #expect(play.state.untasted == [.hiccup])
        let last = try play.tasteRemaining(day: 11)
        #expect(last == [.firstTaste(.hiccup, isLast: true)])
        #expect(play.state.isComplete)
        // firstTaste はちょうど 12 回。11 回目までは isLast なし、12 回目だけ isLast
        let tastes = play.events.compactMap { event -> (Shigusa, Bool)? in
            if case let .firstTaste(shigusa, isLast) = event { (shigusa, isLast) } else { nil }
        }
        #expect(tastes.count == 12)
        #expect(tastes.prefix(11).allSatisfy { !$0.1 })
        #expect(tastes.last.map { $0 == (.hiccup, true) } == true)
        let foods = newFoods(in: play.events)
        #expect(Set(foods).count == foods.count)
        #expect(foods.count == 12)
        // そろった後の 1 日も確かめる（イベントは出ず、なかよしだけ増える）
        let total = play.state.totalNakayoshi
        let (berries, foodsAgain) = try play.playDayAfterComplete(day: 12)
        #expect(berries.isEmpty && foodsAgain.isEmpty)
        #expect(play.state.isComplete)
        #expect(play.state.totalNakayoshi == total + 99)
    }

    @Test("そろった後は、別の日も含め、なかよしは増えるがイベントは出ない")
    func afterAllTastedNoMoreEvents() {
        var state = ZukanState.initial
        state.unlocked = Shigusa.allCases
        state.fed = Shigusa.allCases
        #expect(state.isComplete)
        let before = state.totalNakayoshi
        let sameDay = repeatRecord(&state, .berry, times: 100, at: at(2026, 12, 8))
        let nextDay = repeatRecord(&state, .berry, times: 100, at: at(2026, 12, 9))
        let foods = repeatRecord(&state, .food(.preen), times: 10, at: at(2026, 12, 9))
        #expect(sameDay.isEmpty && nextDay.isEmpty && foods.isEmpty)
        #expect(state.totalNakayoshi == before + 300 + 300 + 30)
    }

    @Test("時計が過去に戻っても、あげた食べ物と棚は減らず、新しい食べ物も出ない")
    func clockMovedBackKeepsFed() {
        var state = ZukanState.initial
        repeatRecord(&state, .berry, times: 22, at: at(2026, 12, 1))
        repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 2))
        state.record(.food(.preen), at: at(2026, 12, 2), calendar: calendar)
        let fedBefore = state.fed
        let unlockedBefore = state.unlocked
        #expect(fedBefore == [.preen])
        let back = repeatRecord(&state, .berry, times: 20, at: at(2026, 12, 1))
        #expect(newFoods(in: back).isEmpty)
        #expect(state.fed == fedBefore)
        #expect(state.unlocked == unlockedBefore)

        // 本当の次の日（12/3）まで進めると、進みは 0 から数え直し、次の食べ物が 1 つだけ出る。前にあげたものは残る
        let six = repeatRecord(&state, .berry, times: 6, at: at(2026, 12, 3))
        #expect(six.isEmpty)
        let seventh = state.record(.berry, at: at(2026, 12, 3), calendar: calendar)
        #expect(seventh == [.newFood(.hideBerry)])
        #expect(state.fed == [.preen])
        #expect(state.unlocked == unlockedBefore + [.hideBerry])
        #expect(state.todayNakayoshi == 0)
        #expect(state.unlockedToday == 1)
        #expect(!state.saidSeeYouTomorrowToday)
    }

    // MARK: - ビルド 5: 持ち越しと段 20 点（設計書 2026-12-13）

    /// 初日（12-01）に木の実 42 個をあげ、初日の上限（2 つ）と「またあしたね」まで済んだ状態。
    private func afterFirstDay() -> ZukanState {
        var state = ZukanState.initial
        repeatRecord(&state, .berry, times: 42, at: at(2026, 12, 1))
        return state
    }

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

    @Test("出た後の短い残り（またあしたねの前）も、翌日に持ち越さない")
    func leftoverBeforeSeeYouTomorrowIsDropped() {
        var state = afterFirstDay()
        let day2 = repeatRecord(&state, .berry, times: 11, at: at(2026, 12, 2))  // 7 回目で出て、残り 4 回で 12 点
        #expect(day2 == [.newFood(.snowPlay)])
        #expect(state.todayNakayoshi == 12)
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
}
