import Foundation

enum AppConstants {
    static let defaultPopoverSize = CGSize(width: 440, height: 720)
    static let minPopoverSize = CGSize(width: 360, height: 520)
    static let maxPopoverSize = CGSize(width: 760, height: 1_000)

    static let defaultMenuTitleLength = 28
    static let minMenuTitleLength = 0
    static let maxMenuTitleLength = 80

    static let minimumEventHeight: CGFloat = 18

    static func hourHeight(for popoverHeight: CGFloat) -> CGFloat {
        let minHeight = minPopoverSize.height
        let maxHeight = maxPopoverSize.height
        let progress = ((popoverHeight - minHeight) / (maxHeight - minHeight)).clamped(to: 0...1)
        return 44 + (progress * 96)
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
