<p align="center">
  <img src="CalBar/Resources/AppIcon.png" alt="CalBar app icon" width="128" height="128" />
</p>

# CalBar

CalBar is a native macOS menu bar app that shows your day as a scrollable timeline. It reads calendars from Calendar.app via EventKit and displays timed events in a resizable popover. The menu bar title can show your next upcoming event.

## Features

- **Menu bar presence** — Calendar icon with an optional truncated title for the next timed event
- **Day timeline** — Full-day, wall-clock view with overlap lanes, all-day rows, and event status styling
- **Calendar filtering** — Show all EventKit calendars or pick a custom set (persisted across launches)
- **Resizable popover** — Drag handles on the right, bottom, and corner; size is remembered
- **Navigation** — Previous/next day arrows, **Today** button, and left/right arrow keys
- **Event details** — Read-only detail sheet; clickable URLs in notes
- **Settings** — Launch at login, menu bar title length, calendar checklist, permission shortcuts

V1 is **read-only**: no creating, editing, or deleting events.

## Requirements

- macOS 14.0 or later
- Xcode 15+ (Swift 6, SwiftUI)
- Calendars configured in the built-in Calendar app

## Getting started

From the command line:

```bash
make build
make run
```

Or open `CalBar.xcodeproj` in Xcode, select the **CalBar** scheme and your Mac as the run destination, then build and run (**⌘R**).

On first launch, macOS prompts for **Full Calendar Access**. Grant access so CalBar can load events. If access was denied, open **Settings** from the popover bottom bar and use **Open System Settings**.

CalBar runs as a menu bar–only app (`LSUIElement`). Look for the calendar icon in the menu bar; click it to open the popover.

## Usage

| Action | How |
|--------|-----|
| Open / close popover | Click the menu bar item |
| Change day | Header arrows or **←** / **→** |
| Jump to today | **Today** in the header |
| Pick calendars | Calendar button in the bottom bar |
| Adjust settings | Gear button → Launch at login, title length, calendars |
| Resize popover | Drag the edge or corner handles |

## Running tests

From the command line:

```bash
make test
```

In Xcode: **Product → Test** (**⌘U**).

The CLI build products live under `.build/`, so they are predictable and easy to clean:

```bash
make clean
```

Unit tests cover timeline layout, next-event selection, calendar identity matching, and related helpers.

## CLI build targets

```bash
make help                       # Show all targets
make build                      # Debug build
make release                    # Release build
make test                       # Run unit tests
make run                        # Build and launch CalBar
make kill                       # Quit any running CalBar process
make app-path                   # Print the built app path
make deploy                     # Copy CalBar.app to /Applications
make launch-at-startup          # Enable CalBar at login
make disable-launch-at-login    # Disable CalBar at login
make launch-at-login-status     # Print launch-at-login status
make reset-calendar-permissions # Reset the calendar permission prompt
```

`make deploy` builds the current configuration, copies the app to `/Applications/CalBar.app`, and refreshes Launch Services. Override the destination with `DEPLOY_PATH=/path/to/CalBar.app`.

`make launch-at-startup` uses the same `SMAppService.mainApp` path as the Settings toggle. If macOS reports that approval is required, open **System Settings → General → Login Items & Extensions** and approve CalBar.

## Project layout

```
CalBar/                 App target (SwiftUI + AppKit)
  App/                  App delegate, popover, status item
  Models/               Domain types and constants
  Services/             EventKit store, settings persistence
  Views/                Popover UI, timeline, settings
  Layout/               Pure layout engine for the day grid
CalBarTests/            Unit tests
```

Design notes and the original build plan live in [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Privacy and sandbox

CalBar is sandboxed and requests calendar access only to display your schedule locally. Data does not leave your Mac through this app.

## License

[MIT](LICENSE) — Copyright (c) 2026 Eric Nelson
