#if DEBUG
import Darwin
import Foundation
import WebKit

/// M16 step 2 spike (throwaway, Debug only; deleted in step 7): runs command files for `-callsSpike place`, so the
/// orchestrator can drive the spike's web view while the user watches.
///
/// `-callsSpikeCommandDir <absolute existing folder>`: while the spike window shows (after its first page load),
/// the folder is polled every
/// 0.5 s for `cmd-<suffix>.json`, run one at a time in name order. Each gets `result-<suffix>.json` (mode 0600)
/// next to it and is then renamed `done-<suffix>.json`, so nothing runs twice. A command file is
/// `{"steps": [...]}`; steps run in order and stop at the first one that isn't `ok`, unless it has
/// `"optional": true`. Kinds: click, type, key, dump, wait, waitFor, load, state, eval, frames (see `runStep`);
/// click, type, key, state, eval, dump and waitFor take `"frame": "meet"` (Chat's embedded Meet frame), and every
/// step takes `"view"` (listen: "meet" | "chat", default "meet"; place: "main", the default). Step
/// numbers in results and the log are 0-based (the index in `steps`).
///
/// Safety: only regular files directly in the folder (opened with O_NOFOLLOW, one link, at most 64 KB), names
/// `cmd-[A-Za-z0-9._-]{1,100}.json`, at most 100 steps, waits capped at 30 s, typed text at most 2000 characters;
/// every step acts on the spike's own web view only (`CallsSpikePlaceTools`); `load` goes through the address
/// field's allow-list. L2: command and result files may hold labels, text and page data, and none of it is logged:
/// the log gets "command file: N steps" and "step i <kind> → <outcome>", fixed words only.
final class CallsSpikeCommandRunner {
    private let folder: URL
    private final class WeakTools {
        weak var tools: CallsSpikePlaceTools?
        init(_ tools: CallsSpikePlaceTools) { self.tools = tools }
    }

    /// The web views steps act on, by name (place: "main"; listen: "meet", "chat"), and the one a step without
    /// `"view"` uses.
    private let views: [String: WeakTools]
    private let defaultView: String
    private let status: (String) -> Void
    /// Listen spike: the `show` step ("meet" | "chat" | "none"); false when it can't. Nil elsewhere.
    var show: ((String) -> Bool)?
    /// Listen spike: whether `capture` steps are allowed.
    var allowsCaptureMode = false
    private var timer: Timer?
    private var running = false

    static let kinds = ["click", "type", "key", "dump", "wait", "waitFor", "load", "state", "eval", "frames",
                        "capture", "show"]
    static let outcomes = ["ok", "notFound", "badSelector", "timeout", "failed", "refused", "noFocus", "notEditable",
                           "badStep", "noFrame", "noView"]
    private static let maxFileSize = 64 * 1024
    private static let maxSteps = 100
    private static let maxWait = 30_000

