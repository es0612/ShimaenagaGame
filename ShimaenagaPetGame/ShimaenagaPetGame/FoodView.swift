//
//  FoodView.swift
//  ShimaenagaPetGame
//
//  12 の食べ物の絵（画像ファイルを持たないので SwiftUI の図形で描く）と、ホームの下の食べ物の棚。
//  食べ物としぐさは 1 対 1（設計書 §3.2）。どれも 4〜5 歳が形と色で見分けられるもので、
//  いつもの赤い木の実と色・形がかぶらないようにした。
//

import SwiftUI
import UIKit
import ShimaenagaGameCore

/// 棚に並ぶもの。いつもの木の実は 12 組に数えない。
enum ShelfItem: Hashable {
    case berry
    case food(Shigusa)
}

// MARK: - 食べ物の絵

/// しぐさに結びついた食べ物の絵。図鑑（Task 5）でも使う。
///
/// | しぐさ | 食べ物 | つながり |
/// | --- | --- | --- |
/// | 羽づくろい | ぶどう | 1 つぶずつ、ついばむ |
/// | おひるね | おにぎり | おなかいっぱいで、ねむくなる |
/// | 雪あそび | ソフトクリーム | つめたくて、雪みたい |
/// | 木の実を隠す | どんぐり | 雪にうめてしまっておく |
/// | ふくらむ | 食パン | ふっくらふくらむ |
/// | くるっと回る | ぺろぺろキャンディ | うずまき |
/// | 歌う | ショートケーキ | おたんじょうびの歌 |
/// | 仲間を呼ぶ声 | 三色だんご | 3 つ並び（自分と仲間 2 羽） |
/// | のびをする | バナナ | ながーい |
/// | 水あび | スイカ | みずみずしい |
/// | おどる | プリン | ぷるぷる |
/// | しゃっくり | ソーダ | しゅわしゅわ |
struct FoodView: View {
    let food: Shigusa
    let size: CGFloat

    init(food: Shigusa, size: CGFloat) {
        self.food = food
        self.size = size
    }

