import Foundation

struct TimedEventLayout: Identifiable, Equatable, Sendable {
    var id: String { event.id }

    var event: CalendarEvent
    var x: CGFloat
    var y: CGFloat
    var width: CGFloat
    var height: CGFloat
    var continuesFromPreviousDay: Bool
    var continuesToNextDay: Bool
}

struct TimelineLayoutEngine: Sendable {
    var calendar: Calendar = .current
    var hourHeight: CGFloat
    var availableWidth: CGFloat
    var minimumEventHeight: CGFloat = AppConstants.minimumEventHeight

    func layout(events: [CalendarEvent], for day: Date) -> [TimedEventLayout] {
        let ranges = events
            .filter(\.isTimed)
            .compactMap { event -> EventRange? in
                guard let range = clippedRange(for: event, day: day) else { return nil }
                return EventRange(event: event, startMinute: range.start, endMinute: range.end, displayedDay: day)
            }
            .sorted {
                if $0.startMinute != $1.startMinute { return $0.startMinute < $1.startMinute }
                if $0.endMinute != $1.endMinute { return $0.endMinute < $1.endMinute }
                return $0.event.title.localizedCaseInsensitiveCompare($1.event.title) == .orderedAscending
            }

        return clusters(from: ranges).flatMap(layoutCluster)
    }

    func clippedRange(for event: CalendarEvent, day: Date) -> (start: Double, end: Double)? {
        let dayStart = DateHelpers.startOfDay(containing: day, calendar: calendar)
        let dayEnd = DateHelpers.endOfDay(containing: day, calendar: calendar)
        guard event.endDate > dayStart, event.startDate < dayEnd else {
            return nil
        }

        let clippedStart = max(event.startDate, dayStart)
        let clippedEnd = min(event.endDate, dayEnd)
        guard clippedEnd > clippedStart else {
            return nil
        }

        let startMinute: Double
        if clippedStart <= dayStart {
            startMinute = 0
        } else {
            startMinute = DateHelpers.localWallClockMinutes(for: clippedStart, calendar: calendar)
        }

        let endMinute: Double
        if clippedEnd >= dayEnd {
            endMinute = 1_440
        } else {
            endMinute = DateHelpers.localWallClockMinutes(for: clippedEnd, calendar: calendar)
        }

        guard endMinute > startMinute else {
            return nil
        }
        return (startMinute, endMinute)
    }

    private func clusters(from ranges: [EventRange]) -> [[EventRange]] {
        var clusters: [[EventRange]] = []
        var current: [EventRange] = []
        var currentEnd: Double = 0

        for range in ranges {
            if current.isEmpty || range.startMinute < currentEnd {
                current.append(range)
                currentEnd = max(currentEnd, range.endMinute)
            } else {
                clusters.append(current)
                current = [range]
                currentEnd = range.endMinute
            }
        }

        if !current.isEmpty {
            clusters.append(current)
        }
        return clusters
    }

    private func layoutCluster(_ cluster: [EventRange]) -> [TimedEventLayout] {
        var laneEnds: [Double] = []
        var assignments: [(range: EventRange, lane: Int)] = []

        for range in cluster {
            if let lane = laneEnds.firstIndex(where: { $0 <= range.startMinute }) {
                laneEnds[lane] = range.endMinute
                assignments.append((range, lane))
            } else {
                laneEnds.append(range.endMinute)
                assignments.append((range, laneEnds.count - 1))
            }
        }

        let laneCount = max(laneEnds.count, 1)
        let gutter: CGFloat = laneCount > 1 ? 3 : 0
        let laneWidth = (availableWidth - (CGFloat(laneCount - 1) * gutter)) / CGFloat(laneCount)

        return assignments.map { assignment in
            let range = assignment.range
            let event = range.event
            let y = CGFloat(range.startMinute / 60) * hourHeight
            let rawHeight = CGFloat((range.endMinute - range.startMinute) / 60) * hourHeight
            let height = max(minimumEventHeight, rawHeight)
            let x = CGFloat(assignment.lane) * (laneWidth + gutter)
            return TimedEventLayout(
                event: event,
                x: x,
                y: y,
                width: max(0, laneWidth),
                height: height,
                continuesFromPreviousDay: range.startMinute == 0 && !calendar.isDate(event.startDate, inSameDayAs: range.displayedDay),
                continuesToNextDay: range.endMinute == 1_440 && !calendar.isDate(event.endDate, inSameDayAs: range.displayedDay)
            )
        }
    }
}

private struct EventRange: Sendable {
    var event: CalendarEvent
    var startMinute: Double
    var endMinute: Double
    var displayedDay: Date
}
