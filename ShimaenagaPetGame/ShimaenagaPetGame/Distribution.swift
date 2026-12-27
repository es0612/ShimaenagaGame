//
//  Distribution.swift
//  ShimaenagaPetGame
//
//  どこから入れた版かで、保護者向けの操作を出すかを決める。
//  遊びの記録の書き出し（図鑑の丸の列を 3 秒長押し）は、家族の観察に使う TestFlight 版と
//  開発中の版だけに出し、App Store の版では出さない（オーナーの決定 2026-12-19）。
//

import Foundation

enum Distribution {
    /// TestFlight で入れた版は、レシートのファイル名が `sandboxReceipt` になる。
    /// App Store の版は `receipt`。レシートが無いとき（nil）は App Store の版と同じに扱う。
    static func isTestFlight(receiptURL: URL?) -> Bool {
        receiptURL?.lastPathComponent == "sandboxReceipt"
    }

    /// 遊びの記録を書き出してよいか。
    static var allowsPlayRecordExport: Bool {
        #if DEBUG
        true
        #else
        // appStoreReceiptURL は iOS 18 で非推奨だが、AppTransaction はサインインを求める画面を
        // 出すことがあるため、子どもが触る場面では使わない
        isTestFlight(receiptURL: Bundle.main.appStoreReceiptURL)
        #endif
    }
}
