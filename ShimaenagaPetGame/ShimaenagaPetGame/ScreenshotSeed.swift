//
//  ScreenshotSeed.swift
//  ShimaenagaPetGame
//
//  ストアのスクリーンショット用の図鑑の進み具合。Debug ビルドで起動引数 `-screenshotTasted <数>` を
//  渡したときだけ使う。いつもの保存ファイル・遊びの記録には触らず、一時フォルダのファイルで遊ぶ。
//

import Foundation
import ShimaenagaGameCore

enum ScreenshotSeed {
    /// `allCases` の順に、最初の `tasted` 個をあげ済みにし、次の 1 つを棚に出したままにする。
    static func state(tasted: Int, today: Date = Date(), calendar: Calendar = .current) -> ZukanState {
        let all = Shigusa.allCases
        let count = min(max(tasted, 0), all.count)
        var state = ZukanState.initial
        state.fed = Array(all.prefix(count))
        state.unlocked = Array(all.prefix(min(count + 1, all.count)))
        state.totalNakayoshi = count * 20
        let start = calendar.date(byAdding: .day, value: -count, to: today) ?? today
        state.firstPlayDay = DayStamp(date: start, calendar: calendar)
        state.currentDay = DayStamp(date: today, calendar: calendar)
        return state
    }

    /// 起動引数から、あげ済みにする数を読む。無いとき・Release では nil。
    static func tastedCount(arguments: [String] = ProcessInfo.processInfo.arguments) -> Int? {
        #if DEBUG
        guard let i = arguments.firstIndex(of: "-screenshotTasted"), i + 1 < arguments.count else { return nil }
        return Int(arguments[i + 1])
        #else
        return nil
        #endif
    }

    /// スクリーンショット用の一時ファイルに状態を書き、その保存先を返す。
    static func makeStore(tasted: Int) -> ZukanStore {
        let url = FileManager.default.temporaryDirectory.appending(path: "screenshot-zukan.json")
        let store = ZukanStore(fileURL: url)
        try? store.save(state(tasted: tasted))
        return store
    }
}
