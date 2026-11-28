//
//  BirdLayout.swift
//  ShimaenagaPetGame
//

import CoreGraphics

/// 鳥の位置の計算（テストできるように画面から切り出したもの）。
enum BirdLayout {
    /// 画面中心からの鳥のずれ `x` を、鳥が画面の外へ出ない範囲に収める。
    static func clampedBirdX(_ x: CGFloat, width: CGFloat, birdSize: CGFloat) -> CGFloat {
        let limit = max(0, width / 2 - birdSize / 2)
        return min(limit, max(-limit, x))
    }
}
