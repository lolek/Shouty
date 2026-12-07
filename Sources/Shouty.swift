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

    private var showBorder: Bool {
        get { defaults.object(forKey: "showBorder") as? Bool ?? false }
        set { defaults.set(newValue, forKey: "showBorder") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)

        rebuildBorders()

        // Poll 10× per second — practically zero CPU cost.
        let t = Timer(timeInterval: 0.1, target: self, selector: #selector(poll),
                      userInfo: nil, repeats: true)
        t.tolerance = 0.05
        RunLoop.main.add(t, forMode: .common)
        timer = t
        poll()
    }

    // MARK: Caps Lock state

    @objc private func poll() {
        let on = CGEventSource.flagsState(.hidSystemState).contains(.maskAlphaShift)
        if on != capsOn {
            capsOn = on
            render()
        }
    }

    private func render() {
        guard let button = statusItem.button else { return }
        let on = capsOn ?? false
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

        let state = NSMenuItem(title: (capsOn ?? false) ? "Caps Lock: ON" : "Caps Lock: off",
                               action: nil, keyEquivalent: "")
        state.isEnabled = false
        menu.addItem(state)
        menu.addItem(.separator())

        let border = NSMenuItem(title: "Green Border Around Screen",
                                action: #selector(toggleBorder), keyEquivalent: "")
        border.target = self
        border.state = showBorder ? .on : .off
        menu.addItem(border)

        let login = NSMenuItem(title: "Launch at Login",
                               action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Shouty",
                                action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func toggleBorder() {
        showBorder.toggle()
        render()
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
