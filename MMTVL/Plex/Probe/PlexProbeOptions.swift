#if MMTVL_DEV || DEBUG
import Foundation

/// M17 L14, L15, L16: the probe core's options, and the per-file options of a part's load.
nonisolated enum PlexProbeOptions {
    /// L16: macOS's bundle of root certificates (plex.direct certificates are Let's Encrypt's).
    static let systemCAFile = "/etc/ssl/cert.pem"

    /// L15: mpv's log stays at warnings and errors. Step 4.1a: `msg-level`'s per-module levels decide
    /// (`messageLevels`), as for Live TV's cores; `MPVHandle` passes on only warnings, errors and the renderer line.
    static let logLevel = "terminal-default"
    /// Warnings from every module, plus libmpv_render's verbose lines for its "Using the gpu-next renderer." (step 4.1a:
    /// which renderer the library's default turned out to be). Every other verbose line is dropped (`MPVLogText.forwards`).
    static let messageLevels = "all=warn,libmpv_render=v"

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
                ("msg-level", messageLevels),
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
    /// - `start=40%` when asked (Play/Pause on a file), or `start=<seconds>` (step 2.3: a reload after a renderer
    ///   change goes on where the file was).
    /// nil for a token `isUsableToken` refuses.
    static func loadOptions(token: String, startPercent: Int? = nil, startSeconds: Double? = nil) -> String? {
        guard isUsableToken(token) else { return nil }
        let header = "X-Plex-Token: \(token)"
        var options = [
            "http-header-fields=%\(header.utf8.count)%\(header)",
            "stream-lavf-o=max_redirects=0",
            "access-references=no",
        ]
        options += startOptions(percent: startPercent, seconds: startSeconds)
        return options.joined(separator: ",")
    }

    /// `start=` for a load: a percentage (0…99), else seconds (finite, ≥ 0), else nothing.
    static func startOptions(percent: Int?, seconds: Double?) -> [String] {
        if let percent { return ["start=\(min(max(percent, 0), 99))%"] }
        if let seconds, seconds.isFinite, seconds > 0 { return [String(format: "start=%.3f", seconds)] }
        return []
    }

    /// The `loadfile` command for a part URL (`PlexProbeAPI.partURL`, the server's own origin). nil for a bad token,
    /// and (security low 2) for any URL that isn't https: the token never travels unencrypted.
    static func loadCommand(url: URL, token: String, startPercent: Int? = nil, startSeconds: Double? = nil) -> [String]? {
        guard url.scheme?.lowercased() == "https",
              let options = loadOptions(token: token, startPercent: startPercent, startSeconds: startSeconds)
        else { return nil }
        return ["loadfile", url.absoluteString, "replace", "-1", options]
    }
}

/// M17 L20: an option under test, as a row of the probe's menu. `values[index]` is in force.
nonisolated struct PlexProbeOption: Equatable, Sendable {
    let id: String
    let title: String
    var values: [String]
    var index: Int

    var value: String { values.indices.contains(index) ? values[index] : "" }
}

