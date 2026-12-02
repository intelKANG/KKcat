import Foundation
import AppKit
import CryptoKit
import Security

/// Zero-dependency native GitHub Releases updater for `intelKANG/kkPaw`.
final class UpdateManager {
    static let shared = UpdateManager()

    private let latestReleaseURL = URL(string: "https://api.github.com/repos/intelKANG/kkPaw/releases/latest")!
    private let latestReleaseWebURL = URL(string: "https://github.com/intelKANG/kkPaw/releases/latest")!
    private let releasesPageURL = URL(string: "https://github.com/intelKANG/kkPaw/releases")!

    private let lastCheckKey = "kkPaw.LastUpdateCheckTime"
    private let lastFailedAttemptKey = "kkPaw.LastFailedUpdateCheckTime"
    private let skippedVersionKey = "kkPaw.SkippedUpdateVersion"
    private let skippedTimeKey = "kkPaw.SkippedUpdateTime"

    private let autoCheckInterval: TimeInterval = 3 * 24 * 60 * 60
    private let retryBackoffInterval: TimeInterval = 6 * 60 * 60
    private let laterSnoozeInterval: TimeInterval = 7 * 24 * 60 * 60
    private let autoCheckDelay: TimeInterval = 8.0
    private let wakeAutoCheckDelay: TimeInterval = 18.0

    private var isChecking = false
    private var activeCheckIsManual = false
    private var isUpdating = false
    private var isAutoCheckPending = false
    private var workspaceObservers: [NSObjectProtocol] = []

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
        let digest: String?

