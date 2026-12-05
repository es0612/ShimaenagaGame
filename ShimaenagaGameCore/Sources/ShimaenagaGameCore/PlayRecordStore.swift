//
//  PlayRecordStore.swift
//  ShimaenagaGameCore
//

import Foundation

/// 遊びの記録を `playlog.jsonl`（1 行 1 つの JSON）に 30 日分だけ残す。
public struct PlayRecordStore: Sendable {
    public let fileURL: URL

    /// 残す日数。この日数ちょうどの行は残す。
    private static let keepSeconds: TimeInterval = 30 * 86_400

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// 今の行を読み、30 日より前の行を除いて、新しい行を末尾に足して書く。
    /// 読めない行は消さずにそのまま残す。`start` が `now` より未来の行（時計を戻された）も消さない。
    /// ファイルがあるのに読めないときは、書き足さずに投げる（前の記録を消さないため）。
    /// 書けなかったときも投げる（呼び出し側がログに残す）。
    public func append(_ record: PlayRecord, now: Date) throws {
        let decoder = PlayRecord.decoder()
        var kept: [String] = []
        for line in try currentLines() {
            if let existing = try? decoder.decode(PlayRecord.self, from: Data(line.utf8)),
               now.timeIntervalSince(existing.start) > Self.keepSeconds {
                continue
            }
            kept.append(line)
        }
        let encoded = try PlayRecord.encoder().encode(record)
        kept.append(String(decoding: encoded, as: UTF8.self))
        let text = kept.map { $0 + "\n" }.joined()
        try Data(text.utf8).write(to: fileURL, options: .atomic)
    }

    /// 読める行だけを古い順に返す。ファイルが無い・読めない行があっても落とさない。
    public func load() -> [PlayRecord] {
        let decoder = PlayRecord.decoder()
        return ((try? currentLines()) ?? []).compactMap { try? decoder.decode(PlayRecord.self, from: Data($0.utf8)) }
    }

    /// 書き出すファイル。まだ記録が無いときは nil。
    public func exportURL() -> URL? {
        FileManager.default.fileExists(atPath: fileURL.path(percentEncoded: false)) ? fileURL : nil
    }

    /// Application Support の `playlog.jsonl`。ディレクトリがなければ作る。
    public static func defaultFileURL() throws -> URL {
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        return directory.appending(path: "playlog.jsonl")
    }

    /// 空でない行を、書かれた順に返す。ファイルが無ければ空。あるのに読めなければ投げる。
    private func currentLines() throws -> [String] {
        guard FileManager.default.fileExists(atPath: fileURL.path(percentEncoded: false)) else { return [] }
        let data = try Data(contentsOf: fileURL)
        return String(decoding: data, as: UTF8.self)
            .split(whereSeparator: \.isNewline)
            .map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }
}
