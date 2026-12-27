//
//  ScreenshotSeedTests.swift
//  ShimaenagaPetGameTests
//

import Foundation
import ShimaenagaGameCore
import Testing
@testable import ShimaenagaPetGame

@Suite("スクリーンショット用の図鑑の進み具合")
struct ScreenshotSeedTests {

    @Test("8 個あげ済みなら、棚には次の 1 つが出ていて、まだあげていない")
    func eightTasted() {
        let state = ScreenshotSeed.state(tasted: 8)
        #expect(state.tasted == Array(Shigusa.allCases.prefix(8)))
        #expect(state.unlocked.count == 9)
        #expect(state.untasted == [Shigusa.allCases[8]])
        #expect(!state.isComplete)
    }

    @Test("12 個以上はそろった状態、負の数は最初の状態と同じ数")
    func clamps() {
        #expect(ScreenshotSeed.state(tasted: 20).isComplete)
        #expect(ScreenshotSeed.state(tasted: -1).tasted.isEmpty)
        #expect(ScreenshotSeed.state(tasted: -1).unlocked.count == 1)
    }

    @Test("起動引数の数を読む")
    func readsArgument() {
        #expect(ScreenshotSeed.tastedCount(arguments: ["app", "-screenshotTasted", "5"]) == 5)
        #expect(ScreenshotSeed.tastedCount(arguments: ["app"]) == nil)
        #expect(ScreenshotSeed.tastedCount(arguments: ["app", "-screenshotTasted"]) == nil)
    }
}
