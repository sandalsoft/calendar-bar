import SwiftUI

struct DayTimelineView: View {
    @ObservedObject var model: AppModel
    @EnvironmentObject private var settingsStore: SettingsStore

    private let leftLabelWidth: CGFloat = 58
    private let rightLabelWidth: CGFloat = 54
    private let currentClockAnchorID = "current-clock-anchor"

    var body: some View {
        VStack(spacing: 0) {
            AllDayStripView(events: allDayEvents)
                .padding(.horizontal, 12)
                .padding(.bottom, 6)

            GeometryReader { geometry in
                let hourHeight = AppConstants.hourHeight(for: settingsStore.popoverSize.height)
                let timelineHeight = hourHeight * 24
                let currentClockAnchorY = currentClockAnchorY(hourHeight: hourHeight, timelineHeight: timelineHeight)
                let eventAreaWidth = max(0, geometry.size.width - leftLabelWidth - rightLabelWidth)
                let layouts = TimelineLayoutEngine(
                    hourHeight: hourHeight,
                    availableWidth: eventAreaWidth
                ).layout(events: model.dayEvents, for: model.selectedDay)

                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: true) {
                        HStack(spacing: 0) {
                            HourLabelsView(hourHeight: hourHeight, alignment: .trailing)
                                .frame(width: leftLabelWidth)

                            ZStack(alignment: .topLeading) {
                                HourGridView(hourHeight: hourHeight)

                                ForEach(layouts) { layout in
                                    EventBlockView(model: model, layout: layout)
                                        .frame(width: layout.width, height: layout.height)
                                        .offset(x: layout.x, y: layout.y)
                                }

                                CurrentTimeLineView(hourHeight: hourHeight, width: eventAreaWidth)

                                CurrentClockScrollAnchor(y: currentClockAnchorY, id: currentClockAnchorID)
                                    .frame(width: eventAreaWidth, height: timelineHeight, alignment: .topLeading)
                            }
                            .frame(width: eventAreaWidth, height: timelineHeight, alignment: .topLeading)

                            HourLabelsView(hourHeight: hourHeight, alignment: .leading)
                                .frame(width: rightLabelWidth)
                        }
                    }
                    .onAppear {
                        scrollToCurrentClock(proxy)
                    }
                    .onChange(of: model.timelineScrollRequest) {
                        scrollToCurrentClock(proxy)
                    }
                    .onChange(of: settingsStore.popoverSize) {
                        scrollToCurrentClock(proxy)
                    }
                }
            }
        }
    }

    private var allDayEvents: [CalendarEvent] {
        model.dayEvents.filter(\.isAllDay).sortedForDisplay()
    }

    private func currentClockAnchorY(hourHeight: CGFloat, timelineHeight: CGFloat) -> CGFloat {
        let minutes = DateHelpers.localWallClockMinutes(for: Date()).clamped(to: 0...1_440.0)
        return (CGFloat(minutes / 60) * hourHeight).clamped(to: 0...max(0, timelineHeight - 1))
    }

    private func scrollToCurrentClock(_ proxy: ScrollViewProxy) {
        DispatchQueue.main.async {
            proxy.scrollTo(currentClockAnchorID, anchor: .center)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            proxy.scrollTo(currentClockAnchorID, anchor: .center)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            proxy.scrollTo(currentClockAnchorID, anchor: .center)
        }
    }
}

private struct CurrentClockScrollAnchor: View {
    var y: CGFloat
    var id: String

    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: y)
            Color.clear
                .frame(width: 1, height: 1)
                .id(id)
            Spacer(minLength: 0)
        }
        .allowsHitTesting(false)
    }
}

private struct AllDayStripView: View {
    var events: [CalendarEvent]

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text("all-day")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 58, alignment: .trailing)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(events) { event in
                        Text(event.title)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .strikethrough(event.displayStatus == .declined)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(hex: event.calendarColorHex).opacity(0.32), in: RoundedRectangle(cornerRadius: 5))
                            .overlay {
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(Color(hex: event.calendarColorHex), style: event.displayStatus == .tentative ? StrokeStyle(lineWidth: 1, dash: [4, 3]) : StrokeStyle(lineWidth: 1))
                            }
                    }
                }
            }
        }
        .frame(minHeight: 30)
    }
}

private struct HourLabelsView: View {
    var hourHeight: CGFloat
    var alignment: Alignment

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<24, id: \.self) { hour in
                Text(label(for: hour))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(height: hourHeight, alignment: .top)
                    .frame(maxWidth: .infinity, alignment: alignment)
                    .padding(.top, -8)
            }
        }
    }

    private func label(for hour: Int) -> String {
        switch hour {
        case 0:
            return "mid"
        case 12:
            return "noon"
        case 1...11:
            return "\(hour) AM"
        default:
            return "\(hour - 12) PM"
        }
    }
}

private struct HourGridView: View {
    var hourHeight: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<24, id: \.self) { _ in
                VStack(spacing: 0) {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.28))
                        .frame(height: 1)
                    Spacer()
                    Rectangle()
                        .fill(Color.secondary.opacity(0.08))
                        .frame(height: 1)
                }
                .frame(height: hourHeight)
            }
        }
    }
}

private struct CurrentTimeLineView: View {
    var hourHeight: CGFloat
    var width: CGFloat

    var body: some View {
        SwiftUI.TimelineView(.periodic(from: .now, by: 60)) { context in
            let minute = DateHelpers.localWallClockMinutes(for: context.date)
            let y = CGFloat(minute / 60) * hourHeight
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(.red)
                    .frame(width: width, height: 1)
                Circle()
                    .fill(.red)
                    .frame(width: 9, height: 9)
                    .offset(x: -4)
                Text(context.date.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.red)
                    .offset(x: 6, y: -14)
            }
            .offset(y: y)
        }
    }
}

private struct EventBlockView: View {
    @ObservedObject var model: AppModel
    var layout: TimedEventLayout

    private var event: CalendarEvent {
        layout.event
    }

    var body: some View {
        Button {
            model.selectEvent(event)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(timeTitle)
                    .font(.system(size: layout.height < 34 ? 11 : 13, weight: .semibold))
                    .lineLimit(1)
                if layout.height >= 32 {
                    Text(event.title)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(max(1, Int(layout.height / 18)))
                }
                if layout.height >= 58, let location = event.location, !location.isEmpty {
                    Text(location)
                        .font(.caption2)
                        .lineLimit(1)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
            .strikethrough(event.displayStatus == .declined)
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(backgroundShape)
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(Color(hex: event.calendarColorHex))
                    .frame(width: 3)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(
                        Color.white.opacity(event.displayStatus == .tentative ? 0.8 : 0.12),
                        style: event.displayStatus == .tentative ? StrokeStyle(lineWidth: 1, dash: [5, 3]) : StrokeStyle(lineWidth: 1)
                    )
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .popover(isPresented: detailBinding, arrowEdge: .leading) {
            EventDetailView(event: event)
                .frame(width: 360)
                .frame(minHeight: 260)
        }
    }

    private var backgroundShape: some ShapeStyle {
        Color(hex: event.calendarColorHex).opacity(event.displayStatus == .declined ? 0.45 : 0.88)
    }

    private var timeTitle: String {
        "\(event.startDate.formatted(date: .omitted, time: .shortened)) \(event.title)"
    }

    private var detailBinding: Binding<Bool> {
        Binding(
            get: { model.selectedEvent?.id == event.id },
            set: { isPresented in
                if !isPresented {
                    model.selectedEvent = nil
                }
            }
        )
    }
}
