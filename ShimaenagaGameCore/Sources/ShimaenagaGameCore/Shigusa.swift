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
    // v2 で足した 4 つ。途中に入れない・並べ替えない（保存された順と食べ物の出る順が変わるため）。
    /// のびをする
    case stretch
    /// 水あび
    case bathe
    /// おどる
    case dance
    /// しゃっくり
    case hiccup
}

/// 子どもがシマエナガにする操作。
public enum Interaction: Sendable {
    /// 木の実をあげる（鳥が食べた瞬間に 1 回）
    case berry
    /// なでる（指を離すまでで 1 回）
    case pet
    /// つつく（反応だけで、なかよしは増えない）
    case poke
    /// 食べ物をあげる（鳥が食べた瞬間に 1 回）。食べ物としぐさは 1 対 1。
    case food(Shigusa)

    /// この操作で増える「なかよし」。
    public var nakayoshiPoints: Int {
        switch self {
        case .berry: 3
        case .food: 3
        case .pet: 1
        case .poke: 0
        }
    }
}
