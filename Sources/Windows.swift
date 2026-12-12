// Windows — the volume slider inside the Sound menu and the About window.

import AppKit

// MARK: - Volume slider (lives inside an NSMenuItem)

final class VolumeSliderView: NSView {
    private let slider = NSSlider()
    private let onChange: (Float, Bool) -> Void

    /// `onChange(value, finished)`: `finished` is true when the mouse button is released.
    init(value: Float, onChange: @escaping (Float, Bool) -> Void) {
        self.onChange = onChange
        super.init(frame: NSRect(x: 0, y: 0, width: 240, height: 30))

        let quiet = NSImageView(image: NSImage(systemSymbolName: "speaker.fill",
                                               accessibilityDescription: "Quiet")!)
        let loud = NSImageView(image: NSImage(systemSymbolName: "speaker.wave.3.fill",
                                              accessibilityDescription: "Loud")!)
        for icon in [quiet, loud] {
            icon.contentTintColor = .secondaryLabelColor
            icon.symbolConfiguration = .init(pointSize: 11, weight: .regular)
        }
        slider.minValue = 0.05
        slider.maxValue = 1
        slider.doubleValue = Double(value)
        slider.isContinuous = true
        slider.controlSize = .small
        slider.target = self
        slider.action = #selector(changed)
        slider.setAccessibilityLabel("Volume")

        for v in [quiet, slider, loud] as [NSView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            addSubview(v)
        }
        NSLayoutConstraint.activate([
            quiet.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 22),
            quiet.centerYAnchor.constraint(equalTo: centerYAnchor),
            quiet.widthAnchor.constraint(equalToConstant: 14),
            slider.leadingAnchor.constraint(equalTo: quiet.trailingAnchor, constant: 6),
            slider.centerYAnchor.constraint(equalTo: centerYAnchor),
            loud.leadingAnchor.constraint(equalTo: slider.trailingAnchor, constant: 6),
            loud.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            loud.centerYAnchor.constraint(equalTo: centerYAnchor),
            loud.widthAnchor.constraint(equalToConstant: 20),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    @objc private func changed() {
        let finished = NSApp.currentEvent?.type == .leftMouseUp
        onChange(Float(slider.doubleValue), finished)
    }
}

// MARK: - About window

private final class AboutWindow: NSWindow {
    override func cancelOperation(_ sender: Any?) { close() } // Esc closes
}

/// Dark backdrop with the green glow of the app icon.
private final class GlowBackgroundView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        NSGradient(starting: NSColor(srgbRed: 0.15, green: 0.16, blue: 0.18, alpha: 1),
                   ending: NSColor(srgbRed: 0.06, green: 0.07, blue: 0.08, alpha: 1))!
            .draw(in: bounds, angle: -90)
        let center = NSPoint(x: bounds.midX, y: bounds.maxY - 120)
        NSGradient(colors: [NSColor.systemGreen.withAlphaComponent(0.28), .clear])!
            .draw(fromCenter: center, radius: 0, toCenter: center, radius: 230, options: [])
    }
}

/// A slice of a menu bar that keeps playing the icon animation.
private final class DemoBarView: NSView {
    private let icon = NSImageView()
    private var timer: Timer?
    private var started: TimeInterval = 0

    // on animation, hold, off animation, hold
    private let onTime = IconAnimator.duration(on: true), offTime = IconAnimator.duration(on: false)
    private let hold: TimeInterval = 1.3

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 10
        layer?.backgroundColor = NSColor.white.withAlphaComponent(0.07).cgColor
        layer?.borderColor = NSColor.white.withAlphaComponent(0.10).cgColor
        layer?.borderWidth = 1

        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.contentTintColor = .white
        icon.translatesAutoresizingMaskIntoConstraints = false
        addSubview(icon)

        let clock = NSTextField(labelWithString: "Caps Lock")
        clock.font = .systemFont(ofSize: 12, weight: .medium)
        clock.textColor = NSColor.white.withAlphaComponent(0.55)
        clock.translatesAutoresizingMaskIntoConstraints = false
        addSubview(clock)

        NSLayoutConstraint.activate([
            icon.centerYAnchor.constraint(equalTo: centerYAnchor),
            icon.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            icon.widthAnchor.constraint(equalToConstant: 48),
            icon.heightAnchor.constraint(equalToConstant: 36),
            clock.centerYAnchor.constraint(equalTo: centerYAnchor),
            clock.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
        ])
        show(at: 0)
    }

    required init?(coder: NSCoder) { fatalError() }

    func start() {
        guard timer == nil else { return }
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            icon.image = IconAnimator.restingImage(on: true)
            return
        }
        started = ProcessInfo.processInfo.systemUptime
        let t = Timer(timeInterval: 1.0 / 60, target: self, selector: #selector(tick),
                      userInfo: nil, repeats: true)
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    @objc private func tick() { show(at: ProcessInfo.processInfo.systemUptime - started) }

    private func show(at elapsed: TimeInterval) {
        let cycle = onTime + hold + offTime + hold
        let t = elapsed.truncatingRemainder(dividingBy: cycle)
        let image: NSImage
        if t < onTime {
            image = IconAnimator.frame(on: true, at: t / onTime)
        } else if t < onTime + hold {
            image = IconAnimator.restingImage(on: true)
        } else if t < onTime + hold + offTime {
            image = IconAnimator.frame(on: false, at: (t - onTime - hold) / offTime)
        } else {
            image = IconAnimator.restingImage(on: false)
        }
        icon.image = image
    }
}

