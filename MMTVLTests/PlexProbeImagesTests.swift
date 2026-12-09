#if MMTVL_DEV || DEBUG
import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import MMTVL

/// M17 step 3.1: the poster measurement, with a fake server and fake image fetches (no network, made-up values).
struct PlexProbeImagesTests {
    private typealias F = PlexProbeFixtures
    private typealias I = PlexProbeImages

    // MARK: Fixtures

    /// Two movie libraries (3 and 5 items) and a show library that isn't read.
    nonisolated static let sections = """
    {"MediaContainer":{"size":3,"Directory":[
      {"key":"1","type":"movie","title":"Small Films"},
      {"key":"4","type":"movie","title":"Big Films"},
      {"key":"2","type":"show","title":"Test Shows"}
    ]}}
    """

    nonisolated static func item(_ key: Int, thumb: String? = nil) -> String {
        let thumbJSON = #","thumb":"\#(thumb ?? "/library/metadata/\(key)/thumb/1700000000")""#
        return #"{"ratingKey":"\#(key)","type":"movie","title":"Film \#(key)"\#(thumbJSON)}"#
    }

    nonisolated static func page(_ items: [String], total: Int? = nil) -> String {
        let totalJSON = total.map { #","totalSize":\#($0)"# } ?? ""
        return #"{"MediaContainer":{"size":\#(items.count)\#(totalJSON),"Metadata":[\#(items.joined(separator: ","))]}}"#
    }

    /// Library 4's items: 501 (a poster that 404s), 502 (too large), 503 (a transport error), 504, 505, and 506 with an
    /// outside URL as its thumb (never asked for).
    static func server() -> FakePlexServer {
        let server = FakePlexServer()
        server.on("GET \(F.host)/library/sections", json: sections)
        server.on("GET \(F.host)/library/sections/1/all", json: page([item(101), item(102), item(103)]))
        server.on("GET \(F.host)/library/sections/4/all",
                  json: page([item(501), item(502), item(503), item(504), item(505),
                              item(506, thumb: "http://elsewhere.example/poster.jpg")]))
        // For the probe's own scan when the screen opens.
        server.on("GET \(F.host)/library/sections/2/all", json: page([]))
        return server
    }

    /// A small real JPEG.
    nonisolated static let jpeg: Data = {
        let context = CGContext(data: nil, width: 20, height: 30, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        context.setFillColor(CGColor(red: 0.2, green: 0.4, blue: 0.8, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 20, height: 30))
        let image = context.makeImage()!
        let data = NSMutableData()
        let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, image, nil)
        CGImageDestinationFinalize(destination)
        return data as Data
    }()

    /// A small real PNG (step 4.2a: never decoded as a poster).
    nonisolated static let png: Data = {
        let context = CGContext(data: nil, width: 20, height: 30, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(CGColor(red: 0.8, green: 0.4, blue: 0.2, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 20, height: 30))
        let data = NSMutableData()
        let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, context.makeImage()!, nil)
        CGImageDestinationFinalize(destination)
        return data as Data
    }()

    /// Records every request; answers by the thumb's rating key; tracks how many run at once.
    nonisolated final class FakeImages: @unchecked Sendable {
        private let lock = NSLock()
        private var log: [URLRequest] = []
        private var inFlight = 0
        private(set) var maxInFlight = 0
        var delay: Duration = .milliseconds(2)

        var requests: [URLRequest] { lock.withLock { log } }

        var fetch: PlexProbeImages.Fetch {
            { [self] request, maxBytes in
                lock.withLock {
                    log.append(request)
                    inFlight += 1
                    maxInFlight = max(maxInFlight, inFlight)
                }
                defer { lock.withLock { inFlight -= 1 } }
                try await Task.sleep(for: delay)
                let thumb = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?
                    .queryItems?.first { $0.name == "url" }?.value ?? ""
                if thumb.contains("/501/") { return I.FetchResult(status: 404, data: Data()) }
                if thumb.contains("/502/") { return I.FetchResult(status: 200, data: Data(), tooLarge: true) }
                if thumb.contains("/503/") { throw URLError(.timedOut) }
                #expect(maxBytes == I.maxImageBytes)
                return I.FetchResult(status: 200, data: PlexProbeImagesTests.jpeg)
            }
        }

        func resetMax() { lock.withLock { maxInFlight = 0 } }
    }

    private func temporaryStorage() -> (I.Storage, URL) {
        let directory = FileManager.default.temporaryDirectory.appending(path: "PlexProbeImagesTests-\(UUID().uuidString)")
        let storage = I.Storage(folder: directory.appending(path: "ProbePosters"),
                                resultsURL: directory.appending(path: "probe").appending(path: I.resultsFileName))
        return (storage, directory)
    }

    // MARK: Requests

    @Test func posterURLAsksForTheGridSizeAsJPEGWithoutTheToken() {
        let url = I.posterURL(server: F.server, thumb: "/library/metadata/7/thumb/1700000000",
                              size: I.PixelSize(width: 432, height: 648))
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)!.queryItems!
        func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
        #expect(url.host() == F.host)
        #expect(url.path() == "/photo/:/transcode")
        #expect(value("width") == "432")
        #expect(value("height") == "648")
        #expect(value("format") == "jpg")
        #expect(value("minSize") == "1")
        #expect(value("url") == "/library/metadata/7/thumb/1700000000")
        #expect(!url.absoluteString.contains(F.token))
    }

