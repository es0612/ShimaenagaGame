//
//  ShimaenagaPetGameApp.swift
//  ShimaenagaPetGame
//  
//  Created on 2025/08/21
//


import SwiftUI
import ShimaenagaGameCore

@main
struct ShimaenagaPetGameApp: App {
    @State private var model = ZukanModel(
        store: ScreenshotSeed.tastedCount().map(ScreenshotSeed.makeStore(tasted:))
            ?? ZukanStore(
                fileURL: (try? ZukanStore.defaultFileURL())
                    ?? FileManager.default.temporaryDirectory.appending(path: "zukan.json")
            )
    )

    @Environment(\.scenePhase) private var scenePhase
    /// 前面になってから背面に回るまでの 1 回（背面に回ったときの「何秒遊んだか」用）
    @State private var session = ForegroundSession()
    /// 今の 1 回が前面になった時刻（遊びの記録の `start`）
    @State private var foregroundStart = Date()
    /// 遊びの記録（Application Support の playlog.jsonl）
    /// スクリーンショット用の起動（`-screenshotTasted`）では、一時フォルダに書く
    private let playRecordStore = PlayRecordStore(
        fileURL: ScreenshotSeed.tastedCount() == nil
            ? ((try? PlayRecordStore.defaultFileURL())
                ?? FileManager.default.temporaryDirectory.appending(path: "playlog.jsonl"))
            : FileManager.default.temporaryDirectory.appending(path: "screenshot-playlog.jsonl")
    )

    var body: some Scene {
        WindowGroup {
            HomeView(model: model)
                .onAppear { model.onEvent = { PlayLog.event($0) } }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                guard session.becameActive() else { return }
                foregroundStart = Date()
                model.startForeground()
                PlayLog.foreground()
            case .background:
                guard let seconds = session.enteredBackground() else { return }
                PlayLog.background(model.tally, seconds: seconds)
                let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
                appendPlayRecord(model.makeRecord(start: foregroundStart, seconds: seconds, build: build))
            default:
                break
            }
        }
    }

    /// 背面に回ったあと、アプリが止められる前に記録を書き終える（約 5 秒の猶予のうちに）。
    private func appendPlayRecord(_ record: PlayRecord) {
        var task = UIBackgroundTaskIdentifier.invalid
        task = UIApplication.shared.beginBackgroundTask(withName: "playlog") {
            // 時間切れ: 書き込みは続けられないので、ここで終わらせる。
            if task != .invalid { UIApplication.shared.endBackgroundTask(task) }
        }
        do {
            try playRecordStore.append(record, now: Date())
        } catch {
            PlayLog.saveFailed(error)
        }
        if task != .invalid { UIApplication.shared.endBackgroundTask(task) }
    }
}
