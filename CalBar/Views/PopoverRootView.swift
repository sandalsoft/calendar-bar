import SwiftUI

struct PopoverRootView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var resizeController: PopoverResizeController
    @EnvironmentObject private var settingsStore: SettingsStore
    @State private var showingCalendarPicker = false
    @State private var showingSettings = false

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                HeaderView(model: model)

                if model.authorizationState.isUsable {
                    DayTimelineView(model: model)
                } else {
                    PermissionRequiredView(model: model)
                }

                BottomBarView(
                    model: model,
                    showingCalendarPicker: $showingCalendarPicker,
                    showingSettings: $showingSettings
                )
            }

            ResizeHandle(axis: .horizontal, controller: resizeController)
                .frame(width: 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)

            ResizeHandle(axis: .vertical, controller: resizeController)
                .frame(height: 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)

            ResizeHandle(axis: .both, controller: resizeController)
                .frame(width: 24, height: 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
        .frame(minWidth: AppConstants.minPopoverSize.width, minHeight: AppConstants.minPopoverSize.height)
        .background(.regularMaterial)
        .preferredColorScheme(nil)
        .focusable()
        .onKeyPress(.leftArrow) {
            model.navigateDay(by: -1)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            model.navigateDay(by: 1)
            return .handled
        }
        .sheet(isPresented: $showingSettings) {
            SettingsSheetView(model: model)
                .environmentObject(settingsStore)
                .frame(width: 420, height: 380)
        }
    }
}

private struct HeaderView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(dayPrefix)
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(.blue)
                .lineLimit(1)

            Text(monthDay)
                .font(.system(size: 28, weight: .semibold))
                .lineLimit(1)

            Text(yearSuffix)
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(.red)
                .lineLimit(1)

            Button("Today") {
                model.goToToday()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Spacer(minLength: 8)

            Button {
                model.navigateDay(by: -1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.plain)
            .help("Previous Day")

            Button {
                model.navigateDay(by: 1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .buttonStyle(.plain)
            .help("Next Day")
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 10)
    }

    private var dayPrefix: String {
        model.selectedDay.formatted(.dateTime.weekday(.abbreviated))
    }

    private var monthDay: String {
        model.selectedDay.formatted(.dateTime.month(.wide).day())
    }

    private var yearSuffix: String {
        let year = Calendar.current.component(.year, from: model.selectedDay) % 100
        return String(format: "%02d", year)
    }
}

private struct BottomBarView: View {
    @ObservedObject var model: AppModel
    @Binding var showingCalendarPicker: Bool
    @Binding var showingSettings: Bool

    var body: some View {
        HStack {
            Button {
                model.showAllCalendars()
            } label: {
                Image(systemName: "line.3.horizontal")
            }
            .buttonStyle(.borderless)
            .controlSize(.large)
            .help("Show All Calendars")

            Spacer()

            Button {
                showingCalendarPicker.toggle()
            } label: {
                HStack(spacing: 6) {
                    Text(calendarLabel)
                        .font(.headline)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.caption)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.thinMaterial, in: Capsule())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showingCalendarPicker, arrowEdge: .bottom) {
                CalendarChecklistView(model: model)
                    .frame(width: 300, height: 360)
            }

            Spacer()

            Button {
                showingSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
            }
            .buttonStyle(.borderless)
            .controlSize(.large)
            .help("Settings")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private var calendarLabel: String {
        if model.settingsStore.visibilityMode == .allCalendars {
            return "All Calendars"
        }
        let count = model.visibleCalendarIDs.count
        return count == 1 ? "1 Calendar" : "\(count) Calendars"
    }
}

private struct ResizeHandle: View {
    var axis: ResizeAxis
    @ObservedObject var controller: PopoverResizeController
    @State private var startSize: CGSize?

    var body: some View {
        Rectangle()
            .fill(Color.clear)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        if startSize == nil {
                            startSize = controller.currentSize
                        }
                        let base = startSize ?? controller.currentSize
                        let proposed = CGSize(
                            width: base.width + value.translation.width,
                            height: base.height + value.translation.height
                        )
                        controller.setSize(proposed, axis: axis, persist: false)
                    }
                    .onEnded { value in
                        let base = startSize ?? controller.currentSize
                        let proposed = CGSize(
                            width: base.width + value.translation.width,
                            height: base.height + value.translation.height
                        )
                        controller.setSize(proposed, axis: axis, persist: true)
                        startSize = nil
                    }
            )
    }
}

private struct PermissionRequiredView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 42))
                .foregroundStyle(.secondary)
            Text(model.authorizationState.label)
                .font(.headline)
            Button("Open System Settings") {
                model.openCalendarPrivacySettings()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }
}
