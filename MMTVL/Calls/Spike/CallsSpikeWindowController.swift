#if DEBUG
import AppKit
import AVFoundation
import WebKit

/// M16 step 1 spike (throwaway, Debug only): a normal titled window with one WKWebView on its own data store, a
/// Safari user agent, a main-frame allow-list of Google hosts, and capture granted only to meet.google.com. A row of
/// controls: Back, Reload, Google Account, Meet, an address field, Paste Link, Report and Auto (a report every 10 s).
/// Step 2's `place` spike adds two rows from `CallsSpikePlaceTools` and a document-start capture-track hook.
final class CallsSpikeWindowController: NSWindowController {
    private let spikeName: String
    private let startURL: URL
    private let webView: WKWebView
    private let addressField = NSTextField()
    private let autoReport = NSButton(checkboxWithTitle: "Auto 10 s", target: nil, action: nil)
    private let delegate = CallsSpikeWebDelegate()
    private var autoTimer: Timer?
    private var reportNumber = 0
    private var placeTools: CallsSpikePlaceTools?

    /// Capture requests so far (host, type, granted): Report sums them up.
    fileprivate var captureRequests: [(host: String, type: String, granted: Bool)] = []

    init(spikeName: String, startURL: URL) {
        self.spikeName = spikeName
        self.startURL = startURL

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = WKWebsiteDataStore(forIdentifier: CallsSpikeConfig.dataStoreID)
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.preferences.isElementFullscreenEnabled = true
        if !UserDefaults.standard.bool(forKey: "callsSpikeNoRTCStats") {
            if spikeName == "place" {
                // Every frame, but inert outside the main frame and https meet.google.com frames (Chat's call).
                for hook in [CallsSpikeConfig.peerConnectionHook, CallsSpikePlaceScripts.captureHook] {
                    configuration.userContentController.addUserScript(WKUserScript(
                        source: CallsSpikePlaceScripts.allFrames(hook), injectionTime: .atDocumentStart,
                        forMainFrameOnly: false))
                }
            } else {
                configuration.userContentController.addUserScript(WKUserScript(
                    source: CallsSpikeConfig.peerConnectionHook, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            }
        }
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.customUserAgent = CallsSpikeConfig.userAgent
        webView.isInspectable = true
        webView.allowsBackForwardNavigationGestures = true
        self.webView = webView
        placeTools = spikeName == "place" ? CallsSpikePlaceTools(webView: webView) : nil

        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 860),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.title = "MMTVL Calls Spike (\(spikeName))"
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 800, height: 500)
        super.init(window: window)

        delegate.controller = self
        placeTools?.openURL = { [weak self] url in self?.load(url) }
        placeTools?.loadURL = { [weak self] url in self?.load(url) ?? false }
        webView.navigationDelegate = delegate
        webView.uiDelegate = delegate
        window.contentView = makeContent()
        window.center()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func showAndLoad() {
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate()
        CallsSpike.logger.notice("Spike: window open, own data store, user agent \(CallsSpikeConfig.userAgent, privacy: .public)")
        logTCC(when: "at start")
        load(startURL)
    }

    // MARK: - Layout

    private func makeContent() -> NSView {
        func button(_ title: String, _ action: Selector) -> NSButton {
            let button = NSButton(title: title, target: self, action: action)
            button.bezelStyle = .rounded
            return button
        }
        addressField.placeholderString = "accounts.google.com, meet.google.com or a Meet link (never logged)"
        addressField.target = self
        addressField.action = #selector(addressEntered)
        addressField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        autoReport.target = self
        autoReport.action = #selector(autoReportChanged)

        let bar = NSStackView(views: [
            button("Back", #selector(goBack)),
            button("Reload", #selector(reload)),
            button("Google Account", #selector(openAccounts)),
            button("Meet", #selector(openMeet)),
            addressField,
            button("Paste Link", #selector(pasteLink)),
            button("Report", #selector(reportNow)),
            autoReport,
        ])
        bar.orientation = .horizontal
        bar.spacing = 8
        bar.edgeInsets = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)

        let rows = NSStackView(views: [bar] + (placeTools?.makeRows() ?? []))
        rows.orientation = .vertical
        rows.alignment = .leading
        rows.spacing = 0
        for row in rows.arrangedSubviews {
            row.widthAnchor.constraint(equalTo: rows.widthAnchor).isActive = true
        }

        let content = NSView()
        for view in [rows, webView] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            rows.topAnchor.constraint(equalTo: content.topAnchor),
            rows.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            rows.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            webView.topAnchor.constraint(equalTo: rows.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: content.bottomAnchor),
        ])
        return content
    }

    // MARK: - Actions

    @objc private func goBack() { webView.goBack() }
    @objc private func reload() { webView.reload() }
    @objc private func openAccounts() { load(CallsSpikeConfig.accountsURL) }
    @objc private func openMeet() { load(CallsSpikeConfig.meetStartURL) }

    @objc private func addressEntered() {
        openTyped(addressField.stringValue)
    }

    @objc private func pasteLink() {
        guard let text = NSPasteboard.general.string(forType: .string) else {
            CallsSpike.logger.notice("Spike: Paste Link: the clipboard has no text")
            return
        }
        openTyped(text)
    }

    @objc private func reportNow() { report() }

    @objc private func autoReportChanged() {
        autoTimer?.invalidate()
        autoTimer = nil
        if autoReport.state == .on {
            autoTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.report() }
            }
        }
        CallsSpike.logger.notice("Spike: auto report \(self.autoReport.state == .on ? "on" : "off", privacy: .public)")
    }

    /// The address field and Paste Link. Only the host is logged, and only when it's refused.
    private func openTyped(_ text: String) {
        guard let url = CallsSpikeConfig.url(fromTyped: text) else {
            CallsSpike.logger.notice("Spike: that isn't an https address; not opened")
            return
        }
        load(url)
    }

    @discardableResult
    private func load(_ url: URL) -> Bool {
        guard CallsSpikeConfig.allowsMainFrame(url) else {
            CallsSpike.logger.notice("Spike: refused to open \(LogURL.host(url), privacy: .public) (not on the allow-list)")
            return false
        }
        webView.load(URLRequest(url: url))
        return true
    }

    fileprivate func pageLoaded() {
        pageChanged()
        placeTools?.pageLoaded()
    }

    /// Place spike: also grant capture to Chat's embedded meet.google.com frame (`grantsEmbeddedMeetCapture`).
    fileprivate var allowsEmbeddedMeet: Bool { spikeName == "place" }

    fileprivate func topLevelCommitted() {
        pageChanged()
        placeTools?.topLevelCommitted()
    }

    fileprivate func pageChanged() {
        // The field shows the page's address on screen; it is never logged.
        if window?.firstResponder !== addressField.currentEditor() {
            addressField.stringValue = webView.url?.absoluteString ?? ""
        }
    }

    // MARK: - Report (the plan's "Record" line; hosts, counts, sizes and states only, L2)

    private func report() {
        reportNumber += 1
        let number = reportNumber
        let host = LogURL.host(webView.url)
        let log = CallsSpike.logger
        let granted = captureRequests.filter(\.granted).count
        let last = captureRequests.last.map { "\($0.type) from \($0.host) \($0.granted ? "granted" : "denied")" } ?? "none"
        log.notice("Report \(number): page \(host, privacy: .public); capture requests \(self.captureRequests.count) (granted \(granted), denied \(self.captureRequests.count - granted)); last \(last, privacy: .public)")
        logTCC(when: "report \(number)")
        webView.callAsyncJavaScript(CallsSpikeConfig.reportScript, arguments: [:], in: nil, in: .page) { result in
            MainActor.assumeIsolated {
                switch result {
                case .success(let value):
                    Self.logPageFacts(value, number: number)
                case .failure(let error):
                    let nsError = error as NSError
                    log.notice("Report \(number): page script failed (\(nsError.domain, privacy: .public) \(nsError.code))")
                }
            }
        }
    }

    private func logTCC(when: String) {
        func name(_ status: AVAuthorizationStatus) -> String {
            switch status {
            case .notDetermined: "not asked"
            case .restricted: "restricted"
            case .denied: "denied"
            case .authorized: "allowed"
            @unknown default: "unknown"
            }
        }
        let camera = name(AVCaptureDevice.authorizationStatus(for: .video))
        let mic = name(AVCaptureDevice.authorizationStatus(for: .audio))
        CallsSpike.logger.notice("Spike TCC \(when, privacy: .public): camera \(camera, privacy: .public), microphone \(mic, privacy: .public)")
    }

    /// Reads only numbers and booleans out of the script's answer; nothing the page wrote is logged as text.
    private static func logPageFacts(_ value: Any?, number: Int) {
        let log = CallsSpike.logger
        guard let object = value as? [String: Any] else {
            log.notice("Report \(number): no page facts")
            return
        }
        func int(_ dict: [String: Any], _ key: String) -> Int { (dict[key] as? NSNumber)?.intValue ?? 0 }
        func bool(_ dict: [String: Any], _ key: String) -> Bool { (dict[key] as? NSNumber)?.boolValue ?? false }

        let videos = object["videos"] as? [[String: Any]] ?? []
        let playing = videos.filter { bool($0, "playing") }.count
        let devices = object["devices"] as? [String: Any]
        let deviceText = devices.map { "cameras \(int($0, "cameras")), mics \(int($0, "mics")), outputs \(int($0, "outputs"))" }
            ?? "devices unknown"
        log.notice("Report \(number): \(videos.count) video elements (\(playing) playing), \(int(object, "audios")) audio elements, \(deviceText, privacy: .public), \(int(object, "pcs")) peer connections (hook \(bool(object, "hooked") ? "on" : "off", privacy: .public)), page \(bool(object, "visible") ? "visible" : "hidden", privacy: .public)")
        for (index, video) in videos.enumerated() {
            log.notice("Report \(number) video \(index): \(int(video, "w")) × \(int(video, "h")) shown \(int(video, "cw")) × \(int(video, "ch")), \(bool(video, "playing") ? "playing" : "not playing", privacy: .public), \(bool(video, "muted") ? "muted" : "unmuted", privacy: .public), stream \(bool(video, "stream") ? "yes" : "no", privacy: .public), tracks audio \(int(video, "audioTracks")) video \(int(video, "videoTracks")) live \(int(video, "liveTracks"))")
        }
        for (index, sender) in (object["senders"] as? [[String: Any]] ?? []).enumerated() {
            let kind = (sender["kind"] as? String) == "audio" ? "audio" : "video"
            let echo = switch int(sender, "echo") { case 1: "on"; case 0: "off"; default: "n/a" }
            log.notice("Report \(number) sending \(index): \(kind, privacy: .public) \(bool(sender, "enabled") ? "enabled" : "disabled", privacy: .public) \(bool(sender, "live") ? "live" : "ended", privacy: .public), capture \(int(sender, "w")) × \(int(sender, "h")) at \(int(sender, "fps")) fps, echo cancellation \(echo, privacy: .public)")
        }
        for (index, stat) in (object["rtc"] as? [[String: Any]] ?? []).enumerated() {
            let direction = (stat["dir"] as? String) == "in" ? "received" : "sent"
            log.notice("Report \(number) RTP video \(index): \(direction, privacy: .public) \(int(stat, "w")) × \(int(stat, "h")) at \(int(stat, "fps")) fps")
        }
    }
}

/// Navigation, popups and capture for the spike's web view. Logs hosts only.
private final class CallsSpikeWebDelegate: NSObject, WKNavigationDelegate, WKUIDelegate {
    weak var controller: CallsSpikeWindowController?

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard navigationAction.targetFrame?.isMainFrame ?? true else { return .allow }
        guard let url = navigationAction.request.url else { return .cancel }
        if CallsSpikeConfig.allowsMainFrame(url) { return .allow }
        CallsSpike.logger.notice("Spike: refused a page on \(LogURL.host(url), privacy: .public) (scheme \(url.scheme ?? "none", privacy: .public))")
        return .cancel
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        CallsSpike.logger.notice("Spike: page loaded on \(LogURL.host(webView.url), privacy: .public)")
        controller?.pageLoaded()
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        controller?.topLevelCommitted()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        logFailure(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        logFailure(error)
    }

    private func logFailure(_ error: Error) {
        let error = error as NSError
        // A refused navigation ends as WebKit's "frame load interrupted" (102); it's logged where it was refused.
        CallsSpike.logger.notice("Spike: load failed (\(error.domain, privacy: .public) \(error.code))")
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        CallsSpike.logger.notice("Spike: web content process ended (a call would drop); not reloading")
    }

    /// Popups: an allow-listed page opens in this same view; anything else (about:blank included) is refused.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        let url = navigationAction.request.url
        if let url, url.absoluteString != "about:blank", CallsSpikeConfig.allowsMainFrame(url) {
            CallsSpike.logger.notice("Spike: popup → \(LogURL.host(url), privacy: .public) (loaded in place)")
            webView.load(URLRequest(url: url))
        } else {
            let what = url?.absoluteString == "about:blank" ? "about:blank" : LogURL.host(url)
            CallsSpike.logger.notice("Spike: popup → \(what, privacy: .public) (refused)")
        }
        return nil
    }

    /// L4: granted to an https main-frame meet.google.com origin; in the place spike also to Chat's embedded
    /// meet.google.com frame (`CallsSpikeConfig.grantsEmbeddedMeetCapture`, or its weaker fallback when WebKit gives
    /// the frame no origin host); everything else is denied. Logs hosts only.
    func webView(_ webView: WKWebView, decideMediaCapturePermissionsFor origin: WKSecurityOrigin,
                 initiatedBy frame: WKFrameInfo, type: WKMediaCaptureType) async -> WKPermissionDecision {
        let frameOrigin = frame.securityOrigin
        var grant = CallsSpikeConfig.grantsCapture(scheme: origin.protocol, host: origin.host,
                                                   isMainFrame: frame.isMainFrame)
        var rule = grant ? "main-frame Meet" : "none"
        if !grant, controller?.allowsEmbeddedMeet == true {
            if !frameOrigin.host.isEmpty {
                grant = CallsSpikeConfig.grantsEmbeddedMeetCapture(
                    isMainFrame: frame.isMainFrame, topURL: webView.url, frameScheme: frameOrigin.protocol,
                    frameHost: frameOrigin.host, frameRequestURL: frame.request.url)
                if grant { rule = "embedded Meet" }
            } else {
                grant = CallsSpikeConfig.grantsEmbeddedMeetCaptureFallback(
                    isMainFrame: frame.isMainFrame, topURL: webView.url, originScheme: origin.protocol,
                    originHost: origin.host)
                if grant { rule = "embedded Meet FALLBACK (frame has no origin host)" }
            }
        }
        let host = origin.host.isEmpty ? "no host" : origin.host
        let frameHost = frameOrigin.host.isEmpty ? "no host" : frameOrigin.host
        let requestHost = LogURL.host(frame.request.url)
        let kind = CallsSpikeConfig.name(of: type)
        controller?.captureRequests.append((host: host, type: kind, granted: grant))
        CallsSpike.logger.notice("Spike: capture request for \(kind, privacy: .public): origin \(host, privacy: .public) (\(origin.protocol, privacy: .public)), frame origin \(frameHost, privacy: .public) (\(frameOrigin.protocol, privacy: .public)), frame request \(requestHost, privacy: .public), \(frame.isMainFrame ? "main frame" : "subframe", privacy: .public), top \(LogURL.host(webView.url), privacy: .public) → \(grant ? "granted" : "denied", privacy: .public) (rule \(rule, privacy: .public))")
        return grant ? .grant : .deny
    }
}
#endif
