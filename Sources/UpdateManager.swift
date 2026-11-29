import Foundation
import AppKit

/// Zero-dependency native GitHub Releases updater for `intelKANG/kkPaw`.
final class UpdateManager {
    static let shared = UpdateManager()

    private let latestReleaseURL = URL(string: "https://api.github.com/repos/intelKANG/kkPaw/releases/latest")!
    private let releasesPageURL = URL(string: "https://github.com/intelKANG/kkPaw/releases")!
    private let lastCheckKey = "kkPaw.LastUpdateCheckTime"
    private let autoCheckInterval: TimeInterval = 24 * 60 * 60
    private let autoCheckDelay: TimeInterval = 8.0

    private var isChecking = false
    private var isUpdating = false
    private var hasScheduledAutoCheck = false

    private struct GitHubRelease: Decodable {
        let tagName: String
        let name: String?
        let body: String?
        let htmlURL: String?
        let assets: [GitHubAsset]

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case name
            case body
            case htmlURL = "html_url"
            case assets
        }
    }

    private struct GitHubAsset: Decodable {
        let name: String
        let browserDownloadURL: String
        let size: Int?

        enum CodingKeys: String, CodingKey {
            case name
            case browserDownloadURL = "browser_download_url"
            case size
        }
    }

    private init() {}

    // MARK: - Version Helpers

    var currentVersion: String {
        let raw = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0"
        return Self.normalizeVersion(raw)
    }

    /// Strips leading `kkPaw-v`, `kkPaw-`, `v`, or `V` prefixes and trims whitespace.
    static func normalizeVersion(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefixes = ["kkPaw-v", "kkPaw-V", "kkPaw-", "kkpaw-v", "kkpaw-", "v", "V"]
        for prefix in prefixes {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count))
                break
            }
        }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Parses leading numeric SemVer components (e.g. "1.4.0-beta.1" -> [1, 4, 0]).
    static func parseSemVerTuple(_ raw: String) -> [Int] {
        let normalized = normalizeVersion(raw)
        let core = normalized.split(whereSeparator: { $0 == "-" || $0 == "+" }).first.map(String.init) ?? normalized
        let parts = core.split(separator: ".").compactMap { Int($0) }
        return parts.isEmpty ? [0] : parts
    }

    /// Returns true if `remote` is strictly newer than `local` by SemVer numeric tuple comparison.
    static func isVersion(_ remote: String, newerThan local: String) -> Bool {
        let r = parseSemVerTuple(remote)
        let l = parseSemVerTuple(local)
        let count = max(r.count, l.count)
        for i in 0..<count {
            let rv = i < r.count ? r[i] : 0
            let lv = i < l.count ? l[i] : 0
            if rv != lv {
                return rv > lv
            }
        }
        return false
    }

    // MARK: - Public Entry Points

    /// Schedules a silent update check after 8 seconds if auto-check is enabled and >= 24h have elapsed.
    func scheduleAutomaticCheckIfNeeded() {
        let run = { [weak self] in
            guard let self else { return }
            guard CatSettings.shared.autoCheckUpdates else { return }
            guard !self.hasScheduledAutoCheck else { return }

            let lastCheck = UserDefaults.standard.double(forKey: self.lastCheckKey)
            let now = Date().timeIntervalSince1970
            if lastCheck > 0 && (now - lastCheck) < self.autoCheckInterval {
                return
            }

            self.hasScheduledAutoCheck = true
            DispatchQueue.main.asyncAfter(deadline: .now() + self.autoCheckDelay) { [weak self] in
                guard let self else { return }
                guard CatSettings.shared.autoCheckUpdates else { return }
                self.checkForUpdates(manual: false)
            }
        }

        if Thread.isMainThread {
            run()
        } else {
            DispatchQueue.main.async(execute: run)
        }
    }

    /// Checks GitHub Releases for a newer version of kkPaw.
    func checkForUpdates(manual: Bool) {
        let run = { [weak self] in
            guard let self else { return }
            guard !self.isChecking, !self.isUpdating else { return }
            self.isChecking = true

            var request = URLRequest(url: self.latestReleaseURL)
            request.httpMethod = "GET"
            request.timeoutInterval = 15
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("kkPaw", forHTTPHeaderField: "User-Agent")

            let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
                guard let self else { return }
                DispatchQueue.main.async {
                    self.isChecking = false

                    if let error {
                        if manual {
                            self.showNetworkErrorAlert(detail: error.localizedDescription)
                        }
                        return
                    }

                    if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                        if manual {
                            self.showNetworkErrorAlert(detail: L10n.updateHTTPError(http.statusCode))
                        }
                        return
                    }

                    guard let data else {
                        if manual {
                            self.showNetworkErrorAlert(detail: L10n.updateEmptyResponse)
                        }
                        return
                    }

                    do {
                        let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
                        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: self.lastCheckKey)
                        self.handleFetchedRelease(release, manual: manual)
                    } catch {
                        if manual {
                            self.showNetworkErrorAlert(detail: error.localizedDescription)
                        }
                    }
                }
            }
            task.resume()
        }

        if Thread.isMainThread {
            run()
        } else {
            DispatchQueue.main.async(execute: run)
        }
    }

    // MARK: - Release Handling & UI Alerts

    private func handleFetchedRelease(_ release: GitHubRelease, manual: Bool) {
        let localVersion = currentVersion
        let remoteVersion = Self.normalizeVersion(release.tagName)

        guard Self.isVersion(remoteVersion, newerThan: localVersion) else {
            if manual {
                showUpToDateAlert(currentVersion: localVersion)
            }
            return
        }

        let zipAsset = release.assets.first { asset in
            let lower = asset.name.lowercased()
            return lower.contains("kkpaw") && lower.hasSuffix(".zip")
        }

        let releaseURL = release.htmlURL.flatMap(URL.init(string:)) ?? releasesPageURL
        showUpdateAvailableAlert(
            remoteVersion: remoteVersion,
            localVersion: localVersion,
            releaseNotes: release.body,
            zipAsset: zipAsset,
            releasePageURL: releaseURL
        )
    }

    private func showUpToDateAlert(currentVersion: String) {
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = L10n.updateUpToDateTitle
        alert.informativeText = L10n.updateUpToDateBody(currentVersion)
        alert.addButton(withTitle: L10n.ok)
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    private func showNetworkErrorAlert(detail: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = L10n.updateCheckFailedTitle
        alert.informativeText = L10n.updateCheckFailedBody(detail)
        alert.addButton(withTitle: L10n.openReleases)
        alert.addButton(withTitle: L10n.cancel)
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(releasesPageURL)
        }
    }

    private func showUpdateAvailableAlert(
        remoteVersion: String,
        localVersion: String,
        releaseNotes: String?,
        zipAsset: GitHubAsset?,
        releasePageURL: URL
    ) {
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = L10n.updateAvailableTitle(remoteVersion)

        var info = L10n.updateAvailableVersionLine(local: localVersion, remote: remoteVersion)

        let trimmedNotes = (releaseNotes ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNotes.isEmpty {
            let maxLen = 600
            let preview = trimmedNotes.count > maxLen
                ? String(trimmedNotes.prefix(maxLen)) + "…"
                : trimmedNotes
            info += "\n\n" + preview
        }
        alert.informativeText = info

        if let zipAsset {
            alert.addButton(withTitle: L10n.updateNow)
            alert.addButton(withTitle: L10n.openReleases)
            alert.addButton(withTitle: L10n.later)

            NSApp.activate(ignoringOtherApps: true)
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                downloadAndInstallUpdate(asset: zipAsset, version: remoteVersion, releasePageURL: releasePageURL)
            } else if response == .alertSecondButtonReturn {
                NSWorkspace.shared.open(releasePageURL)
            }
        } else {
            alert.addButton(withTitle: L10n.openReleases)
            alert.addButton(withTitle: L10n.later)

            NSApp.activate(ignoringOtherApps: true)
            if alert.runModal() == .alertFirstButtonReturn {
                NSWorkspace.shared.open(releasePageURL)
            }
        }
    }

    // MARK: - Download, Verify & Atomic Install

    private func downloadAndInstallUpdate(asset: GitHubAsset, version: String, releasePageURL: URL) {
        guard !isUpdating else { return }
        guard let downloadURL = URL(string: asset.browserDownloadURL) else {
            showInstallErrorAlert(
                detail: L10n.updateInvalidDownloadURL,
                releasePageURL: releasePageURL
            )
            return
        }

        isUpdating = true

        var request = URLRequest(url: downloadURL)
        request.timeoutInterval = 120
        request.setValue("kkPaw", forHTTPHeaderField: "User-Agent")

        let task = URLSession.shared.downloadTask(with: request) { [weak self] tempURL, response, error in
            guard let self else { return }

            if let error {
                DispatchQueue.main.async {
                    self.isUpdating = false
                    self.showInstallErrorAlert(detail: error.localizedDescription, releasePageURL: releasePageURL)
                }
                return
            }

            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                DispatchQueue.main.async {
                    self.isUpdating = false
                    self.showInstallErrorAlert(
                        detail: L10n.updateDownloadHTTPError(http.statusCode),
                        releasePageURL: releasePageURL
                    )
                }
                return
            }

            guard let tempURL else {
                DispatchQueue.main.async {
                    self.isUpdating = false
                    self.showInstallErrorAlert(
                        detail: L10n.updateDownloadedFileMissing,
                        releasePageURL: releasePageURL
                    )
                }
                return
            }

            // Copy out of URLSession's ephemeral location before completion handler returns
            let fm = FileManager.default
            let stagingDir = fm.temporaryDirectory.appendingPathComponent("kkPaw-update-\(UUID().uuidString)", isDirectory: true)
            let stagedZip = stagingDir.appendingPathComponent("update.zip")

            do {
                try fm.createDirectory(at: stagingDir, withIntermediateDirectories: true)
                try fm.copyItem(at: tempURL, to: stagedZip)
            } catch {
                try? fm.removeItem(at: stagingDir)
                DispatchQueue.main.async {
                    self.isUpdating = false
                    self.showInstallErrorAlert(detail: error.localizedDescription, releasePageURL: releasePageURL)
                }
                return
            }

            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let self else {
                    try? fm.removeItem(at: stagingDir)
                    return
                }
                self.extractVerifyAndSwap(
                    stagedZip: stagedZip,
                    stagingDir: stagingDir,
                    version: version,
                    releasePageURL: releasePageURL
                )
            }
        }
        task.resume()
    }

    private func extractVerifyAndSwap(
        stagedZip: URL,
        stagingDir: URL,
        version: String,
        releasePageURL: URL
    ) {
        let fm = FileManager.default
        defer { try? fm.removeItem(at: stagingDir) }

        let extractDir = stagingDir.appendingPathComponent("extracted", isDirectory: true)
        do {
            try fm.createDirectory(at: extractDir, withIntermediateDirectories: true)
        } catch {
            finishInstallWithError(error.localizedDescription, releasePageURL: releasePageURL)
            return
        }

        // 1. Unzip via /usr/bin/ditto -xk
        let unzipResult = runProcess("/usr/bin/ditto", arguments: ["-xk", stagedZip.path, extractDir.path])
        guard unzipResult.status == 0 else {
            let msg = unzipResult.stderr.isEmpty ? L10n.updateExtractFailed : unzipResult.stderr
            finishInstallWithError(msg, releasePageURL: releasePageURL)
            return
        }

        // 2. Locate kkPaw.app inside extracted directory
        guard let extractedAppURL = locateAppBundle(in: extractDir) else {
            finishInstallWithError(L10n.updateAppNotFound, releasePageURL: releasePageURL)
            return
        }

        // 3. Verify code signature via /usr/bin/codesign --verify --deep --strict
        let signResult = runProcess("/usr/bin/codesign", arguments: ["--verify", "--deep", "--strict", extractedAppURL.path])
        guard signResult.status == 0 else {
            let msg = signResult.stderr.isEmpty ? L10n.updateSignatureFailed : signResult.stderr
            finishInstallWithError(msg, releasePageURL: releasePageURL)
            return
        }

        // 4. Atomically replace current Bundle.main.bundleURL (with safe backup in temp during swap)
        let currentAppURL = Bundle.main.bundleURL
        guard currentAppURL.pathExtension.lowercased() == "app" else {
            finishInstallWithError(L10n.updateNotAppBundle, releasePageURL: releasePageURL)
            return
        }

        let backupAppURL = stagingDir.appendingPathComponent("backup-\(currentAppURL.lastPathComponent)")
        do {
            try fm.moveItem(at: currentAppURL, to: backupAppURL)
            do {
                try fm.moveItem(at: extractedAppURL, to: currentAppURL)
            } catch {
                // Roll back backup if moving new app into place fails
                try? fm.moveItem(at: backupAppURL, to: currentAppURL)
                throw error
            }
        } catch {
            finishInstallWithError(error.localizedDescription, releasePageURL: releasePageURL)
            return
        }

        // 5. Relaunch or prompt based on CatSettings.shared.autoRestartOnUpdate
        DispatchQueue.main.async {
            self.isUpdating = false
            if CatSettings.shared.autoRestartOnUpdate {
                self.relaunchApp(at: currentAppURL)
            } else {
                self.showUpdateInstalledAlert(version: version, appURL: currentAppURL)
            }
        }
    }

    private func locateAppBundle(in directory: URL) -> URL? {
        let fm = FileManager.default
        let direct = directory.appendingPathComponent("kkPaw.app", isDirectory: true)
        if fm.fileExists(atPath: direct.path) {
            return direct
        }

        guard let enumerator = fm.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return nil
        }

        var fallbackApp: URL?
        for case let url as URL in enumerator {
            guard url.pathExtension.lowercased() == "app" else { continue }
            enumerator.skipDescendants()
            if url.lastPathComponent.lowercased() == "kkpaw.app" {
                return url
            }
            if fallbackApp == nil && url.lastPathComponent.lowercased().contains("kkpaw") {
                fallbackApp = url
            }
        }
        return fallbackApp
    }

    private func runProcess(_ launchPath: String, arguments: [String]) -> (status: Int32, stderr: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = arguments

        let errPipe = Pipe()
        process.standardError = errPipe
        process.standardOutput = Pipe()

        do {
            try process.run()
            process.waitUntilExit()
            let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
            let errText = String(data: errData, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return (process.terminationStatus, errText)
        } catch {
            return (-1, error.localizedDescription)
        }
    }

    private func finishInstallWithError(_ detail: String, releasePageURL: URL) {
        DispatchQueue.main.async {
            self.isUpdating = false
            self.showInstallErrorAlert(detail: detail, releasePageURL: releasePageURL)
        }
    }

    private func showInstallErrorAlert(detail: String, releasePageURL: URL) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = L10n.updateFailedTitle
        alert.informativeText = L10n.updateFailedBody(detail)
        alert.addButton(withTitle: L10n.openReleases)
        alert.addButton(withTitle: L10n.close)
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(releasePageURL)
        }
    }

    private func showUpdateInstalledAlert(version: String, appURL: URL) {
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = L10n.updateInstalledTitle(version)
        alert.informativeText = L10n.updateInstalledBody
        alert.addButton(withTitle: L10n.restartNow)
        alert.addButton(withTitle: L10n.later)
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            relaunchApp(at: appURL)
        }
    }

    private func relaunchApp(at appURL: URL) {
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: appURL, configuration: config) { _, _ in
            DispatchQueue.main.async {
                NSApp.terminate(nil)
            }
        }
    }
}