@MainActor
final class AboutWindowController: NSObject, NSWindowDelegate {
    static let website = URL(string: "https://help.lolek.cz/lolcaps/")!
    static let github = URL(string: "https://github.com/lolek/LolCaps")!

    private let window: NSWindow
    private let demo = DemoBarView(frame: NSRect(x: 0, y: 0, width: 260, height: 44))
    private let checkForUpdates: () -> Void

    init(version: String, checkForUpdates: @escaping () -> Void) {
        self.checkForUpdates = checkForUpdates
        window = AboutWindow(contentRect: NSRect(x: 0, y: 0, width: 360, height: 478),
                             styleMask: [.titled, .closable, .fullSizeContentView],
                             backing: .buffered, defer: false)
        super.init()
        window.isReleasedWhenClosed = false
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.appearance = NSAppearance(named: .darkAqua)
        window.title = "About LolCaps"
        window.delegate = self
        window.contentView = makeContent(version: version)
        window.center()
    }

    /// The window's content, also used to render a preview image.
    var contentView: NSView? { window.contentView }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        demo.start()
    }

    func windowWillClose(_ notification: Notification) { demo.stop() }

    private func makeContent(version: String) -> NSView {
        let root = GlowBackgroundView()

        let icon = NSImageView(image: NSApp.applicationIconImage ?? NSImage())
        icon.imageScaling = .scaleProportionallyUpOrDown

        let name = NSTextField(labelWithString: "LolCaps")
        name.font = .systemFont(ofSize: 34, weight: .heavy)
        name.textColor = .white

        let ver = NSTextField(labelWithString: "Version \(version)")
        ver.font = .monospacedSystemFont(ofSize: 11, weight: .medium)
        ver.textColor = .systemGreen

        let tagline = NSTextField(wrappingLabelWithString:
            "A loud, can't-miss Caps Lock indicator for the menu bar. No more SHOUTING by accident.")
        tagline.alignment = .center
        tagline.font = .systemFont(ofSize: 13)
        tagline.textColor = NSColor.white.withAlphaComponent(0.75)
        tagline.preferredMaxLayoutWidth = 280

        let buttons = NSStackView(views: [
            pill("Website", "globe", #selector(openWebsite)),
            pill("GitHub", "chevron.left.forwardslash.chevron.right", #selector(openGitHub)),
            pill("Updates", "arrow.triangle.2.circlepath", #selector(updates)),
        ])
        buttons.spacing = 8

        let credits = NSTextField(labelWithString: "Made by Lukáš Barczay · Built with Claude")
        credits.font = .systemFont(ofSize: 11, weight: .medium)
        credits.textColor = NSColor.white.withAlphaComponent(0.6)
        let license = NSTextField(labelWithString: "Free and open source · MIT License")
        license.font = .systemFont(ofSize: 11)
        license.textColor = NSColor.white.withAlphaComponent(0.4)

        let stack = NSStackView(views: [icon, name, ver, tagline, demo, buttons, credits, license])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 6
        stack.setCustomSpacing(4, after: icon)
        stack.setCustomSpacing(12, after: ver)
        stack.setCustomSpacing(22, after: tagline)
        stack.setCustomSpacing(22, after: demo)
        stack.setCustomSpacing(26, after: buttons)
        stack.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(stack)
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 132),
            icon.heightAnchor.constraint(equalToConstant: 132),
            demo.widthAnchor.constraint(equalToConstant: 260),
            demo.heightAnchor.constraint(equalToConstant: 44),
            stack.centerXAnchor.constraint(equalTo: root.centerXAnchor),
            stack.topAnchor.constraint(equalTo: root.topAnchor, constant: 34),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: root.bottomAnchor, constant: -22),
        ])
        return root
    }

    private func pill(_ title: String, _ symbol: String, _ action: Selector) -> NSButton {
        let b = NSButton(title: " " + title, target: self, action: action)
        b.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        b.imagePosition = .imageLeading
        b.bezelStyle = .rounded
        b.controlSize = .regular
        return b
    }

    @objc private func openWebsite() { NSWorkspace.shared.open(Self.website) }
    @objc private func openGitHub() { NSWorkspace.shared.open(Self.github) }
    @objc private func updates() { checkForUpdates() }
}
