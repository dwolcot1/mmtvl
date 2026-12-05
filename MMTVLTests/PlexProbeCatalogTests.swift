#if MMTVL_DEV || DEBUG
import Foundation
import Testing
@testable import MMTVL

/// M17 step 2.1 (L18): the test matrix found in a made-up library.
struct PlexProbeCatalogTests {
    typealias F = PlexProbeFixtures
    typealias Catalog = PlexProbeCatalog

    private func scan(_ server: FakePlexServer) async throws -> Catalog.Report {
        try await Catalog.scan(network: server.network, server: F.server, token: F.token, client: F.client)
    }

    @Test func oneFixtureItemPerClassLandsInItsClass() async throws {
        let server = F.fakeServer()
        let report = try await scan(server)
        #expect(report.sectionsScanned == 2)
        #expect(report.itemsScanned == F.movies.count + 1)
        #expect(report.metadataFailed == 0)
        #expect(report.classes.map(\.mediaClass) == Catalog.MediaClass.allCases)
        #expect(Set(F.expected.keys) == Set(Catalog.MediaClass.allCases))
        for (mediaClass, key) in F.expected {
            let picks = report.result(mediaClass).picks
            #expect(picks.contains { $0.ratingKey == key }, "\(mediaClass) should hold \(key), has \(picks.map(\.ratingKey))")
            #expect(picks.count <= Catalog.picksPerClass)
        }
        #expect(report.noneClasses.isEmpty)
        // The music library is never read; every request carries the token in its header only.
        #expect(server.count("GET \(F.host)/library/sections/3/all") == 0)
        for request in server.requests {
            #expect(request.httpMethod == "GET")
            #expect(request.url?.absoluteString.contains(F.token) == false)
            #expect(request.value(forHTTPHeaderField: "X-Plex-Token") == F.token)
        }
        // The show library lists episodes.
        let showRequest = try #require(server.requests.first { $0.url?.path() == "/library/sections/2/all" })
        #expect(showRequest.url?.query() == "type=4")
    }

    @Test func classesAreExactForSpecificItems() async throws {
        let report = try await scan(F.fakeServer())
        func classes(_ key: String) -> Set<Catalog.MediaClass> {
            Set(report.classes.filter { $0.picks.contains { $0.ratingKey == key } }.map(\.mediaClass))
        }
        #expect(classes("101") == [.sdrFilm])
        #expect(classes("102") == [.hdr10])
        // DV with an HDR10 base layer isn't HDR10 (L18: "no DOVIPresent").
        #expect(classes("105") == [.dv7])
        #expect(classes("108") == [.trueHD, .trueHDAtmos, .sevenOne])
        #expect(classes("111") == [.dtsHDMA, .dtsX])
        #expect(classes("116") == [.srt, .sidecar])
        #expect(classes("118") == [.interlaced, .mpeg2])
        #expect(classes("201") == [.sdrFilm])
    }

