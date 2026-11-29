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
/// Watch on at the first page load (both for checks without touching the page).
final class CallsSpikePlaceTools: NSObject, WKScriptMessageHandler {
    private weak var webView: WKWebView?
    /// Dump, Click and Type run in their own content world, out of the page's sight; Watch needs the page world.
    private let world = WKContentWorld.world(name: "MMTVLCallsSpike")
    private let dumpDirectory: URL?
    var openURL: ((URL) -> Void)?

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
    private static let typeMethods = ["script", "keys"]

    init(webView: WKWebView) {
        self.webView = webView
        dumpDirectory = Self.dumpDirectory()
        super.init()
        webView.configuration.userContentController.add(self, contentWorld: .page,
                                                        name: CallsSpikePlaceScripts.watchHandlerName)
    }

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

    private func show(_ text: String) { status.stringValue = text }

    // MARK: - Shortcuts

    @objc private func openMeetCalling() { openURL?(CallsSpikePlaceScripts.meetCallingURL) }
    @objc private func openChat() { openURL?(CallsSpikePlaceScripts.chatURL) }
    @objc private func openGmailChat() { openURL?(CallsSpikePlaceScripts.gmailChatURL) }

    // MARK: - Page loads

    /// From the navigation delegate's didFinish: Notification facts (words), Watch again, the auto dump.
    func pageLoaded() {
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

    // MARK: - Dump Controls

    @objc private func dumpNow() {
        guard let dumpDirectory else {
            show("Dump refused: start MMTVL with -callsSpikeDumpDir <absolute folder>")
            CallsSpike.logger.notice("Spike: dump refused (no -callsSpikeDumpDir)")
            return
        }
        guard let webView else { return }
        dumpNumber += 1
        let number = dumpNumber
        let host = LogURL.host(webView.url)
        show("Dumping…")
        webView.callAsyncJavaScript(CallsSpikePlaceScripts.dump, arguments: [:], in: nil, in: world) { [weak self] result in
            MainActor.assumeIsolated {
                self?.finishDump(result, number: number, host: host, folder: dumpDirectory)
            }
        }
    }

    private func finishDump(_ result: Result<Any, Error>, number: Int, host: String, folder: URL) {
        let log = CallsSpike.logger
        guard case .success(let value) = result, let answer = value as? [String: Any],
              let controls = answer["controls"] as? [Any] else {
            if case .failure(let error) = result {
                let nsError = error as NSError
                log.notice("Spike: dump \(number) failed (\(nsError.domain, privacy: .public) \(nsError.code))")
            } else {
                log.notice("Spike: dump \(number) failed (no answer)")
            }
            show("Dump \(number) failed")
            return
        }
        let stamp = Date()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let file = folder.appending(path: "controls-\(formatter.string(from: stamp))-\(number).json")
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
            show("Dump \(number): writing the file failed")
            return
        }
        log.notice("Spike: dump \(number): \(controls.count) controls, host \(host, privacy: .public) (\(frames) frames, \(crossOrigin) cross-origin skipped\(truncated ? ", truncated" : "", privacy: .public), \(data.count) bytes)")
        dumpCount.stringValue = "Dump \(number): \(controls.count) controls"
        show(file.lastPathComponent)
    }

    // MARK: - Click

    @objc private func clickNow() {
        guard let webView else { return }
        let value = clickField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else {
            show("Click: type an index, a selector or a label first")
            return
        }
        let mode = Self.clickModes[max(0, min(clickMode.indexOfSelectedItem, Self.clickModes.count - 1))]
        let method = Self.clickMethods[max(0, min(clickMethod.indexOfSelectedItem, Self.clickMethods.count - 1))]
        let arguments: [String: Any] = ["mode": mode, "value": value, "method": method]
        webView.callAsyncJavaScript(CallsSpikePlaceScripts.click, arguments: arguments, in: nil, in: world) { [weak self] result in
            MainActor.assumeIsolated { self?.finishClick(result, mode: mode, method: method) }
        }
    }

    private func finishClick(_ result: Result<Any, Error>, mode: String, method: String) {
        let log = CallsSpike.logger
        guard case .success(let value) = result, let answer = value as? [String: Any] else {
            log.notice("Spike: click → script failed (by \(mode, privacy: .public), \(method, privacy: .public))")
            show("Click: script failed")
            return
        }
        let outcome = CallsSpikePlaceScripts.word(answer["result"], from: ["ok", "notFound", "badSelector"])
        let hit = CallsSpikePlaceScripts.word(answer["hit"], from: ["hit", "covered"], other: "n/a")
        if outcome == "ok", method == "native",
           let x = (answer["x"] as? NSNumber)?.doubleValue, let y = (answer["y"] as? NSNumber)?.doubleValue {
            // After scrollIntoView, give the UI process a moment before hit-testing real events.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in self?.nativeClick(x: x, y: y) }
        }
        log.notice("Spike: click → \(outcome, privacy: .public) (by \(mode, privacy: .public), \(method, privacy: .public), \(hit, privacy: .public))")
        show("Click: \(outcome) (\(method), \(hit))")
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

    // MARK: - Type

    @objc private func typeNow() {
        guard let webView else { return }
        let text = typeField.stringValue
        guard !text.isEmpty else {
            show("Type: nothing to type")
            return
        }
        if typeMethod.indexOfSelectedItem == 1 {
            nativeKeys(text, into: webView)
            CallsSpike.logger.notice("Spike: type → sent (native keys, \(text.count) characters)")
            show("Type: sent \(text.count) native keys")
            return
        }
        webView.callAsyncJavaScript(CallsSpikePlaceScripts.typeText, arguments: ["text": text], in: nil, in: world) { [weak self] result in
            MainActor.assumeIsolated {
                guard case .success(let value) = result, let answer = value as? [String: Any] else {
                    CallsSpike.logger.notice("Spike: type → script failed")
                    self?.show("Type: script failed")
                    return
                }
                let outcome = CallsSpikePlaceScripts.word(answer["result"], from: ["ok", "noFocus", "notEditable", "failed"])
                let kind = CallsSpikePlaceScripts.word(answer["kind"], from: ["input", "editable", "none"])
                CallsSpike.logger.notice("Spike: type → \(outcome, privacy: .public) (script, \(kind, privacy: .public))")
                self?.show("Type: \(outcome) (\(kind))")
            }
        }
    }

    /// Key down and up per character, sent to the web view as real key events (trusted; the page's focused
    /// element keeps its focus when the web view becomes first responder again).
    private func nativeKeys(_ text: String, into webView: WKWebView) {
        guard let window = webView.window else { return }
        window.makeFirstResponder(webView)
        let time = ProcessInfo.processInfo.systemUptime
        for character in text where !character.isNewline {
            let string = String(character)
            for type in [NSEvent.EventType.keyDown, .keyUp] {
                guard let event = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: [], timestamp: time,
                                                   windowNumber: window.windowNumber, context: nil,
                                                   characters: string, charactersIgnoringModifiers: string,
                                                   isARepeat: false, keyCode: 0) else { continue }
                window.sendEvent(event)
            }
        }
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
