// Shouty — a loud, can't-miss Caps Lock indicator for the macOS menu bar.
// Needs no permissions: the state is read from CGEventSource (the same source that drives the keyboard LED).

import AppKit
import ServiceManagement

// MARK: - Screen border

final class BorderView: NSView {
    var color: NSColor = .systemGreen
    var lineWidth: CGFloat = 6

    override func draw(_ dirtyRect: NSRect) {
        color.setStroke()
        let path = NSBezierPath(rect: bounds.insetBy(dx: lineWidth / 2, dy: lineWidth / 2))
        path.lineWidth = lineWidth
        path.stroke()
    }
}

// MARK: - App

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var timer: Timer?
    private var capsOn: Bool?
    private var borderWindows: [NSWindow] = []
    private let defaults = UserDefaults.standard
    private let updater = Updater()
    private let animator = IconAnimator()

    private var showBorder: Bool {
        get { defaults.object(forKey: "showBorder") as? Bool ?? false }
        set { defaults.set(newValue, forKey: "showBorder") }
    }

    private var animateIcon: Bool {
        get { defaults.object(forKey: "animateIcon") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "animateIcon") }
    }

    private static let volumes: [(value: Float, title: String)] = [
        (0.1, "10%"), (0.25, "25%"), (0.5, "50%"), (0.75, "75%"), (1, "100%"),
    ]

    /// Volume of Shouty's sounds, 0…1 (on top of the system volume).
    private var soundVolume: Float {
        get { defaults.object(forKey: "soundVolume") as? Float ?? 1 }
        set { defaults.set(newValue, forKey: "soundVolume") }
    }

    /// UID of the chosen output device; nil follows the system default.
    private var outputDevice: String? {
        get { defaults.string(forKey: "outputDevice") }
        set { defaults.set(newValue, forKey: "outputDevice") }
    }

    // Sound packs: (id, menu title). The bundled ones live in Resources/Sounds/<id>-on|off.wav.
    private static let soundPacks: [(id: String, title: String)] = [
        ("whistle", "Slide Whistle"),
        ("horn", "Air Horn & Sad Trombone"),
        ("arcade", "Arcade Power-Up"),
        ("boing", "Boing & Bloop"),
        ("classic", "Classic (Tink & Pop)"),
    ]
    private static let defaultPack = "whistle"

    private var soundPack: String {
        get {
            if let id = defaults.string(forKey: "soundPack") { return id }
            // Migrate the v1.2 on/off switch.
            if defaults.object(forKey: "playSounds") as? Bool == false { return "off" }
            return Self.defaultPack
        }
        set {
            defaults.set(newValue, forKey: "soundPack")
            loadSounds()
        }
    }

    private weak var stateMenuItem: NSMenuItem?

    private var stateTitle: String {
        (capsOn ?? false) ? "Caps Lock: ON" : "Caps Lock: off"
    }

    private var soundOn: NSSound?
    private var soundOff: NSSound?

    private func loadSounds() {
        let id = soundPack
        switch id {
        case "off":
            soundOn = nil; soundOff = nil
        case "classic":
            // Copies, so choosing an output device doesn't touch the shared system sounds.
            soundOn = NSSound(named: "Tink")?.copy() as? NSSound
            soundOff = NSSound(named: "Pop")?.copy() as? NSSound
        default:
            func load(_ name: String) -> NSSound? {
                guard let url = Bundle.main.url(forResource: name, withExtension: "wav",
                                                subdirectory: "Sounds") else { return nil }
                return NSSound(contentsOf: url, byReference: true)
            }
            soundOn = load("\(id)-on")
            soundOff = load("\(id)-off")
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)

        loadSounds()
        rebuildBorders()

        // Poll 10× per second — practically zero CPU cost.
        let t = Timer(timeInterval: 0.1, target: self, selector: #selector(poll),
                      userInfo: nil, repeats: true)
        t.tolerance = 0.05
        RunLoop.main.add(t, forMode: .common)
        timer = t
        poll()

        updater.start()
    }

    // MARK: Caps Lock state

    @objc private func poll() {
        let on = CGEventSource.flagsState(.hidSystemState).contains(.maskAlphaShift)
        if on != capsOn {
            let isChange = capsOn != nil // no sound for the initial state at launch
            capsOn = on
            render()
            stateMenuItem?.title = stateTitle // keeps an open menu in sync
            if isChange {
                playSound(on: on)
                animate(on: on)
            }
        }
    }

    private func playSound(on: Bool) {
        soundOn?.stop()
        soundOff?.stop()
        // Resolved on every play: if the chosen device is unplugged, use the default one.
        let device = connectedOutputDevice(in: AudioOutput.devices())
        soundOn?.playbackDeviceIdentifier = device
        soundOff?.playbackDeviceIdentifier = device
        soundOn?.volume = soundVolume
        soundOff?.volume = soundVolume
        (on ? soundOn : soundOff)?.play()
    }

    private func connectedOutputDevice(in devices: [AudioOutput.Device]) -> String? {
        devices.contains { $0.uid == outputDevice } ? outputDevice : nil
    }

    /// Plays the "on" sound, then the "off" sound.
    private func previewSounds() {
        playSound(on: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            self?.soundOff?.play()
        }
    }

    private func animate(on: Bool) {
        guard animateIcon, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
              let button = statusItem.button else { return }
        statusItem.length = IconAnimator.canvas.width + 4
        animator.play(on: on, in: button) { [weak self] in self?.render() }
    }

    private func render() {
        guard let button = statusItem.button else { return }
        let on = capsOn ?? false
        animator.stop()
        statusItem.length = NSStatusItem.variableLength
        button.title = ""
        if on {
            button.image = Self.badgeImage()
            button.toolTip = "Caps Lock is ON"
        } else {
            let img = NSImage(systemSymbolName: "capslock", accessibilityDescription: "Caps Lock off")
            img?.isTemplate = true
            button.image = img
            button.toolTip = "Caps Lock is off"
        }
        let showFrame = on && showBorder
        for w in borderWindows {
            if showFrame { w.orderFrontRegardless() } else { w.orderOut(nil) }
        }
    }

    /// Inverted icon: white ⇪ symbol on a green rounded square.
    private static func badgeImage() -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .bold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))
        let symbol = NSImage(systemSymbolName: "capslock", accessibilityDescription: "Caps Lock on")?
            .withSymbolConfiguration(config)
        let size = NSSize(width: 24, height: 18)
        let img = NSImage(size: size, flipped: false) { rect in
            NSColor.systemGreen.setFill()
            NSBezierPath(roundedRect: rect, xRadius: 4, yRadius: 4).fill()
            if let symbol {
                let s = symbol.size
                symbol.draw(in: NSRect(x: (rect.width - s.width) / 2,
                                       y: (rect.height - s.height) / 2,
                                       width: s.width, height: s.height))
            }
            return true
        }
        img.isTemplate = false
        return img
    }

    // MARK: Border (one transparent, click-through window per display)

    @objc private func screensChanged() { rebuildBorders() }

    private func rebuildBorders() {
        borderWindows.forEach { $0.orderOut(nil) }
        borderWindows = NSScreen.screens.map { screen in
            let w = NSWindow(contentRect: screen.frame, styleMask: .borderless,
                             backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            w.isOpaque = false
            w.backgroundColor = .clear
            w.hasShadow = false
            w.ignoresMouseEvents = true
            w.level = .screenSaver
            w.collectionBehavior = [.canJoinAllSpaces, .stationary,
                                    .fullScreenAuxiliary, .ignoresCycle]
            w.contentView = BorderView(frame: NSRect(origin: .zero, size: screen.frame.size))
            w.setFrame(screen.frame, display: false)
            return w
        }
        render()
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let about = NSMenuItem(title: "About Shouty", action: #selector(showAbout), keyEquivalent: "")
        about.target = self
        menu.addItem(about)
        menu.addItem(.separator())

        let state = NSMenuItem(title: stateTitle, action: nil, keyEquivalent: "")
        state.isEnabled = false
        menu.addItem(state)
        stateMenuItem = state
        menu.addItem(.separator())

        let border = NSMenuItem(title: "Green Border Around Screen",
                                action: #selector(toggleBorder), keyEquivalent: "")
        border.target = self
        border.state = showBorder ? .on : .off
        menu.addItem(border)

        let animation = NSMenuItem(title: "Funny Icon Animation",
                                   action: #selector(toggleAnimation), keyEquivalent: "")
        animation.target = self
        animation.state = animateIcon ? .on : .off
        menu.addItem(animation)

        let soundItem = NSMenuItem(title: "Sound", action: nil, keyEquivalent: "")
        let soundMenu = NSMenu()
        let current = soundPack
        let off = NSMenuItem(title: "Off", action: #selector(chooseSoundPack(_:)), keyEquivalent: "")
        off.target = self
        off.representedObject = "off"
        off.state = current == "off" ? .on : .off
        soundMenu.addItem(off)
        soundMenu.addItem(.separator())
        for pack in Self.soundPacks {
            let item = NSMenuItem(title: pack.title, action: #selector(chooseSoundPack(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = pack.id
            item.state = current == pack.id ? .on : .off
            soundMenu.addItem(item)
        }
        soundMenu.addItem(.separator())
        let volumeHeader = NSMenuItem(title: "Volume", action: nil, keyEquivalent: "")
        volumeHeader.isEnabled = false
        soundMenu.addItem(volumeHeader)
        let volume = soundVolume
        for level in Self.volumes {
            let item = NSMenuItem(title: level.title,
                                  action: #selector(chooseVolume(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = level.value
            item.state = abs(volume - level.value) < 0.01 ? .on : .off
            item.indentationLevel = 1
            soundMenu.addItem(item)
        }

        soundMenu.addItem(.separator())
        let header = NSMenuItem(title: "Play Through", action: nil, keyEquivalent: "")
        header.isEnabled = false
        soundMenu.addItem(header)
        let devices = AudioOutput.devices()
        let selected = connectedOutputDevice(in: devices)
        let choices: [(uid: String?, name: String)] =
            [(nil, "System Default")] + devices.map { ($0.uid, $0.name) }
        for choice in choices {
            let item = NSMenuItem(title: choice.name,
                                  action: #selector(chooseOutputDevice(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = choice.uid
            item.state = selected == choice.uid ? .on : .off
            item.indentationLevel = 1
            soundMenu.addItem(item)
        }
        soundItem.submenu = soundMenu
        menu.addItem(soundItem)

        let login = NSMenuItem(title: "Launch at Login",
                               action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())

        let check = NSMenuItem(title: "Check for Updates…",
                               action: #selector(checkForUpdates), keyEquivalent: "")
        check.target = self
        menu.addItem(check)

        let auto = NSMenuItem(title: "Automatically Check for Updates",
                              action: #selector(toggleAutoUpdates), keyEquivalent: "")
        auto.target = self
        auto.state = updater.automaticChecks ? .on : .off
        menu.addItem(auto)

        let version = NSMenuItem(title: "Shouty \(updater.currentVersion)", action: nil, keyEquivalent: "")
        version.isEnabled = false
        menu.addItem(version)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Shouty",
                                action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func toggleBorder() {
        showBorder.toggle()
        render()
    }

    @objc private func showAbout() {
        let credits = NSMutableAttributedString()
        let body: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: NSColor.labelColor,
        ]
        let center = NSMutableParagraphStyle()
        center.alignment = .center
        credits.append(NSAttributedString(
            string: "A loud, can't-miss Caps Lock indicator for the macOS menu bar.\n\n"
                + "Created by Lukáš Barczay\nBuilt with Claude by Anthropic\n\n", attributes: body))
        var link = body
        link[.link] = URL(string: "https://github.com/lolek/Shouty")!
        credits.append(NSAttributedString(string: "github.com/lolek/Shouty", attributes: link))
        credits.append(NSAttributedString(string: "\n\nFree and open source under the MIT License.", attributes: body))
        credits.addAttribute(.paragraphStyle, value: center,
                             range: NSRange(location: 0, length: credits.length))

        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "Shouty",
            .credits: credits,
        ])
    }

    @objc private func chooseSoundPack(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        soundPack = id
        previewSounds()
    }

    @objc private func chooseOutputDevice(_ sender: NSMenuItem) {
        outputDevice = sender.representedObject as? String
        previewSounds()
    }

    @objc private func chooseVolume(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? Float else { return }
        soundVolume = value
        previewSounds()
    }

    @objc private func toggleAnimation() {
        animateIcon.toggle()
        render()
    }

    @objc private func checkForUpdates() {
        updater.check(userInitiated: true)
    }

    @objc private func toggleAutoUpdates() {
        updater.automaticChecks.toggle()
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't change Launch at Login"
            alert.informativeText = "Move Shouty.app to your Applications folder and try again.\n\n\(error.localizedDescription)"
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }
}

// MARK: - Entry point

@main
struct ShoutyMain {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory) // no Dock icon
        app.run()
        _ = delegate // keep the delegate alive for the app's lifetime
    }
}
