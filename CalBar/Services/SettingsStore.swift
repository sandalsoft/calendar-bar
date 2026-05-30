import AppKit
import Foundation
import ServiceManagement

@MainActor
final class SettingsStore: ObservableObject {
    @Published private(set) var visibilityMode: CalendarVisibilityMode
    @Published private(set) var selectedCalendarIdentities: [CalendarIdentity]
    @Published private(set) var popoverSize: CGSize
    @Published private(set) var maxMenuBarTitleLength: Int
    @Published private(set) var launchAtLoginEnabled: Bool

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        visibilityMode = defaults.string(forKey: Keys.visibilityMode)
            .flatMap(CalendarVisibilityMode.init(rawValue:)) ?? .allCalendars
        selectedCalendarIdentities = Self.decode([CalendarIdentity].self, from: defaults.data(forKey: Keys.selectedCalendars)) ?? []
        let width = defaults.double(forKey: Keys.popoverWidth)
        let height = defaults.double(forKey: Keys.popoverHeight)
        if width > 0, height > 0 {
            popoverSize = CGSize(width: width, height: height)
        } else {
            popoverSize = AppConstants.defaultPopoverSize
        }
        let savedLength = defaults.object(forKey: Keys.maxMenuTitleLength) as? Int
        maxMenuBarTitleLength = (savedLength ?? AppConstants.defaultMenuTitleLength)
            .clamped(to: AppConstants.minMenuTitleLength...AppConstants.maxMenuTitleLength)
        launchAtLoginEnabled = SMAppService.mainApp.status == .enabled
    }

    func setVisibilityMode(_ mode: CalendarVisibilityMode) {
        visibilityMode = mode
        defaults.set(mode.rawValue, forKey: Keys.visibilityMode)
    }

    func setSelectedCalendarIdentities(_ identities: [CalendarIdentity]) {
        selectedCalendarIdentities = identities
        defaults.set(Self.encode(identities), forKey: Keys.selectedCalendars)
    }

    func setPopoverSize(_ size: CGSize, screenVisibleFrame: CGRect? = nil) {
        let maxWidth = min(AppConstants.maxPopoverSize.width, screenVisibleFrame?.width ?? AppConstants.maxPopoverSize.width)
        let maxHeight = min(AppConstants.maxPopoverSize.height, screenVisibleFrame?.height ?? AppConstants.maxPopoverSize.height)
        let clamped = CGSize(
            width: size.width.clamped(to: AppConstants.minPopoverSize.width...maxWidth),
            height: size.height.clamped(to: AppConstants.minPopoverSize.height...maxHeight)
        )
        popoverSize = clamped
        defaults.set(clamped.width, forKey: Keys.popoverWidth)
        defaults.set(clamped.height, forKey: Keys.popoverHeight)
    }

    func setMaxMenuBarTitleLength(_ length: Int) {
        let clamped = length.clamped(to: AppConstants.minMenuTitleLength...AppConstants.maxMenuTitleLength)
        maxMenuBarTitleLength = clamped
        defaults.set(clamped, forKey: Keys.maxMenuTitleLength)
    }

    func refreshLaunchAtLoginStatus() {
        launchAtLoginEnabled = SMAppService.mainApp.status == .enabled
    }

    func setLaunchAtLogin(_ enabled: Bool) throws {
        if enabled {
            if SMAppService.mainApp.status != .enabled {
                try SMAppService.mainApp.register()
            }
        } else if SMAppService.mainApp.status == .enabled {
            try SMAppService.mainApp.unregister()
        }
        refreshLaunchAtLoginStatus()
    }

    func selectedCalendarIDs(available: [CalendarDisplay]) -> Set<String> {
        switch visibilityMode {
        case .allCalendars:
            return Set(available.map(\.id))
        case .customSelection:
            let matched = selectedCalendarIdentities.compactMap { stored in
                CalendarIdentityMatcher.match(stored: stored, available: available)
            }
            return Set(matched.map(\.id))
        }
    }

    private static func decode<T: Decodable>(_ type: T.Type, from data: Data?) -> T? {
        guard let data else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private static func encode<T: Encodable>(_ value: T) -> Data? {
        try? JSONEncoder().encode(value)
    }
}

private enum Keys {
    static let visibilityMode = "visibilityMode"
    static let selectedCalendars = "selectedCalendarIdentities"
    static let popoverWidth = "popoverWidth"
    static let popoverHeight = "popoverHeight"
    static let maxMenuTitleLength = "maxMenuBarTitleLength"
}
