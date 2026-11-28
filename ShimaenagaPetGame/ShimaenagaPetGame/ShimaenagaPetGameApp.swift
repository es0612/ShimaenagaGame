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

    var body: some Scene {
        WindowGroup {
            HomeView(model: model)
        }
    }
}
