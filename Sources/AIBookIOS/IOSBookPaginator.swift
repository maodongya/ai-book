import UIKit

/// iOS 阅读分页。`contentSize` 已是扣除边距后的可排字区域（见 `IOSReadingMetrics`）。
enum IOSBookPaginator {
    static var paragraphSpacing: CGFloat { IOSLayout.bookParagraphSpacing }

    struct Page: Equatable {
        let text: String
        let range: NSRange
    }

    /// 与分页、屏上正文共用一套排版属性。
    static func readingAttributes(typography: BookStyleTypography, textColor: UIColor) -> [NSAttributedString.Key: Any] {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = typography.readingLineSpacing
        paragraphStyle.paragraphSpacing = paragraphSpacing
        let size = IOSLayout.effectiveReadingFontSize(typography.readingSize)
        return [
            .font: typography.uiFont(size: size),
            .paragraphStyle: paragraphStyle,
            .foregroundColor: textColor,
        ]
    }

    static func attributedPageText(
        _ pageText: String,
        typography: BookStyleTypography,
        textColor: UIColor
    ) -> NSAttributedString {
        NSAttributedString(string: pageText, attributes: readingAttributes(typography: typography, textColor: textColor))
    }

    static func paginate(text: String, contentSize: CGSize, typography: BookStyleTypography) -> [Page] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [Page(text: "", range: NSRange(location: 0, length: 0))] }

        let containerSize = CGSize(width: max(1, contentSize.width), height: max(1, contentSize.height))

        let attributes = readingAttributes(typography: typography, textColor: .label)

        let storage = NSTextStorage(string: trimmed, attributes: attributes)
        let layoutManager = NSLayoutManager()
        storage.addLayoutManager(layoutManager)

        var pages: [Page] = []
        var glyphIndex = 0
        let totalGlyphs = layoutManager.numberOfGlyphs

        while glyphIndex < totalGlyphs {
            let container = NSTextContainer(size: containerSize)
            container.lineFragmentPadding = 0
            layoutManager.addTextContainer(container)
            layoutManager.ensureLayout(for: container)

            let glyphRange = layoutManager.glyphRange(for: container)
            guard glyphRange.length > 0 else { break }

            let characterRange = layoutManager.characterRange(forGlyphRange: glyphRange, actualGlyphRange: nil)
            let pageText = (trimmed as NSString).substring(with: characterRange)
            pages.append(Page(text: pageText, range: characterRange))

            glyphIndex = NSMaxRange(glyphRange)
        }

        if pages.isEmpty {
            let range = NSRange(location: 0, length: (trimmed as NSString).length)
            return [Page(text: trimmed, range: range)]
        }
        return pages
    }
}