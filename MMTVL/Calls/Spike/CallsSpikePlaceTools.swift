#if DEBUG
import AppKit
import WebKit

/// M16 step 2 spike (throwaway, Debug only; deleted in step 7): the tools of `-callsSpike place`, two extra rows in
/// the spike window. Shortcuts (Meet calling, Chat, Gmail's Chat), Dump Controls (to a JSON file in
/// `-callsSpikeDumpDir`, never to the log), Click (by dump index, CSS selector or exact aria-label), Type (into the
/// page's focused element) and Watch (state changes as counts and fixed words).
///
/// L2: the log gets hosts, counts and fixed words only. Labels, selectors, typed text and file contents never.
/// `-callsSpikeAutoDump YES` presses Dump once, 5 s after the first page load, and `-callsSpikeAutoWatch YES` turns
/// Watch on at the first page load (both for checks without touching the page). `-callsSpikeCommandDir` runs
/// command files (`CallsSpikeCommandRunner`) with the async `perform…` functions below.
final class CallsSpikePlaceTools: NSObject, WKScriptMessageHandler {
    private weak var webView: WKWebView?
    /// Dump, Click and Type run in their own content world, out of the page's sight; Watch needs the page world.
    private let world = WKContentWorld.world(name: "MMTVLCallsSpike")
    private let dumpDirectory: URL?
    var openURL: ((URL) -> Void)?
    /// The address field's load: false when the allow-list refuses the URL.
    var loadURL: ((URL) -> Bool)?
    private var pageLoads = 0
    private var runner: CallsSpikeCommandRunner?

    private let status = NSTextField(labelWithString: "")
    private let dumpCount = NSTextField(labelWithString: "No dump yet")
    private let clickMode = NSPopUpButton()
    private let clickField = NSTextField()
    private let clickMethod = NSPopUpButton()
    private let typeField = NSTextField()
    private let typeMethod = NSPopUpButton()
    private let watch = NSButton(checkboxWithTitle: "Watch", target: nil, action: nil)

    private var dumpNumber = 0
    /// Watch's last line per target ("main", "frame meet"): only changes are logged.
    private var lastWatchLines: [String: String] = [:]

    /// Frames that said hello since the last top-level commit (`frameHello`): the main frame, and https
    /// meet.google.com subframes, newest last, at most 10. A WKFrameInfo is the handle for running a script there.
    private var mainFrameInfo: WKFrameInfo?
    private var meetFrames: [WKFrameInfo] = []
    private var ignoredHellos = 0
    private var autoDumpPending = UserDefaults.standard.bool(forKey: "callsSpikeAutoDump")
    private var autoWatchDone = false

    private static let clickModes = ["index", "css", "label"]
    private static let clickMethods = ["events", "click", "native"]

    /// The listener's name in the listen spike ("meet", "chat"); nil in the place spike. Tags the log lines.
    let viewName: String?
    /// Listen spike: "rule" (step 2's capture rule) or "deny" (every request refused), switched by the runner's
    /// `capture` step. The place spike ignores it.
    var captureMode = "rule" {
        didSet { CallsSpike.logger.notice("Spike: capture mode\(self.viewTag, privacy: .public) \(self.captureMode, privacy: .public)") }
    }
    private var viewTag: String { viewName.map { " [\($0)]" } ?? "" }

    /// `viewName`, `makesRunner` false and `watchFromStart` true for the listen spike's listeners.
    init(webView: WKWebView, viewName: String? = nil, makesRunner: Bool = true, watchFromStart: Bool = false) {
        self.webView = webView
        self.viewName = viewName
        dumpDirectory = Self.dumpDirectory()
        super.init()
        if watchFromStart { watch.state = .on }
        let controller = webView.configuration.userContentController
        controller.add(self, contentWorld: .page, name: CallsSpikePlaceScripts.watchHandlerName)
        controller.addUserScript(WKUserScript(source: CallsSpikePlaceScripts.frameHello, injectionTime: .atDocumentStart,
                                              forMainFrameOnly: false, in: world))
        controller.add(self, contentWorld: world, name: CallsSpikePlaceScripts.frameHelloHandlerName)
        controller.add(self, contentWorld: .page, name: CallsSpikePlaceScripts.notifyHandlerName)
        if makesRunner {
            runner = CallsSpikeCommandRunner.makeIfAsked(views: ["main": self], defaultView: "main") { [weak self] text in
                self?.show(text)
            }
        }
    }

    /// Whether the spike window shows (the command runner waits for it).
    var isShowing: Bool { webView?.window?.isVisible == true }
    /// Whether a page has finished loading at least once (the command runner waits for it).
    var hasLoadedPage: Bool { pageLoads > 0 }

