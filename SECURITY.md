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

### Lid Closed Mode (optional)

Only if you turn on **Keep Working With Lid Closed**, BringHere asks for your admin password **once**, through the standard macOS prompt. It uses it to install `/etc/sudoers.d/bringhere`, a rule that lets your user run exactly two commands without a password:

```
/usr/bin/pmset -a disablesleep 1
/usr/bin/pmset -a disablesleep 0
```

Nothing else is allowed. The rule is checked with `visudo` before it's installed, and BringHere never sees or stores your password. To remove it: `sudo rm /etc/sudoers.d/bringhere`.

### Settings

Its settings (a few on/off switches) are stored locally under `com.mikeyvibecodes.bringhere`.

All of this can be checked in one file: [`Sources/main.swift`](Sources/main.swift).

## Reporting a security issue

Please **don't** open a public issue for security problems. Use GitHub's
[private vulnerability reporting](https://github.com/mikeyvibecodes/BringHere/security/advisories/new) instead.
You'll get a reply as soon as possible.
