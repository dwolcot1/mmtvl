#if DEBUG
import AppKit
import ApplicationServices
import Carbon.HIToolbox
import Darwin

/// M16 step 4 spike (throwaway, Debug only; deleted in step 7): `-callsSpike facetime`. A small status window and a
/// command runner that drives FaceTime through `NSWorkspace`, `CGWindowListCopyWindowInfo` and Accessibility, so the
/// orchestrator can place a FaceTime call while the user watches (U5), and later find the incoming-call alert (U6).
/// No web view.
///
/// `-callsSpikeCommandDir <absolute existing folder>`: polled every 0.5 s for `cmd-<suffix>.json`, run one at a
/// time in name order; each gets `result-<suffix>.json` (mode 0600) and is then renamed `done-<suffix>.json`. A
/// command file is `{"steps": [...]}`; steps run in order and stop at the first that isn't `ok` unless it has
/// `"optional": true`. Step numbers are 0-based. `-callsSpikeDumpDir <absolute existing folder>` takes `axdump`'s
/// files. Same file safety as `CallsSpikeCommandRunner`: only regular files directly in the folder (O_NOFOLLOW, one
/// link, at most 64 KB), at most 100 steps, waits capped at 30 s; results and dumps are new files, mode 0600.
///
/// Steps (`"do"`):
/// - `{"do":"open","handle":"+15551234567"}` (or an Apple ID address): `NSWorkspace.open` of `facetime://<handle>`
///   (`"form":"plain"`: `facetime:<handle>`),
///   then up to `"waitMs"` (default 2000) for FaceTime to run. → `opened`, `running`, `pid`, `bundleID`.
/// - `{"do":"windows"}`, `{"do":"windows","all":true}`: on-screen windows (every layer) of FaceTime, and with `all`
///   of every process: pid, bundle id (else process name), layer, bounds, alpha, onScreen, window number, name
///   length only.
/// - `{"do":"axdump"}`, with optional `"bundleID"` or `"pid"` (default FaceTime), `"depth"` (12, 1…25),
///   `"maxNodes"` (3000 at most), `"budgetMs"` (10000, at most 30000), `"text": true` (texts in the file; else
///   lengths). Texts and `AXIdentifier`s only for `CallsSpikeFaceTimeSteps.textAllowList` apps; any other target
///   gets lengths only (`textRefused` when text was asked, `includesIdentifiers` false), outcome still ok. Writes
///   `ax-<time>-<n>.json` to the dump folder. → `file`, `nodes`, `windows`, `truncated`, `includesText`.
/// - `{"do":"press","identifier":"…"}`, or `"role"` with optional `"descriptionPrefix"` / `"titlePrefix"`, or
///   `"path":"0.3.1"` (a dump's node path); optional `"index"` (among the matches, 0-based), `"action"` (default
///   `AXPress`), `"bundleID"` / `"pid"` (default FaceTime; only `CallsSpikeFaceTimeSteps.pressAllowList`, else
///   `refused`). → ok / notFound / ambiguous (`matches`, `paths`) / failed (`axError`).
/// - `{"do":"setvalue","role":"AXTextField","value":"…"}` (found like `press`, same allow-list and outcomes):
///   AXFocused true, then AXValue (`"method":"ax"`, the default; `"confirm": true` adds AXConfirm) or the text as
///   unicode key events to the app's pid only (`"method":"keys"`, marked `SyntheticInput.marker`; `"return": true`
///   adds Return). `value`: 1…200 characters, no control characters. → `settable`, `focusAXError`,
///   `valueAXError` / `confirmAXError` or `eventsPosted`, `readBackLength` (never the text).
/// - `{"do":"fullscreen"}` (`WindowFullScreener`, `"timeoutMs"` default 5000) or `{"do":"fullscreen","off":true}`
///   (AXFullScreen false on every FaceTime window).
/// - `{"do":"state"}`: FaceTime running, pid, the frontmost app's bundle id, Accessibility trusted, FaceTime's
///   on-screen window count.
/// - `{"do":"quit"}`: terminate FaceTime; `exited` within 3 s.
/// - `{"do":"wait","ms":1000}`.
///
/// L2: the log gets fixed words, step kinds, outcomes, counts and bundle ids only; never a handle, name, number,
/// address, window title or AX text. Result and dump files may hold text (`"text": true`) and stay in the scratch
/// folder.
final class CallsSpikeFaceTimeWindowController: NSWindowController {
    private let label = NSTextField(wrappingLabelWithString: "FaceTime spike: waiting for command files")
    private var runner: CallsSpikeFaceTimeRunner?

