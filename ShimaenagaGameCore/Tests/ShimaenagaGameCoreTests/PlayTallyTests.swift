import Testing
@testable import ShimaenagaGameCore

@Suite("遊んだ様子の集計")
struct PlayTallyTests {

    private func sample() -> PlayTally {
        var tally = PlayTally()
        tally.count(.berry)
        tally.count(.berry)
        tally.count(.pet)
        tally.count(.poke)
        for _ in 0..<3 { tally.count(.food(.nap)) }
        tally.countZukanOpen()
        return tally
    }

    @Test func countsByKind() {
        let tally = sample()
        #expect(tally.berry == 2)
        #expect(tally.pet == 1)
        #expect(tally.poke == 1)
        #expect(tally.foods[.nap] == 3)
        #expect(tally.zukanOpens == 1)
    }

    @Test func summaryFormat() {
        #expect(sample().summary(foregroundSeconds: 185) == "fg=185 berry=2 pet=1 poke=1 zukan=1 food=nap:3")
    }

    @Test func summaryWithoutFood() {
        #expect(PlayTally().summary(foregroundSeconds: 0) == "fg=0 berry=0 pet=0 poke=0 zukan=0 food=-")
    }

    @Test func foodsFollowAllCasesOrder() {
        var tally = PlayTally()
        tally.count(.food(.hiccup))
        tally.count(.food(.preen))
        #expect(tally.summary(foregroundSeconds: 1).hasSuffix("food=preen:1,hiccup:1"))
    }

    @Test func countsReplaysAndEvents() {
        var tally = PlayTally()
        tally.countReplay(.dance)
        tally.countReplay(.dance)
        tally.note(.newFood(.bathe))
        tally.note(.firstTaste(.preen, isLast: false))
        #expect(tally.replays[.dance] == 2)
        #expect(tally.events == [.newFood(.bathe), .firstTaste(.preen, isLast: false)])
        #expect(tally.summary(foregroundSeconds: 1) == "fg=1 berry=0 pet=0 poke=0 zukan=0 food=-")
    }
}
