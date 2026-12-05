#if MMTVL_DEV || DEBUG
import Foundation
@testable import MMTVL

/// M17 step 2.1: made-up Plex Media Server responses (`.example` host, a fake token, invented titles), shaped like
/// findings F. Section lists carry Media and Part; metadata responses add the Streams.
nonisolated enum PlexProbeFixtures {
    static let server = URL(string: "https://pms.example:32400")!
    static let host = "pms.example"
    static let token = "FAKEtoken1234567890"
    static let client = PlexAPI.ClientInfo(identifier: "probe-client-uuid", version: "9.9", deviceName: "Test Mac",
                                           platformVersion: "27.0")

    static let sections = """
    {"MediaContainer":{"size":3,"Directory":[
      {"key":"1","type":"movie","title":"Test Films","agent":"tv.plex.agents.movie"},
      {"key":"2","type":"show","title":"Test Shows"},
      {"key":"3","type":"artist","title":"Test Music"}
    ]}}
    """

    /// One fixture item: its list Media and its metadata Streams.
    struct Fixture {
        var key: String
        var title: String
        var type = "movie"
        var bitrate: Int
        var videoCodec: String
        var frameRate = "24p"
        var audioCodec = "aac"
        var audioProfile: String?
        var audioChannels = 2
        var streams: [String]

        var mediaListJSON: String {
            let profile = audioProfile.map { #","audioProfile":"\#($0)""# } ?? ""
            return """
            {"id":\(key)0,"bitrate":\(bitrate),"videoCodec":"\(videoCodec)","videoFrameRate":"\(frameRate)",\
            "audioCodec":"\(audioCodec)"\(profile),"audioChannels":\(audioChannels),"container":"mkv",\
            "Part":[{"id":\(key)00,"key":"/library/parts/\(key)00/1700000000/file.mkv","container":"mkv"}]}
            """
        }

        var listJSON: String {
            """
            {"ratingKey":"\(key)","type":"\(type)","title":"\(title)","Media":[\(mediaListJSON)]}
            """
        }

        var metadataJSON: String {
            let profile = audioProfile.map { #","audioProfile":"\#($0)""# } ?? ""
            return """
            {"MediaContainer":{"size":1,"Metadata":[{"ratingKey":"\(key)","type":"\(type)","title":"\(title)",
             "Media":[{"id":\(key)0,"bitrate":\(bitrate),"videoCodec":"\(videoCodec)","videoFrameRate":"\(frameRate)",
               "audioCodec":"\(audioCodec)"\(profile),"audioChannels":\(audioChannels),
               "Part":[{"id":\(key)00,"key":"/library/parts/\(key)00/1700000000/file.mkv",
                 "Stream":[\(streams.joined(separator: ","))]}]}]}]}}
            """
        }
    }

    static func video(_ codec: String, depth: Int = 8, trc: String? = nil, rate: Double = 23.976,
                      scan: String = "progressive", dovi: String = "") -> String {
        let trcJSON = trc.map { #","colorTrc":"\#($0)""# } ?? ""
        return #"{"id":1,"streamType":1,"codec":"\#(codec)","bitDepth":\#(depth),"frameRate":\#(rate),"scanType":"\#(scan)"\#(trcJSON)\#(dovi)}"#
    }

    static func audio(_ codec: String, channels: Int = 2, profile: String? = nil, title: String = "English") -> String {
        let profileJSON = profile.map { #","profile":"\#($0)""# } ?? ""
        return #"{"id":2,"streamType":2,"codec":"\#(codec)","channels":\#(channels)\#(profileJSON),"displayTitle":"\#(title)","extendedDisplayTitle":"\#(title)"}"#
    }

    static func subtitle(_ codec: String, sidecar: Bool = false) -> String {
        let key = sidecar ? #","key":"/library/streams/903""# : ""
        return #"{"id":3,"streamType":3,"codec":"\#(codec)"\#(key)}"#
    }

    static let stereo = audio("aac")

    /// One item per class (the key each class must contain), all made up.
    static let movies: [Fixture] = [
        Fixture(key: "101", title: "Plain Picture", bitrate: 8_000, videoCodec: "h264",
                streams: [video("h264"), stereo]),
        Fixture(key: "102", title: "Bright Picture", bitrate: 50_000, videoCodec: "hevc",
                streams: [video("hevc", depth: 10, trc: "smpte2084"), stereo]),
        Fixture(key: "103", title: "Broadcast Picture", bitrate: 20_000, videoCodec: "hevc", frameRate: "50p",
                streams: [video("hevc", depth: 10, trc: "arib-std-b67", rate: 50), stereo]),
        Fixture(key: "104", title: "Vision Five", bitrate: 15_000, videoCodec: "hevc",
                streams: [video("hevc", depth: 10, dovi: #","DOVIPresent":true,"DOVIProfile":5"#), stereo]),
        Fixture(key: "105", title: "Vision Seven", bitrate: 58_000, videoCodec: "hevc",
                streams: [video("hevc", depth: 10, trc: "smpte2084",
                                dovi: #","DOVIPresent":1,"DOVIProfile":"7","DOVIBLCompatID":6"#), stereo]),
        Fixture(key: "106", title: "Vision Eight One", bitrate: 30_000, videoCodec: "hevc",
                streams: [video("hevc", depth: 10, trc: "smpte2084",
                                dovi: #","DOVIPresent":true,"DOVIProfile":8,"DOVIBLCompatID":1"#), stereo]),
        Fixture(key: "107", title: "Vision Eight Four", bitrate: 25_000, videoCodec: "hevc",
                streams: [video("hevc", depth: 10, trc: "arib-std-b67",
                                dovi: #","DOVIPresent":true,"DOVIProfile":8,"DOVIBLCompatID":4"#), stereo]),
        Fixture(key: "108", title: "Overhead Sound", bitrate: 40_000, videoCodec: "h264", frameRate: "ntsc",
                audioCodec: "truehd", audioChannels: 8,
                streams: [video("h264", rate: 29.97), audio("truehd", channels: 8, title: "English (TrueHD 7.1 Atmos)")]),
        Fixture(key: "109", title: "Lossless Sound", bitrate: 35_000, videoCodec: "h264", frameRate: "ntsc",
                audioCodec: "truehd", audioChannels: 6,
                streams: [video("h264", rate: 29.97), audio("truehd", channels: 6, title: "English (TrueHD 5.1)")]),
        Fixture(key: "110", title: "Master Audio", bitrate: 33_000, videoCodec: "h264", frameRate: "ntsc",
                audioCodec: "dca", audioProfile: "ma", audioChannels: 6,
                streams: [video("h264", rate: 29.97), audio("dca", channels: 6, profile: "ma", title: "English (DTS-HD MA 5.1)")]),
        Fixture(key: "111", title: "Object Audio", bitrate: 32_000, videoCodec: "h264", frameRate: "ntsc",
                audioCodec: "dca", audioChannels: 6,
                streams: [video("h264", rate: 29.97), audio("dca", channels: 6, profile: "ma", title: "English (DTS:X 5.1)")]),
        Fixture(key: "112", title: "Surround Talk", bitrate: 5_000, videoCodec: "h264", frameRate: "ntsc",
                audioCodec: "ac3", audioChannels: 6,
                streams: [video("h264", rate: 29.97), audio("ac3", channels: 6)]),
        Fixture(key: "113", title: "Eight Speakers", bitrate: 12_000, videoCodec: "h264", frameRate: "ntsc",
                audioCodec: "flac", audioChannels: 8,
                streams: [video("h264", rate: 29.97), audio("flac", channels: 8)]),
        Fixture(key: "114", title: "Disc Captions", bitrate: 9_000, videoCodec: "h264", frameRate: "ntsc",
                streams: [video("h264", rate: 29.97), stereo, subtitle("pgs")]),
        Fixture(key: "115", title: "Styled Captions", bitrate: 4_000, videoCodec: "h264", frameRate: "ntsc",
                streams: [video("h264", rate: 29.97), stereo, subtitle("ass")]),
        Fixture(key: "116", title: "Side Captions", bitrate: 3_000, videoCodec: "h264", frameRate: "ntsc",
                streams: [video("h264", rate: 29.97), stereo, subtitle("srt", sidecar: true)]),
        Fixture(key: "117", title: "Fast Frames", bitrate: 18_000, videoCodec: "h264", frameRate: "60p",
                streams: [video("h264", rate: 59.94), stereo]),
        Fixture(key: "118", title: "Old Broadcast", bitrate: 7_000, videoCodec: "mpeg2video", frameRate: "ntsc",
                streams: [video("mpeg2video", rate: 29.97, scan: "interlaced"), stereo]),
        Fixture(key: "119", title: "Early Disc", bitrate: 22_000, videoCodec: "vc1", frameRate: "ntsc",
                streams: [video("vc1", rate: 29.97), stereo]),
        Fixture(key: "120", title: "New Codec", bitrate: 6_000, videoCodec: "av1", frameRate: "ntsc",
                streams: [video("av1", rate: 29.97), stereo]),
        Fixture(key: "121", title: "Big Remux", bitrate: 75_000, videoCodec: "h264", frameRate: "ntsc",
                streams: [video("h264", rate: 29.97), stereo]),
    ]

    /// Which fixture each class must contain.
    static let expected: [PlexProbeCatalog.MediaClass: String] = [
        .sdrFilm: "101", .hdr10: "102", .hlg: "103", .dv5: "104", .dv7: "105", .dv8BL1: "106", .dv8BL4: "107",
        .trueHD: "109", .trueHDAtmos: "108", .dtsHDMA: "110", .dtsX: "111", .lossySurround: "112", .sevenOne: "113",
        .pgs: "114", .ass: "115", .srt: "116", .sidecar: "116", .fps60: "117", .interlaced: "118", .mpeg2: "118",
        .vc1: "119", .av1: "120", .heavyRemux: "121",
    ]

    /// An episode in the show library (an SDR film class member, too: h264 8-bit 24p).
    static let episode = Fixture(key: "201", title: "Pilot", type: "episode", bitrate: 2_000, videoCodec: "h264",
                                 streams: [video("h264"), stereo])

    static func page(_ fixtures: [Fixture], totalSize: Int? = nil) -> String {
        let total = totalSize.map { #","totalSize":\#($0)"# } ?? ""
        return #"{"MediaContainer":{"size":\#(fixtures.count)\#(total),"Metadata":[\#(fixtures.map(\.listJSON).joined(separator: ","))]}}"#
    }

    /// A fake server holding `movies` in section 1 and `shows` in section 2 (and a music library that isn't read).
    static func fakeServer(movies: [Fixture] = movies, shows: [Fixture] = [episode]) -> FakePlexServer {
        let server = FakePlexServer()
        server.on("GET \(host)/library/sections", json: sections)
        server.on("GET \(host)/library/sections/1/all", json: page(movies))
        server.on("GET \(host)/library/sections/2/all", json: page(shows))
        for fixture in movies + shows {
            server.on("GET \(host)/library/metadata/\(fixture.key)", json: fixture.metadataJSON)
        }
        return server
    }
}
#endif
