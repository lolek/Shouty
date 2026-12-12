# LolCaps ⇪

**A loud, can't-miss Caps Lock indicator for the macOS menu bar.**

**Website:** [help.lolek.cz/lolcaps](https://help.lolek.cz/lolcaps/) · **[Download the latest version](../../releases/latest)**

Typing in all caps is shouting. LolCaps tells you when you're doing it by accident, so you never have to glance down at the keyboard LED again.

- **Caps Lock on:** the ⇪ icon turns into a green, inverted badge you can't miss. Optionally, a thin green border can frame every display too (click-through, also shows over full-screen apps).
- **Caps Lock off:** just a subtle system ⇪ icon.
- **Geometric icon animation:** turning Caps Lock on opens a green line that fills up into the badge, finished with a glint of light; turning it off drains it back down and the plain ⇪ rises in. The icon keeps the same width, so nothing in the menu bar shifts. Can be switched off (*Animate Icon*), and respects the macOS *Reduce motion* setting.
- **Volume slider** right in the menu (*Sound → Volume*), on top of the system volume.
- **Pick where the sounds play:** speakers, headphones, a display or any other output device (*Sound → Play Through*), independent of the system default.
- **No permissions needed.** No Accessibility, no Input Monitoring. LolCaps reads the same system state that drives the keyboard LED.
- **Funny sounds** when Caps Lock turns on and off. Pick a pack in the menu:
  - **Slide Whistle** (default) – *fiiiuup!* up, *fiuuuu…* down
  - **Air Horn & Sad Trombone** – *BWAP-BWAAAP!* … *wah-wah-wah-waaah*
  - **Arcade Power-Up** – 8-bit power-up / power-down
  - **Boing & Bloop** – cartoon spring and a water drop
  - **Classic (Tink & Pop)** – the subtle macOS system sounds
  - or **Off**

  All sounds are synthesized from scratch by [`tools/make_sounds.py`](tools/make_sounds.py), so they're original and MIT-licensed like the rest of LolCaps.
- **Automatic updates** straight from GitHub Releases (checks at launch and every 6 hours; install with one click).
- **About window** with a live demo of the icon animation.
- Everything is switchable from the menu: border, icon animation, sound pack, volume, output device, launch at login, automatic update checks.
- Tiny native Swift app (a few source files). Universal binary (Apple Silicon and Intel), macOS 13 Ventura or later.

## Install

Download `LolCaps.zip` from the [latest release](../../releases/latest), unzip, and move **LolCaps.app** to Applications.

LolCaps is not notarized, so the first time you open it, right-click the app and choose **Open**. After that, updates install themselves.

## Build from source

1. Install the Xcode Command Line Tools once: `xcode-select --install`
2. Double-click `build.command` (or run `./build.command`).
3. Move `build/LolCaps.app` to Applications and launch it.
4. Turn on **Launch at Login** in LolCaps' menu.

## Formerly Shouty

LolCaps was called **Shouty** up to version 1.5.2. If you have Shouty installed, just use *Check for Updates…*: it updates to LolCaps and keeps all your settings. The app in your Applications folder keeps its old file name `Shouty.app`; you can rename it to `LolCaps.app` if you like (quit it first, and afterwards switch *Launch at Login* off and on again).

## Why?

The classic open-source option, [MacOS-CapsLockIndicator](https://github.com/HyDevelop/MacOS-CapsLockIndicator), hasn't been updated in years. Shouty is a small, modern, dependency-free replacement.

## License

MIT