    @Test func posterRequestCarriesTheTokenInTheHeaderOnly() {
        let request = I.posterRequest(server: F.server, token: F.token, F.client, thumb: "/library/metadata/7/thumb/1",
                                      size: I.PixelSize(width: 10, height: 15))
        #expect(request.httpMethod == "GET")
        #expect(request.value(forHTTPHeaderField: "X-Plex-Token") == F.token)
        #expect(request.value(forHTTPHeaderField: "Accept") == "image/jpeg")
        #expect(!(request.url?.absoluteString.contains(F.token) ?? true))
        #expect(request.url?.scheme == "https")
    }

    @Test func fileNamesAreTheURLsSHA256() {
        let url = URL(string: "https://pms.example:32400/photo/:/transcode?width=1")!
        let name = I.fileName(for: url)
        #expect(name.hasSuffix(".jpg"))
        #expect(name.count == 64 + 4)
        #expect(name == I.fileName(for: url))
        #expect(!name.contains("pms"))
    }

    /// Step 4.2a (Pending approvals 15): only the shape of Plex's item art, `/library/metadata/<n>/thumb|art/<n>`.
    @Test func onlyPlexItemArtPathsAreUsedAsThumbs() {
        #expect(I.isUsableThumb("/library/metadata/101/thumb/1700000000"))
        #expect(I.isUsableThumb("/library/metadata/500/art/1"))
        #expect(!I.isUsableThumb("http://elsewhere.example/poster.jpg"))
        #expect(!I.isUsableThumb("//elsewhere.example/poster.jpg"))
        #expect(!I.isUsableThumb("library/metadata/1/thumb/2"))
        #expect(!I.isUsableThumb("/a b"))
        #expect(!I.isUsableThumb(""))
        #expect(!I.isUsableThumb("/" + String(repeating: "a", count: 600)))
        #expect(!I.isUsableThumb("/library/../system/prefs"))
        #expect(!I.isUsableThumb("/library/metadata/1/.."))
        #expect(!I.isUsableThumb("/library/metadata/1/thumb/../../../:/prefs"))
        #expect(!I.isUsableThumb("/library/metadata/1/thumb..jpg"))
        // Another path on the server, even a harmless-looking one.
        #expect(!I.isUsableThumb("/:/prefs"))
        #expect(!I.isUsableThumb("/library/sections/1/all"))
        #expect(!I.isUsableThumb("/library/metadata/1/thumb"))
        #expect(!I.isUsableThumb("/library/metadata/1/thumb/"))
        #expect(!I.isUsableThumb("/library/metadata/1/thumb/2/3"))
        #expect(!I.isUsableThumb("/library/metadata/x/thumb/2"))
        #expect(!I.isUsableThumb("/library/metadata/1/poster/2"))
        #expect(!I.isUsableThumb("/library/metadata//thumb/2"))
        #expect(!I.isUsableThumb("/LIBRARY/metadata/1/thumb/2"))
        // No query, fragment, scheme, port, backslash, percent-encoding or non-ASCII digit.
        #expect(!I.isUsableThumb("/library/metadata/1/thumb/2?url=..%2Fx"))
        #expect(!I.isUsableThumb("/photo/:/transcode?url=/library/metadata/1/art/2&width=10#x"))
        #expect(!I.isUsableThumb("/library/metadata/1/thumb/2#x"))
        #expect(!I.isUsableThumb("/library/metadata/1/thumb/2%2F"))
        #expect(!I.isUsableThumb("/library/metadata/1\\thumb/2"))
        #expect(!I.isUsableThumb("/library/metadata/1/thumb/2\n"))
        #expect(!I.isUsableThumb("/library/metadata/\u{0663}/thumb/2"))
        #expect(!I.isUsableThumb("/library/metadata/1\u{0301}/thumb/2"))
        #expect(!I.isUsableThumb("/library/metadata/1234567890123/thumb/2"))
    }

    /// Step 4.2a: items whose thumb isn't item art are counted and never requested, in a whole run.
    @Test func unusablePosterPathsAreCountedAndNeverRequested() async throws {
        let server = FakePlexServer()
        server.on("GET \(F.host)/library/sections", json: Self.sections)
        server.on("GET \(F.host)/library/sections/1/all", json: Self.page([Self.item(101)]))
        server.on("GET \(F.host)/library/sections/4/all", json: Self.page([
            Self.item(504), Self.item(505),
            Self.item(507, thumb: "/:/prefs"),
            Self.item(508, thumb: "/library/metadata/508/thumb/1?url=x"),
            Self.item(509, thumb: "/library/metadata/1/thumb/../../../system"),
            Self.item(510, thumb: "http://elsewhere.example/poster.jpg"),
        ]))
        let images = FakeImages()
        let (storage, directory) = temporaryStorage()
        defer { try? FileManager.default.removeItem(at: directory) }
        let report = try await I.run(network: server.network, fetch: images.fetch, server: F.server, token: F.token,
                                     client: F.client, pixelScale: 2, storage: storage)
        #expect(report.items == 6)
        #expect(report.itemsWithPoster == 2)
        #expect(report.unusablePosterPaths == 4)
        #expect(images.requests.count == 2 * report.passes.count)
        for request in images.requests {
            let thumb = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?
                .queryItems?.first { $0.name == "url" }?.value ?? ""
            #expect(I.isUsableThumb(thumb))
            #expect(thumb.hasPrefix("/library/metadata/504/") || thumb.hasPrefix("/library/metadata/505/"))
        }
        let text = String(decoding: try Data(contentsOf: storage.resultsURL), as: UTF8.self)
        #expect(text.contains("\"unusablePosterPaths\" : 4"))
    }

