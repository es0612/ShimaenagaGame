//
//  ZukanView.swift
//  ShimaenagaPetGame
//
//  しぐさ図鑑。文字は出さず、絵だけで「あげた／棚にあるがまだ／まだ棚に無い」が分かるようにする。
//  マスは食べ物ごと（食べ物 1 つにしぐさ 1 つ）。12 マスと丸が、iPhone の縦画面にスクロールなしで収まる。
//

import SwiftUI
import ShimaenagaGameCore

struct ZukanView: View {
    let model: ZukanModel
    let onClose: () -> Void

    /// 開いたときに「新しく載った」だったもの（開いた瞬間に model 側は消すので、ここで覚えておく）
    @State private var sparkling: Set<Shigusa> = []
    @State private var sparkleOn = false
    @State private var celebrationHearts: [CelebrationHeart] = []
    /// まだのマスをタップした回数（揺らすきっかけ。数そのものに意味はない）
    @State private var shakes: [Shigusa: Int] = [:]
    /// 遊びの記録の書き出し先。丸の列を 3 秒長押しすると入り、共有シートが出る（nil のあいだは出さない）
    @State private var exportURL: URL?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 14), count: 4)
    private let paper = Color(red: 0.99, green: 0.97, blue: 0.93)
    private let brown = Color(red: 0.42, green: 0.30, blue: 0.24)

    var body: some View {
        ZStack {
            paper.ignoresSafeArea()

            VStack(spacing: 28) {
                HStack {
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(brown)
                            .frame(width: 56, height: 56)
                            .background(Circle().fill(.white))
                            .shadow(color: .black.opacity(0.1), radius: 4)
                    }
                    .accessibilityLabel("とじる")
                }

                progressDots

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(Shigusa.allCases, id: \.self) { shigusa in
                        cell(for: shigusa)
                    }
                }

                Spacer()
            }
            .padding(20)

            ForEach(celebrationHearts) { heart in
                FloatingSymbolView(systemName: "heart.fill", color: heart.color, size: 34, rise: 260, duration: 2.2)
                    .position(x: heart.x, y: heart.y)
                    .allowsHitTesting(false)
            }
        }
        .onAppear {
            model.noteZukanOpened()
            PlayLog.zukan("open")
            sparkling = model.newlyUnlocked
            model.markZukanSeen()
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { sparkleOn = true }
            if model.state.isComplete { celebrate() }
        }
        .onDisappear { PlayLog.zukan("close") }
        .sheet(isPresented: Binding(get: { exportURL != nil }, set: { if !$0 { exportURL = nil } })) {
            if let exportURL { ActivityView(items: [exportURL]) }
        }
    }

    /// 保護者向けの隠し操作。記録のファイルがまだ無いとき（起動直後など）は何も出さない。
    /// App Store の版では出さない（`Distribution.allowsPlayRecordExport`）
    private func exportPlayRecord() {
        guard Distribution.allowsPlayRecordExport else { return }
        guard let url = (try? PlayRecordStore.defaultFileURL()).flatMap({ PlayRecordStore(fileURL: $0).exportURL() }) else { return }
        PlayLog.zukan("export")
        exportURL = url
    }

    /// 初めてあげた数を丸 12 個で出す（●=あげた、○=まだ）。iPhone SE の幅（中身 335pt）でも 1 列に入る大きさ
    private var progressDots: some View {
        HStack(spacing: 6) {
            ForEach(0..<Shigusa.allCases.count, id: \.self) { index in
                Circle()
                    .fill(index < model.state.tasted.count ? Color(red: 1.0, green: 0.62, blue: 0.68) : .clear)
                    .overlay(Circle().stroke(brown.opacity(0.5), lineWidth: 2))
                    .frame(width: 20, height: 20)
            }
        }
        .contentShape(Rectangle())
        .onLongPressGesture(minimumDuration: 3) { exportPlayRecord() }
        .accessibilityElement()
        .accessibilityLabel("\(model.state.tasted.count) / \(Shigusa.allCases.count)")
        .accessibilityIdentifier("progressDots")
    }

    /// 食べ物 1 つのマス。3 つの状態:
    /// - あげた: 食べ物と、そのしぐさをする鳥の絵。タップでホームの鳥がもう一度食べてしぐさをする
    /// - 棚にあるがまだ: 食べ物だけ。鳥のところは「？」
    /// - まだ棚に無い: 「？」だけ
    /// まだのマスはタップしても少し揺れるだけ（なかよしの近道にしない。設計書 §3.2）
    @ViewBuilder
    private func cell(for shigusa: Shigusa) -> some View {
        let collected = model.state.tasted.contains(shigusa)
        let onShelf = model.state.unlocked.contains(shigusa)
        let isNew = sparkling.contains(shigusa)
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(collected ? Color(red: 0.86, green: 0.93, blue: 0.99) : Color(red: 0.92, green: 0.90, blue: 0.86))
            GeometryReader { geo in
                let width = geo.size.width
                if onShelf {
                    // 鳥（または「？」）は右上、食べ物は左下の手前に置く
                    ZStack(alignment: .bottomLeading) {
                        Group {
                            if collected {
                                ShigusaIcon(shigusa: shigusa)
                            } else {
                                questionMark(size: width * 0.34)
                                    .offset(x: width * 0.1, y: -width * 0.08)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        FoodView(food: shigusa, size: width * 0.44)
                    }
                    .padding(6)
                } else {
                    questionMark(size: width * 0.42)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .keyframeAnimator(initialValue: 0.0, trigger: shakes[shigusa, default: 0]) { content, angle in
                content.rotationEffect(.degrees(angle))
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(7, duration: 0.07)
                    LinearKeyframe(-6, duration: 0.1)
                    LinearKeyframe(4, duration: 0.09)
                    LinearKeyframe(0, duration: 0.08)
                }
            }
        }
        .aspectRatio(0.85, contentMode: .fit)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color(red: 1.0, green: 0.78, blue: 0.3), lineWidth: isNew ? 4 : 0)
                .opacity(isNew && sparkleOn ? 1 : 0.4)
        )
        .overlay(alignment: .topTrailing) {
            if isNew {
                Image(systemName: "sparkles")
                    .font(.system(size: 20))
                    .foregroundStyle(Color(red: 1.0, green: 0.7, blue: 0.2))
                    .scaleEffect(sparkleOn ? 1.2 : 0.8)
                    .offset(x: 6, y: -6)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            guard collected else {
                shakes[shigusa, default: 0] += 1
                return
            }
            // ログは実際に積んだときだけ（速い 2 回タップで 2 行残さない）
            if model.requestReplay(shigusa) {
                PlayLog.zukan("replay:\(shigusa.rawValue)")
            }
            onClose()
        }
        .accessibilityAddTraits(collected ? .isButton : [])
    }

    private func questionMark(size: CGFloat) -> some View {
        Text("？")
            .font(.system(size: size, weight: .heavy, design: .rounded))
            .foregroundStyle(brown.opacity(0.35))
    }

    /// 12 個そろった（全部あげた）お祝い: ハートが舞う（v1 と同じ絵）
    private func celebrate() {
        let colors: [Color] = [Color(red: 1.0, green: 0.45, blue: 0.58), Color(red: 1.0, green: 0.62, blue: 0.68), Color(red: 1.0, green: 0.78, blue: 0.3)]
        let width = UIScreen.main.bounds.width
        let height = UIScreen.main.bounds.height
        for i in 0..<14 {
            let heart = CelebrationHeart(x: CGFloat.random(in: 30...(width - 30)),
                                         y: CGFloat.random(in: height * 0.55...height * 0.9),
                                         color: colors[i % colors.count])
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(120 * i))
                celebrationHearts.append(heart)
                try? await Task.sleep(for: .seconds(2.4))
                celebrationHearts.removeAll { $0.id == heart.id }
            }
        }
    }
}

