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
        appModel.quitRequested = { [weak self] in
            self?.quitApp(nil)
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
        button.image = calendarStatusImage(for: Date())
        button.imagePosition = .imageLeading
        button.title = appModel.statusItemTitle.map { " \($0)" } ?? ""
        button.toolTip = appModel.statusItemTitle.map { "CalBar: \($0)" } ?? "CalBar"
    }

    private func calendarStatusImage(for date: Date) -> NSImage {
        let imageSize = NSSize(width: 22, height: 22)
        let day = String(Calendar.current.component(.day, from: date))

        let image = NSImage(size: imageSize, flipped: false) { _ in
            NSGraphicsContext.current?.imageInterpolation = .high

            let bodyRect = NSRect(x: 1.25, y: 1.1, width: 19.5, height: 19.8)
            let bodyPath = NSBezierPath(roundedRect: bodyRect, xRadius: 4.6, yRadius: 4.6)
            let bodyTop = NSColor(calibratedRed: 0.18, green: 0.59, blue: 0.82, alpha: 1)
            let bodyBottom = NSColor(calibratedRed: 0.12, green: 0.43, blue: 0.66, alpha: 1)
            NSGradient(starting: bodyBottom, ending: bodyTop)?.draw(in: bodyPath, angle: 90)

            NSColor.black.withAlphaComponent(0.24).setStroke()
            bodyPath.lineWidth = 0.75
            bodyPath.stroke()

            let highlightPath = NSBezierPath(
                roundedRect: bodyRect.insetBy(dx: 0.55, dy: 0.55),
                xRadius: 4.05,
                yRadius: 4.05
            )
            NSColor.white.withAlphaComponent(0.18).setStroke()
            highlightPath.lineWidth = 0.5
            highlightPath.stroke()

            let pageRect = NSRect(x: 5.05, y: 4.25, width: 11.9, height: 12.9)
            let pagePath = NSBezierPath(roundedRect: pageRect, xRadius: 1.9, yRadius: 1.9)
            NSColor.white.setFill()
            pagePath.fill()

            NSGraphicsContext.saveGraphicsState()
            pagePath.addClip()
            let pageBodyRect = NSRect(
                x: pageRect.minX + 0.82,
                y: pageRect.minY + 0.82,
                width: pageRect.width - 1.64,
                height: pageRect.height - 4.1
            )
            NSColor(calibratedRed: 0.15, green: 0.50, blue: 0.73, alpha: 1).setFill()
            pageBodyRect.fill()
            NSGraphicsContext.restoreGraphicsState()

            let font = NSFont.monospacedDigitSystemFont(ofSize: day.count == 1 ? 9.6 : 8, weight: .semibold)
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: NSColor.white
            ]
            let attributedDay = NSAttributedString(string: day, attributes: attributes)
            let textSize = attributedDay.size()
            let pageBodyCenterY = pageBodyRect.midY - 0.15
            let textRect = NSRect(
                x: pageBodyRect.midX - (textSize.width / 2),
                y: pageBodyCenterY - (textSize.height / 2),
                width: textSize.width,
                height: textSize.height
            )
            attributedDay.draw(in: textRect)

            return true
        }

        image.accessibilityDescription = "CalBar"
        image.isTemplate = false
        return image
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
        popover.performClose(sender)
        DispatchQueue.main.async {
            NSApp.terminate(nil)
        }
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