    /// Step 4.2a: a pass given a poster with an unusable thumb never requests it; it's the failure `badPath`.
    @Test func aPassNeverRequestsAnUnusableThumb() async throws {
        let images = FakeImages()
        let posters = [I.Poster(ratingKey: "1", thumb: "/library/metadata/701/thumb/1"),
                       I.Poster(ratingKey: "2", thumb: "/:/prefs"),
                       I.Poster(ratingKey: "3", thumb: "/library/metadata/703/thumb/1?x=1")]
        let (pass, _) = try await I.fetchPass(posters: posters, concurrency: 2, warm: false,
                                              size: I.PixelSize(width: 10, height: 15), fetch: images.fetch,
                                              server: F.server, token: F.token, client: F.client, folder: nil,
                                              progress: nil)
        #expect(images.requests.count == 1)
        #expect(pass.requests == 1)
        #expect(pass.ok == 1)
        #expect(pass.failures == ["badPath": 2])
    }

    // MARK: Cache names and JPEG only (step 4.2a)

    @Test func cacheNamesAreExactlyTheURLsSHA256() {
        let good = I.fileName(for: URL(string: "https://pms.example:32400/photo/:/transcode?width=1")!)
        #expect(I.isCacheFileName(good))
        let hex = String(repeating: "0123456789abcdef", count: 4)
        #expect(I.isCacheFileName(hex + ".jpg"))
        #expect(!I.isCacheFileName(hex.uppercased() + ".jpg"))
        #expect(!I.isCacheFileName(hex))
        #expect(!I.isCacheFileName(hex + ".png"))
        #expect(!I.isCacheFileName(hex + "0.jpg"))
        #expect(!I.isCacheFileName(String(hex.dropLast()) + ".jpg"))
        #expect(!I.isCacheFileName(String(hex.dropLast()) + "g.jpg"))
        #expect(!I.isCacheFileName("../" + String(hex.dropFirst(3)) + ".jpg"))
        #expect(!I.isCacheFileName("/" + String(hex.dropFirst()) + ".jpg"))
        #expect(!I.isCacheFileName(String(hex.dropLast()) + "\u{0301}.jpg"))
        #expect(!I.isCacheFileName(I.manifestFileName))
        #expect(!I.isCacheFileName(""))
    }

