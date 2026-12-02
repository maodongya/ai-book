import Foundation

/// iOS 文稿库入口；逻辑在 `BookSeedLibrary`。
enum IOSSeedLibrary {
    static let folderName = BookSeedLibrary.folderName

    static func bundledRoot(bundle: Bundle = .main) -> URL? {
        BookSeedLibrary.bundledRoot(bundle: bundle)
    }

    static func install(from seed: URL, into documents: URL, fileManager: FileManager = .default) throws -> URL? {
        try BookSeedLibrary.install(from: seed, into: documents, fileManager: fileManager)
    }

    static func preferred(in files: [URL]) -> URL? {
        BookSeedLibrary.preferred(in: files)
    }

    static func libraryEntries(in folder: URL, fileManager: FileManager = .default) -> [URL] {
        BookSeedLibrary.libraryEntries(in: folder, fileManager: fileManager)
    }

    static func bookFiles(under root: URL, fileManager: FileManager = .default) -> [URL] {
        BookSeedLibrary.bookFiles(under: root, fileManager: fileManager)
    }

    static func isDirectory(_ url: URL, fileManager: FileManager = .default) -> Bool {
        BookSeedLibrary.isDirectory(url, fileManager: fileManager)
    }

    static func relativePath(of file: URL, under root: URL) -> String {
        BookSeedLibrary.relativePath(of: file, under: root)
    }
}