//
//  BirdLayout.swift
//  ShimaenagaPetGame
//

import CoreGraphics

/// 鳥の位置の計算（テストできるように画面から切り出したもの）。
enum BirdLayout {
    /// 鳥の大きさ。幅の半分まで、上限は iPhone（幅が compact）で 220pt、iPad（幅が regular）で 320pt。
    /// iPad の横向きで地面より上に収まるよう、高さの 35% も超えない（iPhone の縦では 220pt のまま）。
    static func birdSize(canvas: CGSize, isRegularWidth: Bool) -> CGFloat {
        let cap: CGFloat = isRegularWidth ? 320 : 220
        return max(0, min(canvas.width * 0.5, canvas.height * 0.35, cap))
    }

    /// 画面中心からの鳥のずれ `x` を、鳥が画面の外へ出ない範囲に収める。
    static func clampedBirdX(_ x: CGFloat, width: CGFloat, birdSize: CGFloat) -> CGFloat {
        let limit = max(0, width / 2 - birdSize / 2)
        return min(limit, max(-limit, x))
    }
}
