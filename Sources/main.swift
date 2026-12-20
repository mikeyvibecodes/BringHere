// BringHere — keeps your apps off the MacBook screen and on your big monitor.
//
//  • Auto-move: when an app opens, or you click it in the Dock, any of its
//    windows sitting on the MacBook screen are moved to your external monitor.
//  • Backup button (⌃⌥⌘M): moves the app you're using to the screen your mouse
//    is on — for the rare window that still ends up on the MacBook screen.
//  • Menu-bar list of apps that currently have windows on the MacBook screen.
//
// Single file, no dependencies. Uses the Accessibility API to move windows.

import Cocoa
import Carbon
import ServiceManagement
import IOKit.ps

let repoURL = URL(string: "https://github.com/mikeyvibecodes/BringHere#readme")!
let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"

// MARK: - Screens

func displayID(_ s: NSScreen) -> CGDirectDisplayID {
    (s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
}
func isBuiltin(_ s: NSScreen) -> Bool { CGDisplayIsBuiltin(displayID(s)) != 0 }

/// NSScreen rect (bottom-left origin) -> global top-left coords used by AX and CGWindowList.
func toTopLeft(_ r: NSRect) -> CGRect {
    let primaryH = NSScreen.screens.first?.frame.height ?? 0
    return CGRect(x: r.minX, y: primaryH - r.maxY, width: r.width, height: r.height)
}

/// The screen that shows the biggest part of `r`.
func screen(containing r: CGRect) -> NSScreen? {
    var best: NSScreen?; var bestArea: CGFloat = 0
    for s in NSScreen.screens {
        let i = toTopLeft(s.frame).intersection(r)
        let a = i.isNull ? 0 : i.width * i.height
        if a > bestArea { bestArea = a; best = s }
    }
    return best
}

var builtinScreen: NSScreen? { NSScreen.screens.first(where: isBuiltin) }

/// The largest external monitor.
var externalScreen: NSScreen? {
    NSScreen.screens.filter { !isBuiltin($0) }
        .max(by: { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height })
}

/// "Here": the screen under the mouse, unless that's the MacBook screen.
var targetScreen: NSScreen? {
    let m = NSEvent.mouseLocation
    if let s = NSScreen.screens.first(where: { NSMouseInRect(m, $0.frame, false) }), !isBuiltin(s) { return s }
    return externalScreen
}

// MARK: - Moving windows (Accessibility API)

func attr<T>(_ el: AXUIElement, _ name: String) -> T? {
    var v: CFTypeRef?
    guard AXUIElementCopyAttributeValue(el, name as CFString, &v) == .success else { return nil }
    return v as? T
}

func frame(of w: AXUIElement) -> CGRect? {
    guard let p: AXValue = attr(w, kAXPositionAttribute), let s: AXValue = attr(w, kAXSizeAttribute) else { return nil }
    var pt = CGPoint.zero, sz = CGSize.zero
    AXValueGetValue(p, .cgPoint, &pt); AXValueGetValue(s, .cgSize, &sz)
    return CGRect(origin: pt, size: sz)
}

func setPos(_ w: AXUIElement, _ p: CGPoint) {
    var p = p
    if let v = AXValueCreate(.cgPoint, &p) { AXUIElementSetAttributeValue(w, kAXPositionAttribute as CFString, v) }
}
func setSize(_ w: AXUIElement, _ s: CGSize) {
    var s = s
    if let v = AXValueCreate(.cgSize, &s) { AXUIElementSetAttributeValue(w, kAXSizeAttribute as CFString, v) }
}

/// Normal, visible windows of an app (skips minimized and full-screen ones).
func windows(of pid: pid_t) -> [AXUIElement] {
    let ws: [AXUIElement] = attr(AXUIElementCreateApplication(pid), kAXWindowsAttribute) ?? []
    return ws.filter { w in
        let minimized: Bool = attr(w, kAXMinimizedAttribute) ?? false
        let fullscreen: Bool = attr(w, "AXFullScreen") ?? false
        let role: String = attr(w, kAXRoleAttribute) ?? ""
        return role == kAXWindowRole && !minimized && !fullscreen
    }
}

/// Moves one window to `dst`, keeping its relative position. Shrinks it if it
/// doesn't fit; a window that filled the old screen fills the new one.
func move(_ w: AXUIElement, to dst: NSScreen) {
    guard let f = frame(of: w), let src = screen(containing: f), src != dst else { return }
    let s = toTopLeft(src.visibleFrame), d = toTopLeft(dst.visibleFrame)

    let wasFilling = f.width >= s.width * 0.95 && f.height >= s.height * 0.9
    let size = wasFilling ? d.size : CGSize(width: min(f.width, d.width), height: min(f.height, d.height))
    func frac(_ off: CGFloat, _ room: CGFloat) -> CGFloat { room <= 0 ? 0.5 : min(max(off / room, 0), 1) }
    let fx = frac(f.minX - s.minX, s.width - f.width)
    let fy = frac(f.minY - s.minY, s.height - f.height)
    let origin = CGPoint(x: d.minX + fx * (d.width - size.width), y: d.minY + fy * (d.height - size.height))

    setPos(w, origin)   // move first, so the small screen doesn't limit the new size
    setSize(w, size)
    setPos(w, origin)   // some apps nudge themselves after a resize
}

/// macOS activates loginwindow when locking. Moving its window leaves a
/// laptop-sized lock screen over the external display's wallpaper.
func canMoveWindows(of app: NSRunningApplication) -> Bool {
    !app.isTerminated && app.processIdentifier != getpid() && app.bundleIdentifier != "com.apple.loginwindow"
}

/// Moves an app's windows to `dst`. With `onlyFromBuiltin`, only windows that
/// are on the MacBook screen are touched.
@discardableResult
func bring(_ app: NSRunningApplication, to dst: NSScreen, onlyFromBuiltin: Bool) -> Int {
    guard canMoveWindows(of: app) else { return 0 }
    var n = 0
    for w in windows(of: app.processIdentifier) {
        guard let f = frame(of: w), let cur = screen(containing: f), cur != dst else { continue }
        if onlyFromBuiltin && !isBuiltin(cur) { continue }
        move(w, to: dst); n += 1
    }
    return n
}

/// Apps that have a visible window on the MacBook screen right now.
/// Uses CGWindowList, which is cheap and needs no extra permission.
func appsOnBuiltin() -> [NSRunningApplication] {
    guard builtinScreen != nil, NSScreen.screens.count > 1 else { return [] }
    let list = (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]) ?? []
    var pids = [pid_t]()
    for w in list {
        guard (w[kCGWindowLayer as String] as? Int) == 0,
              let bd = w[kCGWindowBounds as String] as? NSDictionary,
              let r = CGRect(dictionaryRepresentation: bd), r.width > 60, r.height > 60,
              let pid = w[kCGWindowOwnerPID as String] as? pid_t,
              screen(containing: r).map(isBuiltin) == true,
              !pids.contains(pid) else { continue }
        pids.append(pid)
    }
    return pids.compactMap { NSRunningApplication(processIdentifier: $0) }
        .filter { $0.activationPolicy == .regular && canMoveWindows(of: $0) }
}