    init() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 460, height: 110),
                              styleMask: [.titled, .miniaturizable], backing: .buffered, defer: false)
        window.title = "MMTVL Calls Spike (facetime)"
        window.isReleasedWhenClosed = false
        super.init(window: window)
        label.frame = NSRect(x: 16, y: 16, width: 428, height: 78)
        window.contentView?.addSubview(label)
        window.center()
        runner = CallsSpikeFaceTimeRunner.makeIfAsked { [weak self] text in self?.label.stringValue = text }
        if runner == nil { label.stringValue = "FaceTime spike: no command folder (-callsSpikeCommandDir)" }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Shown without becoming key, so the launcher keeps its keys.
    func show() {
        window?.orderFront(nil)
    }
}

final class CallsSpikeFaceTimeRunner {
    private typealias Steps = CallsSpikeFaceTimeSteps
    private let folder: URL
    private let dumpFolder: URL?
    private let status: (String) -> Void
    private var timer: Timer?
    private var running = false
    private var dumpNumber = 0

    static func makeIfAsked(status: @escaping (String) -> Void) -> CallsSpikeFaceTimeRunner? {
        guard let folder = folder(forKey: "callsSpikeCommandDir") else {
            CallsSpike.logger.notice("Spike: facetime command runner off (no usable -callsSpikeCommandDir)")
            return nil
        }
        let dumps = self.folder(forKey: "callsSpikeDumpDir")
        CallsSpike.logger.notice("Spike: facetime command runner on (dumps \(dumps == nil ? "off" : "on", privacy: .public))")
        return CallsSpikeFaceTimeRunner(folder: folder, dumpFolder: dumps, status: status)
    }

    /// Security review M1: an absolute existing folder owned by this user with no group or other access.
    private static func folder(forKey key: String) -> URL? {
        guard let path = UserDefaults.standard.string(forKey: key) else { return nil }
        guard let folder = CallsSpikeFolderCheck.privateFolder(path) else {
            CallsSpike.logger.notice("Spike: a spike folder was refused (not an absolute existing folder of this user's with mode 0700)")
            return nil
        }
        return folder
    }

    private init(folder: URL, dumpFolder: URL?, status: @escaping (String) -> Void) {
        self.folder = folder
        self.dumpFolder = dumpFolder
        self.status = status
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
    }

    // MARK: - Files

