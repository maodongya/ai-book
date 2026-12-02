import Foundation

/// 安装包内的初始书籍（`Resources/SeedBooks`）。iOS / Mac 共用。
enum BookSeedLibrary {
    static let folderName = "SeedBooks"
    private static let bookExtensions: Set<String> = ["txt", "aibook"]

    static func bundledRoot(bundle: Bundle = .main) -> URL? {
        guard let resources = bundle.resourceURL else { return nil }
        let root = resources.appendingPathComponent(folderName, isDirectory: true)
        guard FileManager.default.fileExists(atPath: root.path) else { return nil }
        return root
    }

    /// 将种子书按相对路径拷入目标文稿目录；已存在的不覆盖。
    static func install(from seed: URL, into documents: URL, fileManager: FileManager = .default) throws -> URL? {
        var destinations: [URL] = []
        for book in bookFiles(under: seed, fileManager: fileManager) {
            let destination = documents.appendingPathComponent(relativePath(of: book, under: seed))
            if !fileManager.fileExists(atPath: destination.path) {
                try fileManager.createDirectory(
                    at: destination.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )
                try fileManager.copyItem(at: book, to: destination)
            }
            destinations.append(destination)
        }
        return preferred(in: destinations)
    }

    static func preferred(in files: [URL]) -> URL? {
        let sorted = files.sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
        if let bundle = sorted.first(where: { $0.pathExtension.lowercased() == "aibook" }) {
            return bundle
        }
        return sorted.first
    }

    static func libraryEntries(in folder: URL, fileManager: FileManager = .default) -> [URL] {
        let children = (try? fileManager.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )) ?? []
        let kept = children.filter { url in
            if isDirectory(url, fileManager: fileManager) { return true }
            return bookExtensions.contains(url.pathExtension.lowercased())
        }
        return kept.sorted { lhs, rhs in
            let leftDirectory = isDirectory(lhs, fileManager: fileManager)
            let rightDirectory = isDirectory(rhs, fileManager: fileManager)
            if leftDirectory != rightDirectory { return leftDirectory }
            return lhs.lastPathComponent.localizedStandardCompare(rhs.lastPathComponent) == .orderedAscending
        }
    }

    static func bookFiles(under root: URL, fileManager: FileManager = .default) -> [URL] {
        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        var files: [URL] = []
        for case let url as URL in enumerator {
            guard bookExtensions.contains(url.pathExtension.lowercased()) else { continue }
            files.append(url)
        }
        return files.sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
    }

    static func isDirectory(_ url: URL, fileManager: FileManager = .default) -> Bool {
        var directory: ObjCBool = false
        return fileManager.fileExists(atPath: url.path, isDirectory: &directory) && directory.boolValue
    }

    static func relativePath(of file: URL, under root: URL) -> String {
        let rootPath = root.standardizedFileURL.path
        let filePath = file.standardizedFileURL.path
        let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
        guard filePath.hasPrefix(prefix) else { return file.lastPathComponent }
        return String(filePath.dropFirst(prefix.count))
    }
}