#if DEBUG
import AppKit
import WebKit

/// M16 step 3 spike (throwaway, Debug only; deleted in step 7): `-callsSpike listen`, incoming Google calls (U4, L6).
/// Two listener web views on the spike's data store and user agent: "meet" on Meet's calling page and "chat" on
/// Chat. They stay in the window's view hierarchy the whole time, placed by `-callsSpikeListenPlacement`
/// (offscreen, the default | tiny | hiddenBehind | visible) and the toolbar's Placement menu. Each has the place
/// spike's tools (frame registry, hooks in the main frame and meet.google.com frames, Watch from the start, tagged
/// with its name), a Notification wrapper (`-callsSpikeNotification passthrough|granted|denied`), an optional
/// always-visible override (`-callsSpikeAlwaysVisible YES`) and a heartbeat every 5 minutes
/// (`-callsSpikeHeartbeatSeconds N`, at least 10, shortens it for checks). One command runner serves both
/// (`"view": "meet" | "chat"`, default meet). `-callsSpikeListenOnly meet|chat` loads just one.
///
/// L2: hosts, counts, sizes, states and fixed words only. L4: every capture request is logged with its decision;
/// for now the place rule still grants (main-frame Meet, embedded Meet under chat/mail), so answering can be tested.
final class CallsSpikeListenWindowController: NSWindowController {
    enum Placement: String, CaseIterable {
        case offscreen, tiny, hiddenBehind, visible

        var title: String {
            switch self {
            case .offscreen: "Offscreen"
            case .tiny: "Tiny (1 × 1)"
            case .hiddenBehind: "Hidden behind a cover"
            case .visible: "Visible"
            }
        }
    }

    private struct Listener {
        let name: String
        let startURL: URL
        let webView: WKWebView
        let tools: CallsSpikePlaceTools
        let delegate: CallsSpikeListenDelegate
    }

    private var listeners: [Listener] = []
    private let area = ListenArea()
    private let placementMenu = NSPopUpButton()
    private let showMenu = NSPopUpButton()
    private let status = NSTextField(labelWithString: "")
    private var runner: CallsSpikeCommandRunner?
    private var heartbeatTimer: Timer?
    private var observers: [NSObjectProtocol] = []

