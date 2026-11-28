//
//  SpikeToyView.swift
//  ShimaenagaPetGame
//
//  SPIKE（捨てる前提の試作）: 1羽のシマエナガが触ると反応するだけの1画面。
//  「可愛いと感じるか」「子どもが触り続けるか」を確かめるためのもので、
//  テストなし・本設計なし。本実装はこのファイルを土台にしない。
//

import SwiftUI
import AVFoundation
import UIKit

struct SpikeToyView: View {
    @State private var birdX: CGFloat = 0
    @State private var hop: CGFloat = 0
    @State private var squishX: CGFloat = 1
    @State private var squishY: CGFloat = 1
    @State private var puff: CGFloat = 1
    @State private var tilt: Double = 0
    @State private var facing: CGFloat = 1
    @State private var eyesClosed = false
    @State private var blush = false
    @State private var mouthOpen = false
    @State private var breathing = false
    @State private var hearts: [FloatingHeart] = []
    @State private var berry: Berry?
    @State private var isEating = false
    @State private var lastHeartAt = Date.distantPast

    private let sound = ChirpPlayer()
    private let haptic = UIImpactFeedbackGenerator(style: .soft)

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width * 0.5, 220)
            let groundY = geo.size.height * 0.68
            let centerX = geo.size.width / 2

            ZStack {
                background(groundY: groundY)
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        dropBerry(atX: location.x, centerX: centerX, width: geo.size.width, groundY: groundY)
                    }

                if let berry {
                    BerryView()
                        .frame(width: size * 0.2, height: size * 0.2)
                        .position(x: berry.x, y: berry.y)
                        .allowsHitTesting(false)
                }

                BirdView(eyesClosed: eyesClosed, blush: blush, mouthOpen: mouthOpen)
                    .frame(width: size, height: size)
                    .scaleEffect(x: squishX * puff * facing, y: squishY * puff * (breathing ? 1.03 : 1.0), anchor: .bottom)
                    .rotationEffect(.degrees(tilt), anchor: .bottom)
                    .position(x: centerX + birdX, y: groundY - size / 2 + hop)
                    .onTapGesture { poke(centerX: centerX, groundY: groundY, size: size) }
                    .gesture(
                        DragGesture(minimumDistance: 6)
                            .onChanged { value in
                                pet(translation: value.translation.width, centerX: centerX, groundY: groundY, size: size)
                            }
                            .onEnded { _ in endPet() }
                    )

                ForEach(hearts) { heart in
                    FloatingHeartView()
                        .position(x: heart.x, y: heart.y)
                        .allowsHitTesting(false)
                }
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                breathing = true
            }
        }
        .task { await blinkLoop() }
    }

    // MARK: - Background

    private func background(groundY: CGFloat) -> some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [Color(red: 0.78, green: 0.90, blue: 0.98), Color(red: 0.93, green: 0.97, blue: 1.0)],
                startPoint: .top, endPoint: .bottom
            )
            // 雪の地面
            VStack(spacing: 0) {
                Color.clear.frame(height: groundY - 14)
                Ellipse()
                    .fill(Color.white)
                    .frame(height: 60)
                    .scaleEffect(x: 1.6)
                    .shadow(color: Color(red: 0.6, green: 0.75, blue: 0.9).opacity(0.35), radius: 8, y: -2)
                Color.white
            }
        }
    }

    // MARK: - Reactions

    /// つつく: むにっと潰れて鳴く
    private func poke(centerX: CGFloat, groundY: CGFloat, size: CGFloat) {
        guard !isEating else { return }
        haptic.impactOccurred()
        sound.chirp()
        withAnimation(.spring(response: 0.12, dampingFraction: 0.5)) {
            squishX = 1.18
            squishY = 0.78
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(120))
            withAnimation(.spring(response: 0.35, dampingFraction: 0.35)) {
                squishX = 1
                squishY = 1
            }
            withAnimation(.easeOut(duration: 0.16)) { hop = -size * 0.22 }
            try? await Task.sleep(for: .milliseconds(160))
            withAnimation(.easeIn(duration: 0.16)) { hop = 0 }
        }
    }

    /// なでる: 目を細めて、ほっぺが赤くなり、ハートが出る
    private func pet(translation: CGFloat, centerX: CGFloat, groundY: CGFloat, size: CGFloat) {
        guard !isEating else { return }
        withAnimation(.easeOut(duration: 0.15)) {
            eyesClosed = true
            blush = true
            tilt = Double(max(-12, min(12, translation / 6)))
            puff = 1.08
        }
        if Date().timeIntervalSince(lastHeartAt) > 0.35 {
            lastHeartAt = Date()
            addHeart(x: centerX + birdX + CGFloat.random(in: -size * 0.3...size * 0.3), y: groundY - size)
            haptic.impactOccurred(intensity: 0.5)
        }
    }

    private func endPet() {
        sound.chirp(happy: true)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) {
            tilt = 0
            puff = 1
            eyesClosed = false
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            withAnimation(.easeOut(duration: 0.6)) { blush = false }
        }
    }

    /// 画面をタップ: 木の実が落ちてきて、ぴょんぴょん近づいて食べる
    private func dropBerry(atX x: CGFloat, centerX: CGFloat, width: CGFloat, groundY: CGFloat) {
        guard berry == nil, !isEating else { return }
        isEating = true
        let clampedX = max(40, min(width - 40, x))
        berry = Berry(x: clampedX, y: -30)
        withAnimation(.easeIn(duration: 0.45)) {
            berry?.y = groundY - 14
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(550))
            let size = min(width * 0.5, 220)
            let side: CGFloat = clampedX >= centerX + birdX ? 1 : -1
            let target = clampedX - centerX - side * size * 0.42
            facing = side
            let distance = target - birdX
            let hops = max(1, Int(abs(distance) / (size * 0.35)))
            for _ in 0..<hops {
                withAnimation(.easeOut(duration: 0.13)) {
                    birdX += distance / CGFloat(hops) / 2
                    hop = -size * 0.16
                }
                try? await Task.sleep(for: .milliseconds(130))
                withAnimation(.easeIn(duration: 0.13)) {
                    birdX += distance / CGFloat(hops) / 2
                    hop = 0
                }
                try? await Task.sleep(for: .milliseconds(170))
            }
            // ぱくっ
            withAnimation(.easeOut(duration: 0.12)) {
                mouthOpen = true
                tilt = Double(side) * 14
            }
            try? await Task.sleep(for: .milliseconds(220))
            berry = nil
            haptic.impactOccurred()
            withAnimation(.spring(response: 0.25, dampingFraction: 0.4)) {
                mouthOpen = false
                tilt = 0
                puff = 1.15
                eyesClosed = true
                blush = true
            }
            sound.chirp(happy: true)
            addHeart(x: centerX + birdX, y: groundY - size)
            try? await Task.sleep(for: .milliseconds(900))
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                puff = 1
                eyesClosed = false
            }
            withAnimation(.easeOut(duration: 0.8)) { blush = false }
            isEating = false
        }
    }

    private func addHeart(x: CGFloat, y: CGFloat) {
        let heart = FloatingHeart(x: x, y: y)
        hearts.append(heart)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.3))
            hearts.removeAll { $0.id == heart.id }
        }
    }

    private func blinkLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(Double.random(in: 2.0...4.5)))
            guard !eyesClosed else { continue }
            eyesClosed = true
            try? await Task.sleep(for: .milliseconds(130))
            if !blush { eyesClosed = false }
        }
    }
}