    @Test func aManifestsBadNamesAreIgnoredAndCounted() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "PlexProbeImagesTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let good = String(repeating: "ab", count: 32) + ".jpg"
        let names = [good, "../../outside.jpg", "/etc/hosts", "poster.jpg", I.manifestFileName, good]
        try I.writeManifest(names, size: I.PixelSize(width: 10, height: 15), folder: folder)
        let manifest = try #require(I.readManifest(folder: folder))
        #expect(manifest.files == [good, good])
        #expect(manifest.ignoredFiles == 4)
        // The count is never written back.
        let text = String(decoding: try Data(contentsOf: folder.appending(path: I.manifestFileName)), as: UTF8.self)
        #expect(!text.contains("ignoredFiles"))
    }

    @Test func onlyJPEGIsDecoded() {
        #expect(I.isJPEG(Self.jpeg))
        #expect(I.thumbnail(Self.jpeg, maxPixelSize: 30) != nil)
        #expect(I.fullDecode(Self.jpeg) != nil)
        // ImageIO would decode a PNG; the probe doesn't.
        #expect(CGImageSourceCreateWithData(Self.png as CFData, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) } != nil)
        #expect(!I.isJPEG(Self.png))
        #expect(I.thumbnail(Self.png, maxPixelSize: 30) == nil)
        #expect(I.fullDecode(Self.png) == nil)
        // JPEG's first bytes on another format aren't enough.
        let disguised = Data([0xFF, 0xD8, 0xFF]) + Self.png
        #expect(!I.isJPEG(disguised))
        #expect(I.fullDecode(disguised) == nil)
        // Nor is a JPEG body without them.
        #expect(!I.isJPEG(Self.jpeg.dropFirst(2)))
        #expect(!I.isJPEG(Data()))
    }

    @Test func theDecodeSkipsBadNamesAndFilesThatArentJPEG() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "PlexProbeImagesTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let jpegName = String(repeating: "1", count: 64) + ".jpg"
        let pngName = String(repeating: "2", count: 64) + ".jpg"
        try Self.jpeg.write(to: folder.appending(path: jpegName))
        try Self.png.write(to: folder.appending(path: pngName))
        // A real JPEG under a name that isn't the cache's: never opened.
        try Self.jpeg.write(to: folder.appending(path: "poster.jpg"))
        let decode = try await I.decodeAll([jpegName, pngName, "poster.jpg"], folder: folder,
                                           size: I.PixelSize(width: 20, height: 30), progress: nil)
        #expect(decode.files == 3)
        #expect(decode.skippedNotJPEG == 1)
        #expect(decode.skippedBadName == 1)
        #expect(decode.thumbnail.failed == 0 && decode.full.failed == 0)
        #expect(decode.full.decodedBytesTotal == decode.full.decodedBytesP50)
    }

    // MARK: The live fetch (QA M1), over a session built like the live one with a stub protocol

    /// Answers by path: `/big…` a body over the cap with no Content-Length; `/redirect…` a 302; `/slow…` one chunk,
    /// then nothing until stopped; `/ok…` a small 200. Counts requests by path.
    nonisolated final class StubProtocol: URLProtocol, @unchecked Sendable {
        nonisolated(unsafe) private static var counts: [String: Int] = [:]
        nonisolated(unsafe) private static var stopped: Set<String> = []
        private static let lock = NSLock()

        static func count(_ path: String) -> Int { lock.withLock { counts[path] ?? 0 } }
        static func wasStopped(_ path: String) -> Bool { lock.withLock { stopped.contains(path) } }

        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

        override func startLoading() {
            let url = request.url!
            let path = url.path()
            Self.lock.withLock { Self.counts[path, default: 0] += 1 }
            func response(_ status: Int, _ headers: [String: String]) -> HTTPURLResponse {
                HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!
            }
            if path.hasPrefix("/big") {
                client?.urlProtocol(self, didReceive: response(200, ["Content-Type": "image/jpeg"]),
                                    cacheStoragePolicy: .notAllowed)
                for _ in 0..<10 { client?.urlProtocol(self, didLoad: Data(repeating: 7, count: 500)) }
                client?.urlProtocolDidFinishLoading(self)
            } else if path.hasPrefix("/redirect") {
                let target = URL(string: "https://\(url.host()!)/target\(path)")!
                let redirect = response(302, ["Location": target.absoluteString])
                client?.urlProtocol(self, wasRedirectedTo: URLRequest(url: target), redirectResponse: redirect)
                client?.urlProtocol(self, didReceive: redirect, cacheStoragePolicy: .notAllowed)
                client?.urlProtocolDidFinishLoading(self)
            } else if path.hasPrefix("/slow") {
                client?.urlProtocol(self, didReceive: response(200, ["Content-Length": "100000"]),
                                    cacheStoragePolicy: .notAllowed)
                client?.urlProtocol(self, didLoad: Data(repeating: 7, count: 100))
            } else {
                client?.urlProtocol(self, didReceive: response(200, [:]), cacheStoragePolicy: .notAllowed)
                client?.urlProtocol(self, didLoad: Data("poster".utf8))
                client?.urlProtocolDidFinishLoading(self)
            }
        }

        override func stopLoading() {
            let path = request.url?.path() ?? ""
            Self.lock.withLock { _ = Self.stopped.insert(path) }
        }
    }

    private func stubFetch() -> I.Fetch {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubProtocol.self]
        return I.makeFetch(session: I.makeSession(configuration: configuration))
    }

    private func stubRequest(_ path: String) -> URLRequest {
        var request = URLRequest(url: URL(string: "https://\(F.host)\(path)")!)
        request.setValue(F.token, forHTTPHeaderField: "X-Plex-Token")
        return request
    }

    @Test func liveFetchAnswersASmallBody() async throws {
        let result = try await stubFetch()(stubRequest("/ok-\(UUID().uuidString)"), 1_000)
        #expect(result == I.FetchResult(status: 200, data: Data("poster".utf8)))
    }

    @Test func liveFetchStopsABodyOverTheCapWithoutContentLength() async throws {
        let result = try await stubFetch()(stubRequest("/big-\(UUID().uuidString)"), 1_000)
        #expect(result.tooLarge)
        #expect(result.data.isEmpty)
        #expect(result.status == 200)
    }

    @Test func liveFetchRefusesARedirect() async throws {
        let path = "/redirect-\(UUID().uuidString)"
        let result = try await stubFetch()(stubRequest(path), 1_000)
        #expect(result.status == 302)
        #expect(!result.tooLarge)
        #expect(StubProtocol.count(path) == 1)
        #expect(StubProtocol.count("/target\(path)") == 0)
    }

    @Test func liveFetchSendsNothingOverHTTP() async {
        let path = "/ok-\(UUID().uuidString)"
        var request = stubRequest(path)
        request.url = URL(string: "http://\(F.host)\(path)")
        await #expect(throws: URLError(.unsupportedURL)) {
            _ = try await stubFetch()(request, 1_000)
        }
        #expect(StubProtocol.count(path) == 0)
    }

    @Test func liveFetchCancelledMidBodyThrows() async throws {
        let path = "/slow-\(UUID().uuidString)"
        let fetch = stubFetch()
        let request = stubRequest(path)
        let task = Task { try await fetch(request, 1_000_000) }
        for _ in 0..<500 where StubProtocol.count(path) == 0 { try await Task.sleep(for: .milliseconds(10)) }
        try await Task.sleep(for: .milliseconds(50))
        task.cancel()
        let outcome = await task.result
        #expect(throws: (any Error).self) { try outcome.get() }
        if case .failure(let error) = outcome { #expect((error as? URLError)?.code == .cancelled) }
        for _ in 0..<500 where !StubProtocol.wasStopped(path) { try await Task.sleep(for: .milliseconds(10)) }
        #expect(StubProtocol.wasStopped(path))
    }

    // MARK: Sizes and numbers

    @Test func sizesAreTheGridsCellAtThePixelScaleThenFresh() {
        let grid = I.gridPixelSize(scale: 2)
        #expect(grid == I.PixelSize(width: 432, height: 648))
        #expect(I.passSizes(grid: grid) == [grid, I.PixelSize(width: 648, height: 972), I.PixelSize(width: 972, height: 1458)])
        #expect(I.gridPixelSize(scale: 0) == I.PixelSize(width: 216, height: 324))
        #expect(I.gridPixelSize(scale: 1.575) == I.PixelSize(width: 340, height: 510))
    }

    @Test func percentilesAreNearestRank() {
        let values = (1...100).map(Double.init)
        #expect(I.percentile(values, 50) == 50)
        #expect(I.percentile(values, 95) == 95)
        #expect(I.percentile(values, 99) == 99)
        #expect(I.percentile([], 50) == 0)
        #expect(I.percentile([7], 99) == 7)
        let bytes = I.ByteSummary([10, 20, 30])
        #expect(bytes.p50 == 20 && bytes.p95 == 30 && bytes.total == 60)
    }

    // MARK: The library

    @Test func theLargestMovieLibraryWinsAndShowsAreSkipped() async throws {
        let server = Self.server()
        let library = try await I.largestMovieLibrary(network: server.network, server: F.server, token: F.token,
                                                      client: F.client)
        #expect(library.movieLibraries == 2)
        #expect(library.items == 6)
        // 506's outside URL isn't a poster to ask for.
        #expect(library.posters.map(\.ratingKey) == ["501", "502", "503", "504", "505"])
        #expect(!library.capped)
        #expect(server.count("GET \(F.host)/library/sections/2/all") == 0)
        #expect(server.count("GET \(F.host)/library/sections/1/all") == 1)
    }

    @Test func theLibraryStopsAtMaxItems() async throws {
        let server = FakePlexServer()
        server.on("GET \(F.host)/library/sections", json: Self.sections)
        server.on("GET \(F.host)/library/sections/1/all", json: Self.page([Self.item(1)]))
        server.on("GET \(F.host)/library/sections/4/all", json: Self.page((1...4).map { Self.item(400 + $0) }, total: 9))
        let library = try await I.largestMovieLibrary(network: server.network, server: F.server, token: F.token,
                                                      client: F.client, maxItems: 3)
        #expect(library.items == 3)
        #expect(library.posters.count == 3)
        #expect(library.capped)
    }

    @Test func aRefusedLibraryIsUnauthorized() async {
        let server = FakePlexServer()
        server.on("GET \(F.host)/library/sections", status: 401, json: "{}")
        await #expect(throws: PlexProbeCatalog.ScanError.unauthorized) {
            _ = try await I.largestMovieLibrary(network: server.network, server: F.server, token: F.token, client: F.client)
        }
    }

    // MARK: The run

    @Test func aRunMeasuresEveryPassDecodesAndSavesEveryNumber() async throws {
        let server = Self.server()
        let images = FakeImages()
        let (storage, directory) = temporaryStorage()
        defer { try? FileManager.default.removeItem(at: directory) }
        let report = try await I.run(network: server.network, fetch: images.fetch, server: F.server, token: F.token,
                                     client: F.client, pixelScale: 2, storage: storage)

        // 4, 8 and 16 at a time, each cold on a fresh size and warm on the same.
        #expect(report.passes.map(\.concurrency) == [4, 4, 8, 8, 16, 16])
        #expect(report.passes.map(\.temperature) == ["cold", "warm", "cold", "warm", "cold", "warm"])
        let grid = I.PixelSize(width: 432, height: 648)
        #expect(report.gridSize == grid)
        // Step 4.4: the first run (no images.json yet) is run 1: each size 2 × 3 pixels larger than `passSizes`.
        let kept = I.PixelSize(width: 434, height: 651)
        let sizes = [kept, I.PixelSize(width: 650, height: 975), I.PixelSize(width: 974, height: 1461)]
        #expect(report.run == 1)
        #expect(report.coldSizes == sizes)
        #expect(report.passes.map(\.size) == [sizes[0], sizes[0], sizes[1], sizes[1], sizes[2], sizes[2]])
        for pass in report.passes {
            #expect(pass.requests == 5)
            #expect(pass.ok == 2)
            #expect(pass.failures == ["404": 1, "tooLarge": 1, "transport": 1])
            #expect(pass.bytes.total == 2 * Self.jpeg.count)
            #expect(pass.bytes.p50 == Self.jpeg.count)
            #expect(pass.responseMilliseconds.p50 > 0)
        }
        #expect(report.items == 6)
        #expect(report.itemsWithPoster == 5)
        #expect(images.requests.count == 30)

        // Every request: https to the server, the token in the header, never in the URL.
        for request in images.requests {
            #expect(request.url?.host() == F.host)
            #expect(request.url?.scheme == "https")
            #expect(request.value(forHTTPHeaderField: "X-Plex-Token") == F.token)
            #expect(!(request.url?.absoluteString.contains(F.token) ?? true))
        }

        // Only the first cold size is kept: two files, named by their URLs, listed in library order.
        let folder = try #require(storage.folder)
        let manifest = try #require(I.readManifest(folder: folder))
        let expected = ["504", "505"].map {
            I.fileName(for: I.posterURL(server: F.server, thumb: "/library/metadata/\($0)/thumb/1700000000", size: kept))
        }
        #expect(manifest.size == kept)
        #expect(manifest.files == expected)
        let onDisk = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".jpg") }
        #expect(Set(onDisk) == Set(expected))

        // Both decodes, every file.
        let decode = try #require(report.decode)
        #expect(decode.files == 2)
        #expect(decode.thumbnail.failed == 0 && decode.full.failed == 0)
        #expect(decode.full.decodedBytesP50 >= 20 * 30 * 4)
        #expect(decode.thumbnail.decodedBytesMax > 0)
        #expect(decode.thumbnail.milliseconds.p99 >= decode.thumbnail.milliseconds.p50)

        // images.json holds the same numbers, 0600 in a 0700 folder, and no token, host or thumb path.
        let data = try Data(contentsOf: storage.resultsURL)
        var saved = try PlexProbeResults.decoder().decode(I.Report.self, from: data)
        saved.date = report.date
        #expect(saved == report)
        let text = String(decoding: data, as: UTF8.self)
        for key in ["passes", "responseMilliseconds", "p50", "p95", "p99", "bytes", "total", "failures", "decode",
                    "thumbnail", "full", "decodedBytesP50", "wallSeconds", "gridSize", "pixelScale", "run", "coldSizes"] {
            #expect(text.contains("\"\(key)\""), "images.json lacks \(key)")
        }
        #expect(!text.contains(F.token))
        #expect(!text.contains(F.host))
        #expect(!text.contains("/library/metadata"))
        #expect(!text.contains("Film"))
        let fileMode = try FileManager.default.attributesOfItem(atPath: storage.resultsURL.path)[.posixPermissions] as? Int
        let folderMode = try FileManager.default.attributesOfItem(
            atPath: storage.resultsURL.deletingLastPathComponent().path)[.posixPermissions] as? Int
        #expect(fileMode == 0o600)
        #expect(folderMode == 0o700)

        // QA M2: the poster folder 0700, its posters and posters.json 0600.
        func mode(_ url: URL) throws -> Int? {
            try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? Int
        }
        #expect(try mode(folder) == 0o700)
        #expect(try mode(folder.appending(path: I.manifestFileName)) == 0o600)
        for name in expected { #expect(try mode(folder.appending(path: name)) == 0o600) }
        // QA m6: the first run's grid size was new.
        #expect(!report.gridSizeSeenBefore)
        #expect(text.contains("\"gridSizeSeenBefore\""))
    }

    /// Step 4.4: each run asks for sizes no earlier run asked for, keeps only its own posters, and says so.
    @Test func eachRunUsesFreshColdSizes() async throws {
        let server = Self.server()
        let (storage, directory) = temporaryStorage()
        defer { try? FileManager.default.removeItem(at: directory) }
        let folder = try #require(storage.folder)
        func posters() throws -> Set<String> {
            Set(try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".jpg") })
        }
        let first = try await I.run(network: server.network, fetch: FakeImages().fetch, server: F.server, token: F.token,
                                    client: F.client, pixelScale: 2, storage: storage)
        let firstPosters = try posters()
        let second = try await I.run(network: server.network, fetch: FakeImages().fetch, server: F.server, token: F.token,
                                     client: F.client, pixelScale: 2, storage: storage)
        #expect(first.run == 1 && second.run == 2)
        #expect(Set(first.coldSizes ?? []).isDisjoint(with: second.coldSizes ?? []))
        #expect(!first.gridSizeSeenBefore && !second.gridSizeSeenBefore)
        // The folder holds the second run's posters only (other sizes, other names).
        let secondPosters = try posters()
        #expect(secondPosters.count == 2 && secondPosters.isDisjoint(with: firstPosters))
        #expect(try #require(I.readManifest(folder: folder)).size == second.coldSizes?.first)
    }

    @Test func theRunNumberAndColdSizesArePure() {
        let grid = I.PixelSize(width: 432, height: 648)
        #expect(I.nextRun(previousReport: nil) == 1)
        #expect(I.nextRun(previousReport: Data("not json".utf8)) == 1)
        // images.json from before step 4.4 (no run) was run 0.
        #expect(I.nextRun(previousReport: Data(#"{"version":1,"passes":[]}"#.utf8)) == 1)
        #expect(I.nextRun(previousReport: Data(#"{"run":4}"#.utf8)) == 5)
        // Fix round (security low): a tampered run number never traps and stays within 1…maxRun.
        #expect(I.nextRun(previousReport: Data("{\"run\":\(Int.max)}".utf8)) == Int.max % I.maxRun + 1)
        #expect(I.nextRun(previousReport: Data(#"{"run":-7}"#.utf8)) == 1)
        #expect(I.nextRun(previousReport: Data("{\"run\":\(Int.min)}".utf8)) == 1)
        #expect(I.nextRun(previousReport: Data(#"{"run":100000000}"#.utf8)) == 1)
        #expect(I.nextRun(previousReport: Data(#"{"run":1000}"#.utf8)) == 1)
        #expect(I.nextRun(previousReport: Data(#"{"run":999}"#.utf8)) == 1000)
        // coldSizes saturates: no overflow, and the largest poster stays bounded.
        let ceiling = I.PixelSize(width: 972 + 2 * I.maxRun, height: 1458 + 3 * I.maxRun)
        for run in [Int.min, -1, I.maxRun, I.maxRun + 1, 100_000_000, Int.max] {
            let sizes = I.coldSizes(grid: grid, run: run)
            #expect(sizes.allSatisfy { $0.width <= ceiling.width && $0.height <= ceiling.height && $0.width > 0 })
        }
        #expect(I.coldSizes(grid: grid, run: Int.max) == I.coldSizes(grid: grid, run: I.maxRun))
        #expect(I.coldSizes(grid: grid, run: 0) == I.passSizes(grid: grid))
        #expect(I.coldSizes(grid: grid, run: 2) == [I.PixelSize(width: 436, height: 654), I.PixelSize(width: 652, height: 978),
                                                    I.PixelSize(width: 976, height: 1464)])
        // No two of the first 50 runs share a size, and every size keeps the grid's 2:3.
        var seen = Set<I.PixelSize>()
        for run in 0..<50 {
            for size in I.coldSizes(grid: grid, run: run) {
                #expect(seen.insert(size).inserted, "run \(run) repeats \(size.text)")
                #expect(size.width * 3 == size.height * 2)
            }
        }
        // A link among the old names is removed, never followed; other names are never touched.
        let folder = FileManager.default.temporaryDirectory.appending(path: "probe-remove-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let target = folder.appending(path: "target.txt")
        try? Data("keep".utf8).write(to: target)
        let old = I.fileName(for: URL(string: "https://pms.example/old")!)
        let kept = I.fileName(for: URL(string: "https://pms.example/kept")!)
        try? FileManager.default.createSymbolicLink(at: folder.appending(path: old), withDestinationURL: target)
        try? Data().write(to: folder.appending(path: kept))
        I.removeFiles([old, kept, "target.txt"], keeping: [kept], folder: folder)
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: old).path))
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: kept).path))
        #expect(FileManager.default.fileExists(atPath: target.path))
    }

    @Test func aLinkInPlaceOfThePosterFolderIsReplacedNotFollowed() async throws {
        let server = Self.server()
        let (storage, directory) = temporaryStorage()
        defer { try? FileManager.default.removeItem(at: directory) }
        let folder = try #require(storage.folder)
        let elsewhere = directory.appending(path: "elsewhere")
        try FileManager.default.createDirectory(at: elsewhere, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: folder, withDestinationURL: elsewhere)
        _ = try await I.run(network: server.network, fetch: FakeImages().fetch, server: F.server, token: F.token,
                            client: F.client, pixelScale: 2, storage: storage)
        let attributes = try FileManager.default.attributesOfItem(atPath: folder.path)
        #expect(attributes[.type] as? FileAttributeType == .typeDirectory)
        #expect(attributes[.posixPermissions] as? Int == 0o700)
        #expect(try FileManager.default.contentsOfDirectory(atPath: elsewhere.path).isEmpty)
        #expect(I.readManifest(folder: folder)?.files.count == 2)
    }

    @Test func aFileInPlaceOfThePosterFolderIsRefusedAndAnOpenFolderIsClosed() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "PlexProbeImagesTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = directory.appending(path: "ProbePosters")
        try Data("x".utf8).write(to: file)
        #expect(throws: I.FolderError.notAFolder) { try I.preparePrivateFolder(file) }
        let open = directory.appending(path: "Open")
        try FileManager.default.createDirectory(at: open, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o755])
        try I.preparePrivateFolder(open)
        #expect(try FileManager.default.attributesOfItem(atPath: open.path)[.posixPermissions] as? Int == 0o700)
    }

    @Test func aPosterThatCantBeWrittenIsItsOwnFailureAndNotListed() async throws {
        let posters = (1...3).map { I.Poster(ratingKey: "\($0)", thumb: "/library/metadata/\($0 + 700)/thumb/1") }
        let missing = FileManager.default.temporaryDirectory.appending(path: "PlexProbeImagesTests-missing-\(UUID().uuidString)")
        let (pass, files) = try await I.fetchPass(posters: posters, concurrency: 2, warm: false,
                                                  size: I.PixelSize(width: 10, height: 15), fetch: FakeImages().fetch,
                                                  server: F.server, token: F.token, client: F.client, folder: missing,
                                                  progress: nil)
        #expect(pass.ok == 0)
        #expect(pass.failures == ["writeFailed": 3])
        #expect(pass.bytes.total == 0)
        #expect(files.isEmpty)
    }

    @Test func aPassNeverRunsMoreThanItsConcurrency() async throws {
        let images = FakeImages()
        images.delay = .milliseconds(5)
        let posters = (1...40).map { I.Poster(ratingKey: "\($0)", thumb: "/library/metadata/\($0 + 600)/thumb/1") }
        for concurrency in [4, 8] {
            images.resetMax()
            let (pass, files) = try await I.fetchPass(posters: posters, concurrency: concurrency, warm: false,
                                                      size: I.PixelSize(width: 10, height: 15), fetch: images.fetch,
                                                      server: F.server, token: F.token, client: F.client, folder: nil,
                                                      progress: nil)
            #expect(pass.ok == 40)
            #expect(files.isEmpty)
            #expect(images.maxInFlight <= concurrency)
            #expect(images.maxInFlight > 1)
        }
    }

    @Test func savingReplacesALinkRatherThanFollowingIt() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "PlexProbeImagesTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let target = directory.appending(path: "elsewhere.txt")
        try Data("keep".utf8).write(to: target)
        let url = directory.appending(path: I.resultsFileName)
        try FileManager.default.createSymbolicLink(at: url, withDestinationURL: target)
        let report = I.Report(date: Date(timeIntervalSince1970: 0), movieLibraries: 1, items: 0, itemsWithPoster: 0,
                              capped: false, pixelScale: 2, gridSize: I.PixelSize(width: 1, height: 1),
                              maxImageBytes: 1, passes: [], decode: nil, wallSeconds: 0)
        try I.save(report, to: url)
        #expect(try String(contentsOf: target, encoding: .utf8) == "keep")
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        #expect(attributes[.type] as? FileAttributeType == .typeRegular)
    }

    @Test func logLinesCarryNumbersOnly() {
        let pass = I.Pass(concurrency: 8, temperature: "cold", size: I.PixelSize(width: 648, height: 972), requests: 10,
                          ok: 9, failures: ["404": 1], responseMilliseconds: I.Percentiles([10, 20, 30]),
                          bytes: I.ByteSummary([100, 200]), wallSeconds: 1.25)
        let line = I.line(pass)
        #expect(line.contains("cold, 8 at a time, 648×972: 9 of 10 ok (404 ×1)"))
        #expect(line.contains("p50 20.0 / p95 30.0 / p99 30.0 ms"))
        #expect(!line.contains("http"))
    }

    // MARK: The probe screen

    private func makeModel(fetch: @escaping I.Fetch, storage: I.Storage) -> (PlexProbeModel, FakePlexServer) {
        let server = Self.server()
        let model = PlexProbeModel(environment: PlexProbeModel.Environment(
            server: { (F.server, F.token) }, client: F.client, network: server.network,
            makePlayer: { StubProbePlayer() }, posterFetch: fetch, posterStorage: storage, pixelScale: { 2 }))
        return (model, server)
    }

    @Test func menuOpensTheToolsAndPostersRunToTheEnd() async throws {
        let (storage, directory) = temporaryStorage()
        defer { try? FileManager.default.removeItem(at: directory) }
        let images = FakeImages()
        let (model, _) = makeModel(fetch: images.fetch, storage: storage)
        model.open()
        await model.loadTask?.value
        #expect(model.handle(.menu) == .handled)
        #expect(model.toolsOpen)
        #expect(model.tools.first == .posters)
        _ = model.handle(.select)
        #expect(!model.toolsOpen)
        #expect(model.isRunningPosters)
        #expect(model.posterProgress != nil)
        // Keys other than Back do nothing while it runs.
        #expect(model.handle(.down) == .handled)
        await model.posterTask?.value
        #expect(!model.isRunningPosters)
        #expect(model.posterProgress == nil)
        #expect(model.notice?.hasPrefix("Posters: 5 posters, 6 passes") == true)
        #expect(FileManager.default.fileExists(atPath: storage.resultsURL.path))
    }

    @Test func backStopsThePostersAndNothingIsSaved() async throws {
        let (storage, directory) = temporaryStorage()
        defer { try? FileManager.default.removeItem(at: directory) }
        let images = FakeImages()
        images.delay = .seconds(30)
        let (model, _) = makeModel(fetch: images.fetch, storage: storage)
        model.open()
        await model.loadTask?.value
        _ = model.handle(.menu)
        _ = model.handle(.select)
        let task = try #require(model.posterTask)
        // Back stops the run; it doesn't leave the probe.
        #expect(model.handle(.back) == .handled)
        #expect(!model.isRunningPosters)
        #expect(model.notice == "Posters stopped; nothing saved.")
        await task.value
        #expect(!FileManager.default.fileExists(atPath: storage.resultsURL.path))
        // Back again leaves.
        #expect(model.handle(.back) == .leave)
    }

    @Test func closingTheProbeStopsThePosters() async throws {
        let (storage, directory) = temporaryStorage()
        defer { try? FileManager.default.removeItem(at: directory) }
        let images = FakeImages()
        images.delay = .seconds(30)
        let (model, _) = makeModel(fetch: images.fetch, storage: storage)
        model.open()
        await model.loadTask?.value
        _ = model.handle(.menu)
        _ = model.handle(.select)
        let task = try #require(model.posterTask)
        model.close()
        #expect(!model.isRunningPosters)
        await task.value
        #expect(!FileManager.default.fileExists(atPath: storage.resultsURL.path))
    }

    @Test func backClosesTheToolsMenu() async {
        let (storage, _) = temporaryStorage()
        let (model, _) = makeModel(fetch: FakeImages().fetch, storage: storage)
        model.open()
        await model.loadTask?.value
        _ = model.handle(.menu)
        #expect(model.handle(.back) == .handled)
        #expect(!model.toolsOpen)
        #expect(!model.isRunningPosters)
    }
}
#endif
