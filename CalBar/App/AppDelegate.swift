import AppKit
import ServiceManagement
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItem: NSStatusItem?
    private let settingsStore = SettingsStore()
    private lazy var calendarStore = CalendarStore()
    private lazy var appModel = AppModel(calendarStore: calendarStore, settingsStore: settingsStore)
    private lazy var resizeController = PopoverResizeController(settingsStore: settingsStore)
    private let popover = NSPopover()
    private lazy var statusContextMenu: NSMenu = {
        let menu = NSMenu()
        let quitItem = NSMenuItem(title: "Quit CalBar", action: #selector(quitApp(_:)), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        return menu
    }()

    func applicationDidFinishLaunching(_ notification: Notification) {
        if handleCommandLineMode() {
            return
        }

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
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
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
        if let event = NSApp.currentEvent, event.type == .rightMouseUp, let button = statusItem?.button {
            showStatusContextMenu(from: button, event: event)
            return
        }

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
        appModel.requestTimelineScrollToCurrentClock()
        Task {
            await appModel.refreshAll()
            appModel.requestTimelineScrollToCurrentClock()
        }
    }

    private func showStatusContextMenu(from button: NSStatusBarButton, event: NSEvent) {
        NSMenu.popUpContextMenu(statusContextMenu, with: event, for: button)
    }

    @objc private func quitApp(_ sender: Any?) {
        NSApp.terminate(sender)
    }

    private func handleCommandLineMode() -> Bool {
        let arguments = Set(CommandLine.arguments.dropFirst())

        if arguments.contains("--enable-launch-at-login") {
            do {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
                print("Launch at login: \(launchAtLoginStatusDescription())")
                NSApp.terminate(nil)
                return true
            } catch {
                fputs("Failed to enable launch at login: \(error.localizedDescription)\n", stderr)
                NSApp.terminate(nil)
                return true
            }
        }

        if arguments.contains("--disable-launch-at-login") {
            do {
                if SMAppService.mainApp.status == .enabled || SMAppService.mainApp.status == .requiresApproval {
                    try SMAppService.mainApp.unregister()
                }
                print("Launch at login: \(launchAtLoginStatusDescription())")
                NSApp.terminate(nil)
                return true
            } catch {
                fputs("Failed to disable launch at login: \(error.localizedDescription)\n", stderr)
                NSApp.terminate(nil)
                return true
            }
        }

        if arguments.contains("--launch-at-login-status") {
            print("Launch at login: \(launchAtLoginStatusDescription())")
            NSApp.terminate(nil)
            return true
        }

        return false
    }

    private func launchAtLoginStatusDescription() -> String {
        switch SMAppService.mainApp.status {
        case .enabled:
            return "enabled"
        case .notRegistered:
            return "not registered"
        case .requiresApproval:
            return "requires approval in System Settings"
        case .notFound:
            return "not found"
        @unknown default:
            return "unknown"
        }
    }
}
