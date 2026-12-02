import SwiftUI
import UIKit

/// 阅读页正文。用 TextKit 同款属性绘制，避免 SwiftUI `Text` 换行与分页不一致。
struct IOSReadingPagedText: UIViewRepresentable {
    let text: String
    let typography: BookStyleTypography
    let ink: UIColor
    /// 与分页宽度一致的可排字宽度。
    let layoutWidth: CGFloat

    func makeUIView(context: Context) -> IOSReadingTextView {
        let view = IOSReadingTextView()
        view.isEditable = false
        view.isSelectable = false
        view.isScrollEnabled = false
        IOSBodyText.prepare(view)
        return view
    }

    func updateUIView(_ uiView: IOSReadingTextView, context: Context) {
        uiView.layoutWidth = layoutWidth
        IOSBodyText.applyTypography(to: uiView, text: text, typography: typography, ink: ink)
        IOSBodyText.updateContainerWidth(uiView, width: layoutWidth > 1 ? layoutWidth : uiView.bounds.width)
        uiView.invalidateIntrinsicContentSize()
        uiView.setNeedsLayout()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: IOSReadingTextView, context: Context) -> CGSize? {
        let width = layoutWidth > 1 ? layoutWidth : (proposal.width ?? 0)
        guard width > 1 else { return nil }
        let height = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
        return CGSize(width: width, height: height)
    }
}

/// 宽度由 `layoutWidth` 或父视图决定，避免 intrinsic 宽度挤成窄栏。
final class IOSReadingTextView: UITextView {
    var layoutWidth: CGFloat = 0

    override var intrinsicContentSize: CGSize {
        let width = resolvedWidth
        guard width > 1 else { return super.intrinsicContentSize }
        let height = sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
        return CGSize(width: width, height: max(1, ceil(height)))
    }

    private var resolvedWidth: CGFloat {
        if layoutWidth > 1 { return layoutWidth }
        if bounds.width > 1 { return bounds.width }
        return 0
    }

    private var lastLaidOutWidth: CGFloat = 0

    override func layoutSubviews() {
        let width = resolvedWidth
        if width > 1, abs(width - lastLaidOutWidth) > 0.5 {
            lastLaidOutWidth = width
            IOSBodyText.updateContainerWidth(self, width: width)
        }
        super.layoutSubviews()
    }
}