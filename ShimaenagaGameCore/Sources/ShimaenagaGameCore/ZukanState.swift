//
//  ZukanState.swift
//  ShimaenagaGameCore
//

import Foundation

/// 1 回の操作の結果。
public enum ZukanEvent: Equatable, Sendable {
    case none
    /// 新しいしぐさが出て図鑑に載った。`isLast` は 8 個目。
    case newShigusa(Shigusa, isLast: Bool)
    /// その日の上限まで出たあとに、次の段に届いた（1 日 1 回）。
    case seeYouTomorrow
}

/// 図鑑の進み具合。保存するのはこの値だけ。
public struct ZukanState: Codable, Equatable, Sendable {
    public var totalNakayoshi: Int
    public var todayNakayoshi: Int
    public var unlocked: [Shigusa]
    public var firstPlayDay: DayStamp?
    public var currentDay: DayStamp?
    public var unlockedToday: Int
    public var saidSeeYouTomorrowToday: Bool

    public static let initial = ZukanState(
        totalNakayoshi: 0, todayNakayoshi: 0, unlocked: [],
        firstPlayDay: nil, currentDay: nil, unlockedToday: 0, saidSeeYouTomorrowToday: false
    )

    public var isComplete: Bool { unlocked.count >= Shigusa.allCases.count }

    /// 1 回の操作を記録し、出たイベントを返す。1 回で出るしぐさは最大 1 つ。
    @discardableResult
    public mutating func record(_ interaction: Interaction, at now: Date, calendar: Calendar) -> ZukanEvent {
        let today = DayStamp(date: now, calendar: calendar)
        if firstPlayDay == nil { firstPlayDay = today }
        if currentDay.map({ today > $0 }) ?? true {
            // 新しい日。時計が過去に戻ったとき（today < currentDay）は数え直さない。
            currentDay = today
            todayNakayoshi = 0
            unlockedToday = 0
            saidSeeYouTomorrowToday = false
        }

        let points = interaction.nakayoshiPoints
        totalNakayoshi += points
        todayNakayoshi += points

        if isComplete { return .none }

        let isFirstDay = currentDay == firstPlayDay
        let limit = ZukanRules.dailyLimit(isFirstDay: isFirstDay)
        if unlockedToday < limit {
            guard todayNakayoshi >= ZukanRules.threshold(unlockIndexToday: unlockedToday, isFirstDay: isFirstDay) else {
                return .none
            }
            // 「allCases のうち、まだ集めていない最初のもの」。集めたものが allCases の先頭からの並びでなくても
            // （後の版でしぐさを途中に足す・並べ替えるなど）、同じしぐさを 2 回出さない（#8）。
            guard let next = Shigusa.allCases.first(where: { !unlocked.contains($0) }) else {
                return .none
            }
            unlocked.append(next)
            unlockedToday += 1
            return .newShigusa(next, isLast: isComplete)
        }

        if !saidSeeYouTomorrowToday,
           todayNakayoshi >= ZukanRules.threshold(unlockIndexToday: limit, isFirstDay: isFirstDay) {
            saidSeeYouTomorrowToday = true
            return .seeYouTomorrow
        }
        return .none
    }
}
