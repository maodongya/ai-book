import Foundation

/// Mac 版：把包内 SeedBooks 装进 Application Support，并在空文稿时打开第一本。
enum MacBundledBooks {
    static func booksDirectory() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("AIBook/Books", isDirectory: true)
    }

    static func installIfNeeded(viewModel: ReadingViewModel) {
        let trimmed = viewModel.fileContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty else { return }
        guard let seed = BookSeedLibrary.bundledRoot() else { return }
        let dest = booksDirectory()
        guard let preferred = try? BookSeedLibrary.install(from: seed, into: dest),
              let book = preferred
        else { return }
        viewModel.document.openDocument(at: book)
    }
}