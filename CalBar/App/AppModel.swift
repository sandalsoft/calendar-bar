import AppKit
import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published var authorizationState: CalendarAuthorizationState = .notDetermined
    @Published var calendars: [CalendarDisplay] = []
    @Published var selectedDay: Date = Date()
    @Published var dayEvents: [CalendarEvent] = []
    @Published var statusItemTitle: String?
    @Published var isLoading = false
    @Published var selectedEvent: CalendarEvent?
    @Published var settingsError: String?
    @Published var timelineScrollRequest = 0

    let settingsStore: SettingsStore

    var statusItemNeedsUpdate: (() -> Void)?

    private let calendarStore: CalendarStore
    private var minuteTimer: Timer?
    private var dayTimer: Timer?

    init(calendarStore: CalendarStore, settingsStore: SettingsStore) {
        self.calendarStore = calendarStore
        self.settingsStore = settingsStore
        calendarStore.onStoreChanged = { [weak self] in
            Task { @MainActor in
                await self?.handleCalendarStoreChanged()
            }
        }
    }

    func start() async {
        authorizationState = await calendarStore.requestAccessIfNeeded()
        configureTimers()
        await refreshAll()
    }

    func refreshAll() async {
        guard authorizationState.isUsable else {
            calendars = []
            dayEvents = []
            statusItemTitle = nil
            statusItemNeedsUpdate?()
            return
        }

        isLoading = true
        defer { isLoading = false }

        calendars = calendarStore.loadCalendars()
        reconcileSelectedCalendarsIfNeeded()
        await refreshVisibleDay()
        await refreshStatusItem()
    }

    func refreshVisibleDay() async {
        guard authorizationState.isUsable else { return }
        dayEvents = calendarStore.eventsForDay(selectedDay, visibleCalendarIDs: visibleCalendarIDs)
    }

    func refreshStatusItem() async {
        guard authorizationState.isUsable else {
            statusItemTitle = nil
            statusItemNeedsUpdate?()
            return
        }

        let now = Date()
        let horizonDays = 30
        let windowDays = 3
        var windowStart = now
        var nextEvent: CalendarEvent?

        while windowStart < Calendar.current.date(byAdding: .day, value: horizonDays, to: now)! {
            let windowEnd = Calendar.current.date(byAdding: .day, value: windowDays, to: windowStart)!
            let events = calendarStore.events(from: windowStart, to: windowEnd, visibleCalendarIDs: visibleCalendarIDs)
            if let candidate = StatusItemModel.nextEvent(in: events, now: now, visibleCalendarIDs: visibleCalendarIDs) {
                nextEvent = candidate
                break
            }
            windowStart = windowEnd
        }

        statusItemTitle = StatusItemModel.truncatedTitle(
            for: nextEvent,
            maxLength: settingsStore.maxMenuBarTitleLength
        )
        statusItemNeedsUpdate?()
    }

    func navigateDay(by value: Int) {
        selectedDay = Calendar.current.date(byAdding: .day, value: value, to: selectedDay) ?? selectedDay
        Task {
            await refreshVisibleDay()
            requestTimelineScrollToCurrentClock()
        }
    }

    func goToToday() {
        selectedDay = Date()
        Task {
            await refreshVisibleDay()
            requestTimelineScrollToCurrentClock()
        }
    }

    func requestTimelineScrollToCurrentClock() {
        timelineScrollRequest += 1
    }

    func selectEvent(_ event: CalendarEvent) {
        selectedEvent = event
    }

    func quitApp() {
        NSApp.terminate(nil)
    }

    func setCalendar(_ calendar: CalendarDisplay, visible: Bool) {
        var selected: [CalendarIdentity]
        if settingsStore.visibilityMode == .allCalendars {
            selected = calendars.map(\.identity)
            settingsStore.setVisibilityMode(.customSelection)
        } else {
            selected = settingsStore.selectedCalendarIdentities.compactMap { stored in
                CalendarIdentityMatcher.match(stored: stored, available: calendars)?.identity
            }
        }

        if visible {
            if !selected.contains(where: { $0.calendarIdentifier == calendar.id }) {
                selected.append(calendar.identity)
            }
        } else {
            selected.removeAll { identity in
                CalendarIdentityMatcher.match(stored: identity, available: [calendar]) != nil ||
                    identity.calendarIdentifier == calendar.id
            }
        }

        settingsStore.setSelectedCalendarIdentities(selected)
        Task {
            await refreshVisibleDay()
            await refreshStatusItem()
        }
    }

    func showAllCalendars() {
        settingsStore.setVisibilityMode(.allCalendars)
        Task {
            await refreshVisibleDay()
            await refreshStatusItem()
        }
    }

    func setMaxMenuTitleLength(_ length: Int) {
        settingsStore.setMaxMenuBarTitleLength(length)
        Task { await refreshStatusItem() }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try settingsStore.setLaunchAtLogin(enabled)
            settingsError = nil
        } catch {
            settingsError = error.localizedDescription
            settingsStore.refreshLaunchAtLoginStatus()
        }
    }

    func openCalendarPrivacySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    var visibleCalendarIDs: Set<String> {
        settingsStore.selectedCalendarIDs(available: calendars)
    }

    func isCalendarVisible(_ calendar: CalendarDisplay) -> Bool {
        visibleCalendarIDs.contains(calendar.id)
    }

    private func reconcileSelectedCalendarsIfNeeded() {
        guard settingsStore.visibilityMode == .customSelection else { return }
        let matched = settingsStore.selectedCalendarIdentities.compactMap { stored in
            CalendarIdentityMatcher.match(stored: stored, available: calendars)?.identity
        }
        settingsStore.setSelectedCalendarIdentities(matched)
    }

    private func handleCalendarStoreChanged() async {
        calendars = calendarStore.loadCalendars()
        reconcileSelectedCalendarsIfNeeded()
        await refreshVisibleDay()
        await refreshStatusItem()
    }

    private func configureTimers() {
        minuteTimer?.invalidate()
        minuteTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.refreshStatusItem()
            }
        }

        dayTimer?.invalidate()
        dayTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if Calendar.current.isDateInToday(self.selectedDay) {
                    await self.refreshVisibleDay()
                }
            }
        }
    }
}