// MARK: - Models

private struct FloatingHeart: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
}

private struct Berry {
    var x: CGFloat
    var y: CGFloat
}

// MARK: - Parts

/// コードで描いたシマエナガ（右向き）
private struct BirdView: View {
    let eyesClosed: Bool
    let blush: Bool
    let mouthOpen: Bool

    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width
            let dark = Color(red: 0.20, green: 0.17, blue: 0.16)
            ZStack {
                // しっぽ
                Capsule()
                    .fill(dark)
                    .frame(width: s * 0.5, height: s * 0.09)
                    .rotationEffect(.degrees(-22))
                    .offset(x: -s * 0.52, y: s * 0.12)
                // あし
                ForEach([-0.1, 0.1], id: \.self) { dx in
                    Capsule()
                        .fill(dark)
                        .frame(width: s * 0.03, height: s * 0.12)
                        .offset(x: s * dx, y: s * 0.46)
                }
                // からだ
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.white, .white, Color(red: 0.90, green: 0.93, blue: 0.97)],
                            center: UnitPoint(x: 0.45, y: 0.38),
                            startRadius: 0, endRadius: s * 0.55
                        )
                    )
                    .frame(width: s * 0.92, height: s * 0.92)
                    .shadow(color: Color(red: 0.5, green: 0.62, blue: 0.78).opacity(0.35), radius: s * 0.04, y: s * 0.02)
                // はね
                Ellipse()
                    .fill(
                        LinearGradient(colors: [dark, Color(red: 0.42, green: 0.30, blue: 0.24)], startPoint: .top, endPoint: .bottom)
                    )
                    .frame(width: s * 0.34, height: s * 0.2)
                    .rotationEffect(.degrees(-28))
                    .offset(x: -s * 0.3, y: s * 0.08)
                // ほっぺ
                ForEach([-0.06, 0.34], id: \.self) { dx in
                    Circle()
                        .fill(Color(red: 1.0, green: 0.62, blue: 0.68))
                        .frame(width: s * 0.13)
                        .blur(radius: s * 0.02)
                        .opacity(blush ? 0.85 : 0)
                        .offset(x: s * dx, y: -s * 0.02)
                }
                // め
                ForEach([0.0, 0.28], id: \.self) { dx in
                    eye(size: s, dark: dark)
                        .offset(x: s * dx, y: -s * 0.12)
                }
                // くちばし
                beak(size: s, dark: dark)
                    .offset(x: s * 0.14, y: -s * 0.04)
            }
            .frame(width: s, height: s)
        }
    }

    @ViewBuilder
    private func eye(size s: CGFloat, dark: Color) -> some View {
        if eyesClosed {
            Capsule()
                .fill(dark)
                .frame(width: s * 0.09, height: s * 0.022)
        } else {
            ZStack {
                Circle().fill(dark).frame(width: s * 0.075)
                Circle().fill(.white).frame(width: s * 0.024).offset(x: s * 0.012, y: -s * 0.014)
            }
        }
    }

    private func beak(size s: CGFloat, dark: Color) -> some View {
        Ellipse()
            .fill(dark)
            .frame(width: s * 0.06, height: mouthOpen ? s * 0.09 : s * 0.045)
    }
}

