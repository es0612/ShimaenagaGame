//
//  ShelfLayoutTests.swift
//  ShimaenagaPetGameTests
//

import CoreGraphics
import Testing
@testable import ShimaenagaPetGame

@Suite("食べ物の棚の並べ方")
struct ShelfLayoutTests {

    @Test("1 段 7 個まで。13 個（木の実＋12）は 7 と 6 の 2 段になる")
    func rowsWrapAtSeven() {
        #expect(ShelfLayout.rows(count: 2) == [0..<2])
        #expect(ShelfLayout.rows(count: 7) == [0..<7])
        #expect(ShelfLayout.rows(count: 8) == [0..<7, 7..<8])
        #expect(ShelfLayout.rows(count: 13) == [0..<7, 7..<13])
    }

    @Test("いちばん狭い iPhone（375pt）でも 1 つ 44pt 以上で、7 個が幅に入る")
    func tilesFitNarrowestIPhone() {
        for width: CGFloat in [375, 393, 402, 440] {
            let tile = ShelfLayout.tileSize(forWidth: width)
            #expect(tile >= 44)
            let rowWidth = tile * 7 + ShelfLayout.spacing * 6 + ShelfLayout.horizontalPadding * 2
            #expect(rowWidth <= width)
        }
    }
}