/// 図鑑のマスに出す、しぐさごとの小さな絵。
struct ShigusaIcon: View {
    let shigusa: Shigusa

    var body: some View {
        ZStack(alignment: .topTrailing) {
            BirdView(face: face, wingAngle: wingAngle)
                .scaleEffect(x: scale.x, y: scale.y)
                .rotationEffect(.degrees(tilt), anchor: .bottom)
                .offset(x: 8, y: shigusa == .hiccup ? -4 : 0)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let badge {
                Image(systemName: badge.name)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(badge.color)
            }
        }
    }

    private var face: BirdFace {
        switch shigusa {
        case .nap, .puffUp, .preen: BirdFace(eyesClosed: true)
        case .sing, .callFriend: BirdFace(mouthOpen: true)
        case .hideBerry: BirdFace(blush: true)
        case .snowPlay, .spin, .dance: BirdFace()
        case .stretch: BirdFace(eyesClosed: true, mouthOpen: true)
        case .bathe: BirdFace(eyesClosed: true)
        case .hiccup: BirdFace(blush: true, mouthOpen: true)
        }
    }

    private var wingAngle: Double {
        switch shigusa {
        case .preen: -55
        case .stretch: -80
        case .dance, .bathe: -50
        default: -28
        }
    }

    /// 横・縦の大きさ。のびをするは縦にのばす
    private var scale: (x: CGFloat, y: CGFloat) {
        switch shigusa {
        case .puffUp: (0.9, 0.9)
        case .stretch: (0.62, 0.86)
        default: (0.72, 0.72)
        }
    }

    private var tilt: Double {
        switch shigusa {
        case .preen: -10
        case .dance: 14
        case .bathe: 10
        default: 0
        }
    }

    private var badge: (name: String, color: Color)? {
        switch shigusa {
        case .preen: nil
        case .nap: ("zzz", .indigo)
        case .snowPlay: ("snowflake", Color(red: 0.45, green: 0.68, blue: 0.92))
        // 埋めるのは赤い木の実ではなく、マスに出ているどんぐり（Task 4 でホームの動きも同じにした）
        case .hideBerry: nil
        case .puffUp: nil
        case .spin: ("arrow.trianglehead.clockwise", .orange)
        case .sing: ("music.note", .teal)
        case .callFriend: ("bird.fill", .gray)
        case .stretch: ("arrow.up", Color(red: 1.0, green: 0.62, blue: 0.3))
        case .bathe: ("drop.fill", Color(red: 0.38, green: 0.68, blue: 0.96))
        case .dance: ("music.note", Color(red: 1.0, green: 0.45, blue: 0.58))
        case .hiccup: ("circle", Color(red: 0.55, green: 0.78, blue: 0.98))
        }
    }
}

private struct CelebrationHeart: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let color: Color
}

#Preview {
    ZukanView(model: ZukanModel(store: ZukanStore(fileURL: FileManager.default.temporaryDirectory.appending(path: "preview.json"))), onClose: {})
}
