import AppKit
import Foundation

enum ResizeAxis {
    case horizontal
    case vertical
    case both
}

@MainActor
final class PopoverResizeController: ObservableObject {
    weak var popover: NSPopover?

    private let settingsStore: SettingsStore

    init(settingsStore: SettingsStore) {
        self.settingsStore = settingsStore
    }

    var currentSize: CGSize {
        popover?.contentSize ?? settingsStore.popoverSize
    }

    func setSize(_ proposed: CGSize, axis: ResizeAxis, persist: Bool) {
        let current = currentSize
        var next = current
        switch axis {
        case .horizontal:
            next.width = proposed.width
        case .vertical:
            next.height = proposed.height
        case .both:
            next = proposed
        }

        let screenFrame = popover?.contentViewController?.view.window?.screen?.visibleFrame
        settingsStore.setPopoverSize(next, screenVisibleFrame: screenFrame)
        popover?.contentSize = settingsStore.popoverSize

        if !persist {
            // Keep the live size in memory while dragging; the final drag event persists through SettingsStore.
            popover?.contentSize = settingsStore.popoverSize
        }
    }
}