    var body: some View {
        drawing(s: size)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func drawing(s: CGFloat) -> some View {
        switch food {
        case .preen: grapes(s)
        case .nap: onigiri(s)
        case .snowPlay: softCream(s)
        case .hideBerry: acorn(s)
        case .puffUp: bread(s)
        case .spin: lollipop(s)
        case .sing: cake(s)
        case .callFriend: dango(s)
        case .stretch: banana(s)
        case .bathe: watermelon(s)
        case .dance: pudding(s)
        case .hiccup: soda(s)
        }
    }

    private static let leafGreen = Color(red: 0.36, green: 0.62, blue: 0.30)
    private static let stemBrown = Color(red: 0.48, green: 0.33, blue: 0.20)

    /// ぶどう: むらさきのつぶを逆三角に積む
    private func grapes(_ s: CGFloat) -> some View {
        let purple = Color(red: 0.50, green: 0.30, blue: 0.68)
        let spots: [(CGFloat, CGFloat)] = [(-0.24, -0.14), (0, -0.14), (0.24, -0.14),
                                           (-0.12, 0.08), (0.12, 0.08), (0, 0.30)]
        return ZStack {
            Capsule().fill(Self.stemBrown)
                .frame(width: s * 0.06, height: s * 0.18)
                .offset(y: -s * 0.36)
            Ellipse().fill(Self.leafGreen)
                .frame(width: s * 0.26, height: s * 0.13)
                .rotationEffect(.degrees(-25))
                .offset(x: s * 0.14, y: -s * 0.36)
            ForEach(spots.indices, id: \.self) { i in
                ZStack {
                    Circle().fill(purple)
                    Circle().fill(.white.opacity(0.45)).frame(width: s * 0.07).offset(x: -s * 0.04, y: -s * 0.04)
                }
                .frame(width: s * 0.27)
                .offset(x: s * spots[i].0, y: s * spots[i].1)
            }
        }
    }

    /// おにぎり: 白い三角に、黒いのり
    private func onigiri(_ s: CGFloat) -> some View {
        ZStack {
            RoundedTriangle(cornerRadius: s * 0.12)
                .fill(Color(red: 0.99, green: 0.99, blue: 0.97))
                .overlay(RoundedTriangle(cornerRadius: s * 0.12)
                    .stroke(Color(red: 0.72, green: 0.72, blue: 0.70), lineWidth: s * 0.035))
                .frame(width: s * 0.86, height: s * 0.78)
            RoundedRectangle(cornerRadius: s * 0.03)
                .fill(Color(red: 0.12, green: 0.17, blue: 0.14))
                .frame(width: s * 0.34, height: s * 0.30)
                .offset(y: s * 0.24)
        }
    }

    /// ソフトクリーム: コーンの上に、うずまきのクリーム
    private func softCream(_ s: CGFloat) -> some View {
        let cream = Color(red: 1.0, green: 0.97, blue: 0.88)
        let creamEdge = Color(red: 0.86, green: 0.80, blue: 0.68)
        return ZStack {
            Trapezoid(topWidth: 1, bottomWidth: 0.12)
                .fill(Color(red: 0.88, green: 0.64, blue: 0.36))
                .overlay(Trapezoid(topWidth: 1, bottomWidth: 0.12)
                    .stroke(Color(red: 0.70, green: 0.46, blue: 0.22), lineWidth: s * 0.03))
                .frame(width: s * 0.44, height: s * 0.46)
                .offset(y: s * 0.25)
            ForEach(0..<3, id: \.self) { i in
                let width = s * (0.58 - CGFloat(i) * 0.15)
                Ellipse().fill(cream)
                    .overlay(Ellipse().stroke(creamEdge, lineWidth: s * 0.025))
                    .frame(width: width, height: s * 0.2)
                    .offset(y: s * (-0.02 - CGFloat(i) * 0.14))
            }
            Circle().fill(cream)
                .overlay(Circle().stroke(creamEdge, lineWidth: s * 0.025))
                .frame(width: s * 0.12)
                .offset(y: -s * 0.40)
        }
    }

    /// どんぐり: 茶色の実に、こい茶色のぼうし
    private func acorn(_ s: CGFloat) -> some View {
        ZStack {
            Ellipse().fill(Color(red: 0.74, green: 0.47, blue: 0.24))
                .frame(width: s * 0.52, height: s * 0.64)
                .offset(y: s * 0.12)
            Ellipse().fill(.white.opacity(0.35))
                .frame(width: s * 0.1, height: s * 0.2)
                .offset(x: -s * 0.12, y: s * 0.16)
            Ellipse().fill(Color(red: 0.44, green: 0.30, blue: 0.18))
                .frame(width: s * 0.64, height: s * 0.34)
                .offset(y: -s * 0.18)
            Capsule().fill(Color(red: 0.44, green: 0.30, blue: 0.18))
                .frame(width: s * 0.07, height: s * 0.16)
                .offset(y: -s * 0.40)
        }
    }

    /// 食パン: 山のある四角。こんがりのふちと、白いなか
    private func bread(_ s: CGFloat) -> some View {
        let crust = Color(red: 0.82, green: 0.56, blue: 0.28)
        let inside = Color(red: 1.0, green: 0.94, blue: 0.76)
        return ZStack {
            Ellipse().fill(crust).frame(width: s * 0.86, height: s * 0.46).offset(y: -s * 0.16)
            RoundedRectangle(cornerRadius: s * 0.06).fill(crust)
                .frame(width: s * 0.70, height: s * 0.56).offset(y: s * 0.14)
            Ellipse().fill(inside).frame(width: s * 0.72, height: s * 0.34).offset(y: -s * 0.15)
            RoundedRectangle(cornerRadius: s * 0.04).fill(inside)
                .frame(width: s * 0.56, height: s * 0.48).offset(y: s * 0.12)
        }
    }

    /// ぺろぺろキャンディ: ピンクの丸に白いうずまき、下に棒
    private func lollipop(_ s: CGFloat) -> some View {
        ZStack {
            Capsule().fill(Color(red: 0.93, green: 0.90, blue: 0.84))
                .overlay(Capsule().stroke(Color(red: 0.75, green: 0.72, blue: 0.66), lineWidth: s * 0.02))
                .frame(width: s * 0.08, height: s * 0.42)
                .offset(y: s * 0.27)
            Circle().fill(Color(red: 1.0, green: 0.50, blue: 0.70))
                .frame(width: s * 0.66)
                .offset(y: -s * 0.12)
            Spiral(turns: 2.5)
                .stroke(.white, style: StrokeStyle(lineWidth: s * 0.06, lineCap: .round))
                .frame(width: s * 0.54, height: s * 0.54)
                .offset(y: -s * 0.12)
        }
    }

    /// ショートケーキ: スポンジとクリームの段に、いちご
    private func cake(_ s: CGFloat) -> some View {
        let sponge = Color(red: 1.0, green: 0.86, blue: 0.50)
        let cream = Color(red: 1.0, green: 0.99, blue: 0.96)
        return ZStack {
            VStack(spacing: 0) {
                cream.frame(height: s * 0.12)
                sponge.frame(height: s * 0.14)
                ZStack {
                    cream
                    HStack(spacing: s * 0.08) {
                        ForEach(0..<3, id: \.self) { _ in
                            Circle().fill(Color(red: 0.90, green: 0.20, blue: 0.30)).frame(width: s * 0.06)
                        }
                    }
                }
                .frame(height: s * 0.08)
                sponge.frame(height: s * 0.14)
            }
            .frame(width: s * 0.76)
            .clipShape(RoundedRectangle(cornerRadius: s * 0.06))
            .overlay(RoundedRectangle(cornerRadius: s * 0.06)
                .stroke(Color(red: 0.85, green: 0.72, blue: 0.48), lineWidth: s * 0.025))
            .offset(y: s * 0.18)
            // いちご
            ZStack {
                Ellipse().fill(Color(red: 0.90, green: 0.18, blue: 0.28))
                    .frame(width: s * 0.26, height: s * 0.28)
                Ellipse().fill(Self.leafGreen)
                    .frame(width: s * 0.22, height: s * 0.08)
                    .offset(y: -s * 0.13)
            }
            .offset(y: -s * 0.25)
        }
    }

    /// 三色だんご: ピンク・白・みどりの 3 つを、ななめの串に
    private func dango(_ s: CGFloat) -> some View {
        let colors: [Color] = [Color(red: 1.0, green: 0.70, blue: 0.78),
                               Color(red: 0.99, green: 0.98, blue: 0.94),
                               Color(red: 0.58, green: 0.78, blue: 0.42)]
        return ZStack {
            Capsule().fill(Color(red: 0.80, green: 0.66, blue: 0.44))
                .frame(width: s * 0.06, height: s * 0.96)
            ForEach(0..<3, id: \.self) { i in
                Circle().fill(colors[i])
                    .overlay(Circle().stroke(Color(red: 0.70, green: 0.66, blue: 0.60), lineWidth: s * 0.02))
                    .frame(width: s * 0.29)
                    .offset(y: s * (-0.30 + CGFloat(i) * 0.27))
            }
        }
        .rotationEffect(.degrees(30))
    }

    /// バナナ: 黄色の三日月。はしっこが茶色
    private func banana(_ s: CGFloat) -> some View {
        ZStack {
            Crescent()
                .fill(Color(red: 1.0, green: 0.85, blue: 0.24))
                .overlay(Crescent().stroke(Color(red: 0.84, green: 0.64, blue: 0.14), lineWidth: s * 0.03))
            Capsule().fill(Color(red: 0.42, green: 0.32, blue: 0.18))
                .frame(width: s * 0.07, height: s * 0.12)
                .rotationEffect(.degrees(-50))
                .offset(x: -s * 0.40, y: -s * 0.18)
        }
        .frame(width: s * 0.92, height: s * 0.6)
        .rotationEffect(.degrees(-15))
    }

    /// スイカ: 半月の形。みどりの皮・赤い実・黒いたね
    private func watermelon(_ s: CGFloat) -> some View {
        let seeds: [(CGFloat, CGFloat)] = [(-0.18, 0.06), (0, 0.10), (0.18, 0.06), (-0.08, 0.22), (0.10, 0.22)]
        return ZStack {
            HalfDisk().fill(Color(red: 0.22, green: 0.58, blue: 0.28))
                .frame(width: s * 0.94, height: s * 0.47)
            HalfDisk().fill(Color(red: 0.92, green: 0.98, blue: 0.86))
                .frame(width: s * 0.82, height: s * 0.41)
                .offset(y: -s * 0.03)
            HalfDisk().fill(Color(red: 0.96, green: 0.30, blue: 0.36))
                .frame(width: s * 0.76, height: s * 0.38)
                .offset(y: -s * 0.045)
            ForEach(seeds.indices, id: \.self) { i in
                Ellipse().fill(Color(red: 0.15, green: 0.12, blue: 0.10))
                    .frame(width: s * 0.045, height: s * 0.07)
                    .offset(x: s * seeds[i].0, y: s * seeds[i].1 - s * 0.10)
            }
        }
        .offset(y: s * 0.06)
    }

    /// プリン: 黄色の台形に、茶色のカラメル。下にお皿
    private func pudding(_ s: CGFloat) -> some View {
        ZStack {
            Ellipse().fill(Color(red: 0.80, green: 0.90, blue: 0.98))
                .frame(width: s * 0.94, height: s * 0.2)
                .offset(y: s * 0.36)
            Trapezoid(topWidth: 0.62, bottomWidth: 1)
                .fill(Color(red: 1.0, green: 0.84, blue: 0.40))
                .frame(width: s * 0.70, height: s * 0.56)
                .offset(y: s * 0.06)
            Trapezoid(topWidth: 0.62 / 0.74, bottomWidth: 1)
                .fill(Color(red: 0.56, green: 0.30, blue: 0.12))
                .frame(width: s * 0.70 * 0.74, height: s * 0.16)
                .offset(y: -s * 0.14)
        }
    }

    /// ソーダ: 水色のコップに、あわとストロー
    private func soda(_ s: CGFloat) -> some View {
        let bubbles: [(CGFloat, CGFloat, CGFloat)] = [(-0.12, 0.20, 0.07), (0.08, 0.08, 0.09), (-0.04, -0.06, 0.06), (0.14, 0.26, 0.05)]
        return ZStack {
            Capsule().fill(Color(red: 0.95, green: 0.35, blue: 0.40))
                .frame(width: s * 0.07, height: s * 0.6)
                .rotationEffect(.degrees(18))
                .offset(x: s * 0.12, y: -s * 0.22)
            Trapezoid(topWidth: 1, bottomWidth: 0.74)
                .fill(Color(red: 0.62, green: 0.86, blue: 0.98))
                .overlay(Trapezoid(topWidth: 1, bottomWidth: 0.74)
                    .stroke(Color(red: 0.36, green: 0.60, blue: 0.84), lineWidth: s * 0.035))
                .frame(width: s * 0.60, height: s * 0.66)
                .offset(y: s * 0.12)
            ForEach(bubbles.indices, id: \.self) { i in
                Circle().fill(.white.opacity(0.9))
                    .frame(width: s * bubbles[i].2)
                    .offset(x: s * bubbles[i].0, y: s * bubbles[i].1)
            }
        }
    }
}

// MARK: - 図形

/// 角の丸い三角（上向き）
private struct RoundedTriangle: Shape {
    var cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let top = CGPoint(x: rect.midX, y: rect.minY)
        let right = CGPoint(x: rect.maxX, y: rect.maxY)
        let left = CGPoint(x: rect.minX, y: rect.maxY)
        var path = Path()
        path.move(to: CGPoint(x: (left.x + right.x) / 2, y: rect.maxY))
        path.addArc(tangent1End: right, tangent2End: top, radius: cornerRadius)
        path.addArc(tangent1End: top, tangent2End: left, radius: cornerRadius)
        path.addArc(tangent1End: left, tangent2End: right, radius: cornerRadius)
        path.closeSubpath()
        return path
    }
}

