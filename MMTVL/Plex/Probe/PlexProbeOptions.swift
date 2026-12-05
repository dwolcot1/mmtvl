#if MMTVL_DEV || DEBUG
import Foundation

/// M17 L14, L15, L16: the probe core's options, and the per-file options of a part's load.
nonisolated enum PlexProbeOptions {
    /// L16: macOS's bundle of root certificates (plex.direct certificates are Let's Encrypt's).
    static let systemCAFile = "/etc/ssl/cert.pem"

    /// L15: mpv's log stays at warnings and errors.
    static let logLevel = "warn"

    /// L14: applied in order before `mpv_initialize`; `video-timing-offset=0` last, as in `MPVOptions.all`.
    /// `caFile` (step 2.2's check, `-plexProbeCAFile <path>`): another CA bundle for the TLS check; nil = the system's.
    static func base(caFile: String? = nil) -> [(name: String, value: String)] {
        [("vo", "libmpv"), ("hwdec", "videotoolbox")]
            + MPVOptions.scriptsOff
            + [
                ("input-default-bindings", "no"), ("input-media-keys", "no"), ("media-controls", "no"),
                ("idle", "yes"),
                ("demuxer-max-bytes", "512MiB"), ("demuxer-max-back-bytes", "256MiB"),
                ("audio-channels", "7.1,5.1,stereo"),
                // L16: mpv's default is `tls-verify=no`.
                ("tls-verify", "yes"), ("tls-ca-file", caFile ?? systemCAFile),
                ("sub-auto", "no"), ("blend-subtitles", "no"),
                ("msg-level", "all=warn"),
                ("video-sync", "display-resample"),
                ("video-timing-offset", "0"),
            ]
    }

    /// Plex tokens are letters, digits and a few URL-safe marks (classic tokens; JWTs add `.`). Anything else (a
    /// comma, `%`, a quote, CR or LF) is refused rather than escaped: it would split mpv's option lists or a header.
    static func isUsableToken(_ token: String) -> Bool {
        (1...4096).contains(token.utf8.count) && token.unicodeScalars.allSatisfy {
            ("A"..."Z").contains($0) || ("a"..."z").contains($0) || ("0"..."9").contains($0) || "-_.~+/=".unicodeScalars.contains($0)
        }
    }

    /// The per-file options of a part's `loadfile` (mpv 0.38+: the 4th argument, restored when the file ends, never
    /// inherited by entries of a playlist the file turns out to be, `playlist-inherit-options` being `no`):
    /// - `http-header-fields`: L15, the token as a header for this file only; the URL stays bare. Length-quoted
    ///   (`%N%…`) so its colon and space need no escaping.
    /// - `stream-lavf-o=max_redirects=0`: FFmpeg's http protocol (FFmpeg n9.1, libcurl off) follows no redirect, so
    ///   the header never reaches another host (a redirect fails the load).
    /// - `access-references=no`: a demuxer opens no other URL (FFmpeg's HLS, concat or MOV references would get the
    ///   same header through mpv's nested opens).
    /// - `start=40%` when asked (Play/Pause on a file).
    /// nil for a token `isUsableToken` refuses.
    static func loadOptions(token: String, startPercent: Int? = nil) -> String? {
        guard isUsableToken(token) else { return nil }
        let header = "X-Plex-Token: \(token)"
        var options = [
            "http-header-fields=%\(header.utf8.count)%\(header)",
            "stream-lavf-o=max_redirects=0",
            "access-references=no",
        ]
        if let startPercent { options.append("start=\(min(max(startPercent, 0), 99))%") }
        return options.joined(separator: ",")
    }

    /// The `loadfile` command for a part URL (`PlexProbeAPI.partURL`, the server's own origin). nil for a bad token,
    /// and (security low 2) for any URL that isn't https: the token never travels unencrypted.
    static func loadCommand(url: URL, token: String, startPercent: Int? = nil) -> [String]? {
        guard url.scheme?.lowercased() == "https",
              let options = loadOptions(token: token, startPercent: startPercent) else { return nil }
        return ["loadfile", url.absoluteString, "replace", "-1", options]
    }
}

/// M17 step 2.2 (security low 1, info 6): the probe's launch arguments, read from the process's own arguments only,
/// never from saved defaults (`defaults write` would otherwise open the probe at every launch, or keep another CA file
/// in force). Pure functions of an argument list, so they can be tested.
nonisolated enum PlexProbeLaunch {
    /// The value after `-<name>`, if the arguments have one.
    static func value(_ name: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: "-\(name)"), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    /// `-plexProbe YES` (also `1`, `true`).
    static func opensProbe(arguments: [String] = ProcessInfo.processInfo.arguments) -> Bool {
        guard let value = value("plexProbe", in: arguments) else { return false }
        return ["yes", "1", "true"].contains(value.lowercased())
    }

    /// `-plexProbeCAFile <path>`, Debug builds only (never MMTVL Dev): another CA bundle for step 2.2's TLS check.
    static func caFile(arguments: [String] = ProcessInfo.processInfo.arguments) -> String? {
        #if DEBUG
        guard let path = value("plexProbeCAFile", in: arguments), !path.isEmpty else { return nil }
        return path
        #else
        return nil
        #endif
    }
}
#endif
