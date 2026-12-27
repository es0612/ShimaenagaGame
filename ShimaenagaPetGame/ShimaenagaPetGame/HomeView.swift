//
//  HomeView.swift
//  ShimaenagaPetGame
//
//  ホーム画面。食べ物（棚で選ぶ）・なでる・つつくの操作を受けて ZukanModel に渡し、
//  積まれた演出（棚に出た・新しいしぐさ・またあしたね・お祝い・図鑑からの再生）を 1 つずつ演じる。
//  食べ物の絵と棚は FoodView.swift。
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
    /// 落ちている食べ物（落とした時に選んでいたもの。落ちる間に選び直しても変わらない）
    @State private var fallingItem: ShelfItem = .berry
    @State private var hiddenBerry: CGPoint?
    @State private var hiddenBerrySink: CGFloat = 0
    @State private var friendsX: CGFloat?

    // 状態
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var canvas: CGSize = .zero
    @State private var isEating = false
    @State private var isPerforming = false
    @State private var isPetting = false
    @State private var lastHeartAt = Date.distantPast
    @State private var showZukan = HomeView.opensZukanAtLaunch
    @State private var zukanBounce = false
    /// 棚で選んでいるもの。起動時はいつもの木の実
    @State private var selection: ShelfItem = .berry
    /// 「棚に出た」演出中の食べ物
    @State private var revealingFood: Shigusa?
    /// drainPerformances で取り出し、まだ演じ始めていない演出（棚に出た食べ物を演出より先に見せないため）
    @State private var startingPerformance: Performance?

    private let sound = ChirpPlayer()
    private let haptic = UIImpactFeedbackGenerator(style: .soft)

    private var isBusy: Bool { isEating || isPerforming }
    private var birdSize: CGFloat { BirdLayout.birdSize(canvas: canvas, isRegularWidth: horizontalSizeClass == .regular) }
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

            // 棚は下に置く。棚の外（雪・空）のタップは playfield に届く
            FoodShelf(foods: shelfFoods,
                      untasted: Set(model.state.untasted),
                      revealing: revealingFood,
                      width: canvas.width,
                      selection: $selection)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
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
                .onTapGesture { location in drop(selection, atX: location.x) }

            if let friendsX {
                HStack(spacing: 18) {
                    BirdView().frame(width: 44)
                    BirdView().frame(width: 36)
                }
                .position(x: friendsX, y: canvas.height * 0.18)
                .allowsHitTesting(false)
            }

            if let hiddenBerry {
                FoodView(food: .hideBerry, size: birdSize * 0.24)
                    .offset(y: hiddenBerrySink)
                    .opacity(1 - hiddenBerrySink / (birdSize * 0.24))
                    .position(hiddenBerry)
                    .allowsHitTesting(false)
            }

            if let berry {
                fallingDrawing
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
                FloatingSymbolView(systemName: symbol.systemName, color: symbol.color, size: symbol.size,
                                   rise: symbol.rise, duration: symbol.duration)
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

    @ViewBuilder
    private var fallingDrawing: some View {
        switch fallingItem {
        case .berry: BerryView().frame(width: birdSize * 0.2)
        case let .food(shigusa): FoodView(food: shigusa, size: birdSize * 0.26)
        }
    }

    /// 棚に見せる食べ物（出た順）。「棚に出た」の演出を待っているものは、演出が始まるまで隠す。
    private var shelfFoods: [Shigusa] {
        var waiting = Set(model.pendingNewFoods)
        if case let .newFood(food) = startingPerformance { waiting.insert(food) }
        return model.state.unlocked.filter { !waiting.contains($0) }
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

    /// 雪や空をタップ: 棚で選んでいる食べ物（`item`）が落ちてきて、ぴょんぴょん近づいて食べる。食べた瞬間に +3。
    /// `item` はタップした時の選択で、落ちる間に選び直しても変わらない
    private func drop(_ item: ShelfItem, atX x: CGFloat) {
        guard berry == nil, !isBusy else { return }
        isEating = true
        Task { @MainActor in
            await fallAndEat(item, atX: x, counts: true)
            isEating = false
            drainPerformances()
        }
    }

    /// 食べ物が `x` に落ちてきて、鳥がぴょんぴょん近づいて食べる。
    /// `counts` が true のときだけ、食べた瞬間にハートを出して ZukanModel に渡す（+3・初めてあげた）。
    /// 図鑑からの再生は false（なかよしも「あげた」も増やさない）
    private func fallAndEat(_ item: ShelfItem, atX x: CGFloat, counts: Bool) async {
        fallingItem = item
        let clampedX = max(40, min(canvas.width - 40, x))
        berry = CGPoint(x: clampedX, y: -30)
        withAnimation(.easeIn(duration: 0.45)) {
            berry = CGPoint(x: clampedX, y: groundY - 14)
        }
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
        if counts {
            addSymbol("heart.fill", color: heartPink, x: centerX + birdX, y: birdTop)
            switch item {
            case .berry: model.perform(.berry)
            case let .food(shigusa): model.perform(.food(shigusa))
            }
        }
        try? await Task.sleep(for: .milliseconds(900))
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            puff = 1
            face.eyesClosed = false
        }
        withAnimation(.easeOut(duration: 0.8)) { face.blush = false }
    }

    // MARK: - 演出

    /// 積まれた演出を、演出中でなければ順に演じる。演出中に積まれた分も取りこぼさない。
    private func drainPerformances() {
        guard !isPerforming, !isEating, !showZukan, let first = model.nextPerformance() else { return }
        isPerforming = true
        startingPerformance = first
        Task { @MainActor in
            var current: Performance? = first
            while let performance = current {
                startingPerformance = nil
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
            // 2 回目からは短く。1 段の手応えを大きく崩さないため（設計書 §3.2）
            await play(shigusa, short: !isNew)
        case let .replay(shigusa):
            // 図鑑からの再生: 鳥の前にその食べ物が落ち、食べてから、しぐさを v1 の長さでする（数えない）
            await fallAndEat(.food(shigusa), atX: centerX + birdX + facing * birdSize * 0.5, counts: false)
            await play(shigusa, short: false)
        case let .newFood(food):
            await revealFood(food)
        case .seeYouTomorrow:
            await seeYouTomorrow()
        case .allTasted:
            await celebrateAllTasted()
        }
        try? await Task.sleep(for: .milliseconds(300))
    }

    /// 棚に新しい食べ物が出た: 「？」の場所に跳ねて出てきて光り、選んでいるものがそれに替わる。
    /// 次に雪・空をタップすると、その食べ物が落ちる（あげるのは子どもの手のまま。オーナーが 12-05 に選択）
    private func revealFood(_ food: Shigusa) async {
        haptic.impactOccurred()
        sound.chirp(.happy)
        withAnimation(.spring(response: 0.25, dampingFraction: 0.55)) {
            revealingFood = food
            selection = .food(food)
        }
        try? await Task.sleep(for: .milliseconds(1100))
        revealingFood = nil
    }

    /// 12 個そろった（最後の 1 つを初めてあげた）お祝い: ホームにハートが舞う（図鑑のお祝いと同じ絵）
    private func celebrateAllTasted() async {
        let colors: [Color] = [heartPink, Color(red: 1.0, green: 0.62, blue: 0.68), Color(red: 1.0, green: 0.78, blue: 0.3)]
        sound.chirp(.song)
        for i in 0..<14 {
            addSymbol("heart.fill", color: colors[i % colors.count], size: 34,
                      x: CGFloat.random(in: 30...max(30, canvas.width - 30)),
                      y: CGFloat.random(in: canvas.height * 0.55...canvas.height * 0.9),
                      rise: 260, duration: 2.2, lifetime: 2.4)
            try? await Task.sleep(for: .milliseconds(120))
        }
        try? await Task.sleep(for: .milliseconds(1600))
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

    /// しぐさを演じる。`short` は 2 回目から（目安 1 秒前後）、そうでなければ v1 の長さ。
    private func play(_ shigusa: Shigusa, short: Bool) async {
        switch shigusa {
        case .preen: await preen(short: short)
        case .nap: await nap(short: short)
        case .snowPlay: await snowPlay(short: short)
        case .hideBerry: await hideBerry(short: short)
        case .puffUp: await puffUp(short: short)
        case .spin: await spinAround(short: short)
        case .sing: await sing(short: short)
        case .callFriend: await callFriend(short: short)
        case .stretch: await stretch(short: short)
        case .bathe: await bathe(short: short)
        case .dance: await dance(short: short)
        case .hiccup: await hiccup(short: short)
        }
    }

    /// 羽づくろい: 首をかしげて羽をつつく
    private func preen(short: Bool) async {
        withAnimation(.easeInOut(duration: 0.3)) {
            tilt = -10
            face.eyesClosed = true
        }
        for _ in 0..<(short ? 2 : 4) {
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
    private func nap(short: Bool) async {
        withAnimation(.easeInOut(duration: 0.5)) {
            face.eyesClosed = true
            squishX = 1.06
            squishY = 0.9
        }
        for _ in 0..<(short ? 1 : 3) {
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
    private func snowPlay(short: Bool) async {
        for _ in 0..<(short ? 2 : 3) {
            for _ in 0..<3 {
                addSymbol("snowflake", color: Color(red: 0.55, green: 0.75, blue: 0.95), size: 20,
                          x: centerX + birdX + CGFloat.random(in: -birdSize * 0.6...birdSize * 0.6), y: groundY)
            }
            await jump(height: 0.3)
            try? await Task.sleep(for: .milliseconds(150))
        }
        sound.chirp(.happy)
    }

    /// 木の実を隠す: 足もとにどんぐりを置いて、雪に埋める
    private func hideBerry(short: Bool) async {
        let spot = CGPoint(x: centerX + birdX + facing * birdSize * 0.55, y: groundY - 8)
        let pecks = short ? 1 : 3
        hiddenBerrySink = 0
        hiddenBerry = spot
        try? await Task.sleep(for: .milliseconds(short ? 200 : 400))
        for _ in 0..<pecks {
            withAnimation(.easeOut(duration: 0.12)) { tilt = Double(facing) * 18 }
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.easeIn(duration: 0.12)) {
                tilt = 0
                hiddenBerrySink += birdSize * 0.18 / CGFloat(pecks)
            }
            try? await Task.sleep(for: .milliseconds(250))
        }
        withAnimation(.easeIn(duration: 0.3)) { hiddenBerrySink = birdSize * 0.24 }
        try? await Task.sleep(for: .milliseconds(350))
        hiddenBerry = nil
        withAnimation(.spring) { face.blush = true }
        sound.chirp(.happy)
        try? await Task.sleep(for: .milliseconds(short ? 250 : 600))
        withAnimation(.easeOut) { face.blush = false }
    }

    /// ふくらむ: まんまるにふくらむ
    private func puffUp(short: Bool) async {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) {
            puff = 1.4
            face.eyesClosed = true
        }
        try? await Task.sleep(for: .milliseconds(short ? 600 : 1200))
        withAnimation(.spring(response: 0.4, dampingFraction: 0.45)) {
            puff = 1
            face.eyesClosed = false
        }
        sound.chirp()
        try? await Task.sleep(for: .milliseconds(400))
    }

    /// くるっと回る
    private func spinAround(short: Bool) async {
        if !short { await jump(height: 0.15) }
        withAnimation(.easeInOut(duration: short ? 0.6 : 0.8)) { spin += 360 }
        try? await Task.sleep(for: .milliseconds(short ? 650 : 850))
        sound.chirp(.happy)
        await jump(height: 0.15)
    }

    /// 歌う: くちばしを開けて音符が出る
    private func sing(short: Bool) async {
        sound.chirp(.song)
        for i in 0..<(short ? 3 : 5) {
            withAnimation(.easeOut(duration: 0.12)) { face.mouthOpen = true }
            addSymbol(i.isMultiple(of: 2) ? "music.note" : "music.quarternote.3", color: .teal, size: 24,
                      x: centerX + birdX + birdSize * 0.3, y: birdTop + 20)
            try? await Task.sleep(for: .milliseconds(220))
            withAnimation(.easeIn(duration: 0.12)) { face.mouthOpen = false }
            try? await Task.sleep(for: .milliseconds(180))
        }
    }

    /// 仲間を呼ぶ声: 鳴くと、空を仲間が飛んでいく
    private func callFriend(short: Bool) async {
        for _ in 0..<(short ? 1 : 2) {
            withAnimation(.easeOut(duration: 0.1)) { face.mouthOpen = true }
            sound.chirp()
            try? await Task.sleep(for: .milliseconds(250))
            withAnimation(.easeIn(duration: 0.1)) { face.mouthOpen = false }
            try? await Task.sleep(for: .milliseconds(short ? 100 : 300))
        }
        let flight = short ? 1.2 : 2.0
        friendsX = -80
        try? await Task.sleep(for: .milliseconds(50))
        withAnimation(.easeInOut(duration: flight)) { friendsX = canvas.width + 80 }
        sound.chirp(.happy, volume: 0.25)
        try? await Task.sleep(for: .seconds(flight + 0.05))
        friendsX = nil
        sound.chirp(.happy)
    }

    /// のびをする: 目をつぶって、羽を上げながら上へ ぐーっとのびる。ふっと戻る
    private func stretch(short: Bool) async {
        withAnimation(.easeInOut(duration: short ? 0.4 : 0.7)) {
            squishX = 0.86
            squishY = 1.24
            wingAngle = -80
            face.eyesClosed = true
            face.mouthOpen = true
        }
        try? await Task.sleep(for: .milliseconds(short ? 450 : 750))
        if !short {
            // のびきったところで、ぷるぷる
            for i in 0..<4 {
                withAnimation(.easeInOut(duration: 0.08)) { tilt = i.isMultiple(of: 2) ? 3 : -3 }
                try? await Task.sleep(for: .milliseconds(90))
            }
        }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.45)) {
            squishX = 1
            squishY = 1
            tilt = 0
            wingAngle = -28
            face.mouthOpen = false
        }
        try? await Task.sleep(for: .milliseconds(250))
        withAnimation(.easeOut(duration: 0.2)) { face.eyesClosed = false }
        sound.chirp()
        try? await Task.sleep(for: .milliseconds(short ? 150 : 400))
    }

    /// 水あび: ぶるぶるっと体をふって、しずくが飛ぶ。最後にふわっとふくらんで乾かす
    private func bathe(short: Bool) async {
        let water = Color(red: 0.38, green: 0.68, blue: 0.96)
        for round in 0..<(short ? 1 : 3) {
            for side in [-1.0, 1.0, -1.0, 1.0] {
                withAnimation(.easeInOut(duration: 0.07)) {
                    tilt = side * 10
                    wingAngle = side < 0 ? -50 : -15
                }
                try? await Task.sleep(for: .milliseconds(75))
            }
            for _ in 0..<3 {
                addSymbol("drop.fill", color: water, size: 18,
                          x: centerX + birdX + CGFloat.random(in: -birdSize * 0.65...birdSize * 0.65),
                          y: groundY - birdSize * CGFloat.random(in: 0.3...0.8))
            }
            withAnimation(.easeOut(duration: 0.1)) { tilt = 0 }
            if round == 0 { sound.chirp() }
            try? await Task.sleep(for: .milliseconds(short ? 80 : 200))
        }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) {
            wingAngle = -28
            puff = 1.18
            face.eyesClosed = true
        }
        try? await Task.sleep(for: .milliseconds(short ? 350 : 700))
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            puff = 1
            face.eyesClosed = false
        }
        sound.chirp(.happy)
        try? await Task.sleep(for: .milliseconds(short ? 150 : 300))
    }

    /// おどる: 左右に小さくステップしながら、からだを傾けて羽をふる（くるっと回るとは違い、横にゆれる）
    private func dance(short: Bool) async {
        let home = birdX
        let step = birdSize * 0.12
        sound.chirp(.happy)
        for beat in 0..<(short ? 2 : 6) {
            let side: CGFloat = beat.isMultiple(of: 2) ? 1 : -1
            withAnimation(.easeOut(duration: 0.14)) {
                birdX = BirdLayout.clampedBirdX(home + side * step, width: canvas.width, birdSize: birdSize)
                hop = -birdSize * 0.1
                tilt = Double(side) * 14
                wingAngle = -50
            }
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.easeIn(duration: 0.14)) {
                hop = 0
                wingAngle = -20
            }
            try? await Task.sleep(for: .milliseconds(170))
            if beat.isMultiple(of: 2) {
                addSymbol("music.note", color: heartPink, size: 22,
                          x: centerX + birdX + side * birdSize * 0.4, y: birdTop + 10)
            }
        }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            birdX = home
            tilt = 0
            wingAngle = -28
        }
        try? await Task.sleep(for: .milliseconds(short ? 150 : 350))
    }

    /// しゃっくり: 「ひっく」と、ふいに小さく跳ねて、くちから あわが出る。最後にてれる
    private func hiccup(short: Bool) async {
        let waits = short ? [250] : [350, 700, 450]
        for wait in waits {
            try? await Task.sleep(for: .milliseconds(wait))
            withAnimation(.spring(response: 0.12, dampingFraction: 0.4)) {
                hop = -birdSize * 0.12
                squishX = 0.94
                squishY = 1.1
                face.mouthOpen = true
            }
            sound.chirp(.hiccup)
            addSymbol("circle", color: Color(red: 0.55, green: 0.78, blue: 0.98), size: 16,
                      x: centerX + birdX + facing * birdSize * 0.2, y: birdTop + birdSize * 0.3)
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) {
                hop = 0
                squishX = 1
                squishY = 1
                face.mouthOpen = false
            }
        }
        withAnimation(.easeOut(duration: 0.2)) { face.blush = true }
        try? await Task.sleep(for: .milliseconds(short ? 500 : 800))
        withAnimation(.easeOut(duration: 0.5)) { face.blush = false }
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

    private func addSymbol(_ systemName: String, color: Color, size: CGFloat = 26, x: CGFloat, y: CGFloat,
                           rise: CGFloat = 70, duration: Double = 1.2, lifetime: Double = 1.3) {
        let symbol = FloatingSymbol(x: x, y: y, systemName: systemName, color: color, size: size, rise: rise, duration: duration)
        symbols.append(symbol)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(lifetime))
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
    let rise: CGFloat
    let duration: Double
}

#Preview {
    HomeView(model: ZukanModel(store: ZukanStore(fileURL: FileManager.default.temporaryDirectory.appending(path: "preview.json"))))
}
