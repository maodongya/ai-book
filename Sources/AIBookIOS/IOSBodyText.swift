import UIKit

/// 原文编辑与沉浸阅读共用正文样式与 UITextView 基线配置。
enum IOSBodyText {
    static func prepare(_ textView: UITextView) {
        textView.backgroundColor = .clear
        textView.textContainerInset = .zero
        textView.textContainer.lineFragmentPadding = 0
        textView.textContainer.lineBreakMode = .byWordWrapping
        textView.textContainer.widthTracksTextView = true
        textView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        textView.setContentHuggingPriority(.defaultLow, for: .horizontal)
    }

    static func applyTypography(
        to textView: UITextView,
        text: String,
        typography: BookStyleTypography,
        ink: UIColor
    ) {
        let attributes = IOSBookPaginator.readingAttributes(typography: typography, textColor: ink)
        textView.typingAttributes = attributes
        textView.attributedText = IOSBookPaginator.attributedPageText(text, typography: typography, textColor: ink)
    }

    /// 更新容器宽度，保证 iPad 上按屏宽换行。
    static func updateContainerWidth(_ textView: UITextView, width: CGFloat) {
        guard width > 1 else { return }
        textView.textContainer.widthTracksTextView = true
        textView.textContainer.size = CGSize(width: width, height: .greatestFiniteMagnitude)
    }
}