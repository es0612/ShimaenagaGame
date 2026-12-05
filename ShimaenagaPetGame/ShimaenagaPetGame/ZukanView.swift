//
//  ZukanView.swift
//  ShimaenagaPetGame
//
//  しぐさ図鑑。文字は出さず、絵だけで「集めた／まだ」が分かるようにする。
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
            sparkling = model.newlyUnlocked
            model.markZukanSeen()
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { sparkleOn = true }
            if model.state.isComplete { celebrate() }
        }
    }

    /// そろった数を丸 8 つで出す（●=集めた、○=まだ）
    private var progressDots: some View {
        HStack(spacing: 10) {
            ForEach(0..<Shigusa.allCases.count, id: \.self) { index in
                Circle()
                    .fill(index < model.state.tasted.count ? Color(red: 1.0, green: 0.62, blue: 0.68) : .clear)
                    .overlay(Circle().stroke(brown.opacity(0.5), lineWidth: 2))
                    .frame(width: 22, height: 22)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(model.state.tasted.count) / \(Shigusa.allCases.count)")
    }

    @ViewBuilder
    private func cell(for shigusa: Shigusa) -> some View {
        let collected = model.state.tasted.contains(shigusa)
        let isNew = sparkling.contains(shigusa)
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(collected ? Color(red: 0.86, green: 0.93, blue: 0.99) : Color(red: 0.92, green: 0.90, blue: 0.86))
            if collected {
                ShigusaIcon(shigusa: shigusa)
                    .padding(8)
            } else {
                Text("？")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(brown.opacity(0.35))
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
            guard collected else { return }
            model.requestReplay(shigusa)
            onClose()
        }
        .accessibilityAddTraits(collected ? .isButton : [])
    }

    /// 8 個そろったお祝い: ハートが舞う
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
            BirdView(face: face, wingAngle: shigusa == .preen ? -55 : -28)
                .scaleEffect(shigusa == .puffUp ? 0.9 : 0.72)
                .rotationEffect(.degrees(shigusa == .preen ? -10 : 0), anchor: .bottom)
                .offset(x: 8)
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
        case .snowPlay, .spin: BirdFace()
        // 新しい 4 つの絵は仮（Task 5 で差し替え）
        case .stretch: BirdFace(eyesClosed: true)
        case .bathe, .dance, .hiccup: BirdFace()
        }
    }

    private var badge: (name: String, color: Color)? {
        switch shigusa {
        case .preen: nil
        case .nap: ("zzz", .indigo)
        case .snowPlay: ("snowflake", Color(red: 0.45, green: 0.68, blue: 0.92))
        case .hideBerry: ("circle.fill", Color(red: 0.86, green: 0.16, blue: 0.24))
        case .puffUp: nil
        case .spin: ("arrow.trianglehead.clockwise", .orange)
        case .sing: ("music.note", .teal)
        case .callFriend: ("bird.fill", .gray)
        case .stretch, .bathe, .dance, .hiccup: nil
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