    /// Nil, with one fixed log line, without a usable `-callsSpikeCommandDir`.
    static func makeIfAsked(views: [String: CallsSpikePlaceTools], defaultView: String,
                            status: @escaping (String) -> Void) -> CallsSpikeCommandRunner? {
        guard let path = UserDefaults.standard.string(forKey: "callsSpikeCommandDir") else {
            CallsSpike.logger.notice("Spike: command runner off (no -callsSpikeCommandDir)")
            return nil
        }
        var isDirectory: ObjCBool = false
        guard path.hasPrefix("/"), FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            CallsSpike.logger.notice("Spike: command runner off (-callsSpikeCommandDir isn't an absolute existing folder)")
            return nil
        }
        let folder = URL(filePath: path, directoryHint: .isDirectory).resolvingSymlinksInPath()
        let runner = CallsSpikeCommandRunner(folder: folder, views: views, defaultView: defaultView, status: status)
        CallsSpike.logger.notice("Spike: command runner on")
        return runner
    }

    private init(folder: URL, views: [String: CallsSpikePlaceTools], defaultView: String,
                 status: @escaping (String) -> Void) {
        self.folder = folder
        self.views = views.mapValues(WeakTools.init)
        self.defaultView = defaultView
        self.status = status
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
    }

    // MARK: - Files

    private static func isCommandName(_ name: String) -> Bool {
        guard name.hasPrefix("cmd-"), name.hasSuffix(".json") else { return false }
        let middle = name.dropFirst(4).dropLast(5)
        return (1...100).contains(middle.count)
            && middle.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "._-".contains($0)) }
    }

    private func poll() {
        let all = views.values.compactMap(\.tools)
        guard !running, !all.isEmpty, all.allSatisfy(\.isShowing),
              views[defaultView]?.tools?.hasLoadedPage == true else { return }
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))
        else { return }
        guard let name = names.filter(Self.isCommandName).sorted().first else { return }
        running = true
        Task { [weak self] in
            await self?.run(name)
            self?.running = false
        }
    }

    /// The file's bytes: a regular file (not a link), one link, at most 64 KB; nil otherwise.
    private func read(_ path: String) -> Data? {
        let fd = open(path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
        guard fd >= 0 else { return nil }
        defer { close(fd) }
        var info = stat()
        guard fstat(fd, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG, info.st_nlink == 1,
              info.st_size <= Self.maxFileSize else { return nil }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 16 * 1024)
        while data.count <= Self.maxFileSize {
            let n = Darwin.read(fd, &buffer, buffer.count)
            if n < 0 { return nil }
            if n == 0 { break }
            data.append(buffer, count: n)
        }
        return data.count <= Self.maxFileSize ? data : nil
    }

    /// Writes a new file, mode 0600, replacing whatever entry had the name (a link is removed, never followed).
    private func write(_ data: Data, to path: String) -> Bool {
        unlink(path)
        let fd = open(path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0o600)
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

        let steps: [Any]? = read(commandPath)
            .flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            .flatMap { $0["steps"] as? [Any] }
        if let steps, steps.count <= Self.maxSteps {
            log.notice("Spike: command file: \(steps.count) steps")
            for (index, item) in steps.enumerated() {
                let step = item as? [String: Any] ?? [:]
                let kind = Self.kinds.contains(step["do"] as? String ?? "") ? step["do"] as! String : "unknown"
                status("running step \(index + 1) of \(steps.count) (\(kind))")
                var result = await runStep(step, kind: kind)
                let stepOutcome = CallsSpikePlaceScripts.word(result["outcome"], from: Self.outcomes, other: "failed")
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
            log.notice("Spike: command file refused (unreadable, not a command, or over \(Self.maxSteps) steps)")
            outcome = "badCommand"
        }

        let document: [String: Any] = [
            "file": name, "outcome": outcome, "stoppedAt": stoppedAt, "steps": results,
            "finished": ISO8601DateFormatter().string(from: Date()),
        ]
        let data = (try? JSONSerialization.data(withJSONObject: document, options: [.prettyPrinted, .sortedKeys]))
            ?? Data(#"{"outcome":"failed","error":"result not serialisable"}"#.utf8)
        if !write(data, to: base + "/result-" + suffix) {
            log.notice("Spike: command file: writing the result failed")
        }
        if rename(commandPath, base + "/done-" + suffix) != 0 {
            // Never run it again, even if the rename failed.
            unlink(commandPath)
        }
        status("command file \(outcome) (\(results.count) steps run)")
        log.notice("Spike: command file \(outcome, privacy: .public) (\(results.count) steps run)")
    }

    // MARK: - Steps

    private static func milliseconds(_ value: Any?, default fallback: Int) -> Int {
        min(max((value as? NSNumber)?.intValue ?? fallback, 0), maxWait)
    }

    private func runStep(_ step: [String: Any], kind: String) async -> [String: Any] {
        if kind == "show" {
            guard let show, let view = step["view"] as? String, ["meet", "chat", "none"].contains(view) else {
                return ["outcome": "badStep"]
            }
            return ["outcome": show(view) ? "ok" : "noView"]
        }
        // `"view"`: which web view (default `defaultView`); an unknown name is `noView`.
        let viewName = step["view"] as? String ?? defaultView
        guard step["view"] == nil || step["view"] is String, let tools = views[viewName]?.tools else {
            return ["outcome": "noView"]
        }
        // `"frame": "meet"` (and optional `frameIndex`): run in a known meet.google.com subframe.
        var frame: WKFrameInfo?
        if ["click", "type", "key", "state", "eval", "dump", "waitFor"].contains(kind) {
            switch tools.frameTarget(step["frame"], index: step["frameIndex"]) {
            case .top: frame = nil
            case .frame(let info): frame = info
            case .noFrame: return ["outcome": "noFrame"]
            case .bad: return ["outcome": "badStep"]
            }
        }
        switch kind {
        case "click", "waitFor":
            let by = step["by"] as? String ?? ""
            guard ["label", "labelPrefix", "css", "index"].contains(by),
                  let value = step["value"] as? String, !value.isEmpty, value.count <= 2000 else {
                return ["outcome": "badStep"]
            }
            let nth = (step["nth"] as? NSNumber)?.intValue ?? 0
            let anyVisibility = (step["anyVisibility"] as? Bool) == true
            if kind == "click" {
                let method = step["method"] as? String ?? "events"
                guard ["events", "click", "native"].contains(method) else { return ["outcome": "badStep"] }
                return await tools.performClick(by: by, value: value, method: method, nth: nth,
                                                anyVisibility: anyVisibility, frame: frame)
            }
            let timeout = Self.milliseconds(step["timeoutMs"], default: 10_000)
            let clock = ContinuousClock()
            let deadline = clock.now + .milliseconds(timeout)
            let started = clock.now
            while true {
                var answer = await tools.performClick(by: by, value: value, method: "find", nth: nth,
                                                      anyVisibility: anyVisibility, frame: frame)
                let outcome = answer["outcome"] as? String
                if outcome == "ok" || outcome == "badSelector" || outcome == "failed" || outcome == "noFrame" {
                    answer["waitedMs"] = Int((clock.now - started) / .milliseconds(1))
                    return answer
                }
                if clock.now >= deadline {
                    return ["outcome": "timeout", "matches": answer["matches"] ?? 0, "waitedMs": timeout]
                }
                try? await Task.sleep(for: .milliseconds(250))
            }
        case "type":
            guard let text = step["text"] as? String, !text.isEmpty, text.count <= 2000 else { return ["outcome": "badStep"] }
            let method = step["method"] as? String ?? "script"
            guard ["script", "native"].contains(method) else { return ["outcome": "badStep"] }
            return await tools.performType(text, method: method, frame: frame)
        case "key":
            let method = step["method"] as? String ?? "script"
            guard let key = step["key"] as? String, ["script", "native"].contains(method) else { return ["outcome": "badStep"] }
            return await tools.performKey(key, method: method, frame: frame)
        case "dump":
            return await tools.performDump(frame: frame)
        case "wait":
            let ms = Self.milliseconds(step["ms"], default: 1000)
            try? await Task.sleep(for: .milliseconds(ms))
            return ["outcome": "ok", "ms": ms]
        case "load":
            guard let text = step["url"] as? String, let url = URL(string: text), url.scheme?.lowercased() == "https"
            else { return ["outcome": "refused"] }
            let timeout = Self.milliseconds(step["timeoutMs"], default: 20_000)
            return await tools.performLoad(url, timeout: .milliseconds(timeout))
        case "state":
            return await tools.performState(frame: frame)
        case "eval":
            guard let source = step["js"] as? String, !source.isEmpty else { return ["outcome": "badStep"] }
            return await tools.performEval(source, frame: frame)
        case "capture":
            guard allowsCaptureMode, let mode = step["mode"] as? String, ["rule", "deny"].contains(mode) else {
                return ["outcome": "badStep"]
            }
            tools.captureMode = mode
            return ["outcome": "ok", "mode": mode]
        case "frames":
            return await tools.performFrames()
        default:
            return ["outcome": "badStep"]
        }
    }
}
#endif
