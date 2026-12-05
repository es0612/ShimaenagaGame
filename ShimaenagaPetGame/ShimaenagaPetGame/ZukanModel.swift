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
    /// 図鑑からの再生: 鳥がその食べ物を食べて、しぐさを v1 の長さでする。
    /// なかよし・「初めてあげた」・ログの「あげた回数」には数えない（設計書 §3.2）。
    case replay(Shigusa)
    /// 新しい食べ物が棚に出た。
    case newFood(Shigusa)
    /// あくび→うとうと（その日の上限のあと）
    case seeYouTomorrow
    /// 12 個目を初めてあげたときのお祝い
    case allTasted
}

/// 画面と Core のルールをつなぐ。操作のたびに保存し、演出を順番待ちにする。
@MainActor
@Observable
final class ZukanModel {
    private(set) var state: ZukanState
    /// 初めてあげて図鑑に載り、まだ図鑑を開いていないしぐさ（保存しない）。
    private(set) var newlyUnlocked: Set<Shigusa> = []
    /// `record` が返したイベントを 1 つずつ受ける（ログ用。保存しない）。
    var onEvent: ((ZukanEvent) -> Void)?
    /// 前面にいる間の操作の回数（ログ用。保存しない）。図鑑の再生は数えない。
    private(set) var tally = PlayTally()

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
        tally.count(interaction)
        // 2 回目からの食べ物は、同じしぐさをもう一度見せる（record の前の状態で決める）。
        if case let .food(shigusa) = interaction, state.tasted.contains(shigusa) {
            queue.append(.shigusa(shigusa, isNew: false))
        }
        for event in state.record(interaction, at: now(), calendar: calendar) {
            switch event {
            case let .firstTaste(shigusa, isLast):
                newlyUnlocked.insert(shigusa)
                queue.append(.shigusa(shigusa, isNew: true))
                if isLast { queue.append(.allTasted) }
            case let .newFood(shigusa):
                queue.append(.newFood(shigusa))
            case .seeYouTomorrow:
                queue.append(.seeYouTomorrow)
            }
            tally.note(event)
            onEvent?(event)
        }
        do {
            try store.save(state)
        } catch {
            // 保存に失敗しても遊びは止めない。
            PlayLog.saveFailed(error)
        }
    }

    /// 図鑑から、あげたことのあるしぐさをもう一度見たいと頼まれた。
    /// 再生を積むだけで、`state` は変えない（なかよし・「あげた」・保存はそのまま）。
    /// 再生はまだ取り出していないものが 1 つあれば積まない（速い 2 回タップで、鳥が何回も続けて食べないように）。
    /// 積んだら true。
    @discardableResult
    func requestReplay(_ shigusa: Shigusa) -> Bool {
        guard state.tasted.contains(shigusa) else { return false }
        let hasQueuedReplay = queue.contains { performance in
            if case .replay = performance { true } else { false }
        }
        guard !hasQueuedReplay else { return false }
        queue.append(.replay(shigusa))
        tally.countReplay(shigusa)
        return true
    }

    /// 棚に出たが、「棚に出た」の演出をまだ待っている食べ物。
    /// ホームの棚はこれを隠しておき、演出の番が来たときに見せる（先に黙って並ばないように）。
    var pendingNewFoods: [Shigusa] {
        queue.compactMap { performance -> Shigusa? in
            guard case let .newFood(shigusa) = performance else { return nil }
            return shigusa
        }
    }

    /// 次に演じるものを取り出す。なければ nil。
    func nextPerformance() -> Performance? {
        queue.isEmpty ? nil : queue.removeFirst()
    }

    /// 前面になったので、集計を新しくする。
    func startForeground() {
        tally = PlayTally()
    }

    /// v1 の図鑑の控え（`zukan.v1-backup.json`）があるか（記録の `v1Backup`）。
    var hasV1Backup: Bool { store.hasV1Backup }

    /// 背面に回るときに残す、遊びの記録 1 行。棚の数と食べた数は今の図鑑から取る。
    func makeRecord(start: Date, seconds: Int, build: String) -> PlayRecord {
        PlayRecord(
            tally: tally,
            start: start,
            seconds: seconds,
            build: build,
            shelf: state.unlocked.count,
            tasted: state.tasted.count,
            v1Backup: hasV1Backup
        )
    }

    func noteZukanOpened() {
        tally.countZukanOpen()
    }

    func markZukanSeen() {
        newlyUnlocked.removeAll()
    }
}
