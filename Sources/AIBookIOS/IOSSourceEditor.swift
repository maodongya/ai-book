import SwiftUI
import UIKit

/// 原文编辑器。选区变化交给页面，用来浮出讲解、翻译和朗读。
struct IOSSourceEditor: UIViewRepresentable {
    @Binding var text: String
    var typography: BookStyleTypography
    var ink: UIColor
    var onSelection: (String) -> Void

    func makeUIView(context: Context) -> IOSSourceTextView {
        let view = IOSSourceTextView()
        view.delegate = context.coordinator
        view.isEditable = true
        view.isSelectable = true
        view.isScrollEnabled = true
        view.showsVerticalScrollIndicator = true
        view.alwaysBounceVertical = true
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        IOSBodyText.prepare(view)
        IOSBodyText.applyTypography(to: view, text: text, typography: typography, ink: ink)
        return view
    }

    func updateUIView(_ uiView: IOSSourceTextView, context: Context) {
        context.coordinator.parent = self
        uiView.isScrollEnabled = true
        uiView.typingAttributes = IOSBookPaginator.readingAttributes(typography: typography, textColor: ink)
        let width = uiView.bounds.width
        if width > 1, abs(width - uiView.layoutWidth) > 0.5 {
            uiView.layoutWidth = width
            IOSBodyText.updateContainerWidth(uiView, width: width)
        }
        guard uiView.text != text else { return }
        IOSBodyText.applyTypography(to: uiView, text: text, typography: typography, ink: ink)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: IOSSourceEditor

        init(_ parent: IOSSourceEditor) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            guard let range = textView.selectedTextRange else {
                parent.onSelection("")
                return
            }
            parent.onSelection(textView.text(in: range) ?? "")
        }
    }
}

final class IOSSourceTextView: UITextView {
    var layoutWidth: CGFloat = 0
    private var lastLaidOutWidth: CGFloat = 0

    override func layoutSubviews() {
        let width = layoutWidth > 1 ? layoutWidth : bounds.width
        if width > 1, abs(width - lastLaidOutWidth) > 0.5 {
            lastLaidOutWidth = width
            IOSBodyText.updateContainerWidth(self, width: width)
        }
        super.layoutSubviews()
    }
}