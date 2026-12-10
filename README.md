<div align="center">

<img src="docs/logo-1024.png" width="160" alt="BringHere logo — a laptop sending its window to a big monitor">

# BringHere

**Keep your apps off the MacBook screen and on your big monitor.**

A tiny, free menu-bar app for macOS for people who work with the laptop screen dimmed or switched off.

[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-black?logo=apple)](#requirements)
[![Swift](https://img.shields.io/badge/Swift-single%20file-F05138?logo=swift&logoColor=white)](Sources/main.swift)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Download](https://img.shields.io/github/v/release/mikeyvibecodes/BringHere?label=Download&color=4f46e5)](https://github.com/mikeyvibecodes/BringHere/releases/latest)

[Download](https://github.com/mikeyvibecodes/BringHere/releases/latest) · [How to use](#how-to-use) · [Backup button](#-the-backup-button) · [Help](#troubleshooting)

</div>

---

## The problem

You use your Mac with an external monitor, and you turn the MacBook screen's brightness all the way down so it doesn't distract you.

Then you open an app and **it opens on the MacBook screen**, which you can't see. To get it back you have to turn the brightness up, find the window, drag it across, and turn the brightness down again. Every time.

## The fix

BringHere sits in your menu bar and does this for you:

- **Apps open on your big screen.** When an app opens, or you click it in the Dock, BringHere moves its windows from the MacBook screen to your monitor. You don't have to do anything.
- **There's a backup button.** If a window still gets stuck on the MacBook screen, press **⌃ ⌥ ⌘ M** and it comes to you.
- **You can see what's hiding.** The menu lists any apps that are on the MacBook screen right now. Click one to bring it over.
- **You can close the lid, even on battery.** Normally macOS only lets you use a monitor with the lid closed while the Mac is charging. [Lid Closed Mode](#-lid-closed-mode) removes that limit.

It's small (about 1 MB), uses no CPU while idle, and does nothing until an app opens or you switch apps.

---

## Install

### 1. Download

1. Go to the [**latest release**](https://github.com/mikeyvibecodes/BringHere/releases/latest) and download **`BringHere.dmg`**.
2. Double-click it. A window opens.
3. Drag **BringHere** onto the **Applications** folder in that window.
4. Eject the disk image. You can delete the `.dmg` now.

> Prefer a zip? `BringHere.zip` is on the same page. Unzip it and drag **BringHere.app** into Applications.

### 2. Open it the first time

BringHere is free and not sold through the App Store, so macOS asks you to confirm the first time you open it:

1. Double-click **BringHere** in Applications. macOS says it can't verify the app. Click **Done** (or **Cancel**).
2. Open **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to BringHere.
3. Click **Open Anyway** again to confirm.

<details>
<summary>Prefer Terminal? One command does the same thing</summary>

```sh
xattr -dr com.apple.quarantine /Applications/BringHere.app && open /Applications/BringHere.app
```
</details>

### 3. Give it permission

BringHere needs your OK to move windows. This is a standard macOS permission called **Accessibility**.

1. A window says **"One quick step"**. Click **Open Settings**.
2. Turn on the switch next to **BringHere**.
3. BringHere says **"You're all set 🎉"**. Done.

Look for the icon in your menu bar, at the top right of the screen:
a small laptop with an arrow going into a big monitor.

---

## How to use

Mostly you don't. Leave it running and apps land on your big screen.

Click the menu-bar icon to see everything:

| Menu item | What it does |
|---|---|
| **BringHere** (top line) | Shows whether it's working, e.g. *"On — apps open on LG ULTRAWIDE"*. |
| **⚠️ Allow BringHere to Move Windows…** | Only appears if permission is missing. Click it, then turn BringHere on in Settings. |
| **On your MacBook screen** | Lists apps that are on the MacBook screen right now. **Click one to bring it to your big screen.** Only appears when something is there. |
| **Move All** | Brings every app in that list over at once. |
| **Bring Current App to Me** `⌃⌥⌘M` | The [backup button](#-the-backup-button), explained below. |
| **Keep Working With Lid Closed** | [Lid Closed Mode](#-lid-closed-mode): close the MacBook and keep using your monitor, even on battery. |
| **Move Apps Automatically** ✓ | The main feature. While it's ticked, apps skip the MacBook screen. Click to turn it off. |
| **Start When Mac Starts** ✓ | Opens BringHere when you log in, so you never have to think about it. |
| **Help** | Opens this page. |
| **Quit BringHere** | Closes the app. |

---

## 🆘 The backup button

> **Shortcut: Control + Option + Command + M** (`⌃ ⌥ ⌘ M`)
> Also in the menu as **Bring Current App to Me**.

Automatic moving catches almost everything. The backup button is for the rare window that slips through, such as a pop-up that appears late or an app that puts its window back where it was.

**How to use it:**

1. Click the app in the **Dock** (or switch to it with ⌘ Tab).
   Now it's the app you're using, even if you can't see it.
2. Press **⌃ ⌥ ⌘ M**.
3. Its windows jump to the screen **your mouse is on**.

**Tip:** with more than one monitor, put your mouse on the screen you want, then press the shortcut.

---

## 💻 Lid Closed Mode

> Menu: **Keep Working With Lid Closed**

**The problem:** macOS lets you close the lid and keep using your monitor only **while the Mac is charging**. On battery, closing the lid puts the Mac to sleep.

**The fix:** turn on **Keep Working With Lid Closed**, then close the lid. Your monitor stays on and your Mac keeps running, even on battery. As a bonus, the MacBook screen disappears completely, so no app can open there.

**First time:** BringHere explains what happens, then macOS asks for your **password once**. After that it's a single click to turn on or off.

**You'll need:** an external keyboard and mouse (or trackpad), because the built-in ones are under the lid.

### It turns itself off to keep your Mac safe

While it's on, your Mac can't go to sleep. So BringHere switches it off automatically when:

| When | Why |
|---|---|
| 🔋 Battery reaches **10%** | So your Mac doesn't run flat |
| 🔌 The monitor is **unplugged** | So your Mac never stays awake and gets hot in a bag |
| ❌ You **quit** BringHere | So nothing is left switched on behind your back |

If the lid is **closed** when it turns off, your Mac goes to sleep, just as macOS normally would.

The menu tells you if it turned itself off, e.g. *"Turned off because battery was low (10%)"*.

<details>
<summary>How it works (technical)</summary>

macOS has a built-in power setting, `pmset disablesleep`, that stops the Mac from sleeping, including when the lid closes. Changing it needs admin rights. On first use, BringHere shows the standard macOS password prompt and adds a small rule file, `/etc/sudoers.d/bringhere`, that lets your user run **exactly these two commands** without a password:

```
/usr/bin/pmset -a disablesleep 1
/usr/bin/pmset -a disablesleep 0
```

Nothing else is allowed. The file is checked with `visudo` before it's installed.
</details>

---

## Requirements

- macOS 13 Ventura or newer (the nicest menu style needs macOS 14.4+)
- Apple silicon or Intel Mac
- An external monitor. With one screen, BringHere just waits.

## Troubleshooting

<details>
<summary><b>The menu still shows "⚠️ Allow BringHere to Move Windows" after I turned it on</b></summary>

macOS remembered an older copy of BringHere, for example after an update. Reset it:

1. Open **System Settings → Privacy & Security → Accessibility**.
2. Select **BringHere** and click the **–** button to remove it.
3. Click **Allow BringHere to Move Windows…** in the menu again and turn the new entry on.

Or run this in Terminal, then reopen BringHere:

```sh
tccutil reset Accessibility com.mikeyvibecodes.bringhere
```
</details>

<details>
<summary><b>An app didn't move</b></summary>

- Use the [backup button](#-the-backup-button): click the app in the Dock, then press `⌃⌥⌘M`.
- **Full-screen** and **minimized** windows are skipped on purpose. Exit full screen first.
- Some apps (often games or apps with their own window system) don't allow other apps to move their windows.
</details>

<details>
<summary><b>The shortcut ⌃⌥⌘M doesn't do anything</b></summary>

Another app may already use the same shortcut. Quit that app, or let us know in an [issue](https://github.com/mikeyvibecodes/BringHere/issues). A setting to choose your own shortcut is planned.
</details>

<details>
<summary><b>Why isn't there a "Bring here" option in the Dock's right-click menu?</b></summary>

macOS doesn't let one app add items to another app's Dock menu. BringHere does the next best thing: **clicking an app in the Dock** brings it to your big screen automatically.
</details>

<details>
<summary><b>My Mac went to sleep when I closed the lid</b></summary>

- Check that **Keep Working With Lid Closed** is ticked in the menu. If it says *"Turned off because…"*, it switched itself off for safety. Click it to turn it back on.
- Make sure the monitor was connected **before** you closed the lid.
</details>

<details>
<summary><b>My Mac won't go to sleep anymore</b></summary>

Lid Closed Mode is probably still on. Untick **Keep Working With Lid Closed**. If BringHere isn't running, run this in Terminal:

```sh
sudo pmset -a disablesleep 0
```
</details>

<details>
<summary><b>I want a window on my MacBook screen on purpose</b></summary>

Turn off **Move Apps Automatically** in the menu. Otherwise BringHere moves it back the next time you switch to that app.
</details>

## Uninstall

1. In the menu, untick **Keep Working With Lid Closed** and **Start When Mac Starts**, then click **Quit BringHere**.
2. Drag **BringHere** from Applications to the Trash.
3. Optional cleanup in Terminal:
   ```sh
   tccutil reset Accessibility com.mikeyvibecodes.bringhere
   defaults delete com.mikeyvibecodes.bringhere
   sudo rm -f /etc/sudoers.d/bringhere      # only if you used Lid Closed Mode
   ```

## Privacy

BringHere works **only on your Mac**. It has no internet access, no analytics, and no accounts. It reads only window **positions and sizes**, never what's inside your windows. See [SECURITY.md](SECURITY.md).

---

## Build from source

You need the Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/mikeyvibecodes/BringHere.git
cd BringHere
./scripts/build.sh --install   # build, copy to /Applications, open
```

| Command | Result |
|---|---|
| `./scripts/build.sh` | Builds `build/BringHere.app` |
| `./scripts/build.sh --install` | Builds, installs to `/Applications`, opens it |
| `./scripts/build.sh --zip` | Builds `build/BringHere.zip` |
| `./scripts/build.sh --release` | Builds `build/BringHere.dmg` and `build/BringHere.zip` for a release |

> After each rebuild macOS treats the app as new, so you'll be asked for permission again. `--install` clears the old entry for you.

### How it works

| Part | How |
|---|---|
| Notices apps opening / switching | `NSWorkspace` launch and activate notifications. No polling. |
| Finds apps on the MacBook screen | `CGWindowListCopyWindowInfo` (window bounds only) + `CGDisplayIsBuiltin` |
| Moves windows | Accessibility API (`AXUIElement` position and size), keeping the window's relative spot. Shrinks it if it doesn't fit; a window that filled the old screen fills the new one. |
| Shortcut | Carbon `RegisterEventHotKey`, which needs no extra permission |
| Start at login | `SMAppService.mainApp` |
| Lid Closed Mode | `pmset -a disablesleep` through a two-command sudoers rule; battery from `IOPowerSources`, checked once a minute only while on |
| Icons | Drawn in code: [`scripts/make-icon.swift`](scripts/make-icon.swift) for the app icon, `menuBarIcon()` in [`Sources/main.swift`](Sources/main.swift) for the menu bar |

### Project layout

```
BringHere/
├── Sources/main.swift        # the whole app (~400 lines)
├── Resources/Info.plist      # app bundle info
├── scripts/
│   ├── build.sh              # build / install / zip
│   └── make-icon.swift       # draws the logo and app icon
└── docs/logo-1024.png
```

## Related

- **[Lidless](https://github.com/mikeyvibecodes/Lidless)**: just the Lid Closed Mode, as its own tiny app, with extra options such as choosing the battery level. Use **one** of the two for the lid, not both.

## Roadmap

- [ ] Choose your own shortcut
- [ ] Per-app rules ("always keep Zoom on the MacBook screen")
- [ ] Signed and notarized builds (no "Open Anyway" step)

## Contributing

Ideas, bug reports and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE). Free to use, change and share.
