//
//  Shigusa.swift
//  ShimaenagaGameCore
//

/// 図鑑に載るしぐさ。`allCases` の順に 1 つずつ出る。
public enum Shigusa: String, Codable, CaseIterable, Sendable {
    /// 羽づくろい
    case preen
    /// おひるね
    case nap
    /// 雪あそび
    case snowPlay
    /// 木の実を隠す
    case hideBerry
    /// ふくらむ
    case puffUp
    /// くるっと回る
    case spin
    /// 歌う
    case sing
    /// 仲間を呼ぶ声
    case callFriend
}

/// 子どもがシマエナガにする操作。
public enum Interaction: Sendable {
    /// 木の実をあげる（鳥が食べた瞬間に 1 回）
    case berry
    /// なでる（指を離すまでで 1 回）
    case pet
    /// つつく（反応だけで、なかよしは増えない）
    case poke

    /// この操作で増える「なかよし」。
    public var nakayoshiPoints: Int {
        switch self {
        case .berry: 3
        case .pet: 1
        case .poke: 0
        }
    }
}
