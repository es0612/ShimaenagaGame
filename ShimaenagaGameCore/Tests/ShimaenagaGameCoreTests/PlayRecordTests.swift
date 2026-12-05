import Foundation
import Testing
@testable import ShimaenagaGameCore

@Suite("遊びの記録 1 行")
struct PlayRecordTests {

    private let start = Date(timeIntervalSince1970: 1_796_549_400) // 2026-12-06T09:30:00Z

    private func record() -> PlayRecord {
        var tally = PlayTally()
        for _ in 0..<3 { tally.count(.food(.nap)) }
        tally.count(.berry)
        tally.countZukanOpen()
        tally.countReplay(.dance)
        tally.note(.newFood(.bathe))
        tally.note(.firstTaste(.nap, isLast: false))
        tally.note(.seeYouTomorrow)
        return PlayRecord(tally: tally, start: start, seconds: 185, build: "4", shelf: 5, tasted: 2, v1Backup: true)
    }

    @Test func buildsFromTally() {
        let r = record()
        #expect(r.foods == ["nap": 3])
        #expect(r.replays == ["dance": 1])
        #expect(r.events == ["newFood:bathe", "firstTaste:nap", "seeYouTomorrow"])
        #expect(r.berry == 1)
        #expect(r.pet == 0)
        #expect(r.poke == 0)
        #expect(r.zukanOpens == 1)
        #expect(r.start == start)
        #expect(r.seconds == 185)
        #expect(r.build == "4")
        #expect(r.shelf == 5)
        #expect(r.tasted == 2)
        #expect(r.v1Backup == true)
    }

    @Test func jsonKeysAreFixed() throws {
        let data = try PlayRecord.encoder().encode(record())
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(object.keys) == ["start", "seconds", "build", "berry", "pet", "poke", "foods", "zukanOpens", "replays", "events", "shelf", "tasted", "v1Backup"])
        #expect(object["start"] as? String == "2026-12-06T09:30:00Z")
    }

    @Test func roundTrips() throws {
        let original = record()
        let data = try PlayRecord.encoder().encode(original)
        let decoded = try PlayRecord.decoder().decode(PlayRecord.self, from: data)
        #expect(decoded == original)
    }
}
