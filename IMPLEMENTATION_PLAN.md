# CalBar Implementation Plan

## Summary

Build **CalBar** as a native macOS 14+ SwiftUI menu bar app in `/Users/eric/Development/code/calendar-bar`. The app uses `NSStatusItem`, `NSPopover`, and EventKit to show a compact, scrollable, full-day calendar timeline from locally configured Calendar.app calendars. V1 is read-only.

## Decisions

- Use `NSStatusItem` for the menu bar item and `NSPopover` for the calendar surface.
- Keep the user-requested popover, but implement resizing with custom SwiftUI resize handles that mutate `NSPopover.contentSize`.
- Target macOS 14.0+, Xcode 26.5, Swift 6.3.2, SwiftUI, and Swift strict concurrency.
- Keep EventKit access isolated in one `@MainActor` `CalendarStore`; keep layout engines as pure value-type code.
- Calendar.app's visible-calendar state is not available through public EventKit APIs. First launch enables all EventKit event calendars; users can filter immediately.
- Store calendar visibility in two modes: `allCalendars` and `customSelection`.
- V1 excludes weather, search, event creation/editing/deletion, external account auth, and event-specific timezone display.

## Implementation Notes

- `AppDelegate` owns the status item, popover, resize controller, and root app model.
- `CalendarStore` owns one `EKEventStore`, requests full calendar access, fetches calendars/events, and invalidates on `EKEventStoreChanged`.
- `SettingsStore` persists calendar visibility, popover size, max menu bar title length, launch-at-login preference, and calendar identity fallback metadata.
- `TimelineLayoutEngine` computes 24-hour wall-clock event positions, overlap lanes, clipped cross-midnight events, minimum heights, and status styling.
- `StatusItemModel` finds the next eligible timed event by querying sorted 3-day windows up to a 30-day cap.

## Test Plan

- Unit test next-event search, timeline overlap layout, cross-midnight clipping, DST visual rows, status mapping, settings persistence helpers, and calendar identity fallback.
- Manual verify permissions, popover resize handles, keyboard navigation, calendar checklist, settings sheet, clickable note links, light/dark mode, and Launch at Login on a signed build.
