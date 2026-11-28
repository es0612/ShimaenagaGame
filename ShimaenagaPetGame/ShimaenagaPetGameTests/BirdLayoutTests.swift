//
//  BirdLayoutTests.swift
//  ShimaenagaPetGameTests
//

import CoreGraphics
import Foundation
import Testing
@testable import ShimaenagaPetGame

@Suite("鳥の位置と画面の向き")
struct BirdLayoutTests {

    @Test("鳥は画面の外へ出ない（中心からのずれは ±(幅/2 − 鳥/2) まで）")
    func birdStaysOnScreen() {
        // 402pt 幅・鳥 201pt。レビューの再現では鳥の中心が画面座標で約 −44（中心からのずれ約 −245）まで出ていた
        #expect(BirdLayout.clampedBirdX(-245, width: 402, birdSize: 201) == -100.5)
        #expect(BirdLayout.clampedBirdX(500, width: 402, birdSize: 201) == 100.5)
        #expect(BirdLayout.clampedBirdX(30, width: 402, birdSize: 201) == 30)
    }

    @Test("iPhone は縦向きだけ")
    func iPhoneIsPortraitOnly() {
        let orientations = Bundle.main.object(forInfoDictionaryKey: "UISupportedInterfaceOrientations") as? [String]
        #expect(orientations == ["UIInterfaceOrientationPortrait"])
    }
}
