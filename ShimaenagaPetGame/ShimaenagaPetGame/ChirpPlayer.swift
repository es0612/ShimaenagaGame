//
//  ChirpPlayer.swift
//  ShimaenagaPetGame
//
//  音声ファイルを持たないので、その場で合成した短いさえずりを鳴らす。
//

import AVFoundation

@MainActor
final class ChirpPlayer {
    enum Kind {
        case plain
        case happy
        case song
        case sleepy
        /// しゃっくりの「ひっく」（短く高い 1 音）
        case hiccup
    }

    private var players: [AVAudioPlayer] = []

    init() {
        // .ambient は消音スイッチに従い、ほかのアプリの音とも重ねて鳴る（オーナーの決定 2026-12-19）
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func chirp(_ kind: Kind = .plain, volume: Float = 0.5) {
        guard let player = try? AVAudioPlayer(data: Self.wav(notes: Self.notes(for: kind))) else { return }
        player.volume = volume
        player.play()
        players.removeAll { !$0.isPlaying }
        players.append(player)
    }

    private static func notes(for kind: Kind) -> [(Double, Double)] {
        switch kind {
        case .plain: [(3200, 4300)]
        case .happy: [(3000, 3900), (3400, 4400), (3800, 4800)]
        case .song: [(2800, 3600), (3600, 3200), (3200, 4200), (4200, 3800), (3000, 4600)]
        case .sleepy: [(2600, 2000)]
        case .hiccup: [(4600, 5600)]
        }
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