/// 台形。上と下の幅を、枠の幅に対する割合で指定する（下を小さくすると逆三角に近づく）。
private struct Trapezoid: Shape {
    var topWidth: CGFloat
    var bottomWidth: CGFloat

    func path(in rect: CGRect) -> Path {
        let topInset = rect.width * (1 - topWidth) / 2
        let bottomInset = rect.width * (1 - bottomWidth) / 2
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + topInset, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - topInset, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - bottomInset, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + bottomInset, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// 中心から外へ広がるうずまき
private struct Spiral: Shape {
    var turns: Double

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let maxRadius = min(rect.width, rect.height) / 2
        let steps = 120
        var path = Path()
        for i in 0...steps {
            let t = Double(i) / Double(steps)
            let angle = t * turns * 2 * .pi
            let radius = maxRadius * t
            let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }
}

/// 三日月（両はしが上を向く）
private struct Crescent: Shape {
    func path(in rect: CGRect) -> Path {
        let left = CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.15)
        let right = CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.15)
        var path = Path()
        path.move(to: left)
        path.addQuadCurve(to: right, control: CGPoint(x: rect.midX, y: rect.maxY + rect.height * 0.55))
        path.addQuadCurve(to: left, control: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.75))
        path.closeSubpath()
        return path
    }
}

