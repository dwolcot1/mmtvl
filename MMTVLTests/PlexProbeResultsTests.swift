#if MMTVL_DEV || DEBUG
import Foundation
import Testing
@testable import MMTVL

/// M17 step 2.3 (L19): `results.jsonl`, one record per playback. Temporary folders only, never the app's own file.
struct PlexProbeResultsTests {
    private func temporaryStore() -> (store: PlexProbeResults.Store, folder: URL) {
        let folder = FileManager.default.temporaryDirectory.appending(path: "PlexProbeResultsTests-\(UUID().uuidString)")
        return (PlexProbeResults.Store(url: folder.appending(path: "probe").appending(path: "results.jsonl")), folder)
    }

    static func sampleRecord(ratingKey: String = "101", verdict: PlexProbeResults.Verdict? = .good) -> PlexProbeResults.Record {
        var record = PlexProbeResults.Record(
            date: Date(timeIntervalSince1970: 1_796_000_000), ratingKey: ratingKey, mediaIndex: 0,
            title: "A Made-Up Film\nWith a Second Line", classes: ["hdr10", "trueHD"],
            file: PlexProbeResults.FileFacts(PlexProbeModels.Media(
                bitrate: 72_000, width: 3840, height: 2160, container: "mkv", videoCodec: "hevc",
                videoResolution: "4k", videoFrameRate: "24p", audioCodec: "truehd", audioChannels: 8,
                parts: [PlexProbeModels.Part(key: "/library/parts/1/2/file.mkv", streams: [
                    PlexProbeModels.Stream(streamType: 1, codec: "hevc", bitDepth: 10, colorTrc: "smpte2084"),
                    PlexProbeModels.Stream(streamType: 3, codec: "srt", key: "/library/streams/9"),
                ])])),
            mode: "direct", startPercent: 40, options: ["tone-mapping": "hable", "hwdec": "videotoolbox"])
        record.decision = PlexProbeResults.DecisionFacts(PlexProbeModels.Decision(
            generalDecisionCode: 1000, generalDecisionText: "Direct play OK.", partDecisions: ["directplay"]))
        record.optionChanges = [PlexProbeResults.OptionChange(name: "tone-mapping", value: "hable", seconds: 12.5)]
        record.mpv = ["hwdec-current": "videotoolbox", "video-params/gamma": "pq"]
        record.render = PlexProbeResults.RenderTotals(draws: 10, updates: 11, slowDraws: 0, longestRenderMilliseconds: 2,
                                                      longestUpdateToDrawMilliseconds: 3, longestDrawGapMilliseconds: 17)
        record.firstFrameMilliseconds = 420
        record.seekMilliseconds = [300]
        record.seekTest = [PlexProbeResults.SeekSample(fraction: 0.5, milliseconds: 310),
                           PlexProbeResults.SeekSample(fraction: 0.9, milliseconds: nil)]
        record.ended = "back"
        record.verdict = verdict
        return record
    }

    @Test func aRecordRoundTrips() throws {
        let record = Self.sampleRecord(verdict: .problem([.stutter, .tooDark]))
        let line = try PlexProbeResults.line(record)
        // One line: the title's newline is escaped; the only newline ends the record.
        #expect(line.filter { $0 == 0x0A }.count == 1)
        #expect(line.last == 0x0A)
        #expect(PlexProbeResults.records(in: line) == [record])
    }

    @Test func aVerdictWithTagsEncodes() throws {
        let text = String(decoding: try PlexProbeResults.line(Self.sampleRecord(verdict: .problem([.stutter, .tooDark, .lipSync]))),
                          as: UTF8.self)
        // Tags in `Tag.allCases` order, whatever order they were picked in.
        #expect(text.contains(#""verdict":{"rating":"problem","tags":["tooDark","stutter","lipSync"]}"#))
        let good = String(decoding: try PlexProbeResults.line(Self.sampleRecord()), as: UTF8.self)
        #expect(good.contains(#""verdict":{"rating":"good","tags":[]}"#))
        // Never asked (step 4.1a: a skipped sheet is `skipped`, not absent).
        let neverAsked = String(decoding: try PlexProbeResults.line(Self.sampleRecord(verdict: nil)), as: UTF8.self)
        #expect(!neverAsked.contains(#""verdict""#))
    }

    @Test func theFileIsAppendedNeverRewritten() throws {
        let (store, folder) = temporaryStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        try store.append(Self.sampleRecord(ratingKey: "1"))
        // A hand-edited or torn line stays as it is.
        let handle = try FileHandle(forWritingTo: store.url)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data("not json\n".utf8))
        try handle.close()
        let before = try Data(contentsOf: store.url)
        let inode = try FileManager.default.attributesOfItem(atPath: store.url.path)[.systemFileNumber] as? Int
        try store.append(Self.sampleRecord(ratingKey: "2"))
        let after = try Data(contentsOf: store.url)
        #expect(after.starts(with: before))
        #expect(after.count > before.count)
        #expect(try FileManager.default.attributesOfItem(atPath: store.url.path)[.systemFileNumber] as? Int == inode)
        #expect(store.read().map(\.ratingKey) == ["1", "2"])
        #expect(after.split(separator: 0x0A).count == 3)
        // Private: 0600 file in a 0700 folder.
        let mode = try FileManager.default.attributesOfItem(atPath: store.url.path)[.posixPermissions] as? Int
        #expect(mode == 0o600)
        let folderMode = try FileManager.default.attributesOfItem(
            atPath: store.url.deletingLastPathComponent().path)[.posixPermissions] as? Int
        #expect(folderMode == 0o700)
    }

    @Test func aLinkInThePlaceOfTheFileIsRefused() throws {
        let (store, folder) = temporaryStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        let target = folder.appending(path: "elsewhere.txt")
        try FileManager.default.createDirectory(at: store.url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("x\n".utf8).write(to: target)
        try FileManager.default.createSymbolicLink(at: store.url, withDestinationURL: target)
        #expect(throws: PlexProbeResults.StoreError.self) { try store.append(Self.sampleRecord()) }
        #expect(try Data(contentsOf: target) == Data("x\n".utf8))
    }

    /// L19: the record names the file by rating key, version and title; never a part key, sidecar path or host.
    @Test func aRecordHoldsNoPathOrHost() throws {
        let text = String(decoding: try PlexProbeResults.line(Self.sampleRecord()), as: UTF8.self)
        #expect(!text.contains("/library/"))
        #expect(!text.contains("example"))
        #expect(text.contains(#""sidecar":true"#))
    }

    @Test func theDefaultFileIsInThisBuildsSettingsFolder() {
        let path = PlexProbeResults.defaultURL.path
        #expect(path.hasSuffix("/Application Support/\(AppVariant.supportFolderName)/probe/results.jsonl"))
    }
}
#endif