    init() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 860),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.title = "MMTVL Calls Spike (listen)"
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 800, height: 500)
        super.init(window: window)

        let defaults = UserDefaults.standard
        let only = defaults.string(forKey: "callsSpikeListenOnly")
        let mode = defaults.string(forKey: "callsSpikeNotification") ?? "passthrough"
        let notificationMode = CallsSpikePlaceScripts.notificationModes.contains(mode) ? mode : "passthrough"
        let alwaysVisible = defaults.bool(forKey: "callsSpikeAlwaysVisible")
        let autoplay = defaults.bool(forKey: "callsSpikeAutoplay")
        let captureMode = defaults.string(forKey: "callsSpikeCaptureMode") == "deny" ? "deny" : "rule"
        let store = WKWebsiteDataStore(forIdentifier: CallsSpikeConfig.dataStoreID)

        for (name, url) in [("meet", CallsSpikePlaceScripts.listenMeetURL), ("chat", CallsSpikePlaceScripts.listenChatURL)]
        where only == nil || only == name {
            let webView = Self.makeWebView(store: store, notificationMode: notificationMode, alwaysVisible: alwaysVisible,
                                           autoplay: autoplay)
            let tools = CallsSpikePlaceTools(webView: webView, viewName: name, makesRunner: false, watchFromStart: true)
            tools.captureMode = captureMode
            let delegate = CallsSpikeListenDelegate(name: name, tools: tools)
            webView.navigationDelegate = delegate
            webView.uiDelegate = delegate
            tools.loadURL = { [weak webView] url in
                guard let webView, CallsSpikeConfig.allowsMainFrame(url) else {
                    CallsSpike.logger.notice("Spike: refused to open [\(name, privacy: .public)] \(LogURL.host(url), privacy: .public) (not on the allow-list)")
                    return false
                }
                webView.load(URLRequest(url: url))
                return true
            }
            listeners.append(Listener(name: name, startURL: url, webView: webView, tools: tools, delegate: delegate))
        }

        let placement = Placement(rawValue: defaults.string(forKey: "callsSpikeListenPlacement") ?? "") ?? .offscreen
        area.webViews = listeners.map(\.webView)
        area.placement = placement
        window.contentView = makeContent(placement: placement)
        window.center()

        let views = Dictionary(uniqueKeysWithValues: listeners.map { ($0.name, $0.tools) })
        let defaultView = listeners.first(where: { $0.name == "meet" })?.name ?? listeners.first?.name ?? "meet"
        runner = CallsSpikeCommandRunner.makeIfAsked(views: views, defaultView: defaultView) { [weak self] text in
            self?.status.stringValue = text
        }
        runner?.allowsCaptureMode = true
        runner?.show = { [weak self] view in self?.show(view) ?? false }
        CallsSpike.logger.notice("Spike: listen: \(self.listeners.count) listeners (\(self.listeners.map(\.name).joined(separator: ", "), privacy: .public)), placement \(placement.rawValue, privacy: .public), notifications \(notificationMode, privacy: .public), always visible \(alwaysVisible ? "on" : "off", privacy: .public), autoplay \(autoplay ? "allowed" : "needs user action", privacy: .public), capture mode \(captureMode, privacy: .public)")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private static func makeWebView(store: WKWebsiteDataStore, notificationMode: String, alwaysVisible: Bool,
                                    autoplay: Bool) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = store
        // `-callsSpikeAutoplay YES`: media may play without a user gesture (a ringtone); else WebKit's default.
        if autoplay { configuration.mediaTypesRequiringUserActionForPlayback = [] }
        configuration.preferences.isElementFullscreenEnabled = true
        let content = configuration.userContentController
        func add(_ source: String, allFrames: Bool) {
            content.addUserScript(WKUserScript(
                source: allFrames ? CallsSpikePlaceScripts.allFrames(source) : source,
                injectionTime: .atDocumentStart, forMainFrameOnly: !allFrames))
        }
        if !UserDefaults.standard.bool(forKey: "callsSpikeNoRTCStats") {
            add(CallsSpikeConfig.peerConnectionHook, allFrames: true)
            add(CallsSpikePlaceScripts.captureHook, allFrames: true)
        }
        add(CallsSpikePlaceScripts.ringHook(mode: notificationMode), allFrames: true)
        add(CallsSpikePlaceScripts.heartbeatTimer, allFrames: false)
        if alwaysVisible { add(CallsSpikePlaceScripts.alwaysVisible, allFrames: true) }
        let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 1280, height: 800), configuration: configuration)
        webView.customUserAgent = CallsSpikeConfig.userAgent
        webView.isInspectable = true
        return webView
    }

    private func makeContent(placement: Placement) -> NSView {
        placementMenu.addItems(withTitles: Placement.allCases.map(\.title))
        placementMenu.selectItem(at: Placement.allCases.firstIndex(of: placement) ?? 0)
        placementMenu.target = self
        placementMenu.action = #selector(placementChanged)
        showMenu.addItems(withTitles: ["Show: none"] + listeners.map { "Show: \($0.name)" })
        showMenu.target = self
        showMenu.action = #selector(showChanged)
        var items: [NSView] = [NSTextField(labelWithString: "Placement"), placementMenu, showMenu]
        for (index, listener) in listeners.enumerated() {
            let button = NSButton(title: "Reload \(listener.name.capitalized)", target: self, action: #selector(reloadListener(_:)))
            button.bezelStyle = .rounded
            button.tag = index
            items.append(button)
        }
        status.lineBreakMode = .byTruncatingTail
        status.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        items.append(status)
        let bar = NSStackView(views: items)
        bar.orientation = .horizontal
        bar.spacing = 8
        bar.edgeInsets = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)

        let content = NSView()
        for view in [bar, area] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: content.topAnchor),
            bar.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            area.topAnchor.constraint(equalTo: bar.bottomAnchor),
            area.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            area.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            area.bottomAnchor.constraint(equalTo: content.bottomAnchor),
        ])
        return content
    }

    func showAndLoad() {
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate()
        observeSystem()
        for listener in listeners {
            listener.webView.load(URLRequest(url: listener.startURL))
        }
        let configured = UserDefaults.standard.integer(forKey: "callsSpikeHeartbeatSeconds")
        let interval = configured > 0 ? TimeInterval(max(configured, 10)) : 300
        heartbeatTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.heartbeat() }
        }
        CallsSpike.logger.notice("Spike: listen window open; heartbeat every \(Int(interval)) s")
    }

    private func heartbeat() {
        for listener in listeners {
            Task { await listener.tools.heartbeat() }
        }
    }

    @objc private func placementChanged() {
        let index = max(0, min(placementMenu.indexOfSelectedItem, Placement.allCases.count - 1))
        let placement = Placement.allCases[index]
        area.placement = placement
        CallsSpike.logger.notice("Spike: listen placement \(placement.rawValue, privacy: .public)")
    }

    @objc private func showChanged() {
        let index = showMenu.indexOfSelectedItem
        _ = show(index <= 0 ? "none" : listeners[index - 1].name)
    }

    /// Brings one listener into the window at full size over everything ("none": back to the placement).
    func show(_ view: String) -> Bool {
        let index = listeners.firstIndex { $0.name == view }
        guard view == "none" || index != nil else { return false }
        area.shownIndex = index
        showMenu.selectItem(at: index.map { $0 + 1 } ?? 0)
        CallsSpike.logger.notice("Spike: listen show \(view == "none" ? "none" : view, privacy: .public)")
        return true
    }

    @objc private func reloadListener(_ sender: NSButton) {
        guard listeners.indices.contains(sender.tag) else { return }
        let listener = listeners[sender.tag]
        CallsSpike.logger.notice("Spike: reload [\(listener.name, privacy: .public)] by hand")
        if listener.webView.url == nil {
            listener.webView.load(URLRequest(url: listener.startURL))
        } else {
            listener.webView.reload()
        }
    }

    /// Display sleep and wake, system sleep and wake, MMTVL active and inactive: fixed words.
    private func observeSystem() {
        let workspace = NSWorkspace.shared.notificationCenter
        let events: [(NotificationCenter, Notification.Name, String)] = [
            (workspace, NSWorkspace.screensDidSleepNotification, "displays asleep"),
            (workspace, NSWorkspace.screensDidWakeNotification, "displays awake"),
            (workspace, NSWorkspace.willSleepNotification, "system going to sleep"),
            (workspace, NSWorkspace.didWakeNotification, "system awake"),
            (NotificationCenter.default, NSApplication.didBecomeActiveNotification, "app active"),
            (NotificationCenter.default, NSApplication.didResignActiveNotification, "app inactive"),
        ]
        for (center, name, words) in events {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { _ in
                CallsSpike.logger.notice("Spike system: \(words, privacy: .public)")
            })
        }
    }
}