/// 下半分の円（平らな辺が上）。枠の高さは幅の半分にする。
private struct HalfDisk: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addArc(center: CGPoint(x: rect.midX, y: rect.minY), radius: rect.width / 2,
                    startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
        path.closeSubpath()
        return path
    }
}

// MARK: - 棚

/// 棚の並べ方（テストできるように画面から切り出したもの）。
enum ShelfLayout {
    /// 1 段に並べる数の上限。13 個（木の実＋12）を 2 段に収める。
    static let perRow = 7
    /// タップできる大きさの下限（Apple の目安 44pt）。
    static let minTile: CGFloat = 44
    static let maxTile: CGFloat = 60
    static let spacing: CGFloat = 6
    static let horizontalPadding: CGFloat = 10

    /// `count` 個を、左上から 1 段 7 個ずつ詰めて段に分ける。増えても前の物の位置は動かない。
    static func rows(count: Int) -> [Range<Int>] {
        stride(from: 0, to: count, by: perRow).map { $0..<min($0 + perRow, count) }
    }

    /// 画面の幅から 1 つの大きさを決める。7 個が横に入り、44pt を下回らない。
    static func tileSize(forWidth width: CGFloat) -> CGFloat {
        let available = width - horizontalPadding * 2 - spacing * CGFloat(perRow - 1)
        return min(maxTile, max(minTile, (available / CGFloat(perRow)).rounded(.down)))
    }
}

