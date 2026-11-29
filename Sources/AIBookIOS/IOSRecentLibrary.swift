import Foundation

/// 文稿内最近打开的书（阶段 C2）。
enum IOSRecentLibrary {
    static let storageKey = "aiBook.ios.recentBookPaths"
    static let maxEntries = 12

    private struct Record: Codable, Equatable {
        let path: String
        let lastOpened: TimeInterval
    }

    static func recordOpenedBook(at url: URL) {
        var records = load()
        records.removeAll { $0.path == url.path }
        records.insert(Record(path: url.path, lastOpened: Date().timeIntervalSince1970), at: 0)
        if records.count > maxEntries {
            records = Array(records.prefix(maxEntries))
        }
        save(records)
    }

    static func resolvedURLs(fileManager: FileManager = .default) -> [URL] {
        load()
            .sorted { $0.lastOpened > $1.lastOpened }
            .compactMap { URL(fileURLWithPath: $0.path, isDirectory: false) }
            .filter { fileManager.fileExists(atPath: $0.path) }
    }

    private static func load() -> [Record] {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([Record].self, from: data) else {
            return []
        }
        return decoded
    }

    private static func save(_ records: [Record]) {
        guard let data = try? JSONEncoder().encode(records) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }
}