        enum CodingKeys: String, CodingKey {
            case name
            case browserDownloadURL = "browser_download_url"
            case size
            case digest
        }
    }

    private init() {
        setupWakeObservers()
    }

    deinit {
        let wsCenter = NSWorkspace.shared.notificationCenter
        for observer in workspaceObservers {
            wsCenter.removeObserver(observer)
        }
    }

    private func setupWakeObservers() {
        let wsCenter = NSWorkspace.shared.notificationCenter
        let onWake: (Notification) -> Void = { [weak self] _ in
            guard let self else { return }
            self.scheduleAutomaticCheck(delay: self.wakeAutoCheckDelay)
        }
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main, using: onWake)
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main, using: onWake)
        )
    }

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

    /// Schedules a gentle silent update check after 8s on launch/toggle (or 18s after system/screen wake)
    /// when auto-check is enabled, >= 72h have elapsed since last check, and >= 6h since any failed silent check.
    func scheduleAutomaticCheckIfNeeded() {
        scheduleAutomaticCheck(delay: autoCheckDelay)
    }

    private func isAutoCheckDue(now: TimeInterval = Date().timeIntervalSince1970) -> Bool {
        guard CatSettings.shared.autoCheckUpdates else { return false }
        let defaults = UserDefaults.standard

        let lastCheck = defaults.double(forKey: lastCheckKey)
        if lastCheck > 0 && now >= lastCheck && (now - lastCheck) < autoCheckInterval {
            return false
        }

        let lastFailed = defaults.double(forKey: lastFailedAttemptKey)
        if lastFailed > 0 && now >= lastFailed && (now - lastFailed) < retryBackoffInterval {
            return false
        }

        return true
    }

    private func scheduleAutomaticCheck(delay: TimeInterval) {
        let run = { [weak self] in
            guard let self else { return }
            guard !self.isAutoCheckPending, !self.isChecking, !self.isUpdating else { return }
            guard self.isAutoCheckDue() else { return }

            self.isAutoCheckPending = true
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self else { return }
                self.isAutoCheckPending = false
                guard self.isAutoCheckDue() else { return }
                self.checkForUpdates(manual: false)
            }
        }

        if Thread.isMainThread {
            run()
        } else {
            DispatchQueue.main.async(execute: run)
        }
    }

    /// Checks GitHub Releases for a newer version of kkPaw, with automatic HTML redirect fallback on API 403/errors.
    func checkForUpdates(manual: Bool) {
        let run = { [weak self] in
            guard let self else { return }
            guard !self.isUpdating else { return }
            if self.isChecking {
                if manual {
                    self.activeCheckIsManual = true
                }
                return
            }
            self.isChecking = true
            self.activeCheckIsManual = manual

            var request = URLRequest(url: self.latestReleaseURL)
            request.httpMethod = "GET"
            request.timeoutInterval = 15
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("kkPaw", forHTTPHeaderField: "User-Agent")

            let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
                guard let self else { return }
                DispatchQueue.main.async {
                    let effectiveManual = manual || self.activeCheckIsManual

                    if let error {
                        self.fetchLatestViaHTMLRedirect(
                            manual: effectiveManual,
                            primaryErrorDetail: error.localizedDescription
                        )
                        return
                    }

                    if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                        self.fetchLatestViaHTMLRedirect(
                            manual: effectiveManual,
                            primaryErrorDetail: L10n.updateHTTPError(http.statusCode)
                        )
                        return
                    }

                    guard let data, !data.isEmpty else {
                        self.fetchLatestViaHTMLRedirect(
                            manual: effectiveManual,
                            primaryErrorDetail: L10n.updateEmptyResponse
                        )
                        return
                    }

                    do {
                        let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
                        self.isChecking = false
                        self.activeCheckIsManual = false
                        self.recordSuccessfulCheck()
                        self.handleFetchedRelease(release, manual: effectiveManual)
                    } catch {
                        self.fetchLatestViaHTMLRedirect(
                            manual: effectiveManual,
                            primaryErrorDetail: error.localizedDescription
                        )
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

    /// Lightweight fallback when `api.github.com` hits IP rate-limits (403) or transient API errors:
    /// follows `https://github.com/intelKANG/kkPaw/releases/latest` -> `/releases/tag/<tag>`.
    private func fetchLatestViaHTMLRedirect(
        manual: Bool,
        primaryErrorDetail: String? = nil,
        useGET: Bool = false
    ) {
        var request = URLRequest(url: latestReleaseWebURL)
        request.httpMethod = useGET ? "GET" : "HEAD"
        request.timeoutInterval = 15
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("kkPaw", forHTTPHeaderField: "User-Agent")

        let task = URLSession.shared.dataTask(with: request) { [weak self] _, response, error in
            guard let self else { return }
            DispatchQueue.main.async {
                let effectiveManual = manual || self.activeCheckIsManual

                if !useGET,
                   let http = response as? HTTPURLResponse,
                   http.statusCode == 405 {
                    self.fetchLatestViaHTMLRedirect(
                        manual: effectiveManual,
                        primaryErrorDetail: primaryErrorDetail,
                        useGET: true
                    )
                    return
                }

                if error == nil,
                   let http = response as? HTTPURLResponse,
                   (200...399).contains(http.statusCode),
                   let finalURL = http.url,
                   let tag = Self.extractReleaseTag(from: finalURL) {
                    let normalizedVer = Self.normalizeVersion(tag)
                    if !normalizedVer.isEmpty, normalizedVer.first?.isNumber == true {
                        let assetName = "kkPaw-v\(normalizedVer)-macOS-Universal.zip"
                        let assetDownloadURL = "https://github.com/intelKANG/kkPaw/releases/download/\(tag)/\(assetName)"
                        let fallbackRelease = GitHubRelease(
                            tagName: tag,
                            name: "kkPaw v\(normalizedVer)",
                            body: nil,
                            htmlURL: finalURL.absoluteString,
                            assets: [
                                GitHubAsset(name: assetName, browserDownloadURL: assetDownloadURL, size: nil, digest: nil)
                            ]
                        )
                        self.isChecking = false
                        self.activeCheckIsManual = false
                        self.recordSuccessfulCheck()
                        self.handleFetchedRelease(fallbackRelease, manual: effectiveManual)
                        return
                    }
                }

                self.isChecking = false
                self.activeCheckIsManual = false

                if effectiveManual {
                    let fallbackDetail: String
                    if let primaryErrorDetail {
                        fallbackDetail = primaryErrorDetail
                    } else if let error {
                        fallbackDetail = error.localizedDescription
                    } else if let http = response as? HTTPURLResponse {
                        fallbackDetail = L10n.updateHTTPError(http.statusCode)
                    } else {
                        fallbackDetail = L10n.updateEmptyResponse
                    }
                    self.showNetworkErrorAlert(detail: fallbackDetail)
                } else {
                    self.recordFailedAutoAttempt()
                }
            }
        }
        task.resume()
    }

    /// Extracts `<tag>` from a redirected GitHub release URL path like `/intelKANG/kkPaw/releases/tag/kkPaw-v1.6.0`.
    static func extractReleaseTag(from url: URL) -> String? {
        let path = url.path
        guard let markerRange = path.range(of: "/releases/tag/") else { return nil }
        let suffix = path[markerRange.upperBound...]
        guard let rawSegment = suffix.split(separator: "/").first else { return nil }
        let rawTag = String(rawSegment)
        let decoded = (rawTag.removingPercentEncoding ?? rawTag).trimmingCharacters(in: .whitespacesAndNewlines)
        return decoded.isEmpty ? nil : decoded
    }

    private func recordSuccessfulCheck() {
        let defaults = UserDefaults.standard
        defaults.set(Date().timeIntervalSince1970, forKey: lastCheckKey)
        defaults.removeObject(forKey: lastFailedAttemptKey)
    }

    private func recordFailedAutoAttempt() {
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: lastFailedAttemptKey)
    }

    private func isVersionSnoozed(_ remoteVersion: String, now: TimeInterval = Date().timeIntervalSince1970) -> Bool {
        let defaults = UserDefaults.standard
        guard let skippedRaw = defaults.string(forKey: skippedVersionKey) else { return false }
        let skippedVersion = Self.normalizeVersion(skippedRaw)
        guard skippedVersion == remoteVersion else { return false }
        let skippedTime = defaults.double(forKey: skippedTimeKey)
        guard skippedTime > 0, now >= skippedTime else { return false }
        return (now - skippedTime) < laterSnoozeInterval
    }

    private func recordSkippedVersion(_ remoteVersion: String) {
        let defaults = UserDefaults.standard
        defaults.set(remoteVersion, forKey: skippedVersionKey)
        defaults.set(Date().timeIntervalSince1970, forKey: skippedTimeKey)
    }

    private func clearSkippedVersionIfMatching(_ version: String) {
        let defaults = UserDefaults.standard
        if let skippedRaw = defaults.string(forKey: skippedVersionKey),
           Self.normalizeVersion(skippedRaw) == version {
            defaults.removeObject(forKey: skippedVersionKey)
            defaults.removeObject(forKey: skippedTimeKey)
        }
    }

    // MARK: - Release Notes Sanitizer

    /// Converts raw GitHub Markdown release notes into crisp single-language plain text for `NSAlert.informativeText`,
    /// removing Markdown syntax and CJK vertical presentation glyphs (`︶`/`︵` etc.) that render as tofu in San Francisco.
    static func cleanReleaseNotes(_ raw: String, preferChinese: Bool) -> String {
        let normalized = raw
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return "" }

        // 1. Split across bilingual horizontal-rule dividers (`---`) and pick the active language block.
        var blocks: [String] = []
        var currentBlockLines: [String] = []
        var fenceOpen = false

        for line in normalized.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") {
                fenceOpen.toggle()
            }
            if !fenceOpen,
               trimmed.count >= 3,
               trimmed.allSatisfy({ $0 == "-" }) {
                let candidate = currentBlockLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                if !candidate.isEmpty {
                    blocks.append(candidate)
                }
                currentBlockLines.removeAll(keepingCapacity: true)
                continue
            }
            currentBlockLines.append(line)
        }
        let trailingBlock = currentBlockLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        if !trailingBlock.isEmpty {
            blocks.append(trailingBlock)
        }

        let selectedBlock: String
        if blocks.count >= 2 {
            let scored = blocks.map { (text: $0, hanCount: countCJKScalars(in: $0)) }
            if preferChinese {
                if let best = scored.max(by: { $0.hanCount < $1.hanCount }), best.hanCount > 0 {
                    selectedBlock = best.text
                } else {
                    selectedBlock = blocks.last!
                }
            } else {
                selectedBlock = scored.min(by: { $0.hanCount < $1.hanCount })?.text ?? blocks.first!
            }
        } else {
            selectedBlock = blocks.first ?? normalized
        }

        // 2. Clean Markdown line-by-line.
        var cleanedLines: [String] = []
        var inCodeFence = false

        for rawLine in selectedBlock.components(separatedBy: "\n") {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("```") {
                inCodeFence.toggle()
                continue
            }
            if trimmed.hasPrefix("<!--") && trimmed.hasSuffix("-->") {
                continue
            }
            if trimmed.isEmpty {
                if let last = cleanedLines.last, !last.isEmpty {
                    cleanedLines.append("")
                }
                continue
            }
            if !inCodeFence,
               trimmed.count >= 3,
               (trimmed.allSatisfy({ $0 == "-" }) || trimmed.allSatisfy({ $0 == "*" }) || trimmed.allSatisfy({ $0 == "_" })) {
                continue
            }

            // Skip redundant `#` / `##` heading lines (version & "What's New" / "更新内容" already in alert title)
            if !inCodeFence && trimmed.hasPrefix("#") {
                let hashes = trimmed.prefix(while: { $0 == "#" })
                let afterHashes = trimmed.dropFirst(hashes.count)
                if afterHashes.isEmpty || afterHashes.first == " " || afterHashes.first == "\t" {
                    if hashes.count <= 2 {
                        continue
                    }
                    let headingBody = cleanInlineMarkdown(String(afterHashes))
                    let lower = headingBody.lowercased()
                    if headingBody.isEmpty
                        || lower.contains("what's new")
                        || lower.contains("release notes")
                        || headingBody.contains("更新内容") {
                        continue
                    }
                    cleanedLines.append(headingBody)
                    continue
                }
            }

            // Measure leading indentation for sub-bullets
            var leadingSpaces = 0
            for ch in rawLine {
                if ch == " " { leadingSpaces += 1 }
                else if ch == "\t" { leadingSpaces += 2 }
                else { break }
            }
            let bulletPrefix = leadingSpaces >= 2 ? "  • " : "• "

            var working = trimmed
            var prefixToApply = ""

            if !inCodeFence {
                if working.hasPrefix("- ") || working.hasPrefix("* ") || working.hasPrefix("+ ") || working.hasPrefix("• ") {
                    working = String(working.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                    prefixToApply = bulletPrefix
                } else if working.hasPrefix("> ") {
                    working = String(working.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                }
            }

            let sanitized = cleanInlineMarkdown(working)
            if !sanitized.isEmpty {
                cleanedLines.append(prefixToApply + sanitized)
            }
        }

        while cleanedLines.last?.isEmpty == true {
            cleanedLines.removeLast()
        }

        // Keep bullet lists tight without extra blank lines between consecutive bullet items
        var compactLines: [String] = []
        for (idx, line) in cleanedLines.enumerated() {
            if line.isEmpty {
                let prevIsBullet = compactLines.last?.trimmingCharacters(in: .whitespaces).hasPrefix("• ") == true
                let nextIsBullet = (idx + 1 < cleanedLines.count)
                    && cleanedLines[idx + 1].trimmingCharacters(in: .whitespaces).hasPrefix("• ")
                if prevIsBullet && nextIsBullet {
                    continue
                }
            }
            compactLines.append(line)
        }

        let joined = compactLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return truncateReleaseNotes(joined, lines: compactLines, maxChars: 500)
    }

    private static func countCJKScalars(in text: String) -> Int {
        var count = 0
        for scalar in text.unicodeScalars {
            let v = scalar.value
            if (0x4E00...0x9FFF).contains(v)
                || (0x3400...0x4DBF).contains(v)
                || (0xF900...0xFAFF).contains(v) {
                count += 1
            }
        }
        return count
    }

    private static func cleanInlineMarkdown(_ text: String) -> String {
        var s = text

        // Images `![alt](url)` -> `alt` and links `[label](url)` -> `label`
        s = s.replacingOccurrences(of: #"!\[([^\]]*)\]\([^\)]+\)"#, with: "$1", options: .regularExpression)
        s = s.replacingOccurrences(of: #"\[([^\]]+)\]\([^\)]+\)"#, with: "$1", options: .regularExpression)

        // Strip inline code backticks, bold/underline/strikethrough markers, and single-asterisk italics
        s = s.replacingOccurrences(of: "`", with: "")
        s = s.replacingOccurrences(of: "**", with: "")
        s = s.replacingOccurrences(of: "__", with: "")
        s = s.replacingOccurrences(of: "~~", with: "")
        s = s.replacingOccurrences(
            of: #"(?<!\*)\*([^\*\s](?:[^\*]*?[^\*\s])?)\*(?!\*)"#,
            with: "$1",
            options: .regularExpression
        )

        // Strip CJK vertical presentation forms (`U+FE35...U+FE44` like `︶`/`︵`, `U+FE10...U+FE19`),
        // character tie `⁀` (`U+2040`), replacement chars (`\u{FFFD}`), PUA glyphs, and non-printable control chars.
        var filtered = String.UnicodeScalarView()
        filtered.reserveCapacity(s.unicodeScalars.count)
        for scalar in s.unicodeScalars {
            let v = scalar.value
            if (v < 0x20 && v != 0x09 && v != 0x0A) || (0x7F...0x9F).contains(v) {
                continue
            }
            if v == 0xFEFF || v == 0x2040 || v == 0xFFFC || v == 0xFFFD {
                continue
            }
            if (0xFE10...0xFE19).contains(v) || (0xFE30...0xFE4F).contains(v) {
                continue
            }
            if (0xE000...0xF8FF).contains(v)
                || (0xF0000...0xFFFFD).contains(v)
                || (0x100000...0x10FFFD).contains(v) {
                continue
            }
            filtered.append(scalar)
        }
        s = String(filtered)

        // Clean up empty parentheses left behind after stripping vertical presentation kaomoji like `(`︶ ︶`)`
        s = s.replacingOccurrences(of: #"\(\s*\)"#, with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: #"（\s*）"#, with: "", options: .regularExpression)

        // Collapse duplicate horizontal whitespace and tidy spaces before closing punctuation
        s = s.replacingOccurrences(of: #"[ \t]{2,}"#, with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: #" +([，。；：！？])"#, with: "$1", options: .regularExpression)
        s = s.replacingOccurrences(of: #" +([,.;:!?])(?=\s|$)"#, with: "$1", options: .regularExpression)

        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func truncateReleaseNotes(_ joined: String, lines: [String], maxChars: Int) -> String {
        guard joined.count > maxChars else { return joined }

        // Prefer truncating cleanly on whole bullet/line boundaries when substantial content fits
        var keptLines: [String] = []
        var runningCount = 0
        for line in lines {
            let sep = keptLines.isEmpty ? 0 : 1
            // Reserve 2 chars for "\n…"
            if runningCount + sep + line.count + 2 <= maxChars {
                keptLines.append(line)
                runningCount += sep + line.count
            } else {
                break
            }
        }
        while keptLines.last?.isEmpty == true {
            let removed = keptLines.removeLast()
            runningCount -= (keptLines.isEmpty ? removed.count : removed.count + 1)
        }
        if !keptLines.isEmpty && runningCount >= 120 {
            return keptLines.joined(separator: "\n") + "\n…"
        }

        // Fallback: truncate on sentence/word/character boundary <= maxChars
        let limit = max(1, maxChars - 1)
        var slice = String(joined.prefix(limit))
        let tailWindow = min(60, slice.count / 2)
        if tailWindow > 0 {
            let searchStart = slice.index(slice.endIndex, offsetBy: -tailWindow)
            let breakChars: Set<Character> = ["\n", "。", "！", "？", "；", " ", "，", ","]
            if let breakIdx = slice[searchStart...].lastIndex(where: { breakChars.contains($0) }) {
                let keepPunct: Set<Character> = ["。", "！", "？"]
                let cutIdx = keepPunct.contains(slice[breakIdx])
                    ? slice.index(after: breakIdx)
                    : breakIdx
                slice = String(slice[..<cutIdx])
            }
        }

        let trimSet = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "，,、；;：:"))
        slice = slice.trimmingCharacters(in: trimSet)
        return slice + "…"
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

        if !manual && isVersionSnoozed(remoteVersion) {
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
            releasePageURL: releaseURL,
            manual: manual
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
        releasePageURL: URL,
        manual: Bool
    ) {
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = L10n.updateAvailableTitle(remoteVersion)

        var info = L10n.updateAvailableVersionLine(local: localVersion, remote: remoteVersion)

        if let rawNotes = releaseNotes {
            let preferChinese = AppLanguage.resolvedCode.hasPrefix("zh")
            let cleaned = Self.cleanReleaseNotes(rawNotes, preferChinese: preferChinese)
            if !cleaned.isEmpty {
                info += "\n\n" + cleaned
            }
        }
        alert.informativeText = info

        if let zipAsset {
            alert.addButton(withTitle: L10n.updateNow)
            alert.addButton(withTitle: L10n.openReleases)
            alert.addButton(withTitle: L10n.later)

            NSApp.activate(ignoringOtherApps: true)
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                clearSkippedVersionIfMatching(remoteVersion)
                downloadAndInstallUpdate(asset: zipAsset, version: remoteVersion, releasePageURL: releasePageURL)
            } else if response == .alertSecondButtonReturn {
                NSWorkspace.shared.open(releasePageURL)
            } else if !manual {
                recordSkippedVersion(remoteVersion)
            }
        } else {
            alert.addButton(withTitle: L10n.openReleases)
            alert.addButton(withTitle: L10n.later)

            NSApp.activate(ignoringOtherApps: true)
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                NSWorkspace.shared.open(releasePageURL)
            } else if !manual {
                recordSkippedVersion(remoteVersion)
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
                    expectedDigest: asset.digest,
                    version: version,
                    releasePageURL: releasePageURL
                )
            }
        }
        task.resume()
    }

    // MARK: - Cryptographic Digest & Code-Signing Verification

    static var localizedChecksumMismatchError: String {
        switch AppLanguage.current {
        case .en, .auto:
            return "SHA-256 checksum verification failed. The downloaded archive may be corrupted or tampered with."
        case .zhHans:
            return "安装包 SHA-256 校验失败，文件可能已损坏或被篡改，已中止更新。"
        case .zhHant:
            return "安裝套件 SHA-256 驗證失敗，檔案可能已損毀或遭竄改，已中止更新。"
        case .ja:
            return "SHA-256 チェックサム検証に失敗しました。ダウンロードしたアーカイブが破損または改ざんされている可能性があります。"
        case .ko:
            return "SHA-256 체크섬 검증에 실패했습니다. 다운로드한 압축 파일이 손상되었거나 변조되었을 수 있습니다."
        case .es:
            return "Error en la verificación SHA-256. El archivo descargado puede estar dañado o alterado."
        case .fr:
            return "Échec de la vérification SHA-256. L'archive téléchargée est peut-être corrompue ou altérée."
        case .de:
            return "SHA-256-Prüfsummenüberprüfung fehlgeschlagen. Das heruntergeladene Archiv ist möglicherweise beschädigt oder manipuliert."
        }
    }

    /// Normalizes a GitHub asset digest (`"sha256:<64-hex>"` or bare `<64-hex>`) to a 64-character lowercase hex string.
    static func parseSHA256Hex(_ rawDigest: String) -> String? {
        var candidate = rawDigest.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if candidate.hasPrefix("sha256:") {
            candidate = String(candidate.dropFirst("sha256:".count))
        } else if candidate.contains(":") {
            return nil
        }
        guard candidate.count == 64,
              candidate.unicodeScalars.allSatisfy({
                  ($0.value >= 0x30 && $0.value <= 0x39) || ($0.value >= 0x61 && $0.value <= 0x66)
              }) else {
            return nil
        }
        return candidate
    }

    /// Computes the lowercase 64-character hex SHA-256 digest of a file on disk using `CryptoKit.SHA256`.
    static func computeSHA256Hex(of fileURL: URL) throws -> String {
        let data = try Data(contentsOf: fileURL, options: .mappedIfSafe)
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// Verifies `fileURL`'s SHA-256 digest against `expectedDigest` when `expectedDigest` is non-empty.
    static func verifySHA256(of fileURL: URL, expectedDigest: String?) -> Bool {
        guard let raw = expectedDigest?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else {
            return true
        }
        guard let expectedHex = parseSHA256Hex(raw),
              let actualHex = try? computeSHA256Hex(of: fileURL) else {
            return false
        }
        return actualHex == expectedHex
    }

    private enum SelfSigningRequirement {
        case adHoc(SecRequirement?)
        case pinned(SecRequirement)
        case unavailable
    }

    private static func runningAppSigningRequirement() -> SelfSigningRequirement {
        var bundleIDReq: SecRequirement?
        let expectedID = Bundle.main.bundleIdentifier ?? "com.kang.kkpaw"
        SecRequirementCreateWithString("identifier \"\(expectedID)\"" as CFString, [], &bundleIDReq)

        guard Bundle.main.bundleURL.pathExtension.lowercased() == "app" else {
            return .adHoc(bundleIDReq)
        }

        var selfCode: SecCode?
        guard SecCodeCopySelf([], &selfCode) == errSecSuccess, let selfCode else {
            return .unavailable
        }
        var staticSelf: SecStaticCode?
        guard SecCodeCopyStaticCode(selfCode, [], &staticSelf) == errSecSuccess, let staticSelf else {
            return .unavailable
        }
        var infoRef: CFDictionary?
        guard SecCodeCopySigningInformation(
            staticSelf,
            SecCSFlags(rawValue: kSecCSSigningInformation),
            &infoRef
        ) == errSecSuccess,
        let info = infoRef as? [String: Any] else {
            return .unavailable
        }

        let flags = (info[kSecCodeInfoFlags as String] as? NSNumber)?.uint32Value ?? 0
        if (flags & SecCodeSignatureFlags.adhoc.rawValue) != 0 || info[kSecCodeInfoCertificates as String] == nil {
            return .adHoc(bundleIDReq)
        }

        var designatedReq: SecRequirement?
        guard SecCodeCopyDesignatedRequirement(staticSelf, [], &designatedReq) == errSecSuccess,
              let designatedReq else {
            return .unavailable
        }
        return .pinned(designatedReq)
    }

    /// Verifies the extracted `.app` bundle's code signature across all architectures and nested code,
    /// enforcing the running app's `SecStaticCode` designated requirement when certificate-signed.
    static func verifyCodeSignature(of appURL: URL) -> Bool {
        var staticCode: SecStaticCode?
        guard SecStaticCodeCreateWithPath(appURL as CFURL, [], &staticCode) == errSecSuccess,
              let staticCode else {
            return false
        }
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate | kSecCSCheckNestedCode)
        switch runningAppSigningRequirement() {
        case .adHoc(let identifierReq):
            return SecStaticCodeCheckValidity(staticCode, flags, identifierReq) == errSecSuccess
        case .pinned(let designatedReq):
            return SecStaticCodeCheckValidity(staticCode, flags, designatedReq) == errSecSuccess
        case .unavailable:
            return false
        }
    }

    private func extractVerifyAndSwap(
        stagedZip: URL,
        stagingDir: URL,
        expectedDigest: String?,
        version: String,
        releasePageURL: URL
    ) {
        let fm = FileManager.default
        defer { try? fm.removeItem(at: stagingDir) }

        // 0. Verify SHA-256 digest of downloaded .zip before extraction when digest is present on GitHubAsset
        if let rawDigest = expectedDigest?.trimmingCharacters(in: .whitespacesAndNewlines),
           !rawDigest.isEmpty {
            guard Self.verifySHA256(of: stagedZip, expectedDigest: rawDigest) else {
                finishInstallWithError(Self.localizedChecksumMismatchError, releasePageURL: releasePageURL)
                return
            }
        }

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

        // 3. Verify SecStaticCode designated requirement + strict deep codesign check
        guard Self.verifyCodeSignature(of: extractedAppURL) else {
            finishInstallWithError(L10n.updateSignatureFailed, releasePageURL: releasePageURL)
            return
        }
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
