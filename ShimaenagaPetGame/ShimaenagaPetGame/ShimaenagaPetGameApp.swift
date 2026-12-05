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
        store: ZukanStore(
            fileURL: (try? ZukanStore.defaultFileURL())
                ?? FileManager.default.temporaryDirectory.appending(path: "zukan.json")
        )
    )

    @Environment(\.scenePhase) private var scenePhase
    /// 前面になった時刻（背面に回ったときの「何秒遊んだか」用）
    @State private var foregroundSince: Date?

    var body: some Scene {
        WindowGroup {
            HomeView(model: model)
                .onAppear { model.onEvent = { PlayLog.event($0) } }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                guard foregroundSince == nil else { return }
                model.startForeground()
                foregroundSince = Date()
                PlayLog.foreground()
            case .background:
                guard let since = foregroundSince else { return }
                PlayLog.background(model.tally, seconds: Int(Date().timeIntervalSince(since)))
                foregroundSince = nil
            default:
                break
            }
        }
    }
}
