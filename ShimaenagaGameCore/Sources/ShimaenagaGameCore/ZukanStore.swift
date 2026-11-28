//
//  ZukanStore.swift
//  ShimaenagaGameCore
//

import Foundation

/// 図鑑の進み具合を JSON ファイル 1 つに読み書きする。
public struct ZukanStore: Sendable {
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// ファイルがない・読めない・壊れているときは最初の状態を返す（落とさない）。
    public func load() -> ZukanState {
        guard let data = try? Data(contentsOf: fileURL),
              let state = try? JSONDecoder().decode(ZukanState.self, from: data) else {
            return .initial
        }
        return state
    }

    public func save(_ state: ZukanState) throws {
        let data = try JSONEncoder().encode(state)
        try data.write(to: fileURL, options: .atomic)
    }

    /// Application Support の `zukan.json`。ディレクトリがなければ作る。
    public static func defaultFileURL() throws -> URL {
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        return directory.appending(path: "zukan.json")
    }
}
