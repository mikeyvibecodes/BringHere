# Changelog

All notable changes to BringHere are listed here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/).

## [1.1.2] - 2026-12-20

### Fixed
- BringHere now leaves the macOS Lock Screen in place. Previously, it could move the MacBook’s Lock Screen onto part of an external monitor, leaving the wallpaper visible around it.

## [1.1.1] - 2026-12-10

### Fixed
- **Lid Closed Mode after a restart:** if the monitor showed up a few seconds after login, the mode turned off and the Mac could go to sleep. It now waits for the monitor ("waiting for your monitor" in the menu).
- Turning on Lid Closed Mode with low battery now explains why it can't, instead of silently switching back off.

## [1.1.0] - 2026-12-10

### Added
- **Lid Closed Mode**: close the MacBook and keep using your monitor, even on battery. It turns itself off at 10% battery, when the monitor is unplugged, or when BringHere quits. If the lid is closed at that moment, the Mac goes to sleep, just as macOS would normally do.

## [1.0.0] - 2026-12-10

### Added
- **Auto-move**: when an app opens or is clicked in the Dock, its windows move from the MacBook screen to the external monitor.
- **Backup button**: `⌃⌥⌘M` (or **Bring Current App to Me** in the menu) moves the current app to the screen the mouse is on.
- **On your MacBook screen** list in the menu, with one-click **Move** and **Move All**.
- Friendly first-run setup that walks you through the Accessibility permission and confirms when it's done.
- **Start When Mac Starts**, on by default.
- New app icon and menu-bar icon, drawn in code.
- Universal build (Apple silicon + Intel).
- Download as a drag-to-install `.dmg` or a `.zip`.

[1.1.2]: https://github.com/mikeyvibecodes/BringHere/releases/tag/v1.1.2
[1.1.1]: https://github.com/mikeyvibecodes/BringHere/releases/tag/v1.1.1
[1.1.0]: https://github.com/mikeyvibecodes/BringHere/releases/tag/v1.1.0
[1.0.0]: https://github.com/mikeyvibecodes/BringHere/releases/tag/v1.0.0