private struct BerryView: View {
    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width
            ZStack {
                Circle().fill(Color(red: 0.86, green: 0.16, blue: 0.24))
                Circle().fill(.white.opacity(0.7)).frame(width: s * 0.25).offset(x: -s * 0.16, y: -s * 0.18)
                Capsule().fill(Color(red: 0.30, green: 0.55, blue: 0.28))
                    .frame(width: s * 0.1, height: s * 0.3)
                    .offset(y: -s * 0.55)
            }
        }
    }
}

private struct FloatingHeartView: View {
    @State private var rise = false

    var body: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: 26))
            .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.58))
            .offset(y: rise ? -70 : 0)
            .opacity(rise ? 0 : 1)
            .scaleEffect(rise ? 1.3 : 0.6)
            .onAppear {
                withAnimation(.easeOut(duration: 1.2)) { rise = true }
            }
    }
}

// MARK: - Sound

/// 音声ファイルを持たないので、その場で合成した短いさえずりを鳴らす
private final class ChirpPlayer {
    private var players: [AVAudioPlayer] = []

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func chirp(happy: Bool = false) {
        let notes: [(Double, Double)] = happy
            ? [(3000, 3900), (3400, 4400), (3800, 4800)]
            : [(3200, 4300)]
        guard let player = try? AVAudioPlayer(data: Self.wav(notes: notes)) else { return }
        player.volume = 0.5
        player.play()
        players.append(player)
        players.removeAll { !$0.isPlaying && $0 !== player }
    }

    private static func wav(notes: [(Double, Double)]) -> Data {
        let rate = 44_100.0
        let noteLength = 0.075
        let gap = 0.03
        var samples: [Int16] = []
        for (from, to) in notes {
            let count = Int(rate * noteLength)
            var phase = 0.0
            for i in 0..<count {
                let t = Double(i) / Double(count)
                let freq = from + (to - from) * t
                phase += 2 * .pi * freq / rate
                let envelope = sin(.pi * t)
                samples.append(Int16(sin(phase) * envelope * 12_000))
            }
            samples.append(contentsOf: [Int16](repeating: 0, count: Int(rate * gap)))
        }
        var data = Data()
        let byteCount = UInt32(samples.count * 2)
        func append<T>(_ value: T) { withUnsafeBytes(of: value) { data.append(contentsOf: $0) } }
        data.append(contentsOf: Array("RIFF".utf8)); append(UInt32(36 + byteCount))
        data.append(contentsOf: Array("WAVEfmt ".utf8)); append(UInt32(16))
        append(UInt16(1)); append(UInt16(1))
        append(UInt32(rate)); append(UInt32(rate) * 2)
        append(UInt16(2)); append(UInt16(16))
        data.append(contentsOf: Array("data".utf8)); append(byteCount)
        samples.forEach { append($0) }
        return data
    }
}

#Preview {
    SpikeToyView()
}
