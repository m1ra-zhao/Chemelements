import AppKit
import CryptoKit
import SwiftUI

struct StableRelease: Decodable {
    struct Asset: Decodable {
        let name: String
        let browser_download_url: URL
        let digest: String?
        let size: Int

        func matches(_ data: Data) -> Bool {
            guard data.count == size else { return false }
            let hash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            return digest == "sha256:" + hash
        }
    }

    static let repository = "https://github.com/m1ra-zhao/Chemelements"
    let tag_name: String
    let draft: Bool
    let prerelease: Bool
    let assets: [Asset]

    static func version(_ tag: String) -> [Int]? {
        let raw = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        let fields = raw.split(separator: ".", omittingEmptySubsequences: false)
        guard fields.count == 3, fields.allSatisfy({ !$0.isEmpty && $0.utf8.allSatisfy { (48...57).contains($0) } }) else { return nil }
        let parts = fields.compactMap { Int($0) }
        return parts.count == 3 ? parts : nil
    }

    var installer: Asset? {
        guard !draft, !prerelease, Self.version(tag_name) != nil else { return nil }
        return assets.first {
            $0.name == "Elements.dmg" && $0.size > 0 && $0.size <= 150_000_000 &&
            $0.digest?.hasPrefix("sha256:") == true &&
            $0.browser_download_url.absoluteString == Self.repository + "/releases/download/" + tag_name + "/Elements.dmg"
        }
    }
}

struct UpdateCommands: Commands {
    @ObservedObject private var updates = AppUpdates.shared
    @AppStorage("autoCheckUpdates") private var auto = true

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            Button(updates.status ?? "Check for Updates…") { updates.check(manual: true) }
                .disabled(updates.status != nil)
            Toggle("Automatically Check for Updates", isOn: $auto)
        }
    }
}

@MainActor
final class AppUpdates: ObservableObject {
    static let shared = AppUpdates()
    @Published private(set) var status: String?
    private let defaults = UserDefaults.standard
    private let interval: TimeInterval = 86400
    private var scheduled = false

    func check(manual: Bool = false) {
        if !scheduled {
            scheduled = true
            Task { [weak self] in
                while let self {
                    try? await Task.sleep(for: .seconds(3600))
                    guard !Task.isCancelled else { return }
                    if NSApp.isActive { self.check() }
                }
            }
        }
        guard status == nil else { return }
        guard let installed = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              let current = StableRelease.version(installed) else {
            if manual { message("Version unavailable", "Check for updates in a packaged copy of Elements.") }
            return
        }
        if !manual {
            guard defaults.object(forKey: "autoCheckUpdates") as? Bool ?? true else { return }
            if let last = defaults.object(forKey: "lastUpdateCheck") as? Date,
               Date().timeIntervalSince(last) < interval { return }
        }
        defaults.set(Date(), forKey: "lastUpdateCheck")
        status = "Checking for Updates…"
        Task {
            defer { status = nil }
            do {
                let endpoint = URL(string: "https://api.github.com/repos/m1ra-zhao/Chemelements/releases/latest")!
                var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
                request.setValue("Elements-macOS", forHTTPHeaderField: "User-Agent")
                let (data, response) = try await URLSession.shared.data(for: request)
                guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
                let release = try JSONDecoder().decode(StableRelease.self, from: data)
                guard !release.draft, !release.prerelease, let latest = StableRelease.version(release.tag_name)
                else { throw URLError(.cannotParseResponse) }
                guard current.lexicographicallyPrecedes(latest) else {
                    if manual { message("You’re up to date", "Elements " + installed + " is installed.") }
                    return
                }
                if !manual && (defaults.string(forKey: "skippedVersion") == release.tag_name || !NSApp.isActive) { return }
                await offer(release, installed: installed)
            } catch {
                if manual { showReleases("Couldn’t check for updates. Check your connection or view the latest release on GitHub.") }
            }
        }
    }

    private func offer(_ release: StableRelease, installed: String) async {
        let alert = NSAlert()
        alert.messageText = "Elements " + release.tag_name + " is available"
        alert.informativeText = "You have " + installed + ". " + (release.installer == nil
            ? "View download options on GitHub."
            : "Download the disk image now, then install it in Finder when you’re ready.")
        alert.addButton(withTitle: release.installer == nil ? "View Release" : "Download Update")
        alert.addButton(withTitle: "Remind Me Later").keyEquivalent = "\u{1b}"
        alert.addButton(withTitle: "Skip This Version")
        switch alert.runModal() {
        case .alertThirdButtonReturn:
            defaults.set(release.tag_name, forKey: "skippedVersion")
        case .alertFirstButtonReturn:
            guard let asset = release.installer else { openReleases(); return }
            status = "Downloading Update…"
            do {
                let (temp, response) = try await URLSession.shared.download(from: asset.browser_download_url)
                defer { try? FileManager.default.removeItem(at: temp) }
                guard (response as? HTTPURLResponse)?.statusCode == 200, response.url?.scheme == "https",
                      try asset.matches(Data(contentsOf: temp, options: .mappedIfSafe))
                else { throw URLError(.cannotDecodeContentData) }
                let panel = NSSavePanel()
                panel.nameFieldStringValue = "Elements-" + release.tag_name + ".dmg"
                panel.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
                guard panel.runModal() == .OK, let destination = panel.url else { return }
                let files = FileManager.default
                if files.fileExists(atPath: destination.path) {
                    _ = try files.replaceItemAt(destination, withItemAt: temp, options: .usingNewMetadataOnly)
                } else {
                    try files.moveItem(at: temp, to: destination)
                }
                NSWorkspace.shared.activateFileViewerSelecting([destination])
                message("Update downloaded", "Save your work and quit Elements. Open the downloaded disk image, then drag Elements into Applications to replace your previous copy.")
            } catch {
                showReleases("Couldn’t download, verify or save the update. Your installed app is unchanged.")
            }
        default: break
        }
    }

    private func message(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.runModal()
    }

    private func showReleases(_ detail: String) {
        let alert = NSAlert()
        alert.messageText = "Update unavailable"
        alert.informativeText = detail
        alert.addButton(withTitle: "View Releases")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn { openReleases() }
    }

    private func openReleases() {
        NSWorkspace.shared.open(URL(string: StableRelease.repository + "/releases")!)
    }
}