/// ホームの下に置く食べ物の棚。左から、いつもの木の実・棚に出た食べ物・（そろうまでは）「？」。
/// 棚の上のタップは選ぶだけで、食べ物は落とさない（棚ぜんたいでタップを受け止める）。
struct FoodShelf: View {
    /// 棚に出ている食べ物（出た順）
    let foods: [Shigusa]
    /// まだあげていない食べ物（光らせる）
    let untasted: Set<Shigusa>
    /// 「棚に出る」演出中の食べ物
    let revealing: Shigusa?
    let width: CGFloat
    @Binding var selection: ShelfItem

    private let haptic = UIImpactFeedbackGenerator(style: .light)
    private let brown = Color(red: 0.42, green: 0.30, blue: 0.24)

    private var showsMystery: Bool { foods.count < Shigusa.allCases.count }

    private var slots: [ShelfSlot] {
        [.item(.berry)] + foods.map { .item(.food($0)) } + (showsMystery ? [.mystery] : [])
    }

    var body: some View {
        let tile = ShelfLayout.tileSize(forWidth: width)
        let slots = slots
        VStack(alignment: .leading, spacing: ShelfLayout.spacing + 2) {
            ForEach(ShelfLayout.rows(count: slots.count), id: \.lowerBound) { row in
                HStack(spacing: ShelfLayout.spacing) {
                    ForEach(row, id: \.self) { index in
                        slotView(slots[index], tile: tile)
                    }
                }
            }
        }
        .frame(width: tile * CGFloat(ShelfLayout.perRow) + ShelfLayout.spacing * CGFloat(ShelfLayout.perRow - 1),
               alignment: .leading)
        .padding(.horizontal, ShelfLayout.horizontalPadding)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        // すき間や空いたところのタップも棚で受け止め、雪のタップ（食べ物を落とす）に抜けないようにする
        .contentShape(Rectangle())
        .onTapGesture {}
        // 棚の板は画面の下の端まで伸ばし、ホームインジケーターの帯のタップも受け止める
        // （XCUITest で、棚の下の帯のタップで食べ物が落ちるのを見つけた）
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 20, topTrailingRadius: 20)
                .fill(Color(red: 0.95, green: 0.90, blue: 0.82).opacity(0.92))
                .shadow(color: .black.opacity(0.08), radius: 4, y: -1)
                .contentShape(Rectangle())
                .onTapGesture {}
                .ignoresSafeArea(edges: .bottom)
        )
    }

    @ViewBuilder
    private func slotView(_ slot: ShelfSlot, tile: CGFloat) -> some View {
        switch slot {
        case .mystery:
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(brown.opacity(0.35), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                .overlay(
                    Image(systemName: "questionmark")
                        .font(.system(size: tile * 0.4, weight: .heavy, design: .rounded))
                        .foregroundStyle(brown.opacity(0.35))
                )
                .frame(width: tile, height: tile)
                .accessibilityHidden(true)
        case let .item(item):
            ShelfTile(item: item,
                      tile: tile,
                      isSelected: selection == item,
                      isUntasted: { if case let .food(s) = item { untasted.contains(s) } else { false } }(),
                      isRevealing: { if case let .food(s) = item { revealing == s } else { false } }())
                .onTapGesture {
                    guard selection != item else { return }
                    haptic.impactOccurred()
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.55)) { selection = item }
                }
        }
    }
}

