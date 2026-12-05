//
//  HomeView.swift
//  ShimaenagaPetGame
//
//  ホーム画面。木の実・なでる・つつくの操作を受けて ZukanModel に渡し、
//  積まれた演出（新しいしぐさ・またあしたね・図鑑からの再生）を 1 つずつ演じる。
//

import SwiftUI
import UIKit
import ShimaenagaGameCore

struct HomeView: View {
    let model: ZukanModel

    // 鳥の姿勢
    @State private var birdX: CGFloat = 0
    @State private var hop: CGFloat = 0
    @State private var squishX: CGFloat = 1
    @State private var squishY: CGFloat = 1
    @State private var puff: CGFloat = 1
    @State private var tilt: Double = 0
    @State private var spin: Double = 0
    @State private var facing: CGFloat = 1
    @State private var face = BirdFace()
    @State private var wingAngle: Double = -28
    @State private var breathing = false

    // 小物
    @State private var symbols: [FloatingSymbol] = []
    @State private var berry: CGPoint?
    @State private var hiddenBerry: CGPoint?
    @State private var hiddenBerrySink: CGFloat = 0
    @State private var friendsX: CGFloat?

    // 状態
    @State private var canvas: CGSize = .zero
    @State private var isEating = false
    @State private var isPerforming = false
    @State private var isPetting = false
    @State private var lastHeartAt = Date.distantPast
    @State private var showZukan = HomeView.opensZukanAtLaunch
    @State private var zukanBounce = false

    private let sound = ChirpPlayer()
    private let haptic = UIImpactFeedbackGenerator(style: .soft)

    private var isBusy: Bool { isEating || isPerforming }
    private var birdSize: CGFloat { min(canvas.width * 0.5, 220) }
    private var groundY: CGFloat { canvas.height * 0.68 }
    private var centerX: CGFloat { canvas.width / 2 }
    private var birdTop: CGFloat { groundY - birdSize }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            GeometryReader { geo in
                playfield
                    .onAppear { canvas = geo.size }
                    .onChange(of: geo.size) { _, size in canvas = size }
            }
            .ignoresSafeArea()