// MARK: - Lid Closed Mode helpers
//
// macOS only stays awake with the lid closed when it's plugged in. On battery,
// the only way is the system setting `pmset -a disablesleep 1`. Changing it
// needs admin rights, so a one-time setup adds a sudoers rule that allows
// exactly these two commands, and nothing else, without a password.

let sudoersPath = "/etc/sudoers.d/bringhere"
let lowBatteryLimit = 10

@discardableResult
func run(_ path: String, _ args: [String]) -> (status: Int32, output: String) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args
    let out = Pipe(); p.standardOutput = out; p.standardError = Pipe()
    do { try p.run() } catch { return (-1, "") }
    let data = out.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    return (p.terminationStatus, String(decoding: data, as: UTF8.self))
}

/// Turns system sleep off/on. Fails (returns false) until the one-time setup is done.
func setSleepDisabled(_ on: Bool) -> Bool {
    run("/usr/bin/sudo", ["-n", "/usr/bin/pmset", "-a", "disablesleep", on ? "1" : "0"]).status == 0
}

/// One-time setup: shows the standard macOS password prompt and installs the sudoers rule.
func installLidHelper() -> Bool {
    let user = NSUserName()
    guard user.range(of: #"^[A-Za-z0-9._-]+$"#, options: .regularExpression) != nil else { return false }
    let rule = "\(user) ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1"
    let sh = """
    t=$(/usr/bin/mktemp) && printf '%s\\n' '# Added by BringHere (Lid Closed Mode). Remove this file to undo.' '\(rule)' > "$t" \
    && /usr/sbin/visudo -cf "$t" >/dev/null && /usr/bin/install -m 0440 -o root -g wheel "$t" \(sudoersPath); r=$?; rm -f "$t"; exit $r
    """
    let esc = sh.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    let src = "do shell script \"\(esc)\" with administrator privileges with prompt \"BringHere needs your password once to set up Lid Closed Mode.\""
    var err: NSDictionary?
    NSAppleScript(source: src)?.executeAndReturnError(&err)
    return err == nil
}

/// True when the MacBook lid is closed.
func lidIsClosed() -> Bool {
    let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
    guard root != 0 else { return false }
    defer { IOObjectRelease(root) }
    let v = IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    return (v as? Bool) ?? false
}

/// macOS only decides to sleep at the moment the lid closes. So when Lid Closed
/// Mode turns off while the lid is already shut, do what macOS would have done:
/// sleep, unless the Mac is charging with a monitor attached (normal clamshell use).
func sleepIfLidClosed() {
    guard lidIsClosed() else { return }
    let charging = battery().map { !$0.onBattery } ?? true
    if charging && externalScreen != nil { return }
    run("/usr/bin/pmset", ["sleepnow"])
}

/// Battery level (0–100) and whether the Mac is running on battery. nil on desktops.
func battery() -> (percent: Int, onBattery: Bool)? {
    let info = IOPSCopyPowerSourcesInfo().takeRetainedValue()
    let list = IOPSCopyPowerSourcesList(info).takeRetainedValue() as NSArray
    for ps in list {
        guard let d = IOPSGetPowerSourceDescription(info, ps as CFTypeRef)?.takeUnretainedValue() as NSDictionary?,
              let cur = d[kIOPSCurrentCapacityKey] as? Int, let cap = d[kIOPSMaxCapacityKey] as? Int, cap > 0 else { continue }
        return (cur * 100 / cap, (d[kIOPSPowerSourceStateKey] as? String) == kIOPSBatteryPowerValue)
    }
    return nil
}

// MARK: - Menu-bar icon (drawn in code so it's crisp and adapts to light/dark)

func menuBarIcon() -> NSImage {
    let img = NSImage(size: NSSize(width: 22, height: 18), flipped: true) { _ in
        NSColor.black.set()
        // big monitor
        let mon = NSBezierPath(roundedRect: NSRect(x: 8.2, y: 1.7, width: 12.6, height: 9), xRadius: 1.6, yRadius: 1.6)
        mon.lineWidth = 1.4; mon.stroke()
        let stand = NSBezierPath()
        stand.move(to: NSPoint(x: 14.5, y: 10.7)); stand.line(to: NSPoint(x: 14.5, y: 13.2))
        stand.move(to: NSPoint(x: 11.8, y: 13.6)); stand.line(to: NSPoint(x: 17.2, y: 13.6))
        stand.lineWidth = 1.4; stand.lineCapStyle = .round; stand.stroke()
        // small laptop, filled = screen switched off
        NSBezierPath(roundedRect: NSRect(x: 1.6, y: 10.6, width: 6.2, height: 4.2), xRadius: 0.9, yRadius: 0.9).fill()
        let base = NSBezierPath(); base.move(to: NSPoint(x: 0.8, y: 16)); base.line(to: NSPoint(x: 8.6, y: 16))
        base.lineWidth = 1.3; base.lineCapStyle = .round; base.stroke()
        // arrow from the laptop into the monitor
        let a = NSBezierPath()
        a.move(to: NSPoint(x: 3.2, y: 8.6))
        a.curve(to: NSPoint(x: 10.8, y: 5.4), controlPoint1: NSPoint(x: 3.0, y: 5.8), controlPoint2: NSPoint(x: 6.5, y: 5.4))
        a.lineWidth = 1.4; a.lineCapStyle = .round; a.stroke()
        let h = NSBezierPath()
        h.move(to: NSPoint(x: 13.2, y: 5.4)); h.line(to: NSPoint(x: 10.2, y: 3.4)); h.line(to: NSPoint(x: 10.2, y: 7.4)); h.close()
        h.fill()
        return true
    }
    img.isTemplate = true
    img.accessibilityDescription = "BringHere"
    return img
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    static let shared = AppDelegate()
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu = NSMenu()
    var hotKey: EventHotKeyRef?
    var permissionTimer: Timer?
    var lidTimer: Timer?
    var lidNote: String?      // why Lid Closed Mode last turned itself off
    var waitingForMonitor = false  // after a restart the monitor can show up a moment late

    var autoMove: Bool {
        get { UserDefaults.standard.object(forKey: "autoMove") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "autoMove") }
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        statusItem.button?.image = menuBarIcon()
        statusItem.button?.toolTip = "BringHere"
        menu.delegate = self
        statusItem.menu = menu

        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(appEvent(_:)), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        nc.addObserver(self, selector: #selector(appEvent(_:)), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        registerHotKey()

        // First run: start with the Mac by default.
        if !UserDefaults.standard.bool(forKey: "loginSetupDone") {
            try? SMAppService.mainApp.register()
            UserDefaults.standard.set(true, forKey: "loginSetupDone")
        }

        // Lid Closed Mode: pick up where we left off, and watch for the monitor being unplugged.
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        if lidMode {
            if externalScreen != nil { resumeLidMode() } else {
                // Don't stay awake while waiting, and don't sleep either: just wait.
                _ = setSleepDisabled(false)
                waitingForMonitor = true
            }
        }

        if !AXIsProcessTrusted() { showWelcome() }
    }

    func applicationWillTerminate(_ n: Notification) {
        // Never leave the Mac unable to sleep after BringHere quits.
        if lidMode { _ = setSleepDisabled(false); sleepIfLidClosed() }
    }

    // MARK: Lid Closed Mode

    var lidMode: Bool {
        get { UserDefaults.standard.bool(forKey: "lidMode") }
        set { UserDefaults.standard.set(newValue, forKey: "lidMode") }
    }

    @objc func toggleLidMode() {
        if lidMode { lidOff(nil); return }

        guard externalScreen != nil else {
            info("Connect your monitor first", "Lid Closed Mode only works while an external monitor is connected.")
            return
        }
        if batteryTooLow, let b = battery() {
            info("Battery too low", "Your battery is at \(b.percent)%. Lid Closed Mode turns off at \(lowBatteryLimit)% so your Mac doesn't run flat. Plug in first.")
            return
        }
        if !UserDefaults.standard.bool(forKey: "lidIntroSeen") {
            NSApp.activate(ignoringOtherApps: true)
            let a = NSAlert()
            a.icon = NSImage(systemSymbolName: "laptopcomputer", accessibilityDescription: nil)
            a.messageText = "Keep working with the lid closed"
            a.informativeText = """
            Close your MacBook and keep using your monitor, even on battery.

            Good to know:
            • You'll need an external keyboard and mouse.
            • Your Mac won't go to sleep while this is on.
            • It turns off by itself when the battery hits \(lowBatteryLimit)% or the monitor is unplugged, so your Mac never gets stuck awake in a bag.

            The first time, macOS asks for your password.
            """
            a.addButton(withTitle: "Turn On")
            a.addButton(withTitle: "Cancel")
            guard a.runModal() == .alertFirstButtonReturn else { return }
            UserDefaults.standard.set(true, forKey: "lidIntroSeen")
        }
        if !setSleepDisabled(true) {
            guard installLidHelper(), setSleepDisabled(true) else {
                info("Couldn't turn it on", "Lid Closed Mode needs your Mac password once. Please try again.")
                return
            }
        }
        lidMode = true
        lidNote = nil
        startLidWatch()
    }

    var batteryTooLow: Bool { battery().map { $0.onBattery && $0.percent <= lowBatteryLimit } ?? false }

    /// Turns back on after a restart, quietly.
    func resumeLidMode() {
        waitingForMonitor = false
        if batteryTooLow { lidOff("battery was low"); return }
        if setSleepDisabled(true) { startLidWatch() } else { lidOff(nil) }
    }

    /// Turns the mode off; `reason` is shown in the menu when it turned itself off.
    func lidOff(_ reason: String?) {
        waitingForMonitor = false
        _ = setSleepDisabled(false)
        lidMode = false
        lidNote = reason
        lidTimer?.invalidate(); lidTimer = nil
        sleepIfLidClosed()
    }

    /// While on, check the battery once a minute. Cheap, and only runs while the mode is on.
    func startLidWatch() {
        lidTimer?.invalidate()
        lidTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.checkBattery() }
        checkBattery()
    }

    func checkBattery() {
        guard lidMode, let b = battery(), b.onBattery, b.percent <= lowBatteryLimit else { return }
        lidOff("battery was low (\(b.percent)%)")
    }

    @objc func screensChanged() {
        if waitingForMonitor, externalScreen != nil { resumeLidMode() }
        guard lidMode, !waitingForMonitor, externalScreen == nil else { return }
        // Screens can blink off for a moment while waking up, so wait before deciding.
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
            if self.lidMode && !self.waitingForMonitor && externalScreen == nil { self.lidOff("the monitor was unplugged") }
        }
    }

    func info(_ title: String, _ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert(); a.messageText = title; a.informativeText = text; a.runModal()
    }

    // MARK: permission

    func showWelcome() {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.icon = NSApp.applicationIconImage
        a.messageText = "One quick step"
        a.informativeText = """
        BringHere needs your OK to move app windows.

        1. Click “Open Settings”.
        2. Turn on the switch next to BringHere.

        That's it. BringHere lives in your menu bar (top right).
        """
        a.addButton(withTitle: "Open Settings")
        a.addButton(withTitle: "Later")
        if a.runModal() == .alertFirstButtonReturn { openPermissionSettings() }
    }

    @objc func openPermissionSettings() {
        // Adds BringHere to the list in Settings, then opens that page.
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": false] as CFDictionary)
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
        watchForPermission()
    }

    /// Checks every second until permission is given, then says thanks once.
    func watchForPermission() {
        permissionTimer?.invalidate()
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] t in
            guard AXIsProcessTrusted() else { return }
            t.invalidate(); self?.permissionTimer = nil
            NSApp.activate(ignoringOtherApps: true)
            let a = NSAlert()
            a.icon = NSApp.applicationIconImage
            a.messageText = "You're all set 🎉"
            a.informativeText = "Apps will now open on your big screen.\n\nIf one ever gets stuck on the MacBook screen, press  ⌃ ⌥ ⌘ M  to bring it to you."
            a.runModal()
        }
    }

    // MARK: auto-move

    /// Runs when an app opens or comes to the front. Checks a few times,
    /// because new windows can appear a moment after the app starts.
    @objc func appEvent(_ n: Notification) {
        guard autoMove, AXIsProcessTrusted(),
              let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              canMoveWindows(of: app) else { return }
        let delays: [Double] = n.name == NSWorkspace.didLaunchApplicationNotification ? [0.3, 1.0, 2.5, 5.0] : [0.05, 0.5]
        for d in delays {
            DispatchQueue.main.asyncAfter(deadline: .now() + d) {
                guard self.autoMove, builtinScreen != nil, let dst = externalScreen else { return }
                bring(app, to: dst, onlyFromBuiltin: true)
            }
        }
    }

    // MARK: backup button

    @objc func bringCurrentApp() {
        guard AXIsProcessTrusted() else { openPermissionSettings(); return }
        guard let app = NSWorkspace.shared.frontmostApplication, let dst = targetScreen ?? NSScreen.main else { return }
        bring(app, to: dst, onlyFromBuiltin: false)
    }

    // MARK: menu (rebuilt every time it opens, so it's always up to date)

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let allowed = AXIsProcessTrusted()
        let bigName = externalScreen?.localizedName ?? "your big screen"
        let twoScreens = builtinScreen != nil && externalScreen != nil

        // Status
        let status: String
        if !allowed { status = "Needs your OK to work" }
        else if !twoScreens { status = "Connect a monitor to get started" }
        else if !autoMove { status = "Auto-move is off" }
        else { status = "On — apps open on \(bigName)" }
        header("BringHere", status)

        if !allowed {
            menu.addItem(.separator())
            item("⚠️  Allow BringHere to Move Windows…", "Click, then turn on BringHere in Settings",
                 #selector(openPermissionSettings))
        }

        // Apps stuck on the MacBook screen
        let apps = appsOnBuiltin()
        if !apps.isEmpty {
            menu.addItem(.separator())
            section("On your MacBook screen")
            for a in apps {
                let mi = item(a.localizedName ?? "App", "Click to move it to \(bigName)", #selector(bringApp(_:)))
                mi.representedObject = a
                mi.image = a.icon.map { i in let c = i.copy() as! NSImage; c.size = NSSize(width: 18, height: 18); return c }
                mi.isEnabled = allowed
            }
            if apps.count > 1 { item("Move All", "Move every app above to \(bigName)", #selector(bringAll)).isEnabled = allowed }
        }

        // Backup button
        menu.addItem(.separator())
        section("Backup button")
        let b = item("Bring Current App to Me", "Use if an app gets stuck on the MacBook screen",
                     #selector(bringCurrentApp), symbol: "arrow.up.forward.app")
        b.keyEquivalent = "m"; b.keyEquivalentModifierMask = [.control, .option, .command]

        // Lid Closed Mode
        menu.addItem(.separator())
        section("Lid closed")
        let lidSub: String
        if waitingForMonitor {
            lidSub = "On — waiting for your monitor"
        } else if lidMode {
            let pct = battery().map { $0.onBattery ? " · battery \($0.percent)%" : " · charging" } ?? ""
            lidSub = "On — you can close the lid\(pct)"
        } else if let note = lidNote {
            lidSub = "Turned off because \(note)"
        } else {
            lidSub = "Close the lid, keep using your monitor"
        }
        item("Keep Working With Lid Closed", lidSub, #selector(toggleLidMode),
             symbol: "laptopcomputer").state = lidMode ? .on : .off

        // Settings
        menu.addItem(.separator())
        section("Settings")
        item("Move Apps Automatically", "Apps skip the MacBook screen", #selector(toggleAuto),
             symbol: "wand.and.stars").state = autoMove ? .on : .off
        item("Start When Mac Starts", "Open BringHere when you log in", #selector(toggleLogin),
             symbol: "power").state = SMAppService.mainApp.status == .enabled ? .on : .off

        menu.addItem(.separator())
        item("Help", nil, #selector(openHelp), symbol: "questionmark.circle")
        let q = item("Quit BringHere", nil, #selector(NSApplication.terminate(_:)), symbol: "xmark.circle")
        q.target = NSApp; q.keyEquivalent = "q"
    }

    func header(_ title: String, _ sub: String) {
        let mi = NSMenuItem()
        let t = NSMutableAttributedString(string: title + "  ", attributes: [.font: NSFont.boldSystemFont(ofSize: 13)])
        t.append(NSAttributedString(string: "v\(appVersion)", attributes: [
            .font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.tertiaryLabelColor]))
        mi.attributedTitle = t
        mi.image = NSApp.applicationIconImage.map { i in let c = i.copy() as! NSImage; c.size = NSSize(width: 28, height: 28); return c }
        if #available(macOS 14.4, *) { mi.subtitle = sub }
        mi.isEnabled = false
        menu.addItem(mi)
        if #unavailable(macOS 14.4) { section(sub) }
    }

    func section(_ title: String) {
        if #available(macOS 14, *) { menu.addItem(.sectionHeader(title: title)) }
        else { let mi = NSMenuItem(title: title, action: nil, keyEquivalent: ""); mi.isEnabled = false; menu.addItem(mi) }
    }

    @discardableResult
    func item(_ title: String, _ sub: String?, _ sel: Selector, symbol: String? = nil) -> NSMenuItem {
        let mi = NSMenuItem(title: title, action: sel, keyEquivalent: "")
        mi.target = self
        if let sub, #available(macOS 14.4, *) { mi.subtitle = sub }
        if let symbol { mi.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) }
        menu.addItem(mi)
        return mi
    }

    // MARK: actions

    @objc func bringApp(_ sender: NSMenuItem) {
        guard let a = sender.representedObject as? NSRunningApplication, let dst = targetScreen else { return }
        bring(a, to: dst, onlyFromBuiltin: true)
        a.activate()
    }
    @objc func bringAll() {
        guard let dst = targetScreen else { return }
        for a in appsOnBuiltin() { bring(a, to: dst, onlyFromBuiltin: true) }
    }
    @objc func toggleAuto() { autoMove.toggle() }
    @objc func toggleLogin() {
        let s = SMAppService.mainApp
        do { if s.status == .enabled { try s.unregister() } else { try s.register() } }
        catch { NSLog("BringHere: login item error: \(error)") }
    }
    @objc func openHelp() { NSWorkspace.shared.open(repoURL) }

    // MARK: shortcut ⌃⌥⌘M (Carbon hot key — needs no extra permission)

    func registerHotKey() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { AppDelegate.shared.bringCurrentApp() }
            return noErr
        }, 1, &spec, nil, nil)
        let id = EventHotKeyID(signature: OSType(0x42524E48), id: 1) // 'BRNH'
        RegisterEventHotKey(UInt32(kVK_ANSI_M), UInt32(cmdKey | optionKey | controlKey), id,
                            GetApplicationEventTarget(), 0, &hotKey)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

// If BringHere is stopped with a kill signal (e.g. `pkill`), quit properly so
// Lid Closed Mode is switched off instead of being left on.
signal(SIGTERM, SIG_IGN)
let sigterm = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
sigterm.setEventHandler { NSApp.terminate(nil) }
sigterm.resume()

app.delegate = AppDelegate.shared
app.run()