    /// `-callsSpikeDumpDir`: an absolute path to an existing folder, else nil (Dump then refuses).
    private static func dumpDirectory() -> URL? {
        guard let path = UserDefaults.standard.string(forKey: "callsSpikeDumpDir"), path.hasPrefix("/") else { return nil }
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue else {
            CallsSpike.logger.notice("Spike: -callsSpikeDumpDir isn't an existing folder; Dump is off")
            return nil
        }
        return URL(filePath: path, directoryHint: .isDirectory)
    }

    // MARK: - Rows

    func makeRows() -> [NSView] {
        func button(_ title: String, _ action: Selector) -> NSButton {
            let button = NSButton(title: title, target: self, action: action)
            button.bezelStyle = .rounded
            return button
        }
        func label(_ text: String) -> NSTextField { NSTextField(labelWithString: text) }
        func popUp(_ popUp: NSPopUpButton, _ titles: [String]) {
            popUp.removeAllItems()
            popUp.addItems(withTitles: titles)
        }
        popUp(clickMode, ["Index", "CSS selector", "Exact aria-label"])
        popUp(clickMethod, ["Events", "Events + .click()", "Native mouse"])
        popUp(typeMethod, ["Script", "Native keys"])
        clickField.placeholderString = "index from the last dump, a selector or a label (never logged)"
        clickField.target = self
        clickField.action = #selector(clickNow)
        typeField.placeholderString = "text for the page's focused field (never logged)"
        typeField.target = self
        typeField.action = #selector(typeNow)
        watch.target = self
        watch.action = #selector(watchChanged)
        status.lineBreakMode = .byTruncatingTail
        status.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        status.setContentHuggingPriority(.defaultLow, for: .horizontal)
        clickField.widthAnchor.constraint(greaterThanOrEqualToConstant: 240).isActive = true
        clickField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        typeField.widthAnchor.constraint(greaterThanOrEqualToConstant: 200).isActive = true
        typeField.setContentHuggingPriority(.defaultLow - 1, for: .horizontal)
        if dumpDirectory == nil { show("Dump is off: start with -callsSpikeDumpDir <absolute folder>") }

        let shortcuts = row([
            button("Meet Calling", #selector(openMeetCalling)),
            button("Chat", #selector(openChat)),
            button("Gmail Chat", #selector(openGmailChat)),
            button("Dump Controls", #selector(dumpNow)),
            dumpCount,
            watch,
            status,
        ])
        let actions = row([
            label("Click"), clickMode, clickField, clickMethod, button("Click", #selector(clickNow)),
            label("Type"), typeField, typeMethod, button("Type", #selector(typeNow)),
        ])
        return [shortcuts, actions]
    }

    private func row(_ views: [NSView]) -> NSStackView {
        let row = NSStackView(views: views)
        row.orientation = .horizontal
        row.spacing = 8
        row.edgeInsets = NSEdgeInsets(top: 0, left: 8, bottom: 8, right: 8)
        return row
    }

    func show(_ text: String) { status.stringValue = text }

    // MARK: - Shortcuts

    @objc private func openMeetCalling() { openURL?(CallsSpikePlaceScripts.meetCallingURL) }
    @objc private func openChat() { openURL?(CallsSpikePlaceScripts.chatURL) }
    @objc private func openGmailChat() { openURL?(CallsSpikePlaceScripts.gmailChatURL) }

    // MARK: - Page loads

    /// From the navigation delegate's didFinish: Notification facts (words), Watch again, the auto dump.
    func pageLoaded() {
        pageLoads += 1
        guard let webView else { return }
        let host = LogURL.host(webView.url)
        webView.callAsyncJavaScript(CallsSpikePlaceScripts.notificationFacts, arguments: [:], in: nil,
                                    in: .page) { result in
            MainActor.assumeIsolated {
                guard case .success(let value) = result, let facts = value as? [String: Any] else {
                    CallsSpike.logger.notice("Spike: Notification\(self.viewTag, privacy: .public) on \(host, privacy: .public): script failed")
                    return
                }
                let type = CallsSpikePlaceScripts.word(facts["t"], from: ["function", "object", "undefined"])
                let permission = CallsSpikePlaceScripts.word(facts["p"], from: ["default", "granted", "denied", "none"])
                let worker = (facts["sw"] as? NSNumber)?.boolValue == true ? "yes" : "no"
                CallsSpike.logger.notice("Spike: Notification\(self.viewTag, privacy: .public) on \(host, privacy: .public): typeof \(type, privacy: .public), permission \(permission, privacy: .public), serviceWorker \(worker, privacy: .public)")
            }
        }
        if UserDefaults.standard.bool(forKey: "callsSpikeAutoWatch"), !autoWatchDone {
            autoWatchDone = true
            watch.state = .on
        }
        if watch.state == .on { installWatch() }
        if autoDumpPending {
            autoDumpPending = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
                CallsSpike.logger.notice("Spike: auto dump (-callsSpikeAutoDump)")
                self?.dumpNow()
            }
        }
    }

    // MARK: - Frames

    /// A subframe whose own security origin is https meet.google.com and whose request URL is https
    /// meet.google.com too. Judged from WebKit's WKFrameInfo only, never from anything the page says. The request URL
    /// is required: Meet's pages hold hidden about:blank helper frames that inherit Meet's origin (seen 2026-11-29 on
    /// the Meet calling page: one, no hooks), and they must not become "the Meet frame".
    static func isMeetSubframe(_ frame: WKFrameInfo) -> Bool {
        guard !frame.isMainFrame else { return false }
        let origin = frame.securityOrigin
        guard origin.protocol.lowercased() == "https", origin.host.lowercased() == "meet.google.com",
              let url = frame.request.url, let host = url.host() else { return false }
        return url.scheme?.lowercased() == "https" && host.lowercased() == "meet.google.com"
    }

    /// From the navigation delegate's didCommit (main frame): the old document's frames are gone.
    func topLevelCommitted() {
        mainFrameInfo = nil
        meetFrames.removeAll()
        ignoredHellos = 0
    }

    enum FrameTarget {
        case top
        case frame(WKFrameInfo)
        case noFrame
        case bad
    }

    /// A step's `frame` (absent, or "meet") and optional `frameIndex` (0 = the oldest known meet frame; default the
    /// newest).
    func frameTarget(_ name: Any?, index: Any?) -> FrameTarget {
        guard let name else { return .top }
        guard (name as? String) == "meet" else { return .bad }
        guard !meetFrames.isEmpty else { return .noFrame }
        guard let index = (index as? NSNumber)?.intValue else { return .frame(meetFrames[meetFrames.count - 1]) }
        return meetFrames.indices.contains(index) ? .frame(meetFrames[index]) : .noFrame
    }

    private func frameHello(_ frame: WKFrameInfo) {
        if frame.isMainFrame {
            mainFrameInfo = frame
            return
        }
        guard Self.isMeetSubframe(frame) else {
            ignoredHellos += 1
            return
        }
        meetFrames.append(frame)
        if meetFrames.count > 10 { meetFrames.removeFirst(meetFrames.count - 10) }
        CallsSpike.logger.notice("Spike: frame hello\(self.viewTag, privacy: .public): meet.google.com subframe (\(self.meetFrames.count) known)")
        if watch.state == .on {
            // After the frame's document has some content.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                guard let self, self.watch.state == .on, self.meetFrames.contains(where: { $0 === frame }) else { return }
                self.installWatch(in: frame)
            }
        }
    }

    /// The `frames` step: the frames known here, and the top document's iframes (hosts and sizes only).
    func performFrames() async -> [String: Any] {
        var known: [[String: Any]] = [[
            "host": LogURL.host(webView?.url), "main": true, "handle": mainFrameInfo != nil,
        ]]
        for (index, frame) in meetFrames.enumerated() {
            known.append(["host": frame.securityOrigin.host, "main": false, "handle": true, "frameIndex": index])
        }
        var answer: [String: Any] = ["outcome": "ok", "known": known, "ignoredHellos": ignoredHellos]
        let result = await runJS(CallsSpikePlaceScripts.iframes, world: world)
        if case .success(let value) = result, let list = value as? [[String: Any]] {
            let sanitized = list.map { item -> [String: Any] in
                var entry: [String: Any] = [:]
                entry["host"] = String((item["host"] as? String ?? "none").prefix(255))
                for key in ["w", "h", "inFrame"] { entry[key] = CallsSpikePlaceScripts.count(item, key) }
                for key in ["visible", "sameOrigin", "allowCamera", "allowMicrophone"] {
                    entry[key] = (item[key] as? NSNumber)?.boolValue == true
                }
                return entry
            }
            answer["visibleIframes"] = sanitized.filter { $0["visible"] as? Bool == true }
            answer["hiddenIframes"] = sanitized.count - (answer["visibleIframes"] as? [Any])!.count
        } else {
            answer["iframes"] = "script failed"
        }
        return answer
    }

    // MARK: - Running scripts

    private struct JSAnswer: @unchecked Sendable { let result: Result<Any, Error> }

    /// `callAsyncJavaScript` in the spike's own web view, awaited: the main frame, or a known frame.
    private func runJS(_ source: String, arguments: [String: Any] = [:], world: WKContentWorld,
                       frame: WKFrameInfo? = nil) async -> Result<Any, Error> {
        guard let webView else { return .failure(CocoaError(.featureUnsupported)) }
        let answer = await withCheckedContinuation { (continuation: CheckedContinuation<JSAnswer, Never>) in
            webView.callAsyncJavaScript(source, arguments: arguments, in: frame, in: world) { result in
                continuation.resume(returning: JSAnswer(result: result))
            }
        }
        return answer.result
    }

    private static func errorCode(_ error: Error) -> String {
        let nsError = error as NSError
        return "\(nsError.domain) \(nsError.code)"
    }

    /// A failed script: `noFrame` (and the frame forgotten) when WebKit says the frame is gone, else `failed`.
    private func failure(_ error: Error, frame: WKFrameInfo?) -> [String: Any] {
        if let frame, (error as? WKError)?.code == .javaScriptInvalidFrameTarget {
            meetFrames.removeAll { $0 === frame }
            return ["outcome": "noFrame"]
        }
        return ["outcome": "failed", "error": Self.errorCode(error)]
    }

    private static func frameWord(_ frame: WKFrameInfo?) -> String { frame == nil ? "main" : "meet" }

    // MARK: - Dump Controls

    @objc private func dumpNow() {
        Task { [weak self] in
            guard let self else { return }
            let answer = await self.performDump()
            if let file = answer["file"] as? String {
                self.dumpCount.stringValue = "Dump \(answer["dump"] as? Int ?? 0): \(answer["controls"] as? Int ?? 0) controls"
                self.show(file)
            } else {
                self.show("Dump: \(answer["outcome"] as? String ?? "failed")")
            }
        }
    }

    /// Writes a dump file and logs counts and the host. Answers `outcome` (ok | refused | failed) and, when written,
    /// `dump`, `controls` and `file` (the file name).
    func performDump(frame: WKFrameInfo? = nil) async -> [String: Any] {
        let log = CallsSpike.logger
        guard let dumpDirectory else {
            log.notice("Spike: dump refused (no -callsSpikeDumpDir)")
            return ["outcome": "refused"]
        }
        dumpNumber += 1
        let number = dumpNumber
        let host = frame.map { $0.securityOrigin.host } ?? LogURL.host(webView?.url)
        let frameWord = Self.frameWord(frame)
        show("Dumping…")
        let result = await runJS(CallsSpikePlaceScripts.dump, world: world, frame: frame)
        guard case .success(let value) = result, let answer = value as? [String: Any],
              let controls = answer["controls"] as? [Any] else {
            if case .failure(let error) = result {
                log.notice("Spike: dump \(number) failed (\(Self.errorCode(error), privacy: .public))")
                return failure(error, frame: frame)
            } else {
                log.notice("Spike: dump \(number) failed (no answer)")
            }
            return ["outcome": "failed"]
        }
        let stamp = Date()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let file = dumpDirectory.appending(path: "controls-\(formatter.string(from: stamp))-\(number).json")
        let frames = CallsSpikePlaceScripts.count(answer, "frames")
        let crossOrigin = CallsSpikePlaceScripts.count(answer, "crossOrigin")
        let truncated = (answer["truncated"] as? NSNumber)?.boolValue == true
        let document: [String: Any] = [
            "dump": number,
            "time": ISO8601DateFormatter().string(from: stamp),
            "host": host,
            "frame": frameWord,
            "frames": frames,
            "crossOriginFramesSkipped": crossOrigin,
            "truncated": truncated,
            "viewport": answer["viewport"] ?? NSNull(),
            "controls": controls,
        ]
        guard JSONSerialization.isValidJSONObject(document),
              let data = try? JSONSerialization.data(withJSONObject: document, options: [.prettyPrinted, .sortedKeys]),
              FileManager.default.createFile(atPath: file.path(percentEncoded: false), contents: data,
                                             attributes: [.posixPermissions: 0o600]) else {
            log.notice("Spike: dump \(number): \(controls.count) controls, host \(host, privacy: .public); writing the file failed")
            return ["outcome": "failed", "dump": number, "controls": controls.count]
        }
        log.notice("Spike: dump \(number): \(controls.count) controls, host \(host, privacy: .public), frame \(frameWord, privacy: .public) (\(frames) frames, \(crossOrigin) cross-origin skipped\(truncated ? ", truncated" : "", privacy: .public), \(data.count) bytes)")
        let visible = controls.filter { (($0 as? [String: Any])?["visible"] as? Bool) == true }.count
        return ["outcome": "ok", "dump": number, "controls": controls.count, "visibleControls": visible,
                "file": file.lastPathComponent]
    }

    // MARK: - Click

    @objc private func clickNow() {
        let value = clickField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else {
            show("Click: type an index, a selector or a label first")
            return
        }
        let mode = Self.clickModes[max(0, min(clickMode.indexOfSelectedItem, Self.clickModes.count - 1))]
        let method = Self.clickMethods[max(0, min(clickMethod.indexOfSelectedItem, Self.clickMethods.count - 1))]
        Task { [weak self] in
            guard let self else { return }
            let answer = await self.performClick(by: mode, value: value, method: method, nth: 0, anyVisibility: false)
            let outcome = answer["outcome"] as? String ?? "failed"
            let hit = answer["hit"] as? String ?? "n/a"
            CallsSpike.logger.notice("Spike: click → \(outcome, privacy: .public) (by \(mode, privacy: .public), \(method, privacy: .public), \(hit, privacy: .public))")
            self.show("Click: \(outcome) (\(method), \(hit))")
        }
    }

    /// `by`: index | css | label | labelPrefix; `method`: events | click | native | find. Answers `outcome`
    /// (ok | notFound | badSelector | failed), `matches` and `hit` (hit | covered | n/a). Doesn't log.
    func performClick(by mode: String, value: String, method: String, nth: Int, anyVisibility: Bool,
                      frame: WKFrameInfo? = nil) async -> [String: Any] {
        let arguments: [String: Any] = ["mode": mode, "value": value, "method": method, "nth": nth,
                                        "anyVisibility": anyVisibility]
        let result = await runJS(CallsSpikePlaceScripts.click, arguments: arguments, world: world, frame: frame)
        guard case .success(let value) = result, let answer = value as? [String: Any] else {
            if case .failure(let error) = result { return failure(error, frame: frame) }
            return ["outcome": "failed"]
        }
        let outcome = CallsSpikePlaceScripts.word(answer["result"], from: ["ok", "notFound", "badSelector"])
        let hit = CallsSpikePlaceScripts.word(answer["hit"], from: ["hit", "covered"], other: "n/a")
        if outcome == "ok", method == "native",
           var x = (answer["x"] as? NSNumber)?.doubleValue, var y = (answer["y"] as? NSNumber)?.doubleValue {
            if frame != nil {
                // The frame's coordinates are its own; add the one visible meet.google.com iframe's place.
                let offset = await runJS(CallsSpikePlaceScripts.meetFrameOffset, world: world)
                guard case .success(let value) = offset, let place = value as? [String: Any],
                      CallsSpikePlaceScripts.count(place, "count") == 1,
                      let dx = (place["x"] as? NSNumber)?.doubleValue, let dy = (place["y"] as? NSNumber)?.doubleValue
                else { return ["outcome": "failed", "reason": "no single visible meet iframe for a native click"] }
                x += dx
                y += dy
            }
            // After scrollIntoView, give the UI process a moment before hit-testing real events.
            try? await Task.sleep(for: .milliseconds(150))
            nativeClick(x: x, y: y)
        }
        return ["outcome": outcome, "matches": CallsSpikePlaceScripts.count(answer, "matches"), "hit": hit]
    }

    /// Real mouse events (trusted in the page) at a point in the web view's top viewport, in CSS px.
    private func nativeClick(x: Double, y: Double) {
        guard let webView, let window = webView.window else { return }
        let scale = webView.pageZoom * webView.magnification
        let local = NSPoint(x: x * scale, y: webView.isFlipped ? y * scale : webView.bounds.height - y * scale)
        let point = webView.convert(local, to: nil)
        let time = ProcessInfo.processInfo.systemUptime
        for type in [NSEvent.EventType.mouseMoved, .leftMouseDown, .leftMouseUp] {
            guard let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: time,
                                                 windowNumber: window.windowNumber, context: nil, eventNumber: 0,
                                                 clickCount: type == .mouseMoved ? 0 : 1,
                                                 pressure: type == .leftMouseDown ? 1 : 0) else { continue }
            window.sendEvent(event)
        }
    }

    // MARK: - Type and keys

    @objc private func typeNow() {
        let text = typeField.stringValue
        guard !text.isEmpty else {
            show("Type: nothing to type")
            return
        }
        let method = typeMethod.indexOfSelectedItem == 1 ? "native" : "script"
        Task { [weak self] in
            guard let self else { return }
            let answer = await self.performType(text, method: method)
            let outcome = answer["outcome"] as? String ?? "failed"
            let kind = answer["kind"] as? String ?? "none"
            CallsSpike.logger.notice("Spike: type → \(outcome, privacy: .public) (\(method, privacy: .public), \(kind, privacy: .public))")
            self.show("Type: \(outcome) (\(method), \(kind))")
        }
    }

    /// `method`: script (value setter or insertText) | native (real key events). Answers `outcome` (ok | noFocus |
    /// notEditable | failed) and `kind` (input | editable | keys | none). Doesn't log.
    /// Native keys go to whatever WebKit has focused, in any frame; `frame` is then ignored.
    func performType(_ text: String, method: String, frame: WKFrameInfo? = nil) async -> [String: Any] {
        if method == "native" {
            guard let webView, webView.window != nil else { return ["outcome": "failed", "kind": "keys"] }
            nativeKeys(text, into: webView)
            return ["outcome": "ok", "kind": "keys", "characters": text.count]
        }
        let result = await runJS(CallsSpikePlaceScripts.typeText, arguments: ["text": text], world: world, frame: frame)
        guard case .success(let value) = result, let answer = value as? [String: Any] else {
            if case .failure(let error) = result { return failure(error, frame: frame) }
            return ["outcome": "failed", "kind": "none"]
        }
        return [
            "outcome": CallsSpikePlaceScripts.word(answer["result"], from: ["ok", "noFocus", "notEditable", "failed"]),
            "kind": CallsSpikePlaceScripts.word(answer["kind"], from: ["input", "editable", "none"]),
        ]
    }

    /// Key down and up per character, sent to the web view as real key events (trusted; the page's focused
    /// element keeps its focus when the web view becomes first responder again). Key code 0: the text comes from
    /// the characters.
    private func nativeKeys(_ text: String, into webView: WKWebView) {
        for character in text where !character.isNewline {
            let string = String(character)
            sendKey(characters: string, keyCode: 0, modifiers: [], to: webView)
        }
    }

    private func sendKey(characters: String, keyCode: UInt16, modifiers: NSEvent.ModifierFlags, to webView: WKWebView) {
        guard let window = webView.window else { return }
        if window.firstResponder !== webView { window.makeFirstResponder(webView) }
        let time = ProcessInfo.processInfo.systemUptime
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            guard let event = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: modifiers, timestamp: time,
                                               windowNumber: window.windowNumber, context: nil,
                                               characters: characters, charactersIgnoringModifiers: characters,
                                               isARepeat: false, keyCode: keyCode) else { continue }
            window.sendEvent(event)
        }
    }

    /// The keys a command file may press: (JS key and code, JS keyCode, macOS key code, characters, flags).
    static let keys: [String: (jsKeyCode: Int, macKeyCode: UInt16, characters: String, modifiers: NSEvent.ModifierFlags)] = [
        "Enter": (13, 36, "\r", []),
        "Escape": (27, 53, "\u{1b}", []),
        "Tab": (9, 48, "\t", []),
        "ArrowDown": (40, 125, String(Character(UnicodeScalar(UInt16(NSDownArrowFunctionKey))!)), [.numericPad, .function]),
        "ArrowUp": (38, 126, String(Character(UnicodeScalar(UInt16(NSUpArrowFunctionKey))!)), [.numericPad, .function]),
    ]

    /// `key`: one of `keys`; `method`: script | native. Answers `outcome` (ok | badStep | failed) and, for
    /// script, `target` (focused | body). Doesn't log.
    func performKey(_ key: String, method: String, frame: WKFrameInfo? = nil) async -> [String: Any] {
        guard let spec = Self.keys[key] else { return ["outcome": "badStep"] }
        if method == "native" {
            guard let webView, webView.window != nil else { return ["outcome": "failed"] }
            sendKey(characters: spec.characters, keyCode: spec.macKeyCode, modifiers: spec.modifiers, to: webView)
            return ["outcome": "ok", "keyCode": Int(spec.macKeyCode)]
        }
        let result = await runJS(CallsSpikePlaceScripts.key,
                                 arguments: ["key": key, "code": key, "keyCode": spec.jsKeyCode], world: world, frame: frame)
        guard case .success(let value) = result, let answer = value as? [String: Any] else {
            if case .failure(let error) = result { return failure(error, frame: frame) }
            return ["outcome": "failed"]
        }
        return ["outcome": "ok", "target": CallsSpikePlaceScripts.word(answer["target"], from: ["focused", "body"])]
    }

    // MARK: - State, eval and load (command files)

    private var lastStateHref: [String: String] = [:]

    /// Watch's facts now (counts and fixed words), the path's length, the query's parameter names, and whether the
    /// href changed since the last `state` (the href itself is kept in memory only).
    func performState(frame: WKFrameInfo? = nil) async -> [String: Any] {
        let result = await runJS(CallsSpikePlaceScripts.state,
                                 arguments: ["prefixes": CallsSpikePlaceScripts.labelPrefixes], world: .page, frame: frame)
        guard case .success(let value) = result, let answer = value as? [String: Any],
              let facts = CallsSpikePlaceScripts.watchFacts(answer["facts"]) else {
            if case .failure(let error) = result { return failure(error, frame: frame) }
            return ["outcome": "failed"]
        }
        let key = Self.frameWord(frame)
        let href = answer["href"] as? String
        let changed = lastStateHref[key].map { $0 != href } ?? true
        lastStateHref[key] = href
        let params = (answer["params"] as? [Any] ?? []).compactMap { $0 as? String }.map { String($0.prefix(100)) }
        return [
            "outcome": "ok", "state": facts, "pathLength": CallsSpikePlaceScripts.count(answer, "pathLength"),
            "paramNames": params, "hrefChanged": changed, "frame": key,
            "host": frame.map { $0.securityOrigin.host } ?? LogURL.host(webView?.url),
        ]
    }

    /// The orchestrator's script, in the page world of the main frame. Its JSON value goes to the result file only,
    /// cut to 20 000 characters.
    func performEval(_ source: String, frame: WKFrameInfo? = nil) async -> [String: Any] {
        let result = await runJS(source, world: .page, frame: frame)
        switch result {
        case .failure(let error):
            if frame != nil, (error as? WKError)?.code == .javaScriptInvalidFrameTarget { return failure(error, frame: frame) }
            let nsError = error as NSError
            let message = nsError.userInfo["WKJavaScriptExceptionMessage"] as? String ?? nsError.localizedDescription
            return ["outcome": "failed", "error": Self.errorCode(error), "message": String(message.prefix(2000))]
        case .success(let value):
            let limit = 20_000
            guard JSONSerialization.isValidJSONObject([value]),
                  let data = try? JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed, .sortedKeys])
            else {
                // Not JSON (a Date, say): its description instead.
                return ["outcome": "ok", "valueText": String(String(describing: value).prefix(limit))]
            }
            let text = String(decoding: data, as: UTF8.self)
            if text.count > limit {
                return ["outcome": "ok", "truncated": true, "valueJSON": String(text.prefix(limit))]
            }
            return ["outcome": "ok", "value": value]
        }
    }

    /// Opens a URL through the same allow-list as the address field and waits for the next page load.
    func performLoad(_ url: URL, timeout: Duration) async -> [String: Any] {
        let before = pageLoads
        guard loadURL?(url) == true else { return ["outcome": "refused"] }
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        while pageLoads == before {
            if clock.now >= deadline { return ["outcome": "timeout"] }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return ["outcome": "ok", "host": LogURL.host(webView?.url)]
    }

    // MARK: - Watch

    @objc private func watchChanged() {
        lastWatchLines.removeAll()
        if watch.state == .on {
            installWatch()
        } else {
            webView?.callAsyncJavaScript(CallsSpikePlaceScripts.watchStop, arguments: [:], in: nil, in: .page)
            for frame in meetFrames {
                webView?.callAsyncJavaScript(CallsSpikePlaceScripts.watchStop, arguments: [:], in: frame, in: .page)
            }
            CallsSpike.logger.notice("Spike: watch off\(self.viewTag, privacy: .public)")
        }
    }

    /// The main frame and every known meet.google.com frame.
    private func installWatch() {
        lastWatchLines.removeAll()
        installWatch(in: nil)
        for frame in meetFrames { installWatch(in: frame) }
    }

    private func installWatch(in frame: WKFrameInfo?) {
        guard let webView else { return }
        let host = frame.map { $0.securityOrigin.host } ?? LogURL.host(webView.url)
        let tag = frame == nil ? "main" : "frame meet"
        let viewTag = self.viewTag
        lastWatchLines[tag] = nil
        webView.callAsyncJavaScript(CallsSpikePlaceScripts.watchInstall,
                                    arguments: ["prefixes": CallsSpikePlaceScripts.labelPrefixes],
                                    in: frame, in: .page) { result in
            MainActor.assumeIsolated {
                if case .success = result {
                    CallsSpike.logger.notice("Spike: watch on\(viewTag, privacy: .public), host \(host, privacy: .public) (\(tag, privacy: .public))")
                } else {
                    CallsSpike.logger.notice("Spike: watch failed to start\(viewTag, privacy: .public) on \(host, privacy: .public) (\(tag, privacy: .public))")
                }
            }
        }
    }

    /// Two handlers. Frame hellos come only from the spike's content world, and only the WKFrameInfo is used.
    /// Watch's messages come from the page world, which any page script can post to, so only counts and the
    /// constants are read (`watchLine`), and only from the main frame or a meet.google.com subframe.
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == CallsSpikePlaceScripts.frameHelloHandlerName {
            frameHello(message.frameInfo)
            return
        }
        let frame = message.frameInfo
        let tag: String
        if frame.isMainFrame {
            tag = "main"
        } else if Self.isMeetSubframe(frame) {
            tag = "frame meet"
        } else {
            return
        }
        if message.name == CallsSpikePlaceScripts.notifyHandlerName {
            notificationUsed(message.body, frameTag: tag)
            return
        }
        guard message.name == CallsSpikePlaceScripts.watchHandlerName, watch.state == .on else { return }
        guard let line = CallsSpikePlaceScripts.watchLine(message.body), line != lastWatchLines[tag] else { return }
        lastWatchLines[tag] = line
        if tag == "main" {
            CallsSpike.logger.notice("Spike watch\(self.viewTag, privacy: .public) (\(LogURL.host(self.webView?.url), privacy: .public)): \(line, privacy: .public)")
        } else {
            CallsSpike.logger.notice("Spike watch\(self.viewTag, privacy: .public) (\(frame.securityOrigin.host, privacy: .public), frame meet): \(line, privacy: .public)")
        }
    }

    /// The Notification wrapper's messages (page world, so any page script could post): a kind from a fixed list,
    /// two lengths and two booleans; nothing else is read.
    private func notificationUsed(_ body: Any, frameTag: String) {
        guard let use = body as? [String: Any] else { return }
        let kind = CallsSpikePlaceScripts.word(use["kind"], from: ["constructed", "requestPermission", "showNotification"])
        let where_ = frameTag == "main" ? "" : ", frame meet"
        if kind == "requestPermission" {
            CallsSpike.logger.notice("Spike: notification\(self.viewTag, privacy: .public): requestPermission\(where_, privacy: .public)")
            return
        }
        func yes(_ key: String) -> String { (use[key] as? NSNumber)?.boolValue == true ? "yes" : "no" }
        let title = CallsSpikePlaceScripts.count(use, "title")
        let bodyLength = CallsSpikePlaceScripts.count(use, "body")
        CallsSpike.logger.notice("Spike: notification\(self.viewTag, privacy: .public): \(kind, privacy: .public), title \(title) chars, body \(bodyLength) chars, tag \(yes("tag"), privacy: .public), requireInteraction \(yes("requireInteraction"), privacy: .public)\(where_, privacy: .public)")
    }

    // MARK: - Heartbeat (listen)

    /// One heartbeat line: the real visibility and focus (the content world, past `alwaysVisible`), the page
    /// timer's drift and ticks since the last heartbeat, open peer connections (main frame and meet frames), and
    /// the web content process's pid and physical footprint.
    func heartbeat() async {
        let page = await runJS(CallsSpikePlaceScripts.heartbeatRead, world: .page)
        let real = await runJS(CallsSpikePlaceScripts.realVisibility, world: world)
        var connections = 0
        var timers = "unknown"
        if case .success(let value) = page, let hb = value as? [String: Any] {
            connections = CallsSpikePlaceScripts.count(hb, "pcs")
            if (hb["hooked"] as? NSNumber)?.boolValue == true {
                let ticks = CallsSpikePlaceScripts.count(hb, "ticks")
                let drift = max((hb["maxDrift"] as? NSNumber)?.intValue ?? 0,
                                ((hb["sinceLast"] as? NSNumber)?.intValue ?? 0) - 1000, 0)
                timers = "\(drift < 1000 && ticks > 0 ? "ok" : "throttled") (drift \(drift) ms, \(ticks) ticks)"
            }
        }
        for frame in meetFrames {
            if case .success(let value) = await runJS(CallsSpikePlaceScripts.peerConnectionCount, world: .page, frame: frame) {
                connections += min(max((value as? NSNumber)?.intValue ?? 0, 0), 999)
            }
        }
        var visibility = "unknown", focus = "unknown"
        if case .success(let value) = real, let facts = value as? [String: Any] {
            visibility = CallsSpikePlaceScripts.word(facts["v"], from: ["visible", "hidden", "prerender"])
            focus = (facts["f"] as? NSNumber)?.boolValue == true ? "yes" : "no"
        }
        let process = webView.map(CallsSpikeProcess.describe) ?? "no web view"
        CallsSpike.logger.notice("Spike: heartbeat\(self.viewTag, privacy: .public): page \(visibility, privacy: .public), focus \(focus, privacy: .public), timers \(timers, privacy: .public), connections \(connections), \(process, privacy: .public)")
    }
}
#endif
