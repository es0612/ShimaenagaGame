//
//  ZukanStore.swift
//  ShimaenagaGameCore
//

import Foundation
import OSLog

/// 図鑑の進み具合を JSON ファイル 1 つに読み書きする。
public struct ZukanStore: Sendable {
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// ファイルがない・読めない・壊れているときは最初の状態を返す（落とさない）。
    /// 中身があるのにデコードできないときは、元のファイルを `zukan.unreadable-<日時>.json` に名前を変えて
    /// 残してから最初の状態を返す。次の保存で集めた図鑑を上書きして消さないため（#8）。
    /// v1 の形（`fed` が無い）で何か集めてあるファイルは、初めて読んだときに 1 回だけ `zukan.v1-backup.json` に控える。
    /// ビルド 1.0 (2) は v2 で足した食べ物を読めず図鑑を最初からにするので、戻したときに控えから戻せるようにする。
    public func load() -> ZukanState {
        load(now: Date())
    }

    func load(now: Date) -> ZukanState {
        guard let data = try? Data(contentsOf: fileURL) else {
            return .initial
        }
        guard let state = try? JSONDecoder().decode(ZukanState.self, from: data) else {
            moveUnreadableFileAside(now: now)
            return .initial
        }
        // 何も集めていない v1 のファイルは、守るものが無いので控えない。
        if state.fed == nil, !state.unlocked.isEmpty {
            backUpV1FileOnce(data)
        }
        return state
    }

    public func save(_ state: ZukanState) throws {
        let data = try JSONEncoder().encode(state)
        try data.write(to: fileURL, options: .atomic)
    }

    /// 読めなかったファイルを同じフォルダの `<名前>.unreadable-<日時>.json` に移す。毎回別の名前で残す。
    /// 移せなくても落とさない（そのときは以前と同じく、次の保存で上書きされる）。
    private func moveUnreadableFileAside(now: Date) {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let baseName = fileURL.deletingPathExtension().lastPathComponent
        let directory = fileURL.deletingLastPathComponent()
        var destination = directory.appending(path: "\(baseName).unreadable-\(formatter.string(from: now)).json")
        if FileManager.default.fileExists(atPath: destination.path(percentEncoded: false)) {
            destination = directory.appending(
                path: "\(baseName).unreadable-\(formatter.string(from: now))-\(UUID().uuidString).json"
            )
        }
        try? FileManager.default.moveItem(at: fileURL, to: destination)
    }

    /// 同じフォルダの `<名前>.v1-backup.json` に、読んだ中身をそのまま書く。もうあれば何もしない（上書きしない）。
    /// 書けなくても読み込みは止めない（ログに残すだけ）。
    private func backUpV1FileOnce(_ data: Data) {
        let backup = v1BackupURL
        guard !FileManager.default.fileExists(atPath: backup.path(percentEncoded: false)) else { return }
        do {
            try data.write(to: backup, options: .withoutOverwriting)
            Self.logger.notice("v1 backup saved")
        } catch {
            Self.logger.error("v1 backup failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// v1 の控え（同じフォルダの `<名前>.v1-backup.json`）の置き場所。
    private var v1BackupURL: URL {
        let baseName = fileURL.deletingPathExtension().lastPathComponent
        return fileURL.deletingLastPathComponent().appending(path: "\(baseName).v1-backup.json")
    }

    /// v1 の控え（`<名前>.v1-backup.json`）が同じフォルダにあるか。
    public var hasV1Backup: Bool {
        FileManager.default.fileExists(atPath: v1BackupURL.path(percentEncoded: false))
    }

    private static let logger = Logger(subsystem: "com.asapapalab.ShimaenagaPetGame", category: "store")

    /// Application Support の `zukan.json`。ディレクトリがなければ作る。
    public static func defaultFileURL() throws -> URL {
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        return directory.appending(path: "zukan.json")
    }
}
