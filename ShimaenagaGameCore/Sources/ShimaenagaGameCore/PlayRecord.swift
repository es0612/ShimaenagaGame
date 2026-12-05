//
//  PlayRecord.swift
//  ShimaenagaGameCore
//

import Foundation

/// 前面にいた 1 回分の遊びの記録。アプリの中の `playlog.jsonl` に 1 行 1 つの JSON で残す
/// （個人を特定する値は持たない。サーバーへは送らない）。
public struct PlayRecord: Codable, Equatable, Sendable {
    /// 前面に出た時刻（ISO 8601・秒まで）。
    public var start: Date
    public var seconds: Int
    public var build: String
    public var berry: Int
    public var pet: Int
    public var poke: Int
    /// `Shigusa` の rawValue ごとの回数（0 回は入れない）。
    public var foods: [String: Int]
    public var zukanOpens: Int
    /// `foods` と同じ形。図鑑からもう一度見た回数。
    public var replays: [String: Int]
    /// 起きた順。`"newFood:<rawValue>"`・`"firstTaste:<rawValue>"`・`"seeYouTomorrow"`。
    public var events: [String]
    /// 図鑑で `unlocked` になっている数。
    public var shelf: Int
    /// 食べてみた（`tasted`）数。
    public var tasted: Int
    public var v1Backup: Bool

    public init(tally: PlayTally, start: Date, seconds: Int, build: String, shelf: Int, tasted: Int, v1Backup: Bool) {
        self.start = start
        self.seconds = seconds
        self.build = build
        self.berry = tally.berry
        self.pet = tally.pet
        self.poke = tally.poke
        self.foods = Self.rawCounts(tally.foods)
        self.zukanOpens = tally.zukanOpens
        self.replays = Self.rawCounts(tally.replays)
        self.events = tally.events.map(Self.eventName)
        self.shelf = shelf
        self.tasted = tasted
        self.v1Backup = v1Backup
    }

    /// 1 行ずつ書くので改行を入れず、キーは名前順（差分と集計スクリプトで同じ並びにする）。
    public static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    public static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    private static func rawCounts(_ counts: [Shigusa: Int]) -> [String: Int] {
        var result: [String: Int] = [:]
        for (shigusa, count) in counts where count > 0 {
            result[shigusa.rawValue] = count
        }
        return result
    }

    /// `firstTaste` の `isLast` は記録に入れない（最後かどうかは shelf と tasted から分かる）。
    private static func eventName(_ event: ZukanEvent) -> String {
        switch event {
        case let .newFood(shigusa): "newFood:\(shigusa.rawValue)"
        case let .firstTaste(shigusa, _): "firstTaste:\(shigusa.rawValue)"
        case .seeYouTomorrow: "seeYouTomorrow"
        }
    }
}
