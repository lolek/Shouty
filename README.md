# Shouty ⇪

**A loud, can't-miss Caps Lock indicator for the macOS menu bar.**

Typing in all caps is shouting. Shouty tells you when you're doing it by accident, so you never have to glance down at the keyboard LED again.

- **Caps Lock on:** the ⇪ icon turns into a green, inverted badge you can't miss. Optionally, a thin green border can frame every display too (click-through, also shows over full-screen apps).
- **Caps Lock off:** just a subtle system ⇪ icon.
- **No permissions needed.** No Accessibility, no Input Monitoring. Shouty reads the same system state that drives the keyboard LED.
- **Sounds:** a short "tink" when Caps Lock turns on and a soft "pop" when it turns off.
- **Automatic updates** straight from GitHub Releases (checks at launch and every 6 hours; install with one click).
- Everything is switchable from the menu: border, sounds, launch at login, automatic update checks.
- Tiny native Swift app (one source file). Universal binary (Apple Silicon and Intel), macOS 13 Ventura or later.

## Install

Download `Shouty.zip` from the [latest release](../../releases/latest), unzip, and move **Shouty.app** to Applications.

Shouty is not notarized, so the first time you open it, right-click the app and choose **Open**. After that, updates install themselves.

## Build from source

1. Install the Xcode Command Line Tools once: `xcode-select --install`
2. Double-click `build.command` (or run `./build.command`).
3. Move `build/Shouty.app` to Applications and launch it.
4. Turn on **Launch at Login** in Shouty's menu.

## Why?

The classic open-source option, [MacOS-CapsLockIndicator](https://github.com/HyDevelop/MacOS-CapsLockIndicator), hasn't been updated in years. Shouty is a small, modern, dependency-free replacement.

## License

MIT
