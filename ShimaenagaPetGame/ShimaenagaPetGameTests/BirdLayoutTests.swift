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

    @Test("iPhone の縦（402×874）は今までどおり 201pt、iPhone の上限は 220pt")
    func birdSizeOnIPhone() {
        #expect(BirdLayout.birdSize(canvas: CGSize(width: 402, height: 874), isRegularWidth: false) == 201)
        #expect(BirdLayout.birdSize(canvas: CGSize(width: 440, height: 956), isRegularWidth: false) == 220)
    }

    @Test("iPad（幅が regular）は 320pt まで。横向きでも高さの 35% を超えない")
    func birdSizeOnIPad() {
        // iPad Pro 13 インチの縦（1032×1376）と横（1376×1032）
        #expect(BirdLayout.birdSize(canvas: CGSize(width: 1032, height: 1376), isRegularWidth: true) == 320)
        #expect(BirdLayout.birdSize(canvas: CGSize(width: 1376, height: 1032), isRegularWidth: true) == 320)
        // 背の低い横向き（例 1180×820）では高さで決まる
        #expect(BirdLayout.birdSize(canvas: CGSize(width: 1180, height: 820), isRegularWidth: true) == 287)
    }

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
