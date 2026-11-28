import Foundation
import Testing
@testable import ShimaenagaGameCore

@Suite("地方時の日付")
struct DayStampTests {

    private var tokyo: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return calendar
    }

    @Test("UTC ではなく端末の地方時で日付を決める")
    func dayStampUsesLocalTimeZone() throws {
        let date = try #require(ISO8601DateFormatter().date(from: "2026-11-28T15:30:00Z"))
        #expect(DayStamp(date: date, calendar: tokyo) == DayStamp(year: 2026, month: 11, day: 29))
    }

    @Test("日付の順に並ぶ（月・年をまたいでも）")
    func dayStampOrdersByDate() {
        #expect(DayStamp(year: 2026, month: 11, day: 30) < DayStamp(year: 2026, month: 12, day: 1))
        #expect(DayStamp(year: 2026, month: 12, day: 31) < DayStamp(year: 2027, month: 1, day: 1))
        #expect(!(DayStamp(year: 2026, month: 12, day: 1) < DayStamp(year: 2026, month: 11, day: 30)))
    }
}
