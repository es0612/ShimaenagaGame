import Foundation
@testable import ShimaenagaGameCore

/// 12 個の食べ物を毎日 1 日ぶん遊んで集める、テスト共通の遊び方。
/// `ZukanStateTests`（保存なし）と `ZukanStoreTests`（毎日 保存して読み戻す）が同じ遊び方を使い、
/// 結果を比べられるようにする。
struct TwelveFoodsPlay {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return calendar
    }()

    /// 東京時間の 2026-12-<day> の 10 時。
    static func at(day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 10))!
    }

    var state: ZukanState
    /// これまでに出たイベントすべて（順番どおり）。
    var events: [ZukanEvent] = []
    /// 1 日が終わるたびに状態へ通す処理。保存なしなら nil、あるなら「保存して新しい Store で読み戻す」。
    private let betweenDays: ((ZukanState) throws -> ZukanState)?

    /// `state` は始めの状態（v1 のファイルから読んだものなど）。省略すると最初から。
    init(state: ZukanState = .initial, betweenDays: ((ZukanState) throws -> ZukanState)? = nil) {
        self.state = state
        self.betweenDays = betweenDays
    }

    private mutating func record(_ interaction: Interaction, times n: Int, day: Int) -> [ZukanEvent] {
        let date = Self.at(day: day)
        let out = (0..<n).flatMap { _ in state.record(interaction, at: date, calendar: Self.calendar) }
        events += out
        return out
    }

    /// 1 回だけ操作する（1 日の終わりの処理は通さない）。出たイベントを返す。
    mutating func give(_ interaction: Interaction, day: Int) -> [ZukanEvent] {
        record(interaction, times: 1, day: day)
    }

    /// その日、まだ食べていない食べ物を出ている分すべてあげ、木の実を 50 個あげて、1 日を終える。
    mutating func playDay(_ day: Int) throws {
        while let next = state.untasted.first {
            _ = record(.food(next), times: 1, day: day)
        }
        _ = record(.berry, times: 50, day: day)
        if let betweenDays { state = try betweenDays(state) }
    }

    /// 最後の 1 つ（棚がいっぱいの日に）をあげる。出たイベントを返す。
    mutating func tasteRemaining(day: Int) throws -> [ZukanEvent] {
        var out: [ZukanEvent] = []
        while let next = state.untasted.first {
            out += record(.food(next), times: 1, day: day)
        }
        if let betweenDays { state = try betweenDays(state) }
        return out
    }

    /// そろった後の 1 日。木の実 30 個と、食べ物 3 回。それぞれのイベントを返す。
    mutating func playDayAfterComplete(day: Int) throws -> (berries: [ZukanEvent], foods: [ZukanEvent]) {
        let berries = record(.berry, times: 30, day: day)
        let foods = record(.food(.preen), times: 3, day: day)
        if let betweenDays { state = try betweenDays(state) }
        return (berries, foods)
    }
}