/// Lays the listeners out by placement, always inside the window's view hierarchy (L6).
private final class ListenArea: NSView {
    var webViews: [NSView] = [] {
        didSet {
            for view in oldValue { view.removeFromSuperview() }
            for view in webViews { addSubview(view, positioned: .below, relativeTo: cover) }
            needsLayout = true
        }
    }

    var placement: CallsSpikeListenWindowController.Placement = .offscreen {
        didSet {
            cover.isHidden = placement != .hiddenBehind
            info.stringValue = "\(webViews.count) listener(s), placement: \(placement.title)"
            needsLayout = true
        }
    }

    /// The listener shown at full size over everything (the Show menu, the runner's `show`), else nil.
    var shownIndex: Int? {
        didSet {
            if let shownIndex, webViews.indices.contains(shownIndex) {
                addSubview(webViews[shownIndex], positioned: .above, relativeTo: cover)
            } else if let oldValue, webViews.indices.contains(oldValue) {
                addSubview(webViews[oldValue], positioned: .below, relativeTo: cover)
            }
            needsLayout = true
        }
    }

    /// An opaque view over the listeners for `hiddenBehind`.
    private let cover = NSView()
    private let info = NSTextField(labelWithString: "")

    override init(frame: NSRect) {
        super.init(frame: frame)
        clipsToBounds = true
        addSubview(info)
        cover.wantsLayer = true
        cover.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        cover.isHidden = true
        addSubview(cover)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isFlipped: Bool { true }

    override func layout() {
        super.layout()
        info.sizeToFit()
        info.frame.origin = NSPoint(x: 12, y: 12)
        cover.frame = bounds
        let size = bounds.size
        for (index, view) in webViews.enumerated() {
            if index == shownIndex {
                view.frame = bounds
                continue
            }
            switch placement {
            case .offscreen:
                // Full size, left of the window's content: in the hierarchy, outside the window's bounds.
                view.frame = NSRect(x: -CGFloat(index + 1) * (size.width + 100), y: 0, width: size.width, height: size.height)
            case .tiny:
                view.frame = NSRect(x: CGFloat(index), y: 0, width: 1, height: 1)
            case .hiddenBehind:
                view.frame = bounds
            case .visible:
                let width = size.width / CGFloat(max(webViews.count, 1))
                view.frame = NSRect(x: width * CGFloat(index), y: 0, width: width, height: size.height)
            }
        }
    }
}

/// One listener's navigation, popups, process and capture. Logs hosts and fixed words, tagged with the name.
final class CallsSpikeListenDelegate: NSObject, WKNavigationDelegate, WKUIDelegate {
    private let name: String
    private weak var tools: CallsSpikePlaceTools?
    private var tag: String { " [\(name)]" }

