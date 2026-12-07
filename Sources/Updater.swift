// Updater — lightweight self-updater backed by GitHub Releases.
//
// Checks https://api.github.com/repos/<repo>/releases/latest, compares the tag (e.g. "v1.2")
// with CFBundleShortVersionString and, if newer, offers to download the release's Shouty.zip,
// verify it, swap it in place of the running app and relaunch.

import AppKit

@MainActor
final class Updater: NSObject {
    static let repo = "lolek/Shouty"
    static let assetName = "Shouty.zip"
    static let bundleID = "cz.lolek.Shouty"
    private static let checkInterval: TimeInterval = 6 * 60 * 60

    private let defaults = UserDefaults.standard
    private var timer: Timer?
    private var busy = false

    var automaticChecks: Bool {
        get { defaults.object(forKey: "autoUpdate") as? Bool ?? true }
        set {
            defaults.set(newValue, forKey: "autoUpdate")
            schedule()
        }
    }

    private var skippedVersion: String? {
        get { defaults.string(forKey: "skippedVersion") }
        set { defaults.set(newValue, forKey: "skippedVersion") }
    }

    var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    // MARK: Scheduling

    func start() {
        schedule()
        guard automaticChecks else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in
            self?.check(userInitiated: false)
        }
    }

    private func schedule() {
        timer?.invalidate()
        timer = nil
        guard automaticChecks else { return }
        let t = Timer(timeInterval: Self.checkInterval, target: self,
                      selector: #selector(timerFired), userInfo: nil, repeats: true)
        t.tolerance = 600
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    @objc private func timerFired() { check(userInitiated: false) }

    // MARK: Checking

    private struct Release: Decodable {
        struct Asset: Decodable {
            let name: String
            let browser_download_url: URL
        }
        let tag_name: String
        let body: String?
        let draft: Bool
        let prerelease: Bool
        let assets: [Asset]
    }

    enum UpdateError: LocalizedError {
        case badResponse(Int)
        case invalidUpdate(String)
        var errorDescription: String? {
            switch self {
            case .badResponse(let code): return "GitHub answered with HTTP \(code)."
            case .invalidUpdate(let why): return "The downloaded update is not valid: \(why)"
            }
        }
    }

    func check(userInitiated: Bool) {
        guard !busy else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                let release = try await fetchLatestRelease()
                let latest = Self.normalize(release.tag_name)
                guard !release.draft, !release.prerelease,
                      Self.isVersion(latest, newerThan: currentVersion),
                      let asset = release.assets.first(where: { $0.name == Self.assetName })
                else {
                    if userInitiated {
                        showInfo("You're up to date",
                                 "Shouty \(currentVersion) is the newest version available.")
                    }
                    return
                }
                if !userInitiated && latest == skippedVersion { return }
                await offerUpdate(version: latest, notes: release.body ?? "", url: asset.browser_download_url)
            } catch {
                if userInitiated {
                    showInfo("Couldn't check for updates", error.localizedDescription)
                }
            }
        }
    }

    private func fetchLatestRelease() async throws -> Release {
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/\(Self.repo)/releases/latest")!)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Shouty/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await URLSession.shared.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw UpdateError.badResponse(code) }
        return try JSONDecoder().decode(Release.self, from: data)
    }

    // MARK: Installing

    private func offerUpdate(version: String, notes: String, url: URL) async {
        let alert = NSAlert()
        alert.messageText = "Shouty \(version) is available"
        var text = "You have version \(currentVersion)."
        let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { text += "\n\n" + String(trimmed.prefix(600)) }
        alert.informativeText = text
        alert.addButton(withTitle: "Install and Relaunch")
        alert.addButton(withTitle: "Later")
        alert.addButton(withTitle: "Skip This Version")
        NSApp.activate(ignoringOtherApps: true)

        switch alert.runModal() {
        case .alertFirstButtonReturn:
            do {
                try await install(from: url)
            } catch {
                showInfo("Update failed", error.localizedDescription)
            }
        case .alertThirdButtonReturn:
            skippedVersion = version
        default:
            break
        }
    }

    private func install(from url: URL) async throws {
        let fm = FileManager.default
        let (downloaded, response) = try await URLSession.shared.download(from: url)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw UpdateError.badResponse(code) }

        let work = fm.temporaryDirectory.appendingPathComponent("ShoutyUpdate-\(UUID().uuidString)")
        try fm.createDirectory(at: work, withIntermediateDirectories: true)
        let zip = work.appendingPathComponent(Self.assetName)
        try fm.moveItem(at: downloaded, to: zip)

        guard Self.run("/usr/bin/ditto", ["-x", "-k", zip.path, work.path]) == 0 else {
            throw UpdateError.invalidUpdate("could not unzip the archive.")
        }
        let newApp = work.appendingPathComponent("Shouty.app")
        guard let bundle = Bundle(url: newApp), bundle.bundleIdentifier == Self.bundleID else {
            throw UpdateError.invalidUpdate("Shouty.app not found in the archive.")
        }
        guard Self.run("/usr/bin/codesign", ["--verify", "--deep", "--strict", newApp.path]) == 0 else {
            throw UpdateError.invalidUpdate("code signature check failed.")
        }

        let current = Bundle.main.bundleURL
        do {
            _ = try fm.replaceItemAt(current, withItemAt: newApp)
        } catch {
            // Fallback: move the old copy to the Trash, then move the new one in.
            try fm.trashItem(at: current, resultingItemURL: nil)
            try fm.moveItem(at: newApp, to: current)
        }

        // Relaunch the new copy once this process has exited.
        let relaunch = Process()
        relaunch.executableURL = URL(fileURLWithPath: "/bin/sh")
        relaunch.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", current.path]
        try relaunch.run()
        NSApp.terminate(nil)
    }

    // MARK: Helpers

    nonisolated static func normalize(_ tag: String) -> String {
        tag.hasPrefix("v") || tag.hasPrefix("V") ? String(tag.dropFirst()) : tag
    }

    nonisolated static func isVersion(_ a: String, newerThan b: String) -> Bool {
        let pa = a.split(separator: ".").map { Int($0) ?? 0 }
        let pb = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(pa.count, pb.count) {
            let x = i < pa.count ? pa[i] : 0
            let y = i < pb.count ? pb[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    @discardableResult
    private static func run(_ tool: String, _ args: [String]) -> Int32 {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return -1 }
        p.waitUntilExit()
        return p.terminationStatus
    }

    private func showInfo(_ title: String, _ text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}
