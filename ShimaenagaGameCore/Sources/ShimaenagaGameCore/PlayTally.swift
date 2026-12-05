//
//  PlayTally.swift
//  ShimaenagaGameCore
//

/// 前面にいる間の操作の回数。端末のログに 1 行で残すための集計（個人を特定する値は持たない）。
public struct PlayTally: Equatable, Sendable {
    public private(set) var berry = 0
    public private(set) var pet = 0
    public private(set) var poke = 0
    public private(set) var foods: [Shigusa: Int] = [:]
    public private(set) var zukanOpens = 0
    /// 図鑑からもう一度見たしぐさの回数（記録の `replays`。`summary` には出さない）。
    public private(set) var replays: [Shigusa: Int] = [:]
    /// 図鑑のできごとを起きた順に残す（記録の `events`。`summary` には出さない）。
    public private(set) var events: [ZukanEvent] = []

    public init() {}

    public mutating func count(_ interaction: Interaction) {
        switch interaction {
        case .berry: berry += 1
        case .pet: pet += 1
        case .poke: poke += 1
        case let .food(shigusa): foods[shigusa, default: 0] += 1
        }
    }

    public mutating func countZukanOpen() {
        zukanOpens += 1
    }

    public mutating func countReplay(_ shigusa: Shigusa) {
        replays[shigusa, default: 0] += 1
    }

    public mutating func note(_ event: ZukanEvent) {
        events.append(event)
    }

    /// 1 行・固定の並び。food は `allCases` の順で 1 回以上あげたものだけ（無ければ `-`）。
    public func summary(foregroundSeconds: Int) -> String {
        let foodText = Shigusa.allCases
            .compactMap { shigusa in foods[shigusa].map { "\(shigusa.rawValue):\($0)" } }
            .joined(separator: ",")
        return "fg=\(foregroundSeconds) berry=\(berry) pet=\(pet) poke=\(poke) zukan=\(zukanOpens) food=\(foodText.isEmpty ? "-" : foodText)"
    }
}
