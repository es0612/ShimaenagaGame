import Foundation
import Testing
@testable import ShimaenagaGameCore

@Suite("遊びの記録のファイル")
struct PlayRecordStoreTests {

    private static let day: TimeInterval = 86_400
    private static let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func temporaryStore() throws -> PlayRecordStore {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "playrecord-store-tests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return PlayRecordStore(fileURL: directory.appending(path: "playlog.jsonl"))
    }

    private func record(start: Date, seconds: Int = 60) -> PlayRecord {
        PlayRecord(tally: PlayTally(), start: start, seconds: seconds, build: "4", shelf: 3, tasted: 1, v1Backup: false)
    }

    @Test("追記しても前の行が残り、古い順に読める")
    func appendKeepsEarlierLines() throws {
        let store = try temporaryStore()
        let first = record(start: Self.t0, seconds: 10)
        let second = record(start: Self.t0.addingTimeInterval(60), seconds: 20)
        try store.append(first, now: Self.t0)
        try store.append(second, now: Self.t0.addingTimeInterval(60))
        #expect(store.load() == [first, second])
    }

    @Test("30 日ちょうどまでは残し、31 日で消える")
    func thirtyDayBoundary() throws {
        let store = try temporaryStore()
        let first = record(start: Self.t0, seconds: 1)
        try store.append(first, now: Self.t0)
        let second = record(start: Self.t0.addingTimeInterval(29 * Self.day), seconds: 2)
        try store.append(second, now: Self.t0.addingTimeInterval(29 * Self.day))
        #expect(store.load().first == first)
        let third = record(start: Self.t0.addingTimeInterval(30 * Self.day), seconds: 3)
        try store.append(third, now: Self.t0.addingTimeInterval(30 * Self.day))
        #expect(store.load() == [first, second, third])
        let fourth = record(start: Self.t0.addingTimeInterval(31 * Self.day), seconds: 4)
        try store.append(fourth, now: Self.t0.addingTimeInterval(31 * Self.day))
        #expect(store.load() == [second, third, fourth])
    }

    @Test("追記の時刻より未来の行（時計を戻された）は消さない")
    func futureStartIsKept() throws {
        let store = try temporaryStore()
        let future = record(start: Self.t0.addingTimeInterval(10 * Self.day), seconds: 1)
        try store.append(future, now: Self.t0.addingTimeInterval(10 * Self.day))
        let later = record(start: Self.t0, seconds: 2)
        try store.append(later, now: Self.t0)
        #expect(store.load() == [future, later])

        // 時計がその先まで進んだら、未来だった行も 30 日を過ぎて消える（古い `later` も同じく消え、新しい行だけ残る）
        let end = future.start.addingTimeInterval(31 * Self.day)
        let newest = record(start: end, seconds: 3)
        try store.append(newest, now: end)
        #expect(store.load() == [newest])
    }

    @Test("既にあるファイルが読めないときは書き足さず投げ、前の記録を消さない")
    func readFailureDoesNotWipeHistory() throws {
        let store = try temporaryStore()
        let first = record(start: Self.t0, seconds: 1)
        let second = record(start: Self.t0.addingTimeInterval(60), seconds: 2)
        try store.append(first, now: Self.t0)
        try store.append(second, now: Self.t0.addingTimeInterval(60))

        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: store.fileURL.path)
        // 期待が外れても権限は必ず戻す
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: store.fileURL.path) }
        #expect(throws: (any Error).self) {
            try store.append(record(start: Self.t0.addingTimeInterval(120), seconds: 3), now: Self.t0.addingTimeInterval(120))
        }
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: store.fileURL.path)
        #expect(store.load() == [first, second])
    }

    @Test("読めない行は読み込みでは飛ばし、追記しても消さずに残す")
    func unreadableLineIsSkippedAndKept() throws {
        let store = try temporaryStore()
        let good1 = record(start: Self.t0, seconds: 1)
        let good2 = record(start: Self.t0, seconds: 2)
        let encoder = PlayRecord.encoder()
        var text = ""
        text += String(decoding: try encoder.encode(good1), as: UTF8.self) + "\n"
        text += "{broken\n"
        text += String(decoding: try encoder.encode(good2), as: UTF8.self) + "\n"
        try Data(text.utf8).write(to: store.fileURL)
        #expect(store.load() == [good1, good2])

        let good3 = record(start: Self.t0, seconds: 3)
        try store.append(good3, now: Self.t0)
        let lines = try String(contentsOf: store.fileURL, encoding: .utf8)
            .split(separator: "\n").map(String.init)
        #expect(lines.contains("{broken"))
        #expect(store.load() == [good1, good2, good3])
    }

    @Test("ファイルが無くても読めて（空）、1 回の追記で 1 件になる")
    func startsWithoutFile() throws {
        let store = try temporaryStore()
        #expect(store.load() == [])
        try store.append(record(start: Self.t0), now: Self.t0)
        #expect(store.load().count == 1)
    }

    @Test("書き出し先は、ファイルが無いとき nil・あるとき fileURL")
    func exportURLIsNilWithoutFile() throws {
        let store = try temporaryStore()
        #expect(store.exportURL() == nil)
        try store.append(record(start: Self.t0), now: Self.t0)
        #expect(store.exportURL() == store.fileURL)
    }

    @Test("1 行 1 つの JSON で、末尾は改行")
    func fileIsJSONLines() throws {
        let store = try temporaryStore()
        try store.append(record(start: Self.t0, seconds: 1), now: Self.t0)
        try store.append(record(start: Self.t0, seconds: 2), now: Self.t0)
        let text = try String(contentsOf: store.fileURL, encoding: .utf8)
        #expect(text.hasSuffix("\n"))
        let lines = text.split(separator: "\n", omittingEmptySubsequences: true)
        #expect(lines.count == 2)
        for line in lines {
            _ = try PlayRecord.decoder().decode(PlayRecord.self, from: Data(line.utf8))
        }
    }
}
