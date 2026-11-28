//
//  ZukanModel.swift
//  ShimaenagaPetGame
//

import Foundation
import Observation
import ShimaenagaGameCore

/// ホーム画面で鳥が演じるもの。
enum Performance: Equatable {
    /// しぐさを演じる。`isNew` は初めて出たとき（図鑑に載った演出つき）。
    case shigusa(Shigusa, isNew: Bool)
    /// あくび→うとうと（その日の上限のあと）
    case seeYouTomorrow
}

/// 画面と Core のルールをつなぐ。操作のたびに保存し、演出を順番待ちにする。
@MainActor
@Observable
final class ZukanModel {
    private(set) var state: ZukanState
    /// 図鑑をまだ開いていない、新しく載ったしぐさ（保存しない）。
    private(set) var newlyUnlocked: Set<Shigusa> = []

    private var queue: [Performance] = []
    private let store: ZukanStore
    private let now: () -> Date
    private let calendar: Calendar

    init(store: ZukanStore, now: @escaping () -> Date = Date.init, calendar: Calendar = .current) {
        self.store = store
        self.now = now
        self.calendar = calendar
        self.state = store.load()
    }

    func perform(_ interaction: Interaction) {
        switch state.record(interaction, at: now(), calendar: calendar) {
        case .none:
            break
        case let .newShigusa(shigusa, _):
            newlyUnlocked.insert(shigusa)
            queue.append(.shigusa(shigusa, isNew: true))
        case .seeYouTomorrow:
            queue.append(.seeYouTomorrow)
        }
        do {
            try store.save(state)
        } catch {
            // 保存に失敗しても遊びは止めない。
            print("ZukanModel: save failed: \(error)")
        }
    }

    /// 図鑑から、集めたしぐさをもう一度見たいと頼まれた。
    func requestReplay(_ shigusa: Shigusa) {
        guard state.unlocked.contains(shigusa) else { return }
        queue.append(.shigusa(shigusa, isNew: false))
    }

    /// 次に演じるものを取り出す。なければ nil。
    func nextPerformance() -> Performance? {
        queue.isEmpty ? nil : queue.removeFirst()
    }

    func markZukanSeen() {
        newlyUnlocked.removeAll()
    }
}
