#if MMTVL_DEV || DEBUG
import Foundation
import os

/// M17 L15: what the probe may log. Every probe log line, mpv's included, passes `redacted(_:secrets:)`: the token
/// never survives, in any form, and neither does a `plex.direct` host (its address-hash prefix names the server, so
/// it counts as a full URI: the log says "<server>"). Logs carry rating keys, codecs and numbers only, never titles,
/// file names or tokens.
nonisolated enum PlexProbeLog {
    static let logger = Logger(subsystem: "dev.mmtvl.launcher", category: "PlexProbe")

    /// Replaces, in order:
    /// 1. an `X-Plex-Token` header or query field and its value, whatever the token (a header echo, a URL query);
    /// 2. every secret (the token, the server's host) in its plain and percent-encoded forms (either case of hex);
    ///    a transcode session's id too (step 2.4); secrets shorter than 4 characters are ignored, so a stray empty or tiny value can't blank the line;
    /// 3. URLs (`MPVLogText.redacted`);
    /// 4. any `*.plex.direct` name left (with whatever path follows it).
    static func redacted(_ text: String, secrets: [String]) -> String {
        var result = text.replacing(
            /(?i)x-plex-token["']?\s*(?:[:=]|%3a|%3d)?(?:\s|%20)*["']?[^\s&,;"'<>]*["']?/, with: "<token>")
        for secret in secrets where secret.count >= 4 {
            for form in forms(of: secret) {
                result = result.replacingOccurrences(of: form, with: placeholder(for: secret, in: secrets),
                                                     options: [.caseInsensitive])
            }
        }
        result = MPVLogText.redacted(result)
        result = result.replacing(/(?i)[a-z0-9\-.]*\.plex\.direct\b\S*/, with: "<server>")
        return result
    }

    /// By position, the convention `PlexProbePlayer` keeps: `[token, host]`, and for a transcode load (step 2.4)
    /// `[token, host, session id]`.
    private static func placeholder(for secret: String, in secrets: [String]) -> String {
        switch secrets.firstIndex(of: secret) {
        case 0: "<token>"
        case 1: "<server>"
        default: "<session>"
        }
    }

    /// The secret as written, and percent-encoded the strict way (everything but letters and digits) and the URL
    /// query way, so `a+b/c=` and `a%2Bb%2Fc%3D` both go.
    private static func forms(of secret: String) -> [String] {
        var forms = [secret]
        for allowed in [CharacterSet.alphanumerics, .urlQueryAllowed, .urlPathAllowed] {
            if let encoded = secret.addingPercentEncoding(withAllowedCharacters: allowed), !forms.contains(encoded) {
                forms.append(encoded)
            }
        }
        // Longest first, so a form that contains another is replaced whole.
        return forms.sorted { $0.count > $1.count }
    }
}
#endif