    private func poll() {
        guard !running,
              let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false)),
              let name = names.filter(Steps.isCommandName).sorted().first else { return }
        running = true
        Task { [weak self] in
            await self?.run(name)
            self?.running = false
        }
    }

    /// A regular file (not a link), one link, at most 64 KB; nil otherwise.
    private static func read(_ path: String) -> Data? {
        let fd = Darwin.open(path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
        guard fd >= 0 else { return nil }
        defer { close(fd) }
        var info = stat()
        guard fstat(fd, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG, info.st_nlink == 1,
              CallsSpikeFolderCheck.isOwnedByMe(info),
              info.st_size <= Steps.maxFileSize else { return nil }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 16 * 1024)
        while data.count <= Steps.maxFileSize {
            let n = Darwin.read(fd, &buffer, buffer.count)
            if n < 0 { return nil }
            if n == 0 { break }
            data.append(buffer, count: n)
        }
        return data.count <= Steps.maxFileSize ? data : nil
    }

    /// A new file, mode 0600, replacing whatever entry had the name (a link is removed, never followed).
    private static func write(_ data: Data, to path: String) -> Bool {
        unlink(path)
        let fd = Darwin.open(path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { return false }
        defer { close(fd) }
        return data.withUnsafeBytes { bytes in
            Darwin.write(fd, bytes.baseAddress, bytes.count) == bytes.count
        }
    }

    private func run(_ name: String) async {
        let suffix = String(name.dropFirst(4))
        let base = folder.path(percentEncoded: false)
        let commandPath = base + "/" + name
        let log = CallsSpike.logger
        var results: [[String: Any]] = []
        var outcome = "ok"
        var stoppedAt: Any = NSNull()

        let steps: [Any]? = Self.read(commandPath)
            .flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            .flatMap { $0["steps"] as? [Any] }
        if let steps, steps.count <= Steps.maxSteps {
            log.notice("Spike: command file: \(steps.count) steps")
            for (index, item) in steps.enumerated() {
                let step = item as? [String: Any] ?? [:]
                let kind = Steps.kinds.contains(step["do"] as? String ?? "") ? step["do"] as! String : "unknown"
                status("running step \(index + 1) of \(steps.count) (\(kind))")
                var result = await runStep(step, kind: kind)
                let word = result["outcome"] as? String ?? ""
                let stepOutcome = Steps.outcomes.contains(word) ? word : "failed"
                result["step"] = index
                result["do"] = kind
                result["outcome"] = stepOutcome
                results.append(result)
                log.notice("Spike: step \(index) \(kind, privacy: .public) → \(stepOutcome, privacy: .public)")
                if stepOutcome != "ok", (step["optional"] as? Bool) != true {
                    outcome = "stopped"
                    stoppedAt = index
                    break
                }
            }
        } else {
            log.notice("Spike: command file refused (unreadable, not a command, or over \(Steps.maxSteps) steps)")
            outcome = "badCommand"
        }

        let document: [String: Any] = [
            "file": name, "outcome": outcome, "stoppedAt": stoppedAt, "steps": results,
            "finished": ISO8601DateFormatter().string(from: Date()),
        ]
        let data = JSONSerialization.isValidJSONObject(document)
            ? (try? JSONSerialization.data(withJSONObject: document, options: [.prettyPrinted, .sortedKeys]))
            : nil
        if !Self.write(data ?? Data(#"{"outcome":"failed","error":"result not serialisable"}"#.utf8),
                       to: base + "/result-" + suffix) {
            log.notice("Spike: command file: writing the result failed")
        }
        if rename(commandPath, base + "/done-" + suffix) != 0 {
            unlink(commandPath)
        }
        status("command file \(outcome) (\(results.count) steps run)")
        log.notice("Spike: command file \(outcome, privacy: .public) (\(results.count) steps run)")
    }

    // MARK: - Steps

    private func runStep(_ step: [String: Any], kind: String) async -> [String: Any] {
        switch kind {
        case "open": return await open(step)
        case "windows": return windows(all: (step["all"] as? Bool) == true)
        case "axdump": return axDump(step)
        case "press": return press(step)
        case "setvalue": return await setValue(step)
        case "fullscreen": return await fullScreen(step)
        case "state": return state()
        case "quit": return await quit()
        case "wait":
            let ms = Steps.milliseconds(step["ms"], default: 1000)
            try? await Task.sleep(for: .milliseconds(ms))
            return ["outcome": "ok", "ms": ms]
        default: return ["outcome": "badStep"]
        }
    }

    private static func faceTime() -> NSRunningApplication? {
        NSRunningApplication.runningApplications(withBundleIdentifier: Steps.faceTimeBundleID)
            .first { !$0.isTerminated }
    }

    private static func appInfo(_ app: NSRunningApplication?) -> [String: Any] {
        guard let app else { return ["running": false] }
        return ["running": true, "pid": Int(app.processIdentifier), "bundleID": app.bundleIdentifier ?? NSNull()]
    }

    private func open(_ step: [String: Any]) async -> [String: Any] {
        guard let url = Steps.faceTimeURL(handle: step["handle"], form: step["form"]) else { return ["outcome": "badStep"] }
        let opened = NSWorkspace.shared.open(url)
        let waitMs = Steps.milliseconds(step["waitMs"], default: 2000)
        let deadline = ContinuousClock.now + .milliseconds(waitMs)
        var app = Self.faceTime()
        while app == nil, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(100))
            app = Self.faceTime()
        }
        CallsSpike.logger.notice("Spike: facetime open returned \(opened ? "yes" : "no", privacy: .public), FaceTime \(app == nil ? "not running" : "running", privacy: .public)")
        var result = Self.appInfo(app)
        result["outcome"] = opened ? "ok" : "failed"
        result["opened"] = opened
        return result
    }

    // MARK: windows

    private func windows(all: Bool) -> [String: Any] {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            as? [[String: Any]] ?? []
        let faceTimePID = Self.faceTime()?.processIdentifier
        var bundleIDs: [pid_t: String?] = [:]
        func describe(_ info: [String: Any]) -> [String: Any] {
            let pid = (info[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? 0
            if bundleIDs[pid] == nil { bundleIDs[pid] = .some(NSRunningApplication(processIdentifier: pid)?.bundleIdentifier) }
            var out: [String: Any] = [
                "pid": Int(pid),
                "layer": (info[kCGWindowLayer as String] as? NSNumber)?.intValue ?? 0,
                "alpha": (info[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1,
                "onScreen": (info[kCGWindowIsOnscreen as String] as? NSNumber)?.boolValue ?? false,
                "number": (info[kCGWindowNumber as String] as? NSNumber)?.intValue ?? 0,
                "nameLength": (info[kCGWindowName as String] as? String).map { $0.count } ?? NSNull(),
            ]
            if let bundleID = bundleIDs[pid] ?? nil {
                out["bundleID"] = bundleID
            } else {
                out["processName"] = info[kCGWindowOwnerName as String] as? String ?? NSNull()
            }
            if let boundsInfo = info[kCGWindowBounds as String] as? NSDictionary,
               let bounds = CGRect(dictionaryRepresentation: boundsInfo as CFDictionary) {
                out["bounds"] = AXTreeFormat.frame(bounds)
            }
            return out
        }
        var result: [String: Any] = ["outcome": "ok", "faceTimeRunning": faceTimePID != nil]
        if let faceTimePID {
            result["faceTimeWindows"] = list.filter {
                ($0[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == faceTimePID
            }.map(describe)
            result["faceTimeSnapshotCount"] = WindowSnapshot.onScreen(pid: faceTimePID).count
        }
        if all {
            result["allWindows"] = list.prefix(500).map(describe)
            result["allCount"] = list.count
        }
        CallsSpike.logger.notice("Spike: facetime windows: \((result["faceTimeWindows"] as? [Any])?.count ?? 0) FaceTime, \(all ? list.count : 0) in all")
        return result
    }

    // MARK: Accessibility

    private enum Target {
        case process(pid: pid_t, bundleID: String?)
        case outcome(String)
    }

    /// `"pid"` or `"bundleID"`, else FaceTime.
    private static func target(_ step: [String: Any]) -> Target {
        if step["pid"] != nil, step["bundleID"] != nil { return .outcome("badStep") }
        if let value = step["pid"] {
            guard let pid = (value as? NSNumber)?.int32Value, pid > 0 else { return .outcome("badStep") }
            if let app = NSRunningApplication(processIdentifier: pid) {
                return app.isTerminated ? .outcome("notRunning") : .process(pid: pid, bundleID: app.bundleIdentifier)
            }
            return kill(pid, 0) == 0 ? .process(pid: pid, bundleID: nil) : .outcome("notRunning")
        }
        let bundleID: String
        if let value = step["bundleID"] {
            guard let text = value as? String, !text.isEmpty, text.count <= 200 else { return .outcome("badStep") }
            bundleID = text
        } else {
            bundleID = Steps.faceTimeBundleID
        }
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .first(where: { !$0.isTerminated }) else { return .outcome("notRunning") }
        return .process(pid: app.processIdentifier, bundleID: bundleID)
    }

    private func axDump(_ step: [String: Any]) -> [String: Any] {
        guard AccessibilityPermission.isTrusted else { return ["outcome": "notTrusted"] }
        guard let dumpFolder else { return ["outcome": "noDumpDir"] }
        let target = Self.target(step)
        guard case .process(let pid, let bundleID) = target else {
            if case .outcome(let word) = target { return ["outcome": word] }
            return ["outcome": "failed"]
        }
        let limits = AXTreeLimits.from(depth: step["depth"], maxNodes: step["maxNodes"])
        let budget = min(max((step["budgetMs"] as? NSNumber)?.intValue ?? 10_000, 100), Steps.maxWait)
        // Security review Q1 and L-1: texts and identifiers only for allow-listed apps.
        let targetAllowsText = Steps.allowsText(bundleID: bundleID)
        let askedText = (step["text"] as? Bool) == true
        let includeText = askedText && targetAllowsText
        let textRefused = askedText && !targetAllowsText
        let app = CallsSpikeAXLive.application(pid: pid)
        let windows = CallsSpikeAXLive.windows(of: app)
        let source = CallsSpikeAXLive(budget: .milliseconds(budget))
        let walk = AXTreeWalk<AXUIElement>.walk(roots: windows, source: source, limits: limits)
        let nodes = walk.nodes.map {
            AXTreeFormat.json(info: $0.info, path: $0.path, depth: $0.depth, stoppedAtDepth: $0.stoppedAtDepth,
                              childrenCapped: $0.childrenCapped, includeText: includeText,
                              includeIdentifier: targetAllowsText)
        }
        let windowList: [[String: Any]] = windows.enumerated().map { index, window in
            ["index": index, "fullScreen": CallsSpikeAXLive.bool(window, "AXFullScreen") ?? NSNull()]
        }
        let appRole = source.info(of: app).role
        dumpNumber += 1
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let fileName = "ax-\(formatter.string(from: Date()))-\(dumpNumber).json"
        let document: [String: Any] = [
            "dump": dumpNumber, "time": ISO8601DateFormatter().string(from: Date()),
            "target": ["pid": Int(pid), "bundleID": bundleID.map { $0 as Any } ?? NSNull()] as [String: Any],
            "app": [
                "role": appRole.map { $0 as Any } ?? NSNull(),
                "focusedWindow": CallsSpikeAXLive.hasElement(app, kAXFocusedWindowAttribute),
                "mainWindow": CallsSpikeAXLive.hasElement(app, kAXMainWindowAttribute),
                "windows": windows.count,
            ],
            "windows": windowList,
            "limits": ["depth": limits.depth, "maxNodes": limits.nodes, "budgetMs": budget],
            "includesText": includeText,
            "textRefused": textRefused,
            "includesIdentifiers": targetAllowsText,
            "truncated": walk.truncated?.rawValue ?? NSNull(),
            "nodes": nodes,
        ]
        guard JSONSerialization.isValidJSONObject(document),
              let data = try? JSONSerialization.data(withJSONObject: document, options: [.prettyPrinted, .sortedKeys]),
              Self.write(data, to: dumpFolder.path(percentEncoded: false) + "/" + fileName) else {
            return ["outcome": "failed", "nodes": nodes.count]
        }
        CallsSpike.logger.notice("Spike: axdump \(self.dumpNumber) of \(bundleID ?? "a process without a bundle id", privacy: .public): \(windows.count) windows, \(nodes.count) nodes\(walk.truncated.map { ", truncated (\($0.rawValue))" } ?? "", privacy: .public), \(data.count) bytes")
        return ["outcome": "ok", "file": fileName, "nodes": nodes.count, "windows": windows.count,
                "includesText": includeText, "textRefused": textRefused, "includesIdentifiers": targetAllowsText,
                "truncated": walk.truncated?.rawValue ?? NSNull(), "bundleID": bundleID ?? NSNull(), "pid": Int(pid)]
    }

    /// One element found the way `press` and `setvalue` find it, or the result to return.
    private struct Found {
        var element: AXUIElement
        var pid: pid_t
        var bundleID: String
        var path: [Int]
    }

    private enum Lookup {
        case found(Found, [String: Any])
        case done([String: Any])
    }

    /// Target (allow-listed), then `"path"`, or `"identifier"` | `"role"` (+ prefixes) with an optional `"index"`.
    private static func findElement(_ step: [String: Any]) -> Lookup {
        guard AccessibilityPermission.isTrusted else { return .done(["outcome": "notTrusted"]) }
        let target = Self.target(step)
        guard case .process(let pid, let bundleID) = target else {
            if case .outcome(let word) = target { return .done(["outcome": word]) }
            return .done(["outcome": "failed"])
        }
        guard let bundleID, Steps.pressAllowList.contains(bundleID) else { return .done(["outcome": "refused"]) }
        var index: Int?
        if let value = step["index"] {
            guard let number = (value as? NSNumber)?.intValue, number >= 0 else { return .done(["outcome": "badStep"]) }
            index = number
        }
        let app = CallsSpikeAXLive.application(pid: pid)
        let windows = CallsSpikeAXLive.windows(of: app)
        var result: [String: Any] = ["bundleID": bundleID]
        if step["path"] != nil {
            guard ["identifier", "role", "descriptionPrefix", "titlePrefix", "index"].allSatisfy({ step[$0] == nil }),
                  let parsed = AXTreeFormat.parsePath(step["path"]) else { return .done(["outcome": "badStep"]) }
            guard let found = CallsSpikeAXLive.element(at: parsed, windows: windows) else {
                return .done(["outcome": "notFound", "bundleID": bundleID])
            }
            return .found(Found(element: found, pid: pid, bundleID: bundleID, path: parsed), result)
        }
        guard let query = AXMatchQuery.from(step: step) else { return .done(["outcome": "badStep"]) }
        let source = CallsSpikeAXLive(budget: .seconds(10))
        let walk = AXTreeWalk<AXUIElement>.walk(roots: windows, source: source,
                                                limits: AXTreeLimits(depth: AXTreeLimits.maxDepth, nodes: AXTreeLimits.maxNodes))
        let matches = walk.nodes.filter { query.matches($0.info) }
        result["matches"] = matches.count
        result["paths"] = matches.prefix(20).map { AXTreeFormat.pathString($0.path) }
        if let truncated = walk.truncated { result["truncated"] = truncated.rawValue }
        let chosen: AXTreeWalk<AXUIElement>.Node
        if let index {
            guard matches.indices.contains(index) else { result["outcome"] = "notFound"; return .done(result) }
            chosen = matches[index]
        } else {
            guard !matches.isEmpty else { result["outcome"] = "notFound"; return .done(result) }
            guard matches.count == 1 else { result["outcome"] = "ambiguous"; return .done(result) }
            chosen = matches[0]
        }
        return .found(Found(element: chosen.element, pid: pid, bundleID: bundleID, path: chosen.path), result)
    }

    private func press(_ step: [String: Any]) -> [String: Any] {
        let action = step["action"] as? String ?? (kAXPressAction as String)
        guard action.hasPrefix("AX"), action.count <= 64, action.allSatisfy({ $0.isASCII && $0.isLetter }) else {
            return ["outcome": "badStep"]
        }
        let lookup = Self.findElement(step)
        guard case .found(let found, var result) = lookup else {
            if case .done(let result) = lookup { return result }
            return ["outcome": "failed"]
        }
        let info = CallsSpikeAXLive(budget: .seconds(2)).info(of: found.element)
        result["action"] = action
        result["path"] = AXTreeFormat.pathString(found.path)
        result["role"] = info.role.map { $0 as Any } ?? NSNull()
        result["listed"] = info.actions.contains(action)
        let error = AXUIElementPerformAction(found.element, action as CFString)
        result["axError"] = Int(error.rawValue)
        result["outcome"] = error == .success ? "ok" : "failed"
        CallsSpike.logger.notice("Spike: press \(action, privacy: .public) in \(found.bundleID, privacy: .public): AXError \(error.rawValue)")
        return result
    }

    /// The element's AXValue length (a string's characters), never its text.
    private static func valueLength(_ element: AXUIElement) -> Any {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXValueAttribute as CFString, &value) == .success,
              let text = value as? String else { return NSNull() }
        return text.count
    }

    /// `setvalue`: focus, then AXValue (method ax, optionally AXConfirm) or unicode key events to the app's pid
    /// (method keys, optionally Return). L2: the log gets codes and lengths only.
    private func setValue(_ step: [String: Any]) async -> [String: Any] {
        guard let options = Steps.setValueOptions(step) else { return ["outcome": "badStep"] }
        let lookup = Self.findElement(step)
        guard case .found(let found, var result) = lookup else {
            if case .done(let result) = lookup { return result }
            return ["outcome": "failed"]
        }
        let element = found.element
        AXUIElementSetMessagingTimeout(element, CallsSpikeAXLive.messagingTimeout)
        let info = CallsSpikeAXLive(budget: .seconds(2)).info(of: element)
        result["path"] = AXTreeFormat.pathString(found.path)
        result["role"] = info.role.map { $0 as Any } ?? NSNull()
        result["method"] = options.method.rawValue
        result["valueLength"] = options.value.count
        var settable: DarwinBoolean = false
        let settableError = AXUIElementIsAttributeSettable(element, kAXValueAttribute as CFString, &settable)
        result["settable"] = settableError == .success ? settable.boolValue : NSNull()
        result["settableAXError"] = Int(settableError.rawValue)
        let focusError = AXUIElementSetAttributeValue(element, kAXFocusedAttribute as CFString, true as CFBoolean)
        result["focusAXError"] = Int(focusError.rawValue)
        var ok = true
        var codes = "focus \(focusError.rawValue)"
        switch options.method {
        case .ax:
            let valueError = AXUIElementSetAttributeValue(element, kAXValueAttribute as CFString,
                                                          options.value as CFString)
            result["valueAXError"] = Int(valueError.rawValue)
            codes += ", value \(valueError.rawValue)"
            ok = valueError == .success
            if options.confirm {
                let confirmError = AXUIElementPerformAction(element, "AXConfirm" as CFString)
                result["confirmAXError"] = Int(confirmError.rawValue)
                codes += ", confirm \(confirmError.rawValue)"
                ok = ok && confirmError == .success
            }
        case .keys:
            try? await Task.sleep(for: .milliseconds(150))
            let posted = CallsSpikeKeyPoster.type(options.value, toPid: found.pid)
            result["eventsPosted"] = posted
            codes += ", \(posted) key events"
            ok = posted > 0
            if options.pressReturn {
                try? await Task.sleep(for: .milliseconds(100))
                SyntheticInput.postKey(CGKeyCode(kVK_Return), flags: [], toPid: found.pid)
                result["returnPosted"] = true
                codes += ", return"
            }
            try? await Task.sleep(for: .milliseconds(300))
        }
        result["readBackLength"] = Self.valueLength(element)
        result["outcome"] = ok ? "ok" : "failed"
        CallsSpike.logger.notice("Spike: setvalue \(options.method.rawValue, privacy: .public) in \(found.bundleID, privacy: .public): \(codes, privacy: .public); \(options.value.count) characters")
        return result
    }

    private func fullScreen(_ step: [String: Any]) async -> [String: Any] {
        guard AccessibilityPermission.isTrusted else { return ["outcome": "notTrusted"] }
        guard let app = Self.faceTime() else { return ["outcome": "notRunning"] }
        let pid = app.processIdentifier
        let fullScreener = WindowFullScreener()
        if (step["off"] as? Bool) == true {
            let windows = CallsSpikeAXLive.windows(of: CallsSpikeAXLive.application(pid: pid))
            var errors: [Int] = []
            for window in windows {
                AXUIElementSetMessagingTimeout(window, CallsSpikeAXLive.messagingTimeout)
                errors.append(Int(AXUIElementSetAttributeValue(window, "AXFullScreen" as CFString, false as CFBoolean).rawValue))
            }
            try? await Task.sleep(for: .milliseconds(800))
            return ["outcome": errors.allSatisfy { $0 == 0 } ? "ok" : "failed", "windows": windows.count,
                    "axErrors": errors, "fullScreen": fullScreener.isFullScreen(pid: pid) ?? NSNull()]
        }
        let timeout = Steps.milliseconds(step["timeoutMs"], default: 5000)
        await fullScreener.makeFullScreen(pid: pid, timeout: .milliseconds(timeout))
        let isFull = fullScreener.isFullScreen(pid: pid)
        return ["outcome": isFull == true ? "ok" : "failed", "fullScreen": isFull ?? NSNull()]
    }

    private func state() -> [String: Any] {
        let app = Self.faceTime()
        var result = Self.appInfo(app)
        result["outcome"] = "ok"
        result["frontmost"] = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? NSNull()
        result["trusted"] = AccessibilityPermission.isTrusted
        if let app {
            let snapshots = WindowSnapshot.onScreen(pid: app.processIdentifier)
            result["windowsOnScreen"] = snapshots.count
            result["visibleWindows"] = snapshots.filter { $0.alpha > 0 }.count
        }
        return result
    }

    private func quit() async -> [String: Any] {
        guard let app = Self.faceTime() else { return ["outcome": "notRunning"] }
        let asked = app.terminate()
        let deadline = ContinuousClock.now + .seconds(3)
        while !app.isTerminated, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(100))
        }
        return ["outcome": app.isTerminated ? "ok" : "failed", "asked": asked, "exited": app.isTerminated]
    }
}
#endif
