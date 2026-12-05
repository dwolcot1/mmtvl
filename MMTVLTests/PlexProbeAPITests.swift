#if MMTVL_DEV || DEBUG
import Foundation
import Testing
@testable import MMTVL

/// M17 step 2.1: the probe's requests (path, headers, never a token in a URL) and lenient decoding.
struct PlexProbeAPITests {
    typealias F = PlexProbeFixtures

    private func expectCommonHeaders(_ request: URLRequest, accept: Bool = true) {
        #expect(request.httpMethod == "GET")
        #expect(request.value(forHTTPHeaderField: "X-Plex-Token") == F.token)
        #expect(request.value(forHTTPHeaderField: "X-Plex-Client-Identifier") == "probe-client-uuid")
        #expect(request.value(forHTTPHeaderField: "X-Plex-Product") == "MMTVL")
        #expect(request.value(forHTTPHeaderField: "Accept") == (accept ? "application/json" : nil))
    }

    @Test func sectionsRequest() {
        let request = PlexProbeAPI.sectionsRequest(server: F.server, token: F.token, F.client)
        #expect(request.url?.absoluteString == "https://pms.example:32400/library/sections")
        expectCommonHeaders(request)
    }

    @Test func sectionItemsRequestIsPagedByHeaders() throws {
        let movies = try #require(PlexProbeAPI.sectionItemsRequest(server: F.server, token: F.token, F.client,
                                                                   sectionKey: "1", type: .movie, start: 0))
        #expect(movies.url?.absoluteString == "https://pms.example:32400/library/sections/1/all?type=1")
        #expect(movies.value(forHTTPHeaderField: "X-Plex-Container-Start") == "0")
        #expect(movies.value(forHTTPHeaderField: "X-Plex-Container-Size") == "200")
        expectCommonHeaders(movies)
        let episodes = try #require(PlexProbeAPI.sectionItemsRequest(server: F.server, token: F.token, F.client,
                                                                     sectionKey: "2", type: .episode, start: 400))
        #expect(episodes.url?.absoluteString == "https://pms.example:32400/library/sections/2/all?type=4")
        #expect(episodes.value(forHTTPHeaderField: "X-Plex-Container-Start") == "400")
        #expect(PlexProbeAPI.ItemType(sectionType: "movie") == .movie)
        #expect(PlexProbeAPI.ItemType(sectionType: "show") == .episode)
        #expect(PlexProbeAPI.ItemType(sectionType: "artist") == nil)
        #expect(PlexProbeAPI.ItemType(sectionType: nil) == nil)
    }

    @Test func metadataRequest() throws {
        let request = try #require(PlexProbeAPI.metadataRequest(server: F.server, token: F.token, F.client,
                                                                ratingKey: "101"))
        #expect(request.url?.absoluteString == "https://pms.example:32400/library/metadata/101")
        expectCommonHeaders(request)
    }

    @Test func decisionRequest() throws {
        let profile = PlexProbeAPI.directPlayProfile(containers: ["mkv", "mp4"], videoCodecs: ["h264", "hevc"])
        #expect(profile == "add-direct-play-profile(type=videoProfile&container=mkv,mp4&videoCodec=h264,hevc)")
        let request = try #require(PlexProbeAPI.decisionRequest(
            server: F.server, token: F.token, F.client, ratingKey: "102", mediaIndex: 0, partIndex: 0,
            profileExtra: [profile, "add-limitation(scope=videoCodec)"]))
        let url = try #require(request.url)
        #expect(url.path() == "/video/:/transcode/universal/decision")
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        let query = Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
        #expect(query == ["path": "/library/metadata/102", "mediaIndex": "0", "partIndex": "0", "directPlay": "1",
                          "directStream": "1", "protocol": "http", "subtitles": "none"])
        #expect(request.value(forHTTPHeaderField: "X-Plex-Client-Profile-Extra")
                == profile + "+add-limitation(scope=videoCodec)")
        expectCommonHeaders(request)
        let plain = try #require(PlexProbeAPI.decisionRequest(server: F.server, token: F.token, F.client,
                                                              ratingKey: "1", mediaIndex: 1, partIndex: 0,
                                                              directPlay: false))
        #expect(plain.value(forHTTPHeaderField: "X-Plex-Client-Profile-Extra") == nil)
        #expect(plain.url?.query()?.contains("directPlay=0") == true)
    }

    @Test func partRangeRequest() throws {
        let request = try #require(PlexProbeAPI.partRangeRequest(
            server: F.server, token: F.token, F.client, partKey: "/library/parts/10100/1700000000/file.mkv"))
        #expect(request.url?.absoluteString == "https://pms.example:32400/library/parts/10100/1700000000/file.mkv")
        #expect(request.value(forHTTPHeaderField: "Range") == "bytes=0-1")
        expectCommonHeaders(request, accept: false)
    }

    @Test func partURLStaysOnTheServer() {
        for key in ["//other.example/library/parts/1/file.mkv", "https://other.example/library/parts/1/file.mkv",
                    "library/parts/1/file.mkv", "", "\\\\other.example\\x", "http:/library/parts/1"] {
            #expect(PlexProbeAPI.partURL(server: F.server, key: key) == nil, "\(key)")
        }
        #expect(PlexProbeAPI.partURL(server: URL(string: "https://pms.example:32400/")!, key: "/library/parts/1/2/file.mp4")?
            .absoluteString == "https://pms.example:32400/library/parts/1/2/file.mp4")
    }

    /// QA minor 4: odd keys still give a URL on the server's own scheme, host and port.
    @Test func partURLOddKeysStayOnTheServersOrigin() throws {
        for key in ["/x@evil.example", "/library/parts/1/2/file.mkv?download=1&host=evil.example",
                    "/library/parts/1/2/file.mkv#@evil.example", "/../../x", "/a%2f..%2fb",
                    "/x@evil.example:443/y", "/%2F%2Fevil.example/x"] {
            let url = try #require(PlexProbeAPI.partURL(server: F.server, key: key), "\(key)")
            #expect(url.scheme == "https", "\(key)")
            #expect(url.host() == "pms.example", "\(key)")
            #expect(url.port == 32400, "\(key)")
            #expect(url.user() == nil && url.password() == nil, "\(key)")
            #expect(url.fragment() == nil, "\(key)")
        }
        #expect(PlexProbeAPI.partURL(server: F.server, key: "/a%2f..%2fb")?.absoluteString
                == "https://pms.example:32400/a%2f..%2fb")
        #expect(PlexProbeAPI.partURL(server: F.server, key: "/library/parts/1/2/file.mkv?download=1")?.query()
                == "download=1")
    }

    /// QA minor 3: section and rating keys from the server go into paths only as plain digits.
    @Test func hostileKeysGiveNoRequest() {
        for key in ["../x", "1/../2", "", "1?x=2", "1#x", "%2e%2e", "１２", "12a", " 1", "123456789012345678901"] {
            #expect(!PlexProbeAPI.isPlainKey(key), "\(key)")
            #expect(PlexProbeAPI.sectionItemsRequest(server: F.server, token: F.token, F.client, sectionKey: key,
                                                     type: .movie, start: 0) == nil, "\(key)")
            #expect(PlexProbeAPI.metadataRequest(server: F.server, token: F.token, F.client, ratingKey: key) == nil,
                    "\(key)")
            #expect(PlexProbeAPI.decisionRequest(server: F.server, token: F.token, F.client, ratingKey: key,
                                                 mediaIndex: 0, partIndex: 0) == nil, "\(key)")
        }
        #expect(PlexProbeAPI.isPlainKey("0"))
        #expect(PlexProbeAPI.isPlainKey("12345678901234567890"))
    }

    @Test func noTokenInAnyURL() throws {
        let requests: [URLRequest] = [
            PlexProbeAPI.sectionsRequest(server: F.server, token: F.token, F.client),
            try #require(PlexProbeAPI.sectionItemsRequest(server: F.server, token: F.token, F.client, sectionKey: "1",
                                                          type: .movie, start: 0)),
            try #require(PlexProbeAPI.metadataRequest(server: F.server, token: F.token, F.client, ratingKey: "101")),
            try #require(PlexProbeAPI.decisionRequest(server: F.server, token: F.token, F.client, ratingKey: "101",
                                                      mediaIndex: 0, partIndex: 0, profileExtra: ["x"])),
            try #require(PlexProbeAPI.partRangeRequest(server: F.server, token: F.token, F.client,
                                                       partKey: "/library/parts/1/2/file.mkv")),
        ]
        for request in requests {
            let url = try #require(request.url?.absoluteString)
            #expect(!url.contains(F.token))
            #expect(!url.lowercased().contains("x-plex-token"))
            #expect(request.value(forHTTPHeaderField: "X-Plex-Token") == F.token)
        }
    }

    @Test func rangeSupported() {
        #expect(PlexProbeAPI.rangeSupported(status: 206, body: Data([0, 1])))
        #expect(!PlexProbeAPI.rangeSupported(status: 200, body: Data([0, 1])))
        #expect(!PlexProbeAPI.rangeSupported(status: 206, body: Data(count: 4096)))
        #expect(!PlexProbeAPI.rangeSupported(status: 503, body: Data()))
    }

    // MARK: Decoding

    @Test func decodesSectionsSkippingOddEntries() throws {
        let json = """
        {"MediaContainer":{"Directory":[
          {"key":1,"type":"movie","title":"Test Films"},
          "not an object",
          {"type":"show"}
        ]}}
        """
        let sections = try PlexProbeAPI.decodeSections(Data(json.utf8))
        #expect(sections == [.init(key: "1", type: "movie", title: "Test Films"), .init(type: "show")])
        #expect(try PlexProbeAPI.decodeSections(Data(#"{"MediaContainer":{"size":0}}"#.utf8)).isEmpty)
        #expect(throws: (any Error).self) { try PlexProbeAPI.decodeSections(Data(#"{"nothing":1}"#.utf8)) }
        #expect(throws: (any Error).self) { try PlexProbeAPI.decodeSections(Data("<xml/>".utf8)) }
    }

    @Test func decodesAPageWithMissingAndOddFields() throws {
        let json = """
        {"MediaContainer":{"size":3,"totalSize":"812","Metadata":[
          {"ratingKey":301,"type":"movie","title":"Odd Numbers","year":"1999","duration":5400000.0,
           "Media":[{"id":3010,"bitrate":"41234","audioChannels":"6","videoCodec":"HEVC","videoFrameRate":"24P",
                     "audioCodec":"EAC3","width":3840.0,"height":"2160",
                     "Part":[{"id":30100,"key":"/library/parts/30100/1/file.mkv","size":"60000000000"},{"size":"big"}]},
                    42]},
          {"ratingKey":"302","type":"episode","title":"Second","grandparentTitle":"Made-Up Show","parentIndex":"1",
           "index":2},
          {"title":"No Key","Media":"not an array"}
        ]}}
        """
        let page = try PlexProbeAPI.decodeItemPage(Data(json.utf8))
        #expect(page.totalSize == 812)
        #expect(page.items.count == 3)
        let movie = page.items[0]
        #expect(movie.ratingKey == "301")
        #expect(movie.year == 1999)
        #expect(movie.duration == 5_400_000)
        #expect(movie.media.count == 1)
        let media = movie.media[0]
        #expect(media.id == "3010")
        #expect(media.bitrate == 41_234)
        #expect(media.audioChannels == 6)
        #expect(media.videoCodec == "hevc")
        #expect(media.videoFrameRate == "24p")
        #expect(media.audioCodec == "eac3")
        #expect(media.width == 3840)
        #expect(media.height == 2160)
        #expect(media.parts.count == 2)
        #expect(media.parts[0].size == 60_000_000_000)
        #expect(media.parts[0].key == "/library/parts/30100/1/file.mkv")
        #expect(media.parts[1].size == nil)
        #expect(media.parts[1].key == nil)
        #expect(!media.hasStreams)
        #expect(page.items[1].displayTitle == "Made-Up Show · S1 E2 · Second")
        #expect(page.items[1].media.isEmpty)
        #expect(page.items[2].ratingKey == nil)
        #expect(page.items[2].media.isEmpty)
    }

    @Test func decodesStreamsWithOddFields() throws {
        let json = """
        {"MediaContainer":{"Metadata":[{"ratingKey":"401","type":"movie","title":"Stream Test","Media":[{"id":"4010",
          "Part":[{"id":"40100","key":"/library/parts/40100/1/file.mkv","Stream":[
            {"id":1,"streamType":"1","codec":"HEVC","profile":"Main 10","bitDepth":"10","frameRate":"23.976",
             "scanType":"Progressive","colorPrimaries":"bt2020","colorTrc":"SMPTE2084","colorSpace":"bt2020nc",
             "DOVIPresent":"1","DOVIProfile":8.0,"DOVILevel":6,"DOVIBLCompatID":"1","default":1},
            {"id":2,"streamType":2,"codec":"truehd","channels":8,"audioChannelLayout":"7.1",
             "displayTitle":"English (TrueHD 7.1)","extendedDisplayTitle":"English (TrueHD Atmos 7.1)","default":"true"},
            {"id":3,"streamType":3,"codec":"srt","key":"/library/streams/3","forced":false,"language":"English"},
            {"streamType":9,"codec":"weird"},
            null,
            {}
          ]}]}]}]}}
        """
        let item = try #require(try PlexProbeAPI.decodeMetadata(Data(json.utf8)))
        let streams = item.media[0].streams
        #expect(streams.count == 5)
        let video = streams[0]
        #expect(video.kind == .video)
        #expect(video.codec == "hevc")
        #expect(video.profile == "main 10")
        #expect(video.bitDepth == 10)
        #expect(video.frameRate == 23.976)
        #expect(video.scanType == "progressive")
        #expect(video.colorTrc == "smpte2084")
        #expect(video.doviPresent == true)
        #expect(video.doviProfile == 8)
        #expect(video.doviLevel == 6)
        #expect(video.doviBLCompatID == 1)
        #expect(video.isDefault == true)
        let audio = streams[1]
        #expect(audio.kind == .audio)
        #expect(audio.channels == 8)
        #expect(audio.audioChannelLayout == "7.1")
        #expect(audio.isDefault == true)
        let subtitle = streams[2]
        #expect(subtitle.kind == .subtitle)
        #expect(subtitle.key == "/library/streams/3")
        #expect(subtitle.forced == false)
        #expect(streams[3].kind == nil)
        #expect(streams[4] == PlexProbeModels.Stream())
        #expect(try PlexProbeAPI.decodeMetadata(Data(#"{"MediaContainer":{"size":0}}"#.utf8)) == nil)
    }

    @Test func decodesTheDecision() throws {
        let json = """
        {"MediaContainer":{"generalDecisionCode":1000,"generalDecisionText":"Direct play OK.",
          "directPlayDecisionCode":"1000","directPlayDecisionText":"Direct play OK.","transcodeDecisionCode":1001,
          "Metadata":[{"ratingKey":"102","Media":[{"id":1020,"Part":[{"id":10200,"decision":"directplay"}]}]}]}}
        """
        let decision = try PlexProbeAPI.decodeDecision(Data(json.utf8))
        #expect(decision.generalDecisionCode == 1000)
        #expect(decision.directPlayDecisionCode == 1000)
        #expect(decision.directPlayDecisionText == "Direct play OK.")
        #expect(decision.transcodeDecisionCode == 1001)
        #expect(decision.transcodeDecisionText == nil)
        #expect(decision.partDecisions == ["directplay"])
        let empty = try PlexProbeAPI.decodeDecision(Data(#"{"MediaContainer":{}}"#.utf8))
        #expect(empty == PlexProbeModels.Decision(partDecisions: []))
    }

    // MARK: PlexAccount.probeServer()

    @Test @MainActor func probeServerConnectsAndGivesTheServerToken() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "PlexProbeAPITests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let configFile = JSONConfigFile(url: directory.appending(path: PlexConfig.fileName), defaultValue: PlexConfig())
        try configFile.save(PlexConfig(clientIdentifier: "probe-client-uuid", serverID: "srv-fake", serverName: "Fake",
                                       connections: [F.server.absoluteString]))
        let server = FakePlexServer()
        server.on("GET \(F.host)/identity", json: #"{"MediaContainer":{"machineIdentifier":"srv-fake"}}"#)
        let account = PlexAccount(network: server.network, configFile: configFile,
                                  tokens: .inMemory(user: "FAKEuserToken000", server: F.token), client: F.client)
        let result = try #require(await account.probeServer())
        #expect(result.url == F.server)
        #expect(result.token == F.token)

        let signedOut = PlexAccount(network: server.network, configFile: JSONConfigFile(
            url: directory.appending(path: "other.json"), defaultValue: PlexConfig()), tokens: .inMemory(), client: F.client)
        #expect(await signedOut.probeServer() == nil)

        // Security low 2: a hand-edited http connection answers, but gets no token.
        let httpFile = JSONConfigFile(url: directory.appending(path: "http.json"), defaultValue: PlexConfig())
        try httpFile.save(PlexConfig(clientIdentifier: "probe-client-uuid", serverID: "srv-fake", serverName: "Fake",
                                     connections: ["http://\(F.host):32400"]))
        let plain = PlexAccount(network: server.network, configFile: httpFile,
                                tokens: .inMemory(user: "FAKEuserToken000", server: F.token), client: F.client)
        #expect(await plain.probeServer() == nil)
        #expect(server.count("GET \(F.host)/identity") >= 2, "the http connection did answer")
    }
}

extension PlexProbeModels.Decision {
    init(partDecisions: [String]) {
        self.init(generalDecisionCode: nil, generalDecisionText: nil, directPlayDecisionCode: nil,
                  directPlayDecisionText: nil, transcodeDecisionCode: nil, transcodeDecisionText: nil,
                  partDecisions: partDecisions)
    }
}
#endif
