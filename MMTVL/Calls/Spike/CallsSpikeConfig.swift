#if DEBUG
import Foundation
import WebKit

/// M16 step 1 spike (throwaway, Debug only): the fixed settings of the spike's web view (L3, L4).
nonisolated enum CallsSpikeConfig {
    /// L3: the spike's own website data store; never `.default()`, which YouTube uses and Clear YouTube Data wipes.
    static let dataStoreID = UUID(uuidString: "39F33346-9476-4A12-A150-EC90D57C79D5")!

    static let accountsURL = URL(string: "https://accounts.google.com/")!
    static let meetStartURL = URL(string: "https://meet.google.com/")!

    /// L3: Safari on macOS. The version is the installed Safari's (major.minor), else 27.2 (the dev Mac's,
    /// 2026-11-29). macOS Safari keeps the frozen "10_15_7" platform string.
    static let userAgent: String = {
        let installed = Bundle(path: "/Applications/Safari.app")?
            .infoDictionary?["CFBundleShortVersionString"] as? String
        let version = installed.map { $0.split(separator: ".").prefix(2).joined(separator: ".") } ?? "27.2"
        return "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) "
            + "Version/\(version) Safari/605.1.15"
    }()

    /// Main-frame pages may come from these domains or their subdomains (sign-in, Meet, Workspace's Meet landing
    /// page, consent), plus the exact hosts below (sign-in's cookie hop). Subframes are unrestricted, as in YouTube.
    static let allowedDomains = ["google.com", "gstatic.com"]
    static let allowedHosts = ["accounts.youtube.com"]

    static func allowsMainFrame(_ url: URL) -> Bool {
        if url.absoluteString == "about:blank" { return true }
        guard url.scheme?.lowercased() == "https", let host = url.host()?.lowercased() else { return false }
        return allowedHosts.contains(host) || allowedDomains.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    /// L4: the camera and microphone only for an https main-frame meet.google.com origin.
    static func grantsCapture(scheme: String, host: String, isMainFrame: Bool) -> Bool {
        isMainFrame && scheme.lowercased() == "https" && host.lowercased() == "meet.google.com"
    }

    /// What the user typed or pasted, as an https URL; nil when it isn't one. Never logged.
    static func url(fromTyped text: String) -> URL? {
        var text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !text.contains(where: \.isWhitespace) else { return nil }
        if !text.contains("://") { text = "https://" + text }
        guard let url = URL(string: text), url.scheme?.lowercased() == "https", url.host() != nil else { return nil }
        return url
    }

    static func name(of type: WKMediaCaptureType) -> String {
        switch type {
        case .camera: "camera"
        case .microphone: "microphone"
        case .cameraAndMicrophone: "camera+microphone"
        @unknown default: "unknown"
        }
    }

    /// Document start, main frame only: remembers the page's RTCPeerConnections (weakly) so Report can read their
    /// stats. A subclass, so `instanceof` still holds. `-callsSpikeNoRTCStats YES` leaves it out, in case it ever
    /// gets in Meet's way.
    static let peerConnectionHook = """
    (() => {
      const Orig = window.RTCPeerConnection;
      if (!Orig || window.__mmtvlSpikePCs) return;
      const list = [];
      Object.defineProperty(window, '__mmtvlSpikePCs', { value: list, enumerable: false });
      class SpikePC extends Orig {
        constructor(...args) {
          super(...args);
          list.push(new WeakRef(this));
          if (list.length > 50) list.shift();
        }
      }
      window.RTCPeerConnection = SpikePC;
      if (window.webkitRTCPeerConnection) window.webkitRTCPeerConnection = SpikePC;
    })();
    """

    /// For `callAsyncJavaScript`. Numbers, booleans and fixed words only: never labels, ids, text or URLs.
    static let reportScript = """
    const videos = Array.from(document.querySelectorAll('video')).slice(0, 30).map(v => {
      const s = v.srcObject;
      const tracks = (s && typeof s.getTracks === 'function') ? s.getTracks() : [];
      return {
        w: v.videoWidth | 0, h: v.videoHeight | 0, cw: v.clientWidth | 0, ch: v.clientHeight | 0,
        playing: !v.paused && !v.ended && v.readyState > 2, muted: !!v.muted, stream: !!s,
        audioTracks: tracks.filter(t => t.kind === 'audio').length,
        videoTracks: tracks.filter(t => t.kind === 'video').length,
        liveTracks: tracks.filter(t => t.readyState === 'live').length
      };
    });
    const audios = document.querySelectorAll('audio').length;
    let devices = null;
    try {
      const d = await navigator.mediaDevices.enumerateDevices();
      devices = {
        cameras: d.filter(x => x.kind === 'videoinput').length,
        mics: d.filter(x => x.kind === 'audioinput').length,
        outputs: d.filter(x => x.kind === 'audiooutput').length
      };
    } catch (e) {}
    const pcs = (window.__mmtvlSpikePCs || []).map(r => r.deref()).filter(p => p && p.connectionState !== 'closed');
    const rtc = [];
    const senders = [];
    for (const pc of pcs) {
      try {
        for (const sender of pc.getSenders()) {
          const t = sender.track;
          if (!t) continue;
          const st = t.getSettings ? t.getSettings() : {};
          senders.push({
            kind: t.kind === 'audio' ? 'audio' : 'video', enabled: !!t.enabled, live: t.readyState === 'live',
            w: st.width | 0, h: st.height | 0, fps: Math.round(st.frameRate || 0),
            echo: st.echoCancellation === undefined ? -1 : (st.echoCancellation ? 1 : 0)
          });
        }
        const stats = await pc.getStats();
        stats.forEach(s => {
          if ((s.type === 'inbound-rtp' || s.type === 'outbound-rtp') && s.kind === 'video' && s.frameWidth) {
            rtc.push({ dir: s.type === 'inbound-rtp' ? 'in' : 'out', w: s.frameWidth | 0, h: s.frameHeight | 0,
                       fps: Math.round(s.framesPerSecond || 0) });
          }
        });
      } catch (e) {}
    }
    return {
      videos, audios, devices, pcs: pcs.length, hooked: !!window.__mmtvlSpikePCs,
      rtc: rtc.slice(0, 20), senders: senders.slice(0, 10),
      visible: document.visibilityState === 'visible'
    };
    """
}
#endif