/// M17 L20: the menu's option toggles, their values and what each sets in mpv. Pure. The first value of each is what
/// the probe core starts with (`PlexProbeOptions.base` and mpv's defaults). mpv applies these at run time and keeps
/// them for later files; `renderer` instead recreates the render context (`PlexProbePlaying.setRenderer`).
nonisolated enum PlexProbeOptionsMenu {
    /// `renderer`: "default" is the library's (`gpu-next` when it initializes on OpenGL, else `gpu`).
    static let renderers = ["default", "gpu-next", "gpu"]
    /// Findings D: the old renderer's curves (`video/out/gpu/video.c`).
    static let gpuCurves = ["auto", "clip", "mobius", "reinhard", "hable", "gamma", "linear", "bt.2390"]
    /// libplacebo's (`gpu-next`) add these.
    static let gpuNextCurves = gpuCurves + ["spline", "bt.2446a", "st2094-40", "st2094-10"]
    /// Audio modes (L20): PCM with `7.1,5.1,stereo` (the probe's default) or `auto-safe`; passthrough of AC-3 and DTS.
    static let audioModes = ["pcm-7.1", "pcm-auto-safe", "passthrough"]

    static func curves(renderer: String) -> [String] { renderer == "gpu" ? gpuCurves : gpuNextCurves }

    static func initial() -> [PlexProbeOption] {
        [
            PlexProbeOption(id: "renderer", title: "Renderer", values: renderers, index: 0),
            PlexProbeOption(id: "tone-mapping", title: "Tone Mapping", values: curves(renderer: "default"), index: 0),
            PlexProbeOption(id: "hdr-compute-peak", title: "HDR Peak Detection", values: ["auto", "yes", "no"], index: 0),
            PlexProbeOption(id: "target-peak", title: "Target Peak", values: ["auto", "100", "203"], index: 0),
            PlexProbeOption(id: "hwdec", title: "Hardware Decoding", values: ["videotoolbox", "no"], index: 0),
            PlexProbeOption(id: "deband", title: "Deband", values: ["no", "yes"], index: 0),
            PlexProbeOption(id: "interpolation", title: "Interpolation", values: ["no", "yes"], index: 0),
            PlexProbeOption(id: "audio-mode", title: "Audio Mode", values: audioModes, index: 0),
        ]
    }

    /// What mpv is given for an option's value (`renderer`: nothing, the layer takes it).
    static func assignments(id: String, value: String) -> [(name: String, value: String)] {
        switch id {
        case "renderer":
            return []
        case "audio-mode":
            switch value {
            case "pcm-auto-safe": return [("audio-spdif", ""), ("audio-channels", "auto-safe")]
            case "passthrough": return [("audio-channels", "7.1,5.1,stereo"), ("audio-spdif", "ac3,dts")]
            default: return [("audio-spdif", ""), ("audio-channels", "7.1,5.1,stereo")]
            }
        default:
            return [(id, value)]
        }
    }

    /// After a renderer change: the tone-mapping row lists that renderer's curves. Returns the options and whether
    /// the curve in force had to go back to `auto` (it isn't the new renderer's).
    static func adjusted(_ options: [PlexProbeOption], renderer: String) -> (options: [PlexProbeOption], curveReset: Bool) {
        var options = options
        guard let row = options.firstIndex(where: { $0.id == "tone-mapping" }) else { return (options, false) }
        let curve = options[row].value
        let list = curves(renderer: renderer)
        options[row].values = list
        if let index = list.firstIndex(of: curve) {
            options[row].index = index
            return (options, false)
        }
        options[row].index = 0
        return (options, true)
    }

    /// Every option's value, by id (the record's `options`).
    static func inForce(_ options: [PlexProbeOption]) -> [String: String] {
        Dictionary(options.map { ($0.id, $0.value) }, uniquingKeysWith: { first, _ in first })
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

/// M17 step 4.1a (L19, "the renderer"): which renderer drew. With no `MPV_RENDER_PARAM_RENDERER` (the probe's "default"),
/// libmpv tries its backends in order, gpu-next first and gpu if that fails (`video/out/vo_libmpv.c`,
/// `render_backends`, mpv `fada47d1`), and says which at verbose level: "Using the %s renderer." from module
/// `libmpv_render`, once per render context. That line is the probe's answer; nothing else reports it.
nonisolated enum PlexProbeRendererReport {
    /// mpv's log prefix for the render API (`mp_log_new(ctx, global->log, "libmpv_render")`; checked in the vendored
    /// libmpv's strings and the source at `fada47d1`).
    static let module = "libmpv_render"

    /// Whether `MPVHandle` should pass a message on: exactly that sentence (the text without its prefix, as
    /// `MPVLogText.forwards` sees it).
    static func isRendererText(_ text: String) -> Bool {
        text.wholeMatch(of: /Using the (gpu-next|gpu) renderer\./) != nil
    }

    /// Security low 2: `gpu` or `gpu-next`, only from a verbose line of mpv's render module (`MPVHandle` writes
    /// "[<prefix>] <text>"), so another module's line (a demuxer's warning quoting it) can't set the record's renderer.
    static func renderer(level: String, line: String) -> String? {
        guard level == "v",
              let match = line.wholeMatch(of: /\[libmpv_render\] Using the (gpu-next|gpu) renderer\./) else { return nil }
        return String(match.1)
    }
}
#endif
