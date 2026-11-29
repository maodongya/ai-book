import SwiftUI

/// iPad 并排中线：可拖动调整左右栏比例（45–55%）。
struct IOSSplitGutter: View {
    let totalWidth: CGFloat
    @Binding var sourceFraction: CGFloat
    @State private var dragStartFraction: CGFloat?

    var body: some View {
        ZStack {
            Rectangle()
                .fill(IOSPaper.inkMuted.opacity(IOSLayout.splitGutterInkMutedOpacity))
                .frame(width: IOSLayout.splitGutterWidth)
        }
        .frame(width: IOSLayout.splitGutterHitWidth)
        .contentShape(Rectangle())
        .highPriorityGesture(dragGesture)
        .accessibilityIdentifier("ios.split.gutter")
        .accessibilityLabel(BookL10n.string("ios.split.gutter.accessibility"))
        .accessibilityValue(accessibilityPercent)
    }

    private var accessibilityPercent: String {
        "\(Int(sourceFraction * 100))%"
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if dragStartFraction == nil {
                    dragStartFraction = sourceFraction
                }
                guard let start = dragStartFraction else { return }
                let usable = usableSplitWidth
                guard usable > 1 else { return }
                let delta = value.translation.width / usable
                sourceFraction = IOSLayout.clampedSplitSourceFraction(start + delta)
            }
            .onEnded { _ in
                dragStartFraction = nil
            }
    }

    private var usableSplitWidth: CGFloat {
        max(1, totalWidth - IOSLayout.splitGutterHitWidth)
    }
}