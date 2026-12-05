//
//  ForegroundSession.swift
//  ShimaenagaGameCore
//

import Foundation

/// 前面になってから背面に回るまでの 1 回（端末のログの「何秒遊んだか」用）。
/// 時刻は壁の時計（`Date()`）ではなく、端末が起きてからの秒数で測る。時計を戻されても秒数が戻らないため。
public struct ForegroundSession {
    private let now: () -> TimeInterval
    /// 前面になった時刻。前面でないときは nil。
    private var since: TimeInterval?

    /// `now` は既定で `ProcessInfo.processInfo.systemUptime`（端末が起きてからの秒数）。テストでは差し替える。
    public init(now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.now = now
    }

    /// 前面になった。新しい 1 回を始めたら true（呼び出し側は集計を新しくし、ログに残す）。
    /// 背面を通らずにもう一度前面になった（inactive をはさんだだけ）ときは false で、始め直さない。
    public mutating func becameActive() -> Bool {
        guard since == nil else { return false }
        since = now()
        return true
    }

    /// 背面に回った。前面にいた秒数（切り捨て、0 未満にはしない）を返して 1 回を終える。
    /// 前面になっていなかったときは nil。
    public mutating func enteredBackground() -> Int? {
        guard let start = since else { return nil }
        since = nil
        return max(0, Int(now() - start))
    }
}
