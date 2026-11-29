import SwiftUI
import UIKit

/// 设置页排版实时预览，与原文/阅读共用 `IOSBodyText` 管线。
struct IOSTypographyPreviewText: UIViewRepresentable {
    let text: String
    let typography: BookStyleTypography
    let ink: UIColor
    let layoutWidth: CGFloat

    func makeUIView(context: Context) -> IOSSourceTextView {
        let view = IOSSourceTextView()
        view.isEditable = false
        view.isSelectable = false
        view.isScrollEnabled = false
        IOSBodyText.prepare(view)
        IOSBodyText.applyTypography(to: view, text: text, typography: typography, ink: ink)
        IOSBodyText.updateContainerWidth(view, width: layoutWidth)
        return view
    }

    func updateUIView(_ uiView: IOSSourceTextView, context: Context) {
        IOSBodyText.applyTypography(to: uiView, text: text, typography: typography, ink: ink)
        IOSBodyText.updateContainerWidth(uiView, width: layoutWidth)
    }
}

/// 字号/字体旁预览卡片。
struct IOSTypographyPreviewPanel: View {
    @ObservedObject var styleManager: BookStyleManager

    var body: some View {
        let _ = styleManager.revision
        VStack(alignment: .leading, spacing: 8) {
            Text(BookL10n.string("ios.settings.typographyPreview"))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(IOSPaper.inkMuted)
            GeometryReader { geo in
                let width = max(1, geo.size.width)
                IOSTypographyPreviewText(
                    text: BookL10n.string("ios.settings.typographyPreviewSample"),
                    typography: styleManager.tokens.typography,
                    ink: IOSPaper.uiInk,
                    layoutWidth: width
                )
                .frame(width: width, height: geo.size.height, alignment: .topLeading)
            }
            .frame(height: IOSLayout.typographyPreviewHeight)
            .padding(.horizontal, IOSLayout.bodyHorizontalPadding(isSplitColumn: true))
            .padding(.vertical, IOSLayout.bodyTextTopPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(IOSPaper.page)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(IOSPaper.panelBorder, lineWidth: 1)
            }
            .accessibilityIdentifier("ios.settings.typographyPreview")
        }
    }
}