    @Test func dolbyVisionProfile8SplitsByCompatibilityID() async throws {
        let other = F.Fixture(key: "130", title: "Vision Eight Two", bitrate: 10_000, videoCodec: "hevc",
                              streams: [F.video("hevc", dovi: #","DOVIPresent":true,"DOVIProfile":8,"DOVIBLCompatID":2"#),
                                        F.stereo])
        let movies = F.movies.filter { ["106", "107"].contains($0.key) } + [other]
        let report = try await scan(F.fakeServer(movies: movies, shows: []))
        #expect(report.result(.dv8BL1).picks.map(\.ratingKey) == ["106"])
        #expect(report.result(.dv8BL4).picks.map(\.ratingKey) == ["107"])
        // Profile 8.2 (SDR base) is in neither half, and DV is never an SDR film.
        #expect(!report.classes.contains { $0.picks.contains { $0.ratingKey == "130" } })
    }

    @Test func anEmptyClassIsReportedAsNone() async throws {
        let report = try await scan(F.fakeServer(movies: [F.movies[0]], shows: []))
        #expect(report.result(.sdrFilm).picks.map(\.ratingKey) == ["101"])
        #expect(!report.result(.sdrFilm).isNone)
        #expect(report.result(.hdr10).isNone)
        #expect(report.result(.hdr10).summary == "none in the library")
        #expect(Set(report.noneClasses) == Set(Catalog.MediaClass.allCases).subtracting([.sdrFilm]))

        let empty = try await scan(F.fakeServer(movies: [], shows: []))
        #expect(empty.itemsScanned == 0)
        #expect(empty.noneClasses == Catalog.MediaClass.allCases)
    }

    @Test func thePickPrefersTheHigherBitrate() async throws {
        let bitrates = [3_000, 12_000, 7_000, 25_000, 9_000]
        let films = bitrates.enumerated().map { index, bitrate in
            F.Fixture(key: "\(140 + index)", title: "Film \(index)", bitrate: bitrate, videoCodec: "h264",
                      streams: [F.video("h264"), F.stereo])
        }
        let report = try await scan(F.fakeServer(movies: films, shows: []))
        let picks = report.result(.sdrFilm).picks
        #expect(picks.map(\.bitrate) == [25_000, 12_000, 9_000])
        #expect(picks.map(\.ratingKey) == ["143", "141", "144"])
        #expect(picks.allSatisfy { $0.partKey?.hasPrefix("/library/parts/") == true })
    }

    // MARK: Pure parts

    @Test func mediaVerdictsNeedStreamsOnlyWhereTheListCantTell() {
        let truehd = PlexProbeModels.Media(bitrate: 70_000, videoCodec: "hevc", videoFrameRate: "24p",
                                           audioCodec: "truehd", audioChannels: 8)
        #expect(Catalog.mediaVerdict(.trueHD, truehd) == .yes)
        #expect(Catalog.mediaVerdict(.sevenOne, truehd) == .yes)
        #expect(Catalog.mediaVerdict(.heavyRemux, truehd) == .yes)
        #expect(Catalog.mediaVerdict(.trueHDAtmos, truehd) == .maybe)
        #expect(Catalog.mediaVerdict(.hdr10, truehd) == .maybe)
        #expect(Catalog.mediaVerdict(.pgs, truehd) == .maybe)
        #expect(Catalog.mediaVerdict(.mpeg2, truehd) == .no)
        // Without fetched Streams, only `.yes` counts.
        let entry = Catalog.Entry(item: .init(ratingKey: "1"), media: truehd, mediaIndex: 0)
        #expect(Set(Catalog.classes(of: entry)) == [.trueHD, .sevenOne, .heavyRemux])
    }

    @Test func candidatesAreCappedPerClassHighestBitrateFirst() {
        let items = (0..<70).map { index in
            PlexProbeModels.Item(ratingKey: "\(1000 + index)", media: [.init(bitrate: index * 100, videoCodec: "hevc")])
        }
        let keys = Catalog.candidateKeys(Catalog.entries(items))
        #expect(keys.count == 60)
        #expect(keys.first == "1069")
        #expect(!keys.contains("1000"))
        #expect(Set(keys).count == keys.count)
    }

    @Test func versionsAreSeparateEntriesMergedByMediaID() {
        let item = PlexProbeModels.Item(ratingKey: "7", media: [.init(id: "70", bitrate: 1), .init(id: "71", bitrate: 2)])
        let entries = Catalog.entries([item, .init(title: "No key", media: [.init()])])
        #expect(entries.map(\.mediaIndex) == [0, 1])
        let streams = [PlexProbeModels.Stream(streamType: 1, codec: "av1")]
        // The detail lists the versions in the other order; ids still match.
        let detail = PlexProbeModels.Item(ratingKey: "7", media: [
            .init(id: "71", bitrate: 2, parts: [.init(streams: streams)]),
            .init(id: "70", bitrate: 1, parts: [.init(streams: [])]),
        ])
        let merged = Catalog.merge(entries, details: ["7": detail])
        #expect(merged[0].media.id == "70")
        #expect(!merged[0].media.hasStreams)
        #expect(merged[1].media.streams == streams)
    }

    @Test func pagesAreReadUntilAShortPage() async throws {
        let full = (0..<PlexProbeAPI.pageSize).map {
            F.Fixture(key: "\(5000 + $0)", title: "Paged \($0)", bitrate: 1_000, videoCodec: "h264", frameRate: "ntsc",
                      streams: [F.video("h264", rate: 29.97), F.stereo])
        }
        let last = F.Fixture(key: "6000", title: "Last", bitrate: 90_000, videoCodec: "h264", frameRate: "ntsc",
                             streams: [F.video("h264", rate: 29.97), F.stereo])
        let server = F.fakeServer(movies: [], shows: [])
        server.on("GET \(F.host)/library/sections/1/all") { call in
            (Data((call == 1 ? F.page(full, totalSize: 201) : F.page([last], totalSize: 201)).utf8), 200)
        }
        for fixture in full + [last] {
            server.on("GET \(F.host)/library/metadata/\(fixture.key)", json: fixture.metadataJSON)
        }
        let report = try await scan(server)
        #expect(report.itemsScanned == 201)
        let pages = server.requests.filter { $0.url?.path() == "/library/sections/1/all" }
        #expect(pages.map { $0.value(forHTTPHeaderField: "X-Plex-Container-Start") } == ["0", "200"])
        #expect(report.result(.heavyRemux).picks.map(\.ratingKey) == ["6000"])
        #expect(report.metadataFetched == Catalog.candidatesPerClass)
    }

    @Test func metadataIsFetchedAtMostEightAtATime() async throws {
        nonisolated final class Gauge: @unchecked Sendable {
            let lock = NSLock()
            var current = 0
            var peak = 0
            func enter() { lock.withLock { current += 1; peak = max(peak, current) } }
            func leave() { lock.withLock { current -= 1 } }
        }
        let gauge = Gauge()
        let films = (0..<24).map {
            F.Fixture(key: "\(700 + $0)", title: "Busy \($0)", bitrate: 1_000 + $0, videoCodec: "h264",
                      streams: [F.video("h264"), F.stereo])
        }
        let inner = F.fakeServer(movies: films, shows: []).network
        let network = PlexNetwork { request in
            guard request.url?.path().hasPrefix("/library/metadata/") == true else { return try await inner.send(request) }
            gauge.enter()
            defer { gauge.leave() }
            try await Task.sleep(for: .milliseconds(20))
            return try await inner.send(request)
        }
        let report = try await Catalog.scan(network: network, server: F.server, token: F.token, client: F.client)
        #expect(report.metadataFetched == 24)
        #expect(gauge.peak <= Catalog.concurrentRequests)
        #expect(gauge.peak > 1)
    }

    /// QA minor 1: a server that ignores `X-Plex-Container-Start` (the same full page, no `totalSize`) stops after
    /// the repeat, without duplicates.
    @Test func aRepeatedPageStopsTheLibrary() async throws {
        let full = (0..<PlexProbeAPI.pageSize).map {
            F.Fixture(key: "\(8000 + $0)", title: "Same \($0)", bitrate: 1_000, videoCodec: "h264", frameRate: "ntsc",
                      streams: [F.video("h264", rate: 29.97), F.stereo])
        }
        let server = F.fakeServer(movies: full, shows: [])
        let report = try await scan(server)
        #expect(server.count("GET \(F.host)/library/sections/1/all") == 2)
        #expect(report.itemsScanned == PlexProbeAPI.pageSize)

        // The same page, shifted by one item: no new rating key beyond the first page's either.
        let shifted = F.fakeServer(movies: [], shows: [])
        shifted.on("GET \(F.host)/library/sections/1/all") { call in
            (Data((call == 1 ? F.page(full) : F.page(Array(full.dropFirst()) + [full[0]])).utf8), 200)
        }
        let second = try await Catalog.scan(network: shifted.network, server: F.server, token: F.token, client: F.client)
        #expect(shifted.count("GET \(F.host)/library/sections/1/all") == 2)
        #expect(second.itemsScanned == PlexProbeAPI.pageSize)
    }

    /// QA minor 1: the total across every library is capped.
    @Test func theScanIsCappedAcrossLibraries() async throws {
        let movies = (0..<5).map {
            F.Fixture(key: "\(810 + $0)", title: "Capped \($0)", bitrate: 1_000, videoCodec: "h264",
                      streams: [F.video("h264"), F.stereo])
        }
        let server = F.fakeServer(movies: movies, shows: [F.episode])
        let report = try await Catalog.scan(network: server.network, server: F.server, token: F.token, client: F.client,
                                            maxItems: 3)
        #expect(report.itemsScanned == 3)
        #expect(server.count("GET \(F.host)/library/sections/2/all") == 0)
        #expect(Catalog.maxItemsScanned == 100_000)
    }

    /// QA minor 2: a cancelled scan throws `CancellationError` and stops queueing metadata requests.
    @Test func cancellingStopsTheScan() async throws {
        nonisolated final class Counter: @unchecked Sendable {
            let lock = NSLock()
            var value = 0
            func add() { lock.withLock { value += 1 } }
            var current: Int { lock.withLock { value } }
        }
        let started = Counter()
        let films = (0..<40).map {
            F.Fixture(key: "\(900 + $0)", title: "Slow \($0)", bitrate: 1_000 + $0, videoCodec: "h264",
                      streams: [F.video("h264"), F.stereo])
        }
        let inner = F.fakeServer(movies: films, shows: []).network
        let network = PlexNetwork { request in
            guard request.url?.path().hasPrefix("/library/metadata/") == true else { return try await inner.send(request) }
            started.add()
            try await Task.sleep(for: .seconds(5))
            return try await inner.send(request)
        }
        let task = Task {
            try await Catalog.scan(network: network, server: F.server, token: F.token, client: F.client)
        }
        while started.current == 0 { try await Task.sleep(for: .milliseconds(5)) }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(started.current <= Catalog.concurrentRequests)
    }

    /// QA minor 3: items and libraries whose keys aren't plain digits are skipped, never requested.
    @Test func hostileKeysAreSkipped() async throws {
        let server = FakePlexServer()
        server.on("GET \(F.host)/library/sections", json: """
            {"MediaContainer":{"Directory":[{"key":"../x","type":"movie"},{"key":"1/../2","type":"movie"},
              {"key":"","type":"movie"},{"key":"1","type":"movie"}]}}
            """)
        server.on("GET \(F.host)/library/sections/1/all", json: """
            {"MediaContainer":{"Metadata":[
              {"ratingKey":"../x","Media":[{"id":1,"bitrate":70000}]},
              {"ratingKey":"1/../2","Media":[{"id":2,"bitrate":70000}]},
              {"ratingKey":"","Media":[{"id":3,"bitrate":70000}]},
              \(F.movies[20].listJSON)
            ]}}
            """)
        server.on("GET \(F.host)/library/metadata/121", json: F.movies[20].metadataJSON)
        let report = try await scan(server)
        #expect(report.sectionsScanned == 1)
        #expect(report.result(.heavyRemux).picks.map(\.ratingKey) == ["121"])
        let paths = server.requests.compactMap { $0.url?.path() }
        #expect(paths == ["/library/sections", "/library/sections/1/all", "/library/metadata/121"])
    }

    @Test func failuresAreReported() async throws {
        let unauthorized = FakePlexServer()
        unauthorized.on("GET \(F.host)/library/sections", status: 401, json: "{}")
        await #expect(throws: Catalog.ScanError.unauthorized) { try await scan(unauthorized) }

        // A metadata failure leaves the item on its Media fields.
        let server = F.fakeServer(movies: [F.movies[20]], shows: [])
        server.on("GET \(F.host)/library/metadata/121", status: 500, json: "{}")
        let report = try await scan(server)
        #expect(report.metadataFailed == 1)
        #expect(report.result(.heavyRemux).picks.map(\.ratingKey) == ["121"])
    }
}
#endif
