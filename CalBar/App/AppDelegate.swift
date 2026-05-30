import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItem: NSStatusItem?
    private let settingsStore = SettingsStore()
    private lazy var calendarStore = CalendarStore()
    private lazy var appModel = AppModel(calendarStore: calendarStore, settingsStore: settingsStore)
    private lazy var resizeController = PopoverResizeController(settingsStore: settingsStore)
    private let popover = NSPopover()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        configureStatusItem()
        configurePopover()
        appModel.statusItemNeedsUpdate = { [weak self] in
            self?.renderStatusItem()
        }
        Task {
            await appModel.start()
            renderStatusItem()
        }
    }

    private func configureStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(togglePopover(_:))
        statusItem = item
        renderStatusItem()
    }

    private func configurePopover() {
        resizeController.popover = popover
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.contentSize = settingsStore.popoverSize
        popover.contentViewController = NSHostingController(
            rootView: PopoverRootView(model: appModel, resizeController: resizeController)
                .environmentObject(settingsStore)
        )
    }

    private func renderStatusItem() {
        guard let button = statusItem?.button else { return }
        button.image = NSImage(systemSymbolName: "calendar", accessibilityDescription: "CalBar")
        button.imagePosition = .imageLeading
        button.title = appModel.statusItemTitle.map { " \($0)" } ?? ""
        button.toolTip = appModel.statusItemTitle.map { "CalBar: \($0)" } ?? "CalBar"
    }

    @objc private func togglePopover(_ sender: Any?) {
        if popover.isShown {
            popover.performClose(sender)
        } else {
            showPopover()
        }
    }

    private func showPopover() {
        guard let button = statusItem?.button else { return }
        popover.contentSize = settingsStore.popoverSize
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
        Task {
            await appModel.refreshAll()
        }
    }
}
