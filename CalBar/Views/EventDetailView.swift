import AppKit
import SwiftUI

struct EventDetailView: View {
    var event: CalendarEvent

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(event.title)
                        .font(.title3.weight(.semibold))
                        .lineLimit(3)
                    if let location = event.location, !location.isEmpty {
                        Text(location)
                            .foregroundStyle(.secondary)
                    }
                }

                Grid(alignment: .trailing, horizontalSpacing: 12, verticalSpacing: 8) {
                    GridRow {
                        Text("all-day").fontWeight(.semibold)
                        Text(event.isAllDay ? "Yes" : "No").gridColumnAlignment(.leading)
                    }
                    GridRow {
                        Text("starts").fontWeight(.semibold)
                        Text(event.startDate.formatted(date: .numeric, time: .shortened)).gridColumnAlignment(.leading)
                    }
                    GridRow {
                        Text("ends").fontWeight(.semibold)
                        Text(event.endDate.formatted(date: .numeric, time: .shortened)).gridColumnAlignment(.leading)
                    }
                    GridRow {
                        Text("calendar").fontWeight(.semibold)
                        HStack {
                            Circle()
                                .fill(Color(hex: event.calendarColorHex))
                                .frame(width: 8, height: 8)
                            Text(event.calendarName)
                        }
                        .gridColumnAlignment(.leading)
                    }
                }
                .font(.body)

                if let notes = event.notesHTML, !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Divider()
                    HTMLTextView(html: notes)
                        .frame(minHeight: 120)
                }
            }
            .padding(18)
        }
        .background(.regularMaterial)
    }
}

struct HTMLTextView: NSViewRepresentable {
    var html: String

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false

        let textView = NSTextView()
        textView.isEditable = false
        textView.isSelectable = true
        textView.drawsBackground = false
        textView.textContainerInset = NSSize(width: 0, height: 0)
        textView.linkTextAttributes = [
            .foregroundColor: NSColor.linkColor,
            .underlineStyle: NSUnderlineStyle.single.rawValue
        ]
        scrollView.documentView = textView
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        textView.textStorage?.setAttributedString(attributedString(from: html))
    }

    private func attributedString(from html: String) -> NSAttributedString {
        guard html.range(of: "<[^>]+>", options: .regularExpression) != nil,
              let data = html.data(using: .utf8),
              let attributed = try? NSMutableAttributedString(
                data: data,
                options: [
                    .documentType: NSAttributedString.DocumentType.html,
                    .characterEncoding: String.Encoding.utf8.rawValue
                ],
                documentAttributes: nil
              )
        else {
            let attributed = NSMutableAttributedString(string: html)
            if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
                let range = NSRange(location: 0, length: attributed.length)
                detector.enumerateMatches(in: html, options: [], range: range) { match, _, _ in
                    guard let match, let url = match.url else { return }
                    attributed.addAttribute(.link, value: url, range: match.range)
                }
            }
            attributed.addAttribute(
                .font,
                value: NSFont.preferredFont(forTextStyle: .body),
                range: NSRange(location: 0, length: attributed.length)
            )
            return attributed
        }

        attributed.addAttributes(
            [.font: NSFont.preferredFont(forTextStyle: .body)],
            range: NSRange(location: 0, length: attributed.length)
        )
        return attributed
    }
}
