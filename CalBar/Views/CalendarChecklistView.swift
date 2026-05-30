import SwiftUI

struct CalendarChecklistView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Calendars")
                    .font(.headline)
                Spacer()
                Button("All") {
                    model.showAllCalendars()
                }
                .buttonStyle(.borderless)
            }
            .padding()

            Divider()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(model.calendars) { calendar in
                        Toggle(isOn: binding(for: calendar)) {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(Color(hex: calendar.colorHex))
                                    .frame(width: 10, height: 10)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(calendar.title)
                                        .lineLimit(1)
                                    Text(calendar.sourceTitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                        }
                        .toggleStyle(.checkbox)
                        .padding(.horizontal)
                        .padding(.vertical, 6)
                    }
                }
            }
        }
    }

    private func binding(for calendar: CalendarDisplay) -> Binding<Bool> {
        Binding(
            get: { model.isCalendarVisible(calendar) },
            set: { model.setCalendar(calendar, visible: $0) }
        )
    }
}
