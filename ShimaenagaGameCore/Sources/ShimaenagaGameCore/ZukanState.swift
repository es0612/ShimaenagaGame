//
//  ZukanState.swift
//  ShimaenagaGameCore
//

import Foundation

/// 1 回の操作で出たこと。1 回の操作で複数出ることがある（出る順は firstTaste → newFood）。
public enum ZukanEvent: Equatable, Sendable {
    /// 新しい食べ物が棚に出た。
    case newFood(Shigusa)
    /// 食べ物を初めてあげて、しぐさが図鑑に載った。`isLast` は全部そろった（12 個目）。
    case firstTaste(Shigusa, isLast: Bool)
    /// その日の上限まで出たあとに、次の段に届いた（1 日 1 回）。
    case seeYouTomorrow
}

/// 図鑑の進み具合。保存するのはこの値だけ。
public struct ZukanState: Codable, Equatable, Sendable {
    public var totalNakayoshi: Int
    /// 次の食べ物までの進み。前の食べ物が出てから貯めたなかよしで、届かなかった分は次に遊ぶ日まで残る。
    /// キー名は v1 のまま（v1・ビルド 4 までは「その日のなかよし」だった）。
    public var todayNakayoshi: Int
    /// 棚に出た食べ物（v1 では「集めたしぐさ」）。キー名と形は v1 のまま。
    public var unlocked: [Shigusa]
    /// 初めてあげた食べ物。v1 の保存データには無いので省略可能（nil のときは `unlocked` と同じ扱い）。
    public var fed: [Shigusa]?
    public var firstPlayDay: DayStamp?
    public var currentDay: DayStamp?
    public var unlockedToday: Int
    public var saidSeeYouTomorrowToday: Bool

    public static let initial = ZukanState(
        totalNakayoshi: 0, todayNakayoshi: 0, unlocked: [], fed: nil,
        firstPlayDay: nil, currentDay: nil, unlockedToday: 0, saidSeeYouTomorrowToday: false
    )

    /// 初めてあげた食べ物（図鑑に載ったしぐさ）。`fed` が無い v1 のデータでは棚と同じ。
    public var tasted: [Shigusa] { fed ?? unlocked }

    /// 棚にあって、まだあげていない食べ物（棚に出た順）。
    public var untasted: [Shigusa] { unlocked.filter { !tasted.contains($0) } }

    /// 12 個すべてが棚に出た。
    public var isShelfFull: Bool { unlocked.count >= Shigusa.allCases.count }

    /// 「集めた」は初めてあげた数で数える。
    public var isComplete: Bool { tasted.count >= Shigusa.allCases.count }

    /// 1 回の操作を記録し、出たイベントを返す。新しい食べ物は 1 回で最大 1 つ。
    @discardableResult
    public mutating func record(_ interaction: Interaction, at now: Date, calendar: Calendar) -> [ZukanEvent] {
        let today = DayStamp(date: now, calendar: calendar)
        if firstPlayDay == nil { firstPlayDay = today }
        if currentDay.map({ today > $0 }) ?? true {
            // 新しい日。時計が過去に戻ったとき（today < currentDay）は数え直さない。
            // 前の日に上限まで出ていたら、進みは 0 から。届かなかった日の進みは、そのまま残す。
            if currentDay != nil,
               unlockedToday >= ZukanRules.dailyLimit(isFirstDay: currentDay == firstPlayDay) {
                todayNakayoshi = 0
            }
            currentDay = today
            unlockedToday = 0
            saidSeeYouTomorrowToday = false
        }

        let points = interaction.nakayoshiPoints
        totalNakayoshi += points
        todayNakayoshi += points

        var events: [ZukanEvent] = []

        // 棚にある食べ物を初めてあげたとき、しぐさが図鑑に載る。
        if case let .food(shigusa) = interaction, unlocked.contains(shigusa), !tasted.contains(shigusa) {
            fed = tasted + [shigusa]
            events.append(.firstTaste(shigusa, isLast: isComplete))
        }

        // 棚がいっぱいなら、新しい食べ物も「またあしたね」も出さない。
        if isShelfFull { return events }

        // 新しい食べ物と「またあしたね」が出るのは、あげたときだけ（つつく・なでるでは出ない）。
        switch interaction {
        case .berry, .food: break
        case .pet, .poke: return events
        }

        let isFirstDay = currentDay == firstPlayDay
        let limit = ZukanRules.dailyLimit(isFirstDay: isFirstDay)
        if unlockedToday < limit {
            guard todayNakayoshi >= ZukanRules.threshold(unlockIndexToday: unlockedToday, isFirstDay: isFirstDay) else {
                return events
            }
            // 「allCases のうち、まだ棚に出していない最初のもの」。棚の並びが allCases の先頭からでなくても
            // （後の版でしぐさを途中に足す・並べ替えるなど）、同じ食べ物を 2 回出さない（#8）。
            guard let next = Shigusa.allCases.first(where: { !unlocked.contains($0) }) else {
                return events
            }
            // v1 で見たしぐさは「あげた」として固定してから、新しい食べ物を棚に足す。
            if fed == nil { fed = unlocked }
            unlocked.append(next)
            unlockedToday += 1
            todayNakayoshi = 0
            events.append(.newFood(next))
            return events
        }

        if !saidSeeYouTomorrowToday,
           todayNakayoshi >= ZukanRules.threshold(unlockIndexToday: limit, isFirstDay: isFirstDay) {
            saidSeeYouTomorrowToday = true
            events.append(.seeYouTomorrow)
        }
        return events
    }
}
