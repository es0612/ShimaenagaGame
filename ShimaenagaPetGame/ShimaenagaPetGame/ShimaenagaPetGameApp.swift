//
//  ShimaenagaPetGameApp.swift
//  ShimaenagaPetGame
//  
//  Created on 2025/08/21
//


import SwiftUI
import SwiftData

@main
struct ShimaenagaPetGameApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            SpikeToyView() // SPIKE: 捨てる前提の試作。元は ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
