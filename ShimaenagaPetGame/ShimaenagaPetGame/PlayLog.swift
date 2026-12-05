//
//  PlayLog.swift
//  ShimaenagaPetGame
//

import OSLog
import ShimaenagaGameCore

/// 遊んだ様子の端末ログ（親が 1 週間の様子を見返すため）。個人を特定する値は出さない。
/// 補間する値はすべて `privacy: .public`（付けないと実機のログで `<private>` に隠れる）。
/// 1 回ずつのタップは出さず、前面→背面のまとまりと図鑑の開閉・図鑑のイベントだけを `notice` で残す。
enum PlayLog {
    private static let logger = Logger(subsystem: "com.asapapalab.ShimaenagaPetGame", category: "play")

    static func foreground() {
        logger.notice("foreground")
    }

    static func background(_ tally: PlayTally, seconds: Int) {
        logger.notice("background \(tally.summary(foregroundSeconds: seconds), privacy: .public)")
    }

    static func event(_ e: ZukanEvent) {
        switch e {
        case let .newFood(shigusa):
            logger.notice("event newFood=\(shigusa.rawValue, privacy: .public)")
        case let .firstTaste(shigusa, isLast):
            logger.notice("event firstTaste=\(shigusa.rawValue, privacy: .public) isLast=\(isLast, privacy: .public)")
        case .seeYouTomorrow:
            logger.notice("event seeYouTomorrow")
        }
    }

    /// action は "open"・"close"・"replay:<rawValue>"
    static func zukan(_ action: String) {
        logger.notice("zukan \(action, privacy: .public)")
    }

    static func saveFailed(_ error: Error) {
        logger.error("save failed: \(String(describing: error), privacy: .public)")
    }
}