            zukanButton
                .padding(.top, 8)
                .padding(.trailing, 16)
        }
        .sheet(isPresented: $showZukan, onDismiss: drainPerformances) {
            ZukanView(model: model, onClose: { showZukan = false })
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                breathing = true
            }
        }
        .task { await blinkLoop() }
    }

    // MARK: - Layers

    private var playfield: some View {
        ZStack {
            background
                .contentShape(Rectangle())
                .onTapGesture { location in dropBerry(atX: location.x) }

            if let friendsX {
                HStack(spacing: 18) {
                    BirdView().frame(width: 44)
                    BirdView().frame(width: 36)
                }
                .position(x: friendsX, y: canvas.height * 0.18)
                .allowsHitTesting(false)
            }

            if let hiddenBerry {
                BerryView()
                    .frame(width: birdSize * 0.2)
                    .offset(y: hiddenBerrySink)
                    .opacity(1 - hiddenBerrySink / (birdSize * 0.2))
                    .position(hiddenBerry)
                    .allowsHitTesting(false)
            }

            if let berry {
                BerryView()
                    .frame(width: birdSize * 0.2)
                    .position(berry)
                    .allowsHitTesting(false)
            }

            BirdView(face: face, wingAngle: wingAngle)
                .frame(width: birdSize, height: birdSize)
                .scaleEffect(x: squishX * puff * facing, y: squishY * puff * (breathing ? 1.03 : 1.0), anchor: .bottom)
                .rotationEffect(.degrees(tilt), anchor: .bottom)
                .rotation3DEffect(.degrees(spin), axis: (x: 0, y: 1, z: 0))
                .position(x: centerX + birdX, y: groundY - birdSize / 2 + hop)
                .onTapGesture { poke() }
                .gesture(
                    DragGesture(minimumDistance: 6)
                        .onChanged { value in pet(translation: value.translation.width) }
                        .onEnded { _ in endPet() }
                )

            ForEach(symbols) { symbol in
                FloatingSymbolView(systemName: symbol.systemName, color: symbol.color, size: symbol.size)
                    .position(x: symbol.x, y: symbol.y)
                    .allowsHitTesting(false)
            }
        }
    }

    private var background: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [Color(red: 0.78, green: 0.90, blue: 0.98), Color(red: 0.93, green: 0.97, blue: 1.0)],
                startPoint: .top, endPoint: .bottom
            )
            VStack(spacing: 0) {
                Color.clear.frame(height: max(0, groundY - 14))
                Ellipse()
                    .fill(Color.white)
                    .frame(height: 60)
                    .scaleEffect(x: 1.6)
                    .shadow(color: Color(red: 0.6, green: 0.75, blue: 0.9).opacity(0.35), radius: 8, y: -2)
                Color.white
            }
        }
    }

    private var zukanButton: some View {
        let hasNew = !model.newlyUnlocked.isEmpty
        return Button {
            showZukan = true
        } label: {
            Image(systemName: "book.fill")
                .font(.system(size: 30))
                .foregroundStyle(Color(red: 0.42, green: 0.30, blue: 0.24))
                .frame(width: 64, height: 64)
                .background(Circle().fill(.white))
                .overlay(
                    Circle()
                        .stroke(Color(red: 1.0, green: 0.78, blue: 0.3), lineWidth: hasNew ? 4 : 0)
                )
                .shadow(color: hasNew ? Color(red: 1.0, green: 0.78, blue: 0.3).opacity(0.9) : .black.opacity(0.12),
                        radius: hasNew ? 10 : 4)
                .scaleEffect(zukanBounce ? 1.25 : 1)
        }
        .accessibilityLabel("ずかん")
    }

    // MARK: - 操作

    /// つつく: むにっと潰れて鳴く（なかよしは増えない）
    private func poke() {
        guard !isBusy else { return }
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
            await jump(height: 0.22)
        }
        model.perform(.poke)
        drainPerformances()
    }

    /// なでる: 目を細めて、ほっぺが赤くなり、ハートが出る
    private func pet(translation: CGFloat) {
        guard !isBusy else { return }
        isPetting = true
        withAnimation(.easeOut(duration: 0.15)) {
            face.eyesClosed = true
            face.blush = true
            tilt = Double(max(-12, min(12, translation / 6)))
            puff = 1.08
        }
        if Date().timeIntervalSince(lastHeartAt) > 0.35 {
            lastHeartAt = Date()
            addSymbol("heart.fill", color: heartPink,
                      x: centerX + birdX + CGFloat.random(in: -birdSize * 0.3...birdSize * 0.3), y: birdTop)
            haptic.impactOccurred(intensity: 0.5)
        }
    }

    private func endPet() {
        guard isPetting else { return }
        isPetting = false
        sound.chirp(.happy)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) {
            tilt = 0
            puff = 1
            face.eyesClosed = false
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            withAnimation(.easeOut(duration: 0.6)) { face.blush = false }
        }
        model.perform(.pet)
        drainPerformances()
    }

    /// 雪や空をタップ: 木の実が落ちてきて、ぴょんぴょん近づいて食べる。食べた瞬間に +3
    private func dropBerry(atX x: CGFloat) {
        guard berry == nil, !isBusy else { return }
        isEating = true
        let clampedX = max(40, min(canvas.width - 40, x))
        berry = CGPoint(x: clampedX, y: -30)
        withAnimation(.easeIn(duration: 0.45)) {
            berry = CGPoint(x: clampedX, y: groundY - 14)
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(550))
            await hopToward(x: clampedX)
            withAnimation(.easeOut(duration: 0.12)) {
                face.mouthOpen = true
                tilt = Double(facing) * 14
            }
            try? await Task.sleep(for: .milliseconds(220))
            berry = nil
            haptic.impactOccurred()
            withAnimation(.spring(response: 0.25, dampingFraction: 0.4)) {
                face.mouthOpen = false
                tilt = 0
                puff = 1.15
                face.eyesClosed = true
                face.blush = true
            }
            sound.chirp(.happy)
            addSymbol("heart.fill", color: heartPink, x: centerX + birdX, y: birdTop)
            model.perform(.berry)
            try? await Task.sleep(for: .milliseconds(900))
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                puff = 1
                face.eyesClosed = false
            }
            withAnimation(.easeOut(duration: 0.8)) { face.blush = false }
            isEating = false
            drainPerformances()
        }
    }

    // MARK: - 演出

    /// 積まれた演出を、演出中でなければ順に演じる。演出中に積まれた分も取りこぼさない。
    private func drainPerformances() {
        guard !isPerforming, !isEating, !showZukan, let first = model.nextPerformance() else { return }
        isPerforming = true
        Task { @MainActor in
            var current: Performance? = first
            while let performance = current {
                await play(performance)
                current = showZukan ? nil : model.nextPerformance()
            }
            isPerforming = false
        }
    }

    private func play(_ performance: Performance) async {
        switch performance {
        case let .shigusa(shigusa, isNew):
            if isNew { await celebrateNew() }
            await play(shigusa)
        case .seeYouTomorrow:
            await seeYouTomorrow()
        case .newFood, .allTasted:
            // 棚に新しい食べ物が出る演出・お祝いは Task 4・5 で入れる。
            break
        }
        try? await Task.sleep(for: .milliseconds(300))
    }

    /// 図鑑に新しく載った: きらきらと図鑑ボタンが跳ねる
    private func celebrateNew() async {
        for i in 0..<6 {
            let angle = Double(i) / 6 * 2 * .pi
            addSymbol("sparkle", color: Color(red: 1.0, green: 0.78, blue: 0.3), size: 30,
                      x: centerX + birdX + cos(angle) * birdSize * 0.6,
                      y: groundY - birdSize / 2 + sin(angle) * birdSize * 0.6)
        }
        sound.chirp(.happy)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.35).repeatCount(3, autoreverses: true)) {
            zukanBounce = true
        }
        try? await Task.sleep(for: .milliseconds(700))
        withAnimation(.spring) { zukanBounce = false }
    }

    private func play(_ shigusa: Shigusa) async {
        switch shigusa {
        case .preen: await preen()
        case .nap: await nap()
        case .snowPlay: await snowPlay()
        case .hideBerry: await hideBerry()
        case .puffUp: await puffUp()
        case .spin: await spinAround()
        case .sing: await sing()
        case .callFriend: await callFriend()
        // 新しい 4 つは、本物の動きができるまで v1 の動きを借りる（Task 4 で差し替え）。
        case .stretch: await puffUp()
        case .bathe: await snowPlay()
        case .dance: await spinAround()
        case .hiccup: await nap()
        }
    }

    /// 羽づくろい: 首をかしげて羽をつつく
    private func preen() async {
        withAnimation(.easeInOut(duration: 0.3)) {
            tilt = -10
            face.eyesClosed = true
        }
        for _ in 0..<4 {
            withAnimation(.easeInOut(duration: 0.18)) { wingAngle = -55 }
            try? await Task.sleep(for: .milliseconds(200))
            withAnimation(.easeInOut(duration: 0.18)) { wingAngle = -20 }
            try? await Task.sleep(for: .milliseconds(200))
        }
        withAnimation(.spring) {
            tilt = 0
            wingAngle = -28
            face.eyesClosed = false
        }
        try? await Task.sleep(for: .milliseconds(300))
    }

    /// おひるね: まるくなって 💤
    private func nap() async {
        withAnimation(.easeInOut(duration: 0.5)) {
            face.eyesClosed = true
            squishX = 1.06
            squishY = 0.9
        }
        for _ in 0..<3 {
            addSymbol("zzz", color: .indigo.opacity(0.7), size: 24, x: centerX + birdX + birdSize * 0.35, y: birdTop + 10)
            try? await Task.sleep(for: .milliseconds(800))
        }
        withAnimation(.spring) {
            squishX = 1
            squishY = 1
            face.eyesClosed = false
        }
        sound.chirp()
        try? await Task.sleep(for: .milliseconds(300))
    }

    /// 雪あそび: ぴょんぴょん跳ねて雪が舞う
    private func snowPlay() async {
        for _ in 0..<3 {
            for _ in 0..<3 {
                addSymbol("snowflake", color: Color(red: 0.55, green: 0.75, blue: 0.95), size: 20,
                          x: centerX + birdX + CGFloat.random(in: -birdSize * 0.6...birdSize * 0.6), y: groundY)
            }
            await jump(height: 0.3)
            try? await Task.sleep(for: .milliseconds(150))
        }
        sound.chirp(.happy)
    }

    /// 木の実を隠す: 足もとに木の実を置いて、雪に埋める
    private func hideBerry() async {
        let spot = CGPoint(x: centerX + birdX + facing * birdSize * 0.55, y: groundY - 8)
        hiddenBerrySink = 0
        hiddenBerry = spot
        try? await Task.sleep(for: .milliseconds(400))
        for _ in 0..<3 {
            withAnimation(.easeOut(duration: 0.12)) { tilt = Double(facing) * 18 }
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.easeIn(duration: 0.12)) {
                tilt = 0
                hiddenBerrySink += birdSize * 0.06
            }
            try? await Task.sleep(for: .milliseconds(250))
        }
        withAnimation(.easeIn(duration: 0.3)) { hiddenBerrySink = birdSize * 0.2 }
        try? await Task.sleep(for: .milliseconds(350))
        hiddenBerry = nil
        withAnimation(.spring) { face.blush = true }
        sound.chirp(.happy)
        try? await Task.sleep(for: .milliseconds(600))
        withAnimation(.easeOut) { face.blush = false }
    }

    /// ふくらむ: まんまるにふくらむ
    private func puffUp() async {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) {
            puff = 1.4
            face.eyesClosed = true
        }
        try? await Task.sleep(for: .milliseconds(1200))
        withAnimation(.spring(response: 0.4, dampingFraction: 0.45)) {
            puff = 1
            face.eyesClosed = false
        }
        sound.chirp()
        try? await Task.sleep(for: .milliseconds(400))
    }

    /// くるっと回る
    private func spinAround() async {
        await jump(height: 0.15)
        withAnimation(.easeInOut(duration: 0.8)) { spin += 360 }
        try? await Task.sleep(for: .milliseconds(850))
        sound.chirp(.happy)
        await jump(height: 0.15)
    }

    /// 歌う: くちばしを開けて音符が出る
    private func sing() async {
        sound.chirp(.song)
        for i in 0..<5 {
            withAnimation(.easeOut(duration: 0.12)) { face.mouthOpen = true }
            addSymbol(i.isMultiple(of: 2) ? "music.note" : "music.quarternote.3", color: .teal, size: 24,
                      x: centerX + birdX + birdSize * 0.3, y: birdTop + 20)
            try? await Task.sleep(for: .milliseconds(220))
            withAnimation(.easeIn(duration: 0.12)) { face.mouthOpen = false }
            try? await Task.sleep(for: .milliseconds(180))
        }
    }

    /// 仲間を呼ぶ声: 鳴くと、空を仲間が飛んでいく
    private func callFriend() async {
        for _ in 0..<2 {
            withAnimation(.easeOut(duration: 0.1)) { face.mouthOpen = true }
            sound.chirp()
            try? await Task.sleep(for: .milliseconds(250))
            withAnimation(.easeIn(duration: 0.1)) { face.mouthOpen = false }
            try? await Task.sleep(for: .milliseconds(300))
        }
        friendsX = -80
        try? await Task.sleep(for: .milliseconds(50))
        withAnimation(.easeInOut(duration: 2.0)) { friendsX = canvas.width + 80 }
        sound.chirp(.happy, volume: 0.25)
        try? await Task.sleep(for: .milliseconds(2050))
        friendsX = nil
        sound.chirp(.happy)
    }

    /// またあしたね: あくびをして、うとうと
    private func seeYouTomorrow() async {
        withAnimation(.easeOut(duration: 0.3)) { face.mouthOpen = true }
        sound.chirp(.sleepy)
        try? await Task.sleep(for: .milliseconds(600))
        withAnimation(.easeInOut(duration: 0.6)) {
            face.mouthOpen = false
            face.eyesClosed = true
            tilt = 6
        }
        for _ in 0..<2 {
            addSymbol("zzz", color: .indigo.opacity(0.7), size: 24, x: centerX + birdX + birdSize * 0.35, y: birdTop + 10)
            try? await Task.sleep(for: .milliseconds(800))
        }
        withAnimation(.spring) {
            tilt = 0
            face.eyesClosed = false
        }
    }

    // MARK: - 部品

    private func hopToward(x targetX: CGFloat) async {
        let side: CGFloat = targetX >= centerX + birdX ? 1 : -1
        let target = BirdLayout.clampedBirdX(targetX - centerX - side * birdSize * 0.42, width: canvas.width, birdSize: birdSize)
        facing = side
        let distance = target - birdX
        let hops = max(1, Int(abs(distance) / (birdSize * 0.35)))
        for _ in 0..<hops {
            withAnimation(.easeOut(duration: 0.13)) {
                birdX += distance / CGFloat(hops) / 2
                hop = -birdSize * 0.16
            }
            try? await Task.sleep(for: .milliseconds(130))
            withAnimation(.easeIn(duration: 0.13)) {
                birdX += distance / CGFloat(hops) / 2
                hop = 0
            }
            try? await Task.sleep(for: .milliseconds(170))
        }
    }

    private func jump(height: CGFloat) async {
        withAnimation(.easeOut(duration: 0.16)) { hop = -birdSize * height }
        try? await Task.sleep(for: .milliseconds(160))
        withAnimation(.easeIn(duration: 0.16)) { hop = 0 }
        try? await Task.sleep(for: .milliseconds(160))
    }

    private var heartPink: Color { Color(red: 1.0, green: 0.45, blue: 0.58) }

    private func addSymbol(_ systemName: String, color: Color, size: CGFloat = 26, x: CGFloat, y: CGFloat) {
        let symbol = FloatingSymbol(x: x, y: y, systemName: systemName, color: color, size: size)
        symbols.append(symbol)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.3))
            symbols.removeAll { $0.id == symbol.id }
        }
    }

    private func blinkLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(Double.random(in: 2.0...4.5)))
            guard !face.eyesClosed, !isPerforming else { continue }
            face.eyesClosed = true
            try? await Task.sleep(for: .milliseconds(130))
            if !face.blush, !isPerforming { face.eyesClosed = false }
        }
    }

    /// Debug ビルドで起動引数 `-openZukan` を渡すと、最初から図鑑を開く（シミュレータでの確認用）。
    private static var opensZukanAtLaunch: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-openZukan")
        #else
        false
        #endif
    }
}

private struct FloatingSymbol: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let systemName: String
    let color: Color
    let size: CGFloat
}

#Preview {
    HomeView(model: ZukanModel(store: ZukanStore(fileURL: FileManager.default.temporaryDirectory.appending(path: "preview.json"))))
}
