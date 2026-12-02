import SwiftUI
import UIKit

/// 讲解等只读长文。与原文/阅读共用 `IOSBodyText` 排版，可纵向滚动。
struct IOSBodyScrollReader: UIViewRepresentable {
    let text: String
    let typography: BookStyleTypography
    let ink: UIColor

    func makeUIView(context: Context) -> IOSSourceTextView {
        let view = IOSSourceTextView()
        view.isEditable = false
        view.isSelectable = true
        view.isScrollEnabled = true
        view.alwaysBounceVertical = true
        IOSBodyText.prepare(view)
        IOSBodyText.applyTypography(to: view, text: text, typography: typography, ink: ink)
        return view
    }

    func updateUIView(_ uiView: IOSSourceTextView, context: Context) {
        uiView.typingAttributes = IOSBookPaginator.readingAttributes(typography: typography, textColor: ink)
        let width = uiView.bounds.width
        if width > 1 {
            uiView.layoutWidth = width
            IOSBodyText.updateContainerWidth(uiView, width: width)
        }
        guard uiView.text != text else { return }
        IOSBodyText.applyTypography(to: uiView, text: text, typography: typography, ink: ink)
    }
}

/// 译文等可编辑长文。排版与 `IOSSourceEditor` 一致，无选区回调。
struct IOSBodyScrollEditor: UIViewRepresentable {
    @Binding var text: String
    let typography: BookStyleTypography
    let ink: UIColor

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> IOSSourceTextView {
        let view = IOSSourceTextView()
        view.delegate = context.coordinator
        view.isEditable = true
        view.isSelectable = true
        view.isScrollEnabled = true
        view.alwaysBounceVertical = true
        IOSBodyText.prepare(view)
        IOSBodyText.applyTypography(to: view, text: text, typography: typography, ink: ink)
        return view
    }

    func updateUIView(_ uiView: IOSSourceTextView, context: Context) {
        context.coordinator.parent = self
        uiView.typingAttributes = IOSBookPaginator.readingAttributes(typography: typography, textColor: ink)
        let width = uiView.bounds.width
        if width > 1 {
            uiView.layoutWidth = width
            IOSBodyText.updateContainerWidth(uiView, width: width)
        }
        guard uiView.text != text else { return }
        IOSBodyText.applyTypography(to: uiView, text: text, typography: typography, ink: ink)
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: IOSBodyScrollEditor

        init(_ parent: IOSBodyScrollEditor) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
        }
    }
}