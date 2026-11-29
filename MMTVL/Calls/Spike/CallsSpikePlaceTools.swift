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
    private var lastWatchLine: String?
    private var autoDumpPending = UserDefaults.standard.bool(forKey: "callsSpikeAutoDump")
    private var autoWatchDone = false

    private static let clickModes = ["index", "css", "label"]
    private static let clickMethods = ["events", "click", "native"]

    init(webView: WKWebView) {
        self.webView = webView
        dumpDirectory = Self.dumpDirectory()
        super.init()
        webView.configuration.userContentController.add(self, contentWorld: .page,
                                                        name: CallsSpikePlaceScripts.watchHandlerName)
        runner = CallsSpikeCommandRunner.makeIfAsked(tools: self)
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
                    CallsSpike.logger.notice("Spike: Notification on \(host, privacy: .public): script failed")
                    return
                }
                let type = CallsSpikePlaceScripts.word(facts["t"], from: ["function", "object", "undefined"])
                let permission = CallsSpikePlaceScripts.word(facts["p"], from: ["default", "granted", "denied", "none"])
                let worker = (facts["sw"] as? NSNumber)?.boolValue == true ? "yes" : "no"
                CallsSpike.logger.notice("Spike: Notification on \(host, privacy: .public): typeof \(type, privacy: .public), permission \(permission, privacy: .public), serviceWorker \(worker, privacy: .public)")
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

    // MARK: - Running scripts

    private struct JSAnswer: @unchecked Sendable { let result: Result<Any, Error> }

    /// `callAsyncJavaScript` in the main frame of the spike's own web view, awaited.
    private func runJS(_ source: String, arguments: [String: Any] = [:], world: WKContentWorld) async -> Result<Any, Error> {
        guard let webView else { return .failure(CocoaError(.featureUnsupported)) }
        let answer = await withCheckedContinuation { (continuation: CheckedContinuation<JSAnswer, Never>) in
            webView.callAsyncJavaScript(source, arguments: arguments, in: nil, in: world) { result in
                continuation.resume(returning: JSAnswer(result: result))
            }
        }
        return answer.result
    }

    private static func errorCode(_ error: Error) -> String {
        let nsError = error as NSError
        return "\(nsError.domain) \(nsError.code)"
    }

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
    func performDump() async -> [String: Any] {
        let log = CallsSpike.logger
        guard let dumpDirectory else {
            log.notice("Spike: dump refused (no -callsSpikeDumpDir)")
            return ["outcome": "refused"]
        }
        dumpNumber += 1
        let number = dumpNumber
        let host = LogURL.host(webView?.url)
        show("Dumping…")
        let result = await runJS(CallsSpikePlaceScripts.dump, world: world)
        guard case .success(let value) = result, let answer = value as? [String: Any],
              let controls = answer["controls"] as? [Any] else {
            if case .failure(let error) = result {
                log.notice("Spike: dump \(number) failed (\(Self.errorCode(error), privacy: .public))")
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
        log.notice("Spike: dump \(number): \(controls.count) controls, host \(host, privacy: .public) (\(frames) frames, \(crossOrigin) cross-origin skipped\(truncated ? ", truncated" : "", privacy: .public), \(data.count) bytes)")
        return ["outcome": "ok", "dump": number, "controls": controls.count, "file": file.lastPathComponent]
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
    func performClick(by mode: String, value: String, method: String, nth: Int, anyVisibility: Bool) async -> [String: Any] {
        let arguments: [String: Any] = ["mode": mode, "value": value, "method": method, "nth": nth,
                                        "anyVisibility": anyVisibility]
        let result = await runJS(CallsSpikePlaceScripts.click, arguments: arguments, world: world)
        guard case .success(let value) = result, let answer = value as? [String: Any] else {
            if case .failure(let error) = result { return ["outcome": "failed", "error": Self.errorCode(error)] }
            return ["outcome": "failed"]
        }
        let outcome = CallsSpikePlaceScripts.word(answer["result"], from: ["ok", "notFound", "badSelector"])
        let hit = CallsSpikePlaceScripts.word(answer["hit"], from: ["hit", "covered"], other: "n/a")
        if outcome == "ok", method == "native",
           let x = (answer["x"] as? NSNumber)?.doubleValue, let y = (answer["y"] as? NSNumber)?.doubleValue {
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
    func performType(_ text: String, method: String) async -> [String: Any] {
        if method == "native" {
            guard let webView, webView.window != nil else { return ["outcome": "failed", "kind": "keys"] }
            nativeKeys(text, into: webView)
            return ["outcome": "ok", "kind": "keys", "characters": text.count]
        }
        let result = await runJS(CallsSpikePlaceScripts.typeText, arguments: ["text": text], world: world)
        guard case .success(let value) = result, let answer = value as? [String: Any] else {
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
    func performKey(_ key: String, method: String) async -> [String: Any] {
        guard let spec = Self.keys[key] else { return ["outcome": "badStep"] }
        if method == "native" {
            guard let webView, webView.window != nil else { return ["outcome": "failed"] }
            sendKey(characters: spec.characters, keyCode: spec.macKeyCode, modifiers: spec.modifiers, to: webView)
            return ["outcome": "ok", "keyCode": Int(spec.macKeyCode)]
        }
        let result = await runJS(CallsSpikePlaceScripts.key,
                                 arguments: ["key": key, "code": key, "keyCode": spec.jsKeyCode], world: world)
        guard case .success(let value) = result, let answer = value as? [String: Any] else { return ["outcome": "failed"] }
        return ["outcome": "ok", "target": CallsSpikePlaceScripts.word(answer["target"], from: ["focused", "body"])]
    }

    // MARK: - State, eval and load (command files)

    private var lastStateHref: String?

    /// Watch's facts now (counts and fixed words), the path's length, the query's parameter names, and whether the
    /// href changed since the last `state` (the href itself is kept in memory only).
    func performState() async -> [String: Any] {
        let result = await runJS(CallsSpikePlaceScripts.state,
                                 arguments: ["prefixes": CallsSpikePlaceScripts.labelPrefixes], world: .page)
        guard case .success(let value) = result, let answer = value as? [String: Any],
              let facts = CallsSpikePlaceScripts.watchFacts(answer["facts"]) else {
            if case .failure(let error) = result { return ["outcome": "failed", "error": Self.errorCode(error)] }
            return ["outcome": "failed"]
        }
        let href = answer["href"] as? String
        let changed = lastStateHref.map { $0 != href } ?? true
        lastStateHref = href
        let params = (answer["params"] as? [Any] ?? []).compactMap { $0 as? String }.map { String($0.prefix(100)) }
        return [
            "outcome": "ok", "state": facts, "pathLength": CallsSpikePlaceScripts.count(answer, "pathLength"),
            "paramNames": params, "hrefChanged": changed, "host": LogURL.host(webView?.url),
        ]
    }

    /// The orchestrator's script, in the page world of the main frame. Its JSON value goes to the result file only,
    /// cut to 20 000 characters.
    func performEval(_ source: String) async -> [String: Any] {
        let result = await runJS(source, world: .page)
        switch result {
        case .failure(let error):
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
        lastWatchLine = nil
        if watch.state == .on {
            installWatch()
        } else {
            webView?.callAsyncJavaScript(CallsSpikePlaceScripts.watchStop, arguments: [:], in: nil, in: .page)
            CallsSpike.logger.notice("Spike: watch off")
        }
    }

    private func installWatch() {
        guard let webView else { return }
        let host = LogURL.host(webView.url)
        lastWatchLine = nil
        webView.callAsyncJavaScript(CallsSpikePlaceScripts.watchInstall,
                                    arguments: ["prefixes": CallsSpikePlaceScripts.labelPrefixes],
                                    in: nil, in: .page) { result in
            MainActor.assumeIsolated {
                if case .success = result {
                    CallsSpike.logger.notice("Spike: watch on, host \(host, privacy: .public)")
                } else {
                    CallsSpike.logger.notice("Spike: watch failed to start on \(host, privacy: .public)")
                }
            }
        }
    }

    /// Watch's messages. Any page script can post here, so only counts and the constants are read (`watchLine`).
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == CallsSpikePlaceScripts.watchHandlerName, watch.state == .on,
              message.frameInfo.isMainFrame,
              let line = CallsSpikePlaceScripts.watchLine(message.body), line != lastWatchLine else { return }
        lastWatchLine = line
        CallsSpike.logger.notice("Spike watch (\(LogURL.host(self.webView?.url), privacy: .public)): \(line, privacy: .public)")
    }
}
#endif
