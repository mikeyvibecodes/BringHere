# Contributing to BringHere

Thanks for helping! BringHere is meant to stay **small, simple and friendly**, so please keep that in mind.

## Reporting a bug

Open an [issue](https://github.com/mikeyvibecodes/BringHere/issues/new/choose) and include:

- Your macOS version and Mac model (Apple silicon or Intel)
- How your screens are set up (for example, "MacBook + one 4K monitor")
- Which app didn't behave, and what you expected
- Whether the [backup button](README.md#-the-backup-button) (`⌃⌥⌘M`) worked

## Suggesting an idea

Open an issue describing the problem first and the solution second. Small, focused ideas are the easiest to accept.

## Making a change

1. Fork the repo and create a branch: `git checkout -b my-change`
2. Build and try it on your Mac:
   ```sh
   ./scripts/build.sh --install
   ```
   Each new build needs the Accessibility permission again. `--install` clears the old entry so you can just turn it back on.
3. Test with **two screens** (built-in + external) and with **one screen**.
4. Open a pull request saying **what** changed and **why**.

## Style guide

- The app is a single file, [`Sources/main.swift`](Sources/main.swift). Please keep it that way unless it truly needs to grow.
- **No third-party dependencies.**
- **No background polling.** React to system notifications instead.
- **Plain words in the UI.** Write menu text a non-technical person understands at a glance ("Move Apps Automatically", not "Enable window relocation policy").
- Comments explain *why*, not *what*.

## Changing the icons

- App icon and logo: edit [`scripts/make-icon.swift`](scripts/make-icon.swift), then run `swift scripts/make-icon.swift docs` to update `docs/logo-1024.png`.
- Menu-bar icon: edit `menuBarIcon()` in `Sources/main.swift`. Keep it a single-color *template* image so it adapts to light and dark menu bars.

## Releasing (maintainers)

1. Bump `CFBundleShortVersionString` in `Resources/Info.plist`.
2. Add an entry to [`CHANGELOG.md`](CHANGELOG.md).
3. Build and publish:
   ```sh
   ./scripts/build.sh --release
   gh release create vX.Y.Z build/BringHere.dmg build/BringHere.zip --title "BringHere vX.Y.Z" --notes-file <notes>
   ```
