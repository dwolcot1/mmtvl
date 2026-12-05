#if MMTVL_DEV || DEBUG
import Foundation
import Testing
@testable import MMTVL

/// M17 L15: no probe log line keeps the token, a URL or a plex.direct host. Made-up values only.
struct PlexProbeLogTests {
    static let token = "FAKEtoken1234567890"
    /// A token with characters percent-encoding changes (JWT-like and base64 marks).
    static let markedToken = "abc.DEF+ghi/jkl=mn-o_p~q"
    static let host = "192-0-2-20.0123456789abcdef.plex.direct"
    /// A second made-up token, built from two pieces so secret scanners don't read the test lines as a real one.
    static let otherToken = "someOther" + "Token99"

    private func redacted(_ text: String, token: String = token) -> String {
        PlexProbeLog.redacted(text, secrets: [token, Self.host])
    }

    private func expectClean(_ line: String, of token: String = token, sourceLocation: SourceLocation = #_sourceLocation) {
        let encoded = [token,
                       token.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!,
                       token.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!]
        for form in encoded {
            #expect(!line.localizedCaseInsensitiveContains(form), "\(line)", sourceLocation: sourceLocation)
        }
        #expect(!line.localizedCaseInsensitiveContains("x-plex-token"), "\(line)", sourceLocation: sourceLocation)
        #expect(!line.localizedCaseInsensitiveContains("plex.direct"), "\(line)", sourceLocation: sourceLocation)
    }

    @Test func theTokenNeverSurvives() {
        let lines = [
            // Plain.
            "[ffmpeg] http: token \(Self.token) rejected",
            "\(Self.token)",
            // Percent-encoded, either case of hex.
            "[ffmpeg] http: \(Self.markedToken.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!) bad",
            "[ffmpeg] http: \(Self.markedToken.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!.lowercased()) bad",
            "[ffmpeg] http: \(Self.markedToken.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!) bad",
            // Inside a header echo (the token or another one).
            "[ffmpeg] http: request: GET /library/parts/1/2/file.mkv\r\nX-Plex-Token: \(Self.token)\r\nHost: x",
            "[cplayer] Setting option 'http-header-fields' = 'X-Plex-Token: \(Self.token)'",
            "headers: x-plex-token:\(Self.markedToken)",
            "X-Plex-Token: \(Self.otherToken)",
            // Inside a URL, with and without a scheme.
            "[ffmpeg] https: HTTP error 401 for https://\(Self.host):32400/library/parts/1/2/file.mkv?X-Plex-Token=\(Self.token)",
            "Opening \(Self.host):32400/library/parts/1?x-plex-token=\(Self.markedToken)&a=b",
            "GET /library/parts/1?X-Plex-Token%3D\(Self.token) failed",
            // JSON (security low 5): the active token and another one.
            #"{"X-Plex-Token":"\#(Self.token)","Accept":"application/json"}"#,
            #"{"X-Plex-Token": "\#(Self.otherToken)"}"#,
            "{'x-plex-token':'\(Self.otherToken)'}",
            // A percent-encoded header echo.
            "headers=X-Plex-Token%3A%20\(Self.token)%0D%0AHost",
            "headers=X-Plex-Token%3A%20\(Self.otherToken)%0D%0A",
        ]
        for line in lines {
            let token = line.contains(Self.token) ? Self.token : Self.markedToken
            let result = redacted(line, token: token)
            expectClean(result, of: token)
        }
        #expect(!redacted(#"{"X-Plex-Token": "\#(Self.otherToken)"}"#).contains(Self.otherToken))
        #expect(!redacted("headers=X-Plex-Token%3A%20\(Self.otherToken)%0D%0A").contains(Self.otherToken))
        // The rest of the line stays readable.
        #expect(redacted("[ffmpeg] http: token \(Self.token) rejected") == "[ffmpeg] http: token <token> rejected")
        #expect(redacted("X-Plex-Token: \(Self.token)") == "<token>")
    }

    @Test func urlsAreStillRedacted() {
        #expect(redacted("[ffmpeg] tcp: Connection to tcp://10.0.0.5:32400 failed")
                == "[ffmpeg] tcp: Connection to <url> failed")
        #expect(redacted("[ffmpeg] https: HTTP error 503 https://pms.example:32400/library/parts/1/2/file.mkv")
                == "[ffmpeg] https: HTTP error 503 <url>")
        // A plex.direct host alone (an mpv or FFmpeg line naming the host) is the server's full address too.
        let tls = redacted("[ffmpeg] tls: The certificate's owner does not match hostname \(Self.host)")
        #expect(tls == "[ffmpeg] tls: The certificate's owner does not match hostname <server>")
        let other = redacted("[ffmpeg] tcp: Failed to resolve hostname 10-0-0-9.feedface.plex.direct/x")
        expectClean(other)
        #expect(other.hasSuffix("hostname <server>"))
        // Nothing secret: unchanged.
        #expect(redacted("[ao/coreaudio] unable to set the input channel layout (-50)")
                == "[ao/coreaudio] unable to set the input channel layout (-50)")
    }

    /// A tiny or empty secret is ignored rather than blanking every match.
    @Test func shortSecretsAreIgnored() {
        #expect(PlexProbeLog.redacted("a b c", secrets: ["", "a"]) == "a b c")
    }

    /// Step 2.4: a transcode load's session id, third in the list, goes wherever it stands outside a URL too.
    @Test func theTranscodeSessionIDNeverSurvives() {
        let session = "0123456789abcdef0123456789abcdef"
        let line = "[ffmpeg] hls: Failed to open segment of session/\(session)/base/00007.ts"
        let result = PlexProbeLog.redacted(line, secrets: [Self.token, Self.host, session])
        #expect(!result.contains(session))
        #expect(result == "[ffmpeg] hls: Failed to open segment of session/<session>/base/00007.ts")
        // With no host known, the id still goes (an empty host is ignored, the position is kept).
        #expect(!PlexProbeLog.redacted("id \(session.uppercased())", secrets: [Self.token, "", session]).contains(session.uppercased()))
    }
}
#endif