private enum ShelfSlot: Hashable {
    case item(ShelfItem)
    case mystery
}

/// 棚の 1 マス。選んでいるものは青い太い縁と少し大きく、まだあげていないものは金色に光る（別の印にして、両方が同時でも分かる）。
private struct ShelfTile: View {
    let item: ShelfItem
    let tile: CGFloat
    let isSelected: Bool
    let isUntasted: Bool
    let isRevealing: Bool

    private let gold = Color(red: 1.0, green: 0.74, blue: 0.20)
    private let blue = Color(red: 0.30, green: 0.58, blue: 0.92)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(.white.opacity(isSelected ? 1 : 0.75))
            if isUntasted {
                // 金色の光。いちばん暗いときも見えるように、太さ・強さの下限を残す。
                // 選んでいるとき（棚に出た直後は両方）は青い縁の内側に回し、両方が見えるようにする
                RoundedRectangle(cornerRadius: isSelected ? 8 : 12)
                    .strokeBorder(gold, lineWidth: 3)
                    .padding(isSelected ? 4 : 0)
                    .phaseAnimator([false, true]) { content, bright in
                        content
                            .shadow(color: gold.opacity(bright ? 1 : 0.55), radius: bright ? 9 : 4)
                    } animation: { _ in .easeInOut(duration: 0.8) }
            }
            itemDrawing
            if isSelected {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(blue, lineWidth: 4)
            }
            if isUntasted {
                Image(systemName: "sparkle")
                    .font(.system(size: tile * 0.3, weight: .bold))
                    .foregroundStyle(gold)
                    .shadow(color: .white, radius: 1)
                    .offset(x: tile * 0.36, y: -tile * 0.36)
            }
        }
        .frame(width: tile, height: tile)
        .scaleEffect(isSelected ? 1.06 : 1)
        .modifier(RevealBounce(isActive: isRevealing, glow: gold))
        .contentShape(Rectangle())
        .accessibilityElement()
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder
    private var itemDrawing: some View {
        switch item {
        case .berry:
            BerryView().frame(width: tile * 0.5).offset(y: tile * 0.05)
        case let .food(shigusa):
            FoodView(food: shigusa, size: tile * 0.78)
        }
    }
}

/// 「棚に出た」演出: 小さいところから跳ねて出てきて、もう一度跳ね、金色に光る（1 秒前後）。
/// 演出の始まりと同時に棚へ加わるマスもあるので、出てきた時（task の初回）にも動かす。
private struct RevealBounce: ViewModifier {
    let isActive: Bool
    let glow: Color
    @State private var scale: CGFloat

    init(isActive: Bool, glow: Color) {
        self.isActive = isActive
        self.glow = glow
        _scale = State(initialValue: isActive ? 0.2 : 1)
    }

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .shadow(color: glow.opacity(isActive ? 0.95 : 0), radius: 12)
            .task(id: isActive) {
                guard isActive else { return }
                if scale != 0.2 {
                    scale = 0.2
                    try? await Task.sleep(for: .milliseconds(20))
                }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { scale = 1.3 }
                try? await Task.sleep(for: .milliseconds(300))
                withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { scale = 1.0 }
                try? await Task.sleep(for: .milliseconds(250))
                withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) { scale = 1.2 }
                try? await Task.sleep(for: .milliseconds(220))
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { scale = 1.0 }
            }
    }
}

#Preview {
    @Previewable @State var selection: ShelfItem = .berry
    VStack(spacing: 24) {
        HStack {
            ForEach(Shigusa.allCases, id: \.self) { food in
                FoodView(food: food, size: 28)
            }
        }
        FoodShelf(foods: Shigusa.allCases, untasted: [.hiccup], revealing: nil, width: 375, selection: $selection)
        FoodShelf(foods: [.preen, .nap], untasted: [.nap], revealing: nil, width: 375, selection: $selection)
    }
    .padding(.vertical)
    .background(Color(red: 0.93, green: 0.97, blue: 1.0))
}
