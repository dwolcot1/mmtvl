#if DEBUG
import Darwin
import WebKit

/// M16 spikes (throwaway, Debug only; deleted in step 7): the capture decision shared by the place and listen
/// spikes' delegates (L4, step 2's rule), and the web content process probe for the listen spike's heartbeat.
enum CallsSpikeCapture {
    struct Decision {
        let grant: Bool
        let host: String
        let kind: String
    }

    /// Granted to an https main-frame meet.google.com origin; with `allowsEmbeddedMeet` (place, listen) also to
    /// Chat's embedded meet.google.com frame (`CallsSpikeConfig.grantsEmbeddedMeetCapture`, or its weaker fallback
    /// when WebKit gives the frame no origin host); everything else is denied. Logs every request, hosts only.
    static func decide(origin: WKSecurityOrigin, frame: WKFrameInfo, type: WKMediaCaptureType, topURL: URL?,
                       allowsEmbeddedMeet: Bool, viewTag: String = "", denyAll: Bool = false) -> Decision {
        let frameOrigin = frame.securityOrigin
        var grant = CallsSpikeConfig.grantsCapture(scheme: origin.protocol, host: origin.host,
                                                   isMainFrame: frame.isMainFrame)
        var rule = grant ? "main-frame Meet" : "none"
        if !grant, allowsEmbeddedMeet {
            if !frameOrigin.host.isEmpty {
                grant = CallsSpikeConfig.grantsEmbeddedMeetCapture(
                    isMainFrame: frame.isMainFrame, topURL: topURL, frameScheme: frameOrigin.protocol,
                    frameHost: frameOrigin.host, frameRequestURL: frame.request.url)
                if grant { rule = "embedded Meet" }
            } else {
                grant = CallsSpikeConfig.grantsEmbeddedMeetCaptureFallback(
                    isMainFrame: frame.isMainFrame, topURL: topURL, originScheme: origin.protocol,
                    originHost: origin.host)
                if grant { rule = "embedded Meet FALLBACK (frame has no origin host)" }
            }
        }
        if denyAll {
            // The listen spike's `capture` mode deny: refused whatever the rule says.
            rule = "\(rule) (mode deny)"
            grant = false
        }
        let host = origin.host.isEmpty ? "no host" : origin.host
        let frameHost = frameOrigin.host.isEmpty ? "no host" : frameOrigin.host
        let requestHost = LogURL.host(frame.request.url)
        let kind = CallsSpikeConfig.name(of: type)
        CallsSpike.logger.notice("Spike: capture request\(viewTag, privacy: .public) for \(kind, privacy: .public): origin \(host, privacy: .public) (\(origin.protocol, privacy: .public)), frame origin \(frameHost, privacy: .public) (\(frameOrigin.protocol, privacy: .public)), frame request \(requestHost, privacy: .public), \(frame.isMainFrame ? "main frame" : "subframe", privacy: .public), top \(LogURL.host(topURL), privacy: .public) → \(grant ? "granted" : "denied", privacy: .public) (rule \(rule, privacy: .public))")
        return Decision(grant: grant, host: host, kind: kind)
    }
}

enum CallsSpikeProcess {
    /// "web process pid N, footprint N MB": the pid from WebKit's private `_webProcessIdentifier` (Debug-only
    /// spike), the footprint from `proc_pid_rusage` (`ri_phys_footprint`, what Activity Monitor calls Memory).
    static func describe(_ webView: WKWebView) -> String {
        guard webView.responds(to: NSSelectorFromString("_webProcessIdentifier")),
              let pid = (webView.value(forKey: "_webProcessIdentifier") as? NSNumber)?.int32Value, pid > 0 else {
            return "web process pid unknown"
        }
        var info = rusage_info_v4()
        let status = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
        }
        guard status == 0 else { return "web process pid \(pid), footprint unknown (errno \(errno))" }
        return "web process pid \(pid), footprint \(info.ri_phys_footprint / 1_048_576) MB"
    }
}
#endif