    init(name: String, tools: CallsSpikePlaceTools) {
        self.name = name
        self.tools = tools
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard navigationAction.targetFrame?.isMainFrame ?? true else { return .allow }
        guard let url = navigationAction.request.url else { return .cancel }
        if CallsSpikeConfig.allowsMainFrame(url) { return .allow }
        CallsSpike.logger.notice("Spike: refused a page\(self.tag, privacy: .public) on \(LogURL.host(url), privacy: .public) (scheme \(url.scheme ?? "none", privacy: .public))")
        return .cancel
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        CallsSpike.logger.notice("Spike: page loaded\(self.tag, privacy: .public) on \(LogURL.host(webView.url), privacy: .public)")
        tools?.pageLoaded()
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        tools?.topLevelCommitted()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        logFailure(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        logFailure(error)
    }

    private func logFailure(_ error: Error) {
        let error = error as NSError
        CallsSpike.logger.notice("Spike: load failed\(self.tag, privacy: .public) (\(error.domain, privacy: .public) \(error.code))")
    }

    /// Not reloaded: the hours-long test needs to see that it happened (Reload by hand in the toolbar).
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        tools?.topLevelCommitted()
        CallsSpike.logger.notice("Spike: content process ended\(self.tag, privacy: .public); not reloading")
    }

    /// Popups: an allow-listed page opens in this same view; anything else (about:blank included) is refused.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        let url = navigationAction.request.url
        if let url, url.absoluteString != "about:blank", CallsSpikeConfig.allowsMainFrame(url) {
            CallsSpike.logger.notice("Spike: popup\(self.tag, privacy: .public) → \(LogURL.host(url), privacy: .public) (loaded in place)")
            webView.load(URLRequest(url: url))
        } else {
            let what = url?.absoluteString == "about:blank" ? "about:blank" : LogURL.host(url)
            CallsSpike.logger.notice("Spike: popup\(self.tag, privacy: .public) → \(what, privacy: .public) (refused)")
        }
        return nil
    }

    /// L4: the place rule, every request logged with its decision (a listener sitting there must show none).
    func webView(_ webView: WKWebView, decideMediaCapturePermissionsFor origin: WKSecurityOrigin,
                 initiatedBy frame: WKFrameInfo, type: WKMediaCaptureType) async -> WKPermissionDecision {
        let decision = CallsSpikeCapture.decide(origin: origin, frame: frame, type: type, topURL: webView.url,
                                                allowsEmbeddedMeet: true, viewTag: tag,
                                                denyAll: tools?.captureMode == "deny")
        return decision.grant ? .grant : .deny
    }
}
#endif
