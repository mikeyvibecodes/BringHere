# Security & Privacy

## What BringHere can see and do

BringHere asks for one macOS permission: **Accessibility**. It needs this to move other apps' windows.

With it, BringHere only:

- reads the **position and size** of app windows
- changes the **position and size** of app windows

It does **not**:

- read the contents of your windows, your keystrokes, or your files
- record your screen
- connect to the internet (there is no networking code at all)
- collect analytics or crash reports

The only key combination it listens for is its own shortcut, `⌃⌥⌘M`, registered with macOS's standard hot-key API. That API doesn't let it see any other keys you press.

Its settings (two on/off switches) are stored locally under `com.mikeyvibecodes.bringhere`.

All of this can be checked in one file: [`Sources/main.swift`](Sources/main.swift).

## Reporting a security issue

Please **don't** open a public issue for security problems. Use GitHub's
[private vulnerability reporting](https://github.com/mikeyvibecodes/BringHere/security/advisories/new) instead.
You'll get a reply as soon as possible.
