#if MMTVL_DEV || DEBUG
import Foundation
import Testing
@testable import MMTVL

/// M17 step 2.3: the speaker walk needs mpv's `lavfi` input (`av://lavfi:sine=…`). Step 1.2 found lavfi inputs aren't in
/// this FFmpeg build's allow-list; this checks it once with a real core (`vo=null`, `ao=null`: nothing drawn or heard).
@Suite(.serialized)
struct PlexProbeSpeakerWalkTests {
    nonisolated final class Outcome: @unchecked Sendable {
        private let lock = NSLock()
        private var _loaded = false
        private var _failed = false
        private var _lines: [String] = []
        func record(_ event: MPVEvent) {
            lock.withLock {
                switch event {
                case .log(_, let text): _lines.append(text)
                case .fileLoaded: _loaded = true
                case .endFile(let reason, _) where reason == .error || reason == .other: _failed = true
                default: break
                }
            }
        }
        var loaded: Bool { lock.withLock { _loaded } }
        var failed: Bool { lock.withLock { _failed } }
        var lines: [String] { lock.withLock { _lines } }
    }

    nonisolated(unsafe) static var cores: [MPVHandle] = []

    @Test func lavfiInputMatchesTheProbesConstant() async throws {
        let outcome = Outcome()
        let core = try MPVHandle(options: PlexProbeOptions.base() + [("vo", "null"), ("ao", "null")],
                                 logLevel: PlexProbeOptions.logLevel, onEvent: { outcome.record($0) })
        Self.cores.append(core)
        core.command(["loadfile", PlexProbeSpeakerWalk.toneSource(frequency: 440, seconds: 1)])
        let deadline = Date().addingTimeInterval(10)
        while !outcome.loaded, !outcome.failed, Date() < deadline { try? await Task.sleep(for: .milliseconds(20)) }
        core.command(["stop"])
        print("Speaker walk check: loaded \(outcome.loaded), mpv said: \(outcome.lines.joined(separator: " | "))")
        #expect(outcome.loaded || outcome.failed, "mpv answered neither way in 10 s")
        // If this fails, the build's lavfi input changed: flip `PlexProbeSpeakerWalk.isAvailable` to match.
        #expect(outcome.loaded == PlexProbeSpeakerWalk.isAvailable)
    }
}
#endif
