#if MMTVL_DEV || DEBUG
import CoreGraphics
import CryptoKit
import Darwin
import Foundation
import ImageIO
import os
import UniformTypeIdentifiers

/// M17 step 3.1 (D62's numbers): poster fetch and decode times over the largest movie library (at most `maxItems`
/// items). Every poster comes through `PlexAPI.imageURL` at the grid's exact pixel size (`Grid`'s cell × the canvas
/// scale × the screen's backing scale), `format=jpg`, token in the header, redirects refused, at most `maxImageBytes`
/// a poster. One pass per concurrency in `concurrencies`, each on a size the server hasn't made yet (the grid's, then
/// `freshSizeFactor` times the previous: 1×, 1.5×, 2.25×) and then once more over the same size (warm). The grid's
/// size is written to `ProbePosters/` in this build's caches folder, named by the URL's SHA-256, with `posters.json`
/// (file names in library order, for step 3.2's grids); the other sizes are measured and dropped. Then every grid-size
/// file is decoded off the main actor, with `CGImageSourceCreateThumbnailAtIndex` and with a full decode. The numbers
/// go to `probe/images.json` and one log line each. Never in a file or log: the token, a URL, the server's host, a
/// title or a thumb path.
nonisolated enum PlexProbeImages {
    static let maxItems = 5_000
    static let concurrencies = [4, 8, 16]
    static let freshSizeFactor = 1.5
    /// Pending approvals 12 (no response cap): a poster at 2.25× the grid's 4K size is about 1 MB as JPEG; a body
    /// over this is stopped and counted as `tooLarge`.
    static let maxImageBytes = 4 * 1024 * 1024
    static let requestTimeout: TimeInterval = 20
    static let resultsFileName = "images.json"
    static let manifestFileName = "posters.json"
    static let folderName = "ProbePosters"
    /// A progress line at most this often (completions), plus the last one.
    static let progressEvery = 25

    /// The grids' layout (L21, step 3.2): 7 columns of 2:3 posters on the 1920 × 1080 canvas, in canvas points.
    enum Grid {
        static let columns = 7
        static let cellWidth: CGFloat = 216
        static let cellHeight: CGFloat = 324
        static let columnSpacing: CGFloat = 40
        static let rowSpacing: CGFloat = 48
    }

    struct PixelSize: Codable, Equatable, Hashable, Sendable {
        var width: Int
        var height: Int

        func scaled(by factor: Double) -> PixelSize {
            PixelSize(width: Int((Double(width) * factor).rounded()), height: Int((Double(height) * factor).rounded()))
        }

        var text: String { "\(width)×\(height)" }
    }

    /// `scale`: points to pixels for the canvas (`Theme.scale(for:)` × the screen's backing scale).
    static func gridPixelSize(scale: CGFloat) -> PixelSize {
        let scale = scale.isFinite && scale > 0 ? scale : 1
        return PixelSize(width: Int((Grid.cellWidth * scale).rounded()), height: Int((Grid.cellHeight * scale).rounded()))
    }

    /// The sizes of the cold passes, one per concurrency: the grid's, then each `freshSizeFactor` times the last.
    static func passSizes(grid: PixelSize, count: Int = concurrencies.count) -> [PixelSize] {
        (0..<count).map { grid.scaled(by: pow(freshSizeFactor, Double($0))) }
    }

    /// Step 4.4: the cold passes' sizes for run `run` (1, 2, … per `images.json`): `passSizes` each grown by
    /// `run × sizeStep` (2 wide, 3 high: the grid's 2:3), so a run never asks the server for a size an earlier run made
    /// (the TV session's second run was warm on the server's own cache). The first is the size kept for the grids.
    static func coldSizes(grid: PixelSize, run: Int, count: Int = concurrencies.count) -> [PixelSize] {
        // Security low (step 4.4 fix round): saturated to 0…maxRun, so no product overflows and a poster is never
        // asked for more than maxRun × sizeStep beyond `passSizes`.
        let run = min(max(run, 0), maxRun)
        return passSizes(grid: grid, count: count).map {
            PixelSize(width: $0.width + run * sizeStep.width, height: $0.height + run * sizeStep.height)
        }
    }

    /// Step 4.4: how much each run grows the cold sizes.
    static let sizeStep = PixelSize(width: 2, height: 3)
    /// Step 4.4 fix round: runs count 1…maxRun, then wrap to 1 (sizes then repeat, after a thousand runs).
    static let maxRun = 1_000

    /// Step 4.4: this run's number: the last `images.json`'s `run` + 1 (a file from before step 4.4, without `run`,
    /// counts as run 0; no file or an unreadable one: 1). Fix round: wraps within 1…maxRun, whatever the file says
    /// (a negative or `Int.max` can't trap).
    static func nextRun(previousReport data: Data?) -> Int {
        struct Previous: Decodable { var run: Int? }
        guard let data, let previous = try? JSONDecoder().decode(Previous.self, from: data) else { return 1 }
        let last = previous.run ?? 0
        guard last > 0 else { return 1 }
        return last % maxRun + 1
    }

    // MARK: Places

    /// `~/Library/Caches/<this build's bundle id>/ProbePosters/`.
    static var defaultFolder: URL? {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appending(path: AppVariant.cacheFolderName, directoryHint: .isDirectory)
            .appending(path: folderName, directoryHint: .isDirectory)
    }

    /// `<support folder>/probe/images.json`, beside `results.jsonl`.
    static var defaultResultsURL: URL {
        PlexProbeResults.defaultURL.deletingLastPathComponent().appending(path: resultsFileName)
    }

    // MARK: The library

    /// An item's poster: its rating key (for counting) and its `thumb` path. Never logged.
    struct Poster: Equatable, Sendable {
        var ratingKey: String
        var thumb: String
    }

    struct LibraryPage: Equatable, Sendable {
        var posters: [Poster]
        /// Items on the page, with a poster or not.
        var itemCount: Int
        var keys: [String]
        var totalSize: Int?
        /// Rating keys of items whose `thumb` isn't usable (`isUsableThumb`): skipped, counted.
        var unusableThumbKeys: [String] = []
    }

    /// A `thumb` the server is asked to transcode: exactly the shape of Plex's own item art,
    /// `/library/metadata/<digits>/thumb/<digits>` (or `/art/`), ASCII only. Step 4.2a (Pending approvals 15): L17's
    /// read-only rule shouldn't rest on the server's metadata naming a harmless path, so anything else (another path
    /// on the server, a query, `..`, a scheme or host) is never requested; the library counts it
    /// (`Library.unusableThumbs`).
    static func isUsableThumb(_ path: String) -> Bool {
        guard path.utf8.count <= 64,
              path.utf8.allSatisfy({ isASCIIDigit($0) || (0x61...0x7A).contains($0) || $0 == 0x2F }) else { return false }
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        func number(_ part: Substring) -> Bool { (1...12).contains(part.utf8.count) && part.utf8.allSatisfy(isASCIIDigit) }
        return parts.count == 6 && parts[0].isEmpty && parts[1] == "library" && parts[2] == "metadata"
            && number(parts[3]) && (parts[4] == "thumb" || parts[4] == "art") && number(parts[5])
    }

    private static func isASCIIDigit(_ byte: UInt8) -> Bool { (0x30...0x39).contains(byte) }

    private struct Envelope: Decodable {
        var MediaContainer: Container
        struct Container: Decodable {
            var items: [Row]
            var totalSize: Int?
            init(from decoder: Decoder) throws {
                let f = try PlexProbeFields(decoder)
                items = f.array("Metadata")
                totalSize = f.int("totalSize")
            }
        }
        struct Row: Decodable {
            var ratingKey: String?
            var thumb: String?
            init(from decoder: Decoder) throws {
                let f = try PlexProbeFields(decoder)
                ratingKey = f.string("ratingKey")
                thumb = f.string("thumb")
            }
        }
    }

    static func decodeLibraryPage(_ data: Data) throws -> LibraryPage {
        let container = try JSONDecoder().decode(Envelope.self, from: data).MediaContainer
        var posters: [Poster] = []
        var unusable: [String] = []
        for row in container.items {
            guard let key = row.ratingKey, let thumb = row.thumb else { continue }
            if isUsableThumb(thumb) { posters.append(Poster(ratingKey: key, thumb: thumb)) } else { unusable.append(key) }
        }
        return LibraryPage(posters: posters, itemCount: container.items.count,
                           keys: container.items.compactMap(\.ratingKey), totalSize: container.totalSize,
                           unusableThumbKeys: unusable)
    }

    struct Library: Equatable, Sendable {
        var movieLibraries: Int
        /// Items read from the largest (at most `maxItems`).
        var items: Int
        var posters: [Poster]
        /// The library has more items than were read.
        var capped: Bool
        /// Items (of those read) whose `thumb` isn't the shape of Plex's item art: never requested.
        var unusableThumbs = 0
    }

    /// Every movie library's items (at most `maxItems` each); the one with the most items wins.
    static func largestMovieLibrary(network: PlexNetwork, server: URL, token: String, client: PlexAPI.ClientInfo,
                                    maxItems: Int = maxItems) async throws -> Library {
        let sections = try PlexProbeAPI.decodeSections(
            try await fetch(network, PlexProbeAPI.sectionsRequest(server: server, token: token, client)))
        let movies = sections.filter { $0.type == "movie" && $0.key.map(PlexProbeAPI.isPlainKey) == true }
        var best = Library(movieLibraries: movies.count, items: 0, posters: [], capped: false)
        for section in movies {
            var start = 0
            var items = 0
            var posters: [Poster] = []
            var seen = Set<String>()
            var capped = false
            var unusable = 0
            while items < maxItems {
                try Task.checkCancellation()
                guard let request = PlexProbeAPI.sectionItemsRequest(server: server, token: token, client,
                                                                     sectionKey: section.key ?? "", type: .movie,
                                                                     start: start) else { break }
                let page = try decodeLibraryPage(try await fetch(network, request))
                // A server ignoring X-Plex-Container-Start repeats the page: stop at the first page with nothing new.
                let fresh = page.keys.filter { seen.insert($0).inserted }
                if page.itemCount == 0 || fresh.isEmpty { break }
                let room = maxItems - items
                let freshKeys = Set(fresh)
                let newPosters = page.posters.filter { freshKeys.contains($0.ratingKey) }
                items += min(fresh.count, room)
                posters += newPosters.prefix(room)
                unusable += min(page.unusableThumbKeys.filter(freshKeys.contains).count, room)
                start += page.itemCount
                if fresh.count > room { capped = true }
                if let total = page.totalSize {
                    if start >= total { break }
                    if items >= maxItems && total > items { capped = true }
                } else if page.itemCount < PlexProbeAPI.pageSize {
                    break
                }
            }
            if items > best.items {
                best = Library(movieLibraries: movies.count, items: items, posters: Array(posters.prefix(maxItems)),
                               capped: capped, unusableThumbs: unusable)
            }
        }
        return best
    }

    private static func fetch(_ network: PlexNetwork, _ request: URLRequest) async throws -> Data {
        let (data, code) = try await network.send(request)
        if code == 401 { throw PlexProbeCatalog.ScanError.unauthorized }
        guard (200..<300).contains(code) else { throw PlexProbeCatalog.ScanError.http(code) }
        return data
    }

    // MARK: Requests

    /// `PlexAPI.imageURL` plus `format=jpg`. No token.
    static func posterURL(server: URL, thumb: String, size: PixelSize) -> URL {
        let url = PlexAPI.imageURL(server: server, path: thumb, width: size.width, height: size.height)
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        components.percentEncodedQueryItems = (components.percentEncodedQueryItems ?? [])
            + [URLQueryItem(name: "format", value: "jpg")]
        return components.url!
    }

    /// The poster's GET: the token in `X-Plex-Token` (`PlexAPI.headers`), an image wanted.
    static func posterRequest(server: URL, token: String, _ client: PlexAPI.ClientInfo, thumb: String,
                              size: PixelSize) -> URLRequest {
        var request = URLRequest(url: posterURL(server: server, thumb: thumb, size: size))
        request.httpMethod = "GET"
        request.timeoutInterval = requestTimeout
        request.cachePolicy = .reloadIgnoringLocalCacheData
        for (name, value) in PlexAPI.headers(client, token: token) { request.setValue(value, forHTTPHeaderField: name) }
        request.setValue("image/jpeg", forHTTPHeaderField: "Accept")
        return request
    }

    /// The URL's SHA-256, hex, plus `.jpg` (no token or host in a file name).
    static func fileName(for url: URL) -> String {
        SHA256.hash(data: Data(url.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined() + ".jpg"
    }

    /// Step 4.2a (Pending approvals 15): exactly `fileName(for:)`'s shape, 64 lower-case hex characters and `.jpg`.
    /// Names read back from `posters.json` are checked with this before they are joined to the folder's path.
    static func isCacheFileName(_ name: String) -> Bool {
        let bytes = Array(name.utf8)
        guard bytes.count == 68, name.hasSuffix(".jpg") else { return false }
        return bytes.prefix(64).allSatisfy { isASCIIDigit($0) || (0x61...0x66).contains($0) }
    }

    // MARK: Fetching

    struct FetchResult: Equatable, Sendable {
        var status: Int
        var data: Data
        /// The body passed the cap (or `Content-Length` said it would): stopped, `data` empty.
        var tooLarge = false
    }

    /// GETs a poster: the status and body, the body at most `maxBytes`. Throws on transport errors.
    typealias Fetch = @Sendable (_ request: URLRequest, _ maxBytes: Int) async throws -> FetchResult

    /// URLSession, ephemeral, no cache, system trust, redirects refused, up to 16 connections to the server, https only.
    static let liveFetch: Fetch = makeFetch(session: makeSession())

    /// The fetch over `session` (QA M1: tests give a session built by `makeSession` with a stub protocol).
    static func makeFetch(session: URLSession) -> Fetch {
        { request, maxBytes in
            guard request.url?.scheme?.lowercased() == "https" else { throw URLError(.unsupportedURL) }
            let delegate = CappedBody(maxBytes: maxBytes)
            let task = session.dataTask(with: request)
            task.delegate = delegate
            return try await withTaskCancellationHandler {
                try await withCheckedThrowingContinuation { continuation in
                    delegate.start(task, continuation)
                }
            } onCancel: {
                task.cancel()
            }
        }
    }

    /// `configuration` is changed: no cache, `httpMaximumConnectionsPerHost` 16, the request timeout.
    static func makeSession(configuration: URLSessionConfiguration = .ephemeral) -> URLSession {
        configuration.httpMaximumConnectionsPerHost = concurrencies.max() ?? 16
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = requestTimeout
        return URLSession(configuration: configuration, delegate: PlexProbeNetwork.RefusesRedirects(), delegateQueue: nil)
    }

    /// One task's body, stopped past `maxBytes`.
    private final class CappedBody: NSObject, URLSessionDataDelegate, @unchecked Sendable {
        private let maxBytes: Int
        private let lock = NSLock()
        private var data = Data()
        private var status = 0
        private var tooLarge = false
        private var continuation: CheckedContinuation<FetchResult, Error>?

        init(maxBytes: Int) { self.maxBytes = maxBytes }

        func start(_ task: URLSessionDataTask, _ continuation: CheckedContinuation<FetchResult, Error>) {
            lock.withLock { self.continuation = continuation }
            task.resume()
        }

        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
            completionHandler(nil)
        }

        func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
                        completionHandler: @escaping @Sendable (URLSession.ResponseDisposition) -> Void) {
            let tooBig = lock.withLock {
                status = (response as? HTTPURLResponse)?.statusCode ?? 0
                if response.expectedContentLength > Int64(maxBytes) { tooLarge = true }
                return tooLarge
            }
            completionHandler(tooBig ? .cancel : .allow)
        }

        func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
            let stop = lock.withLock {
                guard !tooLarge else { return false }
                if self.data.count + data.count > maxBytes {
                    tooLarge = true
                    self.data = Data()
                    return true
                }
                self.data.append(data)
                return false
            }
            if stop { dataTask.cancel() }
        }

        func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
            let (continuation, result) = lock.withLock { () -> (CheckedContinuation<FetchResult, Error>?, Result<FetchResult, Error>) in
                let continuation = self.continuation
                self.continuation = nil
                if tooLarge { return (continuation, .success(FetchResult(status: status, data: Data(), tooLarge: true))) }
                if let error { return (continuation, .failure(error)) }
                return (continuation, .success(FetchResult(status: status, data: data)))
            }
            continuation?.resume(with: result)
        }
    }

    // MARK: Numbers

    /// Nearest rank over sorted values; 0 for none.
    static func percentile(_ sorted: [Double], _ p: Double) -> Double {
        guard !sorted.isEmpty else { return 0 }
        let rank = Int((p / 100 * Double(sorted.count)).rounded(.up))
        return sorted[min(max(rank, 1), sorted.count) - 1]
    }

    struct Percentiles: Codable, Equatable, Sendable {
        var p50: Double
        var p95: Double
        var p99: Double

        init(_ values: [Double]) {
            let sorted = values.sorted()
            p50 = (PlexProbeImages.percentile(sorted, 50) * 10).rounded() / 10
            p95 = (PlexProbeImages.percentile(sorted, 95) * 10).rounded() / 10
            p99 = (PlexProbeImages.percentile(sorted, 99) * 10).rounded() / 10
        }
    }

    struct ByteSummary: Codable, Equatable, Sendable {
        var p50: Int
        var p95: Int
        var total: Int

        init(_ values: [Int]) {
            let sorted = values.map(Double.init).sorted()
            p50 = Int(PlexProbeImages.percentile(sorted, 50))
            p95 = Int(PlexProbeImages.percentile(sorted, 95))
            total = values.reduce(0, +)
        }
    }

    /// One pass over the library.
    struct Pass: Codable, Equatable, Sendable {
        var concurrency: Int
        /// `cold` (a size the server hasn't made) or `warm` (the same size again).
        var temperature: String
        var size: PixelSize
        var requests: Int
        var ok: Int
        /// By status ("404"), or "tooLarge", "transport".
        var failures: [String: Int]
        /// Request to the body's end, every request answered (failures included).
        var responseMilliseconds: Percentiles
        /// Successful bodies only.
        var bytes: ByteSummary
        var wallSeconds: Double
    }

    struct DecodeWay: Codable, Equatable, Sendable {
        var milliseconds: Percentiles
        /// `bytesPerRow × height` of the decoded bitmap.
        var decodedBytesP50: Int
        var decodedBytesMax: Int
        var decodedBytesTotal: Int
        var failed: Int
    }

    struct Decode: Codable, Equatable, Sendable {
        var files: Int
        var thumbnail: DecodeWay
        var full: DecodeWay
        var wallSeconds: Double
        /// Step 4.2a: files that aren't JPEG (`isJPEG`), never decoded either way.
        var skippedNotJPEG = 0
        /// Step 4.2a: names that aren't the cache's (`isCacheFileName`), never opened.
        var skippedBadName = 0
    }

    /// `images.json`.
    struct Report: Codable, Equatable, Sendable {
        var version = 1
        var date: Date
        var movieLibraries: Int
        var items: Int
        var itemsWithPoster: Int
        /// Step 4.2a: items whose `thumb` isn't the shape of Plex's item art (`isUsableThumb`), never requested.
        var unusablePosterPaths = 0
        /// The library has more than `maxItems` items.
        var capped: Bool
        /// Points to pixels (canvas scale × backing scale) on the screen it ran on.
        var pixelScale: Double
        var gridSize: PixelSize
        /// QA m6: `posters.json` already listed this size when the run began, so the server had probably made these
        /// posters before and the first pass wasn't really cold. The findings report uses runs where this is false.
        /// Step 4.4: compared with the run's first cold size (`coldSizes[0]`), which changes every run, so normally false.
        var gridSizeSeenBefore = false
        var maxImageBytes: Int
        /// Step 4.4: this run's number (`nextRun`) and the cold passes' sizes it used (`coldSizes`; the first is the
        /// size kept for the grids, `posters.json`'s).
        var run: Int?
        var coldSizes: [PixelSize]?
        var passes: [Pass]
        var decode: Decode?
        /// From the first request to the last decode.
        var wallSeconds: Double
    }

    // MARK: The run

    struct Progress: Equatable, Sendable {
        enum Stage: Equatable, Sendable {
            case listing
            case fetching(concurrency: Int, warm: Bool, size: PixelSize)
            case decoding
        }
        var stage: Stage
        var done: Int
        var total: Int
    }

    /// What the run writes to and reads from.
    struct Storage: Sendable {
        /// The poster folder (nil: nothing kept on disk, no decode).
        var folder: URL?
        var resultsURL: URL

        static var live: Storage {
            Storage(folder: defaultFolder, resultsURL: defaultResultsURL)
        }
    }

    enum RunError: Error, Equatable {
        case noMovieLibrary
        case noPosters
    }

    /// The whole step: the library, the passes, the decode, `images.json`. Throws `CancellationError` when cancelled
    /// (nothing is written then), `PlexProbeCatalog.ScanError` when the library can't be read.
    @concurrent static func run(network: PlexNetwork, fetch: @escaping Fetch, server: URL, token: String, client: PlexAPI.ClientInfo,
                                pixelScale: Double, storage: Storage, maxItems: Int = maxItems,
                                now: @Sendable () -> Date = { Date() },
                                progress: (@Sendable (Progress) -> Void)? = nil) async throws -> Report {
        let clock = ContinuousClock()
        let began = clock.now
        let date = now()
        progress?(Progress(stage: .listing, done: 0, total: 0))
        let library = try await largestMovieLibrary(network: network, server: server, token: token, client: client,
                                                    maxItems: maxItems)
        guard library.movieLibraries > 0 else { throw RunError.noMovieLibrary }
        guard !library.posters.isEmpty else { throw RunError.noPosters }
        PlexProbeLog.logger.notice("""
            Probe posters: \(library.items) items in the largest of \(library.movieLibraries) movie libraries\
            \(library.capped ? " (capped)" : "", privacy: .public), \(library.posters.count) with a poster, \
            \(library.unusableThumbs) with a poster path not asked for
            """)
        let grid = gridPixelSize(scale: pixelScale)
        // Step 4.4: fresh sizes each run; the first is kept for the grids.
        let run = nextRun(previousReport: try? Data(contentsOf: storage.resultsURL))
        let sizes = coldSizes(grid: grid, run: run)
        let kept = sizes[0]
        var seenBefore = false
        var previousManifest: Manifest?
        if let folder = storage.folder {
            try preparePrivateFolder(folder)
            previousManifest = readManifest(folder: folder)
            seenBefore = previousManifest?.size == kept
        }
        PlexProbeLog.logger.notice("Probe posters: run \(run), cold sizes \(sizes.map(\.text).joined(separator: ", "), privacy: .public)")
        var passes: [Pass] = []
        var gridFiles: [String] = []
        for (concurrency, size) in zip(concurrencies, sizes) {
            for warm in [false, true] {
                let keeps = size == kept ? storage.folder : nil
                let (pass, files) = try await fetchPass(posters: library.posters, concurrency: concurrency, warm: warm,
                                                        size: size, fetch: fetch, server: server, token: token,
                                                        client: client, folder: keeps, progress: progress)
                passes.append(pass)
                PlexProbeLog.logger.notice("\(line(pass), privacy: .public)")
                if keeps != nil { gridFiles = files }
            }
        }
        var decode: Decode?
        if let folder = storage.folder {
            try writeManifest(gridFiles, size: kept, folder: folder)
            // Step 4.4: the last run's posters (another size, so other names) go; the folder holds one run's.
            if let previousManifest { removeFiles(previousManifest.files, keeping: Set(gridFiles), folder: folder) }
            decode = try await decodeAll(gridFiles, folder: folder, size: kept, progress: progress)
            if let decode {
                for (name, way) in [("thumbnail", decode.thumbnail), ("full", decode.full)] {
                    PlexProbeLog.logger.notice("\(line(name, way, files: decode.files), privacy: .public)")
                }
                if decode.skippedNotJPEG + decode.skippedBadName > 0 {
                    PlexProbeLog.logger.notice("Probe posters: decode skipped \(decode.skippedNotJPEG) not JPEG, \(decode.skippedBadName) with a bad name")
                }
            }
        }
        let report = Report(date: date, movieLibraries: library.movieLibraries, items: library.items,
                            itemsWithPoster: library.posters.count, unusablePosterPaths: library.unusableThumbs,
                            capped: library.capped, pixelScale: pixelScale,
                            gridSize: grid, gridSizeSeenBefore: seenBefore, maxImageBytes: maxImageBytes,
                            run: run, coldSizes: sizes, passes: passes, decode: decode,
                            wallSeconds: seconds(clock.now - began))
        try Task.checkCancellation()
        try save(report, to: storage.resultsURL)
        PlexProbeLog.logger.notice("Probe posters: whole library in \(String(format: "%.1f", report.wallSeconds), privacy: .public) s; saved to images.json")
        return report
    }

    private static func seconds(_ duration: Duration) -> Double {
        let (s, attoseconds) = duration.components
        return Double(s) + Double(attoseconds) / 1e18
    }

    private struct Sample: Sendable {
        var index: Int
        /// nil: a success.
        var failure: String?
        var milliseconds: Double
        var bytes: Int
        var file: String?
    }

    /// One pass, `concurrency` requests at a time. With `folder`, each body is written there. Returns the pass and the
    /// written file names in library order. A poster whose `thumb` isn't usable (`isUsableThumb`) is never requested:
    /// it's counted as the failure `badPath`, outside `requests` and the response times.
    static func fetchPass(posters allPosters: [Poster], concurrency: Int, warm: Bool, size: PixelSize, fetch: @escaping Fetch,
                          server: URL, token: String, client: PlexAPI.ClientInfo, folder: URL?,
                          progress: (@Sendable (Progress) -> Void)?) async throws -> (Pass, [String]) {
        let posters = allPosters.filter { isUsableThumb($0.thumb) }
        let badPaths = allPosters.count - posters.count
        let clock = ContinuousClock()
        let began = clock.now
        var samples: [Sample] = []
        samples.reserveCapacity(posters.count)
        progress?(Progress(stage: .fetching(concurrency: concurrency, warm: warm, size: size), done: 0, total: posters.count))
        await withTaskGroup(of: Sample.self) { group in
            var next = 0
            func addNext() -> Bool {
                guard !Task.isCancelled, next < posters.count else { return false }
                let index = next
                next += 1
                let request = posterRequest(server: server, token: token, client, thumb: posters[index].thumb, size: size)
                group.addTask {
                    let start = clock.now
                    do {
                        let result = try await fetch(request, maxImageBytes)
                        let milliseconds = seconds(clock.now - start) * 1000
                        if result.tooLarge {
                            return Sample(index: index, failure: "tooLarge", milliseconds: milliseconds, bytes: 0)
                        }
                        guard (200..<300).contains(result.status) else {
                            return Sample(index: index, failure: "\(result.status)", milliseconds: milliseconds, bytes: 0)
                        }
                        var file: String?
                        if let folder, let url = request.url {
                            let name = fileName(for: url)
                            // QA m5: a poster that couldn't be written (disk full) is its own failure, not in the
                            // manifest.
                            guard (try? writePrivateFile(result.data, to: folder.appending(path: name))) != nil else {
                                return Sample(index: index, failure: "writeFailed", milliseconds: milliseconds,
                                              bytes: 0)
                            }
                            file = name
                        }
                        return Sample(index: index, failure: nil, milliseconds: milliseconds, bytes: result.data.count,
                                      file: file)
                    } catch {
                        return Sample(index: index, failure: "transport", milliseconds: seconds(clock.now - start) * 1000,
                                      bytes: 0)
                    }
                }
                return true
            }
            for _ in 0..<max(concurrency, 1) where !addNext() { break }
            while let sample = await group.next() {
                samples.append(sample)
                if samples.count % progressEvery == 0 || samples.count == posters.count {
                    progress?(Progress(stage: .fetching(concurrency: concurrency, warm: warm, size: size),
                                       done: samples.count, total: posters.count))
                }
                if Task.isCancelled { group.cancelAll() } else { _ = addNext() }
            }
        }
        try Task.checkCancellation()
        let successes = samples.filter { $0.failure == nil }
        var failures: [String: Int] = [:]
        for sample in samples { if let failure = sample.failure { failures[failure, default: 0] += 1 } }
        if badPaths > 0 { failures["badPath"] = badPaths }
        let pass = Pass(concurrency: concurrency, temperature: warm ? "warm" : "cold", size: size, requests: samples.count,
                        ok: successes.count, failures: failures, responseMilliseconds: Percentiles(samples.map(\.milliseconds)),
                        bytes: ByteSummary(successes.map(\.bytes)), wallSeconds: seconds(clock.now - began))
        let files = samples.sorted { $0.index < $1.index }.compactMap(\.file)
        return (pass, files)
    }

    // MARK: Decoding

    /// Every file, one at a time: a thumbnail at the grid's size, then a full decode, each from a fresh image source.
    /// A name that isn't the cache's is never opened, and a file that isn't JPEG never decoded: each is counted
    /// (`skippedBadName`, `skippedNotJPEG`), not as a decode failure.
    static func decodeAll(_ files: [String], folder: URL, size: PixelSize,
                          progress: (@Sendable (Progress) -> Void)?) async throws -> Decode {
        let clock = ContinuousClock()
        let began = clock.now
        var thumbTimes: [Double] = [], fullTimes: [Double] = []
        var thumbBytes: [Int] = [], fullBytes: [Int] = []
        var thumbFailed = 0, fullFailed = 0
        var notJPEG = 0, badName = 0
        let maxPixel = max(size.width, size.height)
        progress?(Progress(stage: .decoding, done: 0, total: files.count))
        for (index, name) in files.enumerated() {
            try Task.checkCancellation()
            guard isCacheFileName(name) else {
                badName += 1
                continue
            }
            guard let data = try? Data(contentsOf: folder.appending(path: name)) else {
                thumbFailed += 1
                fullFailed += 1
                continue
            }
            guard isJPEG(data) else {
                notJPEG += 1
                continue
            }
            var start = clock.now
            if let image = thumbnail(data, maxPixelSize: maxPixel) {
                thumbTimes.append(seconds(clock.now - start) * 1000)
                thumbBytes.append(image.bytesPerRow * image.height)
            } else {
                thumbFailed += 1
            }
            start = clock.now
            if let image = fullDecode(data) {
                fullTimes.append(seconds(clock.now - start) * 1000)
                fullBytes.append(image.bytesPerRow * image.height)
            } else {
                fullFailed += 1
            }
            if (index + 1) % progressEvery == 0 || index + 1 == files.count {
                progress?(Progress(stage: .decoding, done: index + 1, total: files.count))
            }
        }
        func way(_ times: [Double], _ bytes: [Int], _ failed: Int) -> DecodeWay {
            let sorted = bytes.map(Double.init).sorted()
            return DecodeWay(milliseconds: Percentiles(times), decodedBytesP50: Int(percentile(sorted, 50)),
                             decodedBytesMax: bytes.max() ?? 0, decodedBytesTotal: bytes.reduce(0, +), failed: failed)
        }
        return Decode(files: files.count, thumbnail: way(thumbTimes, thumbBytes, thumbFailed),
                      full: way(fullTimes, fullBytes, fullFailed), wallSeconds: seconds(clock.now - began),
                      skippedNotJPEG: notJPEG, skippedBadName: badName)
    }

    /// Step 4.2a (Pending approvals 15): posters are asked for as JPEG, so only JPEG is decoded, whatever the server
    /// sent: the SOI marker (`FF D8 FF`), ImageIO's own reading of the type, `public.jpeg`, and a JPEG header it can
    /// read (a pixel size). ImageIO calls anything starting with the marker `public.jpeg`, so the header is what
    /// turns away another format behind JPEG's first bytes.
    static func isJPEG(_ data: Data) -> Bool { jpegSource(data) != nil }

    /// An image source over `data`, only when it's a JPEG (`isJPEG`).
    private static func jpegSource(_ data: Data) -> CGImageSource? {
        guard data.starts(with: [0xFF, 0xD8, 0xFF]),
              let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let type = CGImageSourceGetType(source), type as String == UTType.jpeg.identifier,
              CGImageSourceGetCount(source) == 1,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int, width > 0,
              let height = properties[kCGImagePropertyPixelHeight] as? Int, height > 0
        else { return nil }
        return source
    }

    /// The decoded bitmap at most `maxPixelSize` on its long side (decoded now, not when first drawn). JPEG only.
    static func thumbnail(_ data: Data, maxPixelSize: Int) -> CGImage? {
        guard let source = jpegSource(data) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    /// Security low 3: the largest image the full decode draws (4096 × 4096 pixels in all, 64 MB as a bitmap; a grid
    /// poster is well under 1 megapixel). A larger declared size is refused, counted as a full-decode failure.
    static let maxFullDecodePixels = 4096 * 4096

    /// The whole image, decoded now. JPEG only. Step 4.1a: the dry run's full decodes read 0.0 ms, below the
    /// thumbnail's 0.4 ms: `CGImageSourceCreateImageAtIndex` may hand back an image whose pixels are decoded lazily, or
    /// reuse ImageIO's work on the same bytes. So the decode starts from its own copy of the bytes and a new source with
    /// caching off, and the pixels are forced by drawing the image into a bitmap context at its full size (8 bits per
    /// component, sRGB); the result is that bitmap. Callers time this whole function.
    static func fullDecode(_ data: Data) -> CGImage? {
        // A copy into new storage, so no work ImageIO kept for `data` (the thumbnail's) can be reused.
        let fresh = Data(Array(data))
        // Security low 3: the header's size is checked before anything is decoded or allocated.
        guard let source = jpegSource(fresh),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let declaredWidth = properties[kCGImagePropertyPixelWidth] as? Int,
              let declaredHeight = properties[kCGImagePropertyPixelHeight] as? Int,
              declaredWidth > 0, declaredHeight > 0, declaredWidth <= maxFullDecodePixels / declaredHeight,
              let image = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCache: false] as CFDictionary),
              image.width > 0, image.height > 0,
              // The image's own size, not only the header's, stays under the cap (before the bitmap is made).
              image.width <= maxFullDecodePixels / image.height,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { return nil }
        context.interpolationQuality = .none
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context.makeImage()
    }

    // MARK: Files

    /// `posters.json` in the poster folder: the grid size and its files, in library order (step 3.2's grids).
    struct Manifest: Codable, Equatable, Sendable {
        var size: PixelSize
        var files: [String]
        /// Set by `readManifest`, never written: names dropped because they aren't the cache's (`isCacheFileName`).
        var ignoredFiles = 0

        private enum CodingKeys: String, CodingKey { case size, files }
    }

    static func writeManifest(_ files: [String], size: PixelSize, folder: URL) throws {
        let data = try JSONEncoder().encode(Manifest(size: size, files: files))
        try writePrivateFile(data, to: folder.appending(path: manifestFileName))
    }

    enum FolderError: Error, Equatable { case notAFolder, create(Int32) }

    /// Step 4.4: unlinks `names` (cache names only, `isCacheFileName`; a link is removed, never followed) except those
    /// in `keeping`. A name that is already gone is fine.
    static func removeFiles(_ names: [String], keeping: Set<String>, folder: URL) {
        for name in Set(names) where isCacheFileName(name) && !keeping.contains(name) {
            unlink(folder.appending(path: name).path)
        }
    }

    /// QA M2: the poster folder is a real folder, 0700. A link in its place is removed (never followed) and a folder
    /// made; another kind of file there is refused. Its parents are made as usual.
    static func preparePrivateFolder(_ folder: URL) throws {
        var info = stat()
        if lstat(folder.path, &info) == 0 {
            switch info.st_mode & S_IFMT {
            case S_IFLNK:
                guard unlink(folder.path) == 0 else { throw FolderError.create(errno) }
            case S_IFDIR:
                guard chmod(folder.path, 0o700) == 0 else { throw FolderError.create(errno) }
                return
            default:
                throw FolderError.notAFolder
            }
        }
        try FileManager.default.createDirectory(at: folder.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard mkdir(folder.path, 0o700) == 0 else { throw FolderError.create(errno) }
        // mkdir's mode passes through the umask.
        guard chmod(folder.path, 0o700) == 0 else { throw FolderError.create(errno) }
    }

    /// `posters.json`, keeping only names that are the cache's (`isCacheFileName`); the rest are counted in
    /// `ignoredFiles`, never joined to a path.
    static func readManifest(folder: URL) -> Manifest? {
        guard let data = try? Data(contentsOf: folder.appending(path: manifestFileName)),
              var manifest = try? JSONDecoder().decode(Manifest.self, from: data) else { return nil }
        let files = manifest.files.filter(isCacheFileName)
        manifest.ignoredFiles = manifest.files.count - files.count
        manifest.files = files
        return manifest
    }

    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    enum SaveError: Error, Equatable { case open(Int32), write(Int32), rename(Int32) }

    /// Replaces `images.json`: the folder 0700, a new 0600 file (`O_EXCL | O_NOFOLLOW`) renamed over the old one, so a
    /// link in its place is replaced, never followed.
    static func save(_ report: Report, to url: URL) throws {
        let data = try encoder().encode(report)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        try writePrivateFile(data, to: url)
    }

    /// A new 0600 file (`O_EXCL | O_NOFOLLOW`) renamed over `url`: a link in its place is replaced, never followed.
    static func writePrivateFile(_ data: Data, to url: URL) throws {
        let folder = url.deletingLastPathComponent()
        let temporary = folder.appending(path: ".\(url.lastPathComponent).\(UUID().uuidString).part")
        let fd = open(temporary.path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard fd >= 0 else { throw SaveError.open(errno) }
        let written = data.withUnsafeBytes { buffer in write(fd, buffer.baseAddress, buffer.count) }
        let writeErrno = errno
        close(fd)
        guard written == data.count else {
            unlink(temporary.path)
            throw SaveError.write(written < 0 ? writeErrno : EIO)
        }
        guard rename(temporary.path, url.path) == 0 else {
            let renameErrno = errno
            unlink(temporary.path)
            throw SaveError.rename(renameErrno)
        }
    }

    // MARK: Log lines (numbers only)

    /// "Probe posters: cold, 8 at a time, 648×972: 4998 of 5000 ok (404 ×2); response p50 41.0 / p95 120.0 / p99
    /// 300.0 ms; bytes p50 81234 / p95 150000, total 406 MB; 62.3 s".
    static func line(_ pass: Pass) -> String {
        let failures = pass.failures.sorted { $0.key < $1.key }.map { "\($0.key) ×\($0.value)" }.joined(separator: ", ")
        let r = pass.responseMilliseconds
        return "Probe posters: \(pass.temperature), \(pass.concurrency) at a time, \(pass.size.text): "
            + "\(pass.ok) of \(pass.requests) ok" + (failures.isEmpty ? "" : " (\(failures))")
            + String(format: "; response p50 %.1f / p95 %.1f / p99 %.1f ms", r.p50, r.p95, r.p99)
            + "; bytes p50 \(pass.bytes.p50) / p95 \(pass.bytes.p95), total \(megabytes(pass.bytes.total))"
            + String(format: "; %.1f s", pass.wallSeconds)
    }

    static func line(_ name: String, _ way: DecodeWay, files: Int) -> String {
        let m = way.milliseconds
        return "Probe posters: \(name) decode of \(files) files"
            + String(format: ": p50 %.1f / p95 %.1f / p99 %.1f ms", m.p50, m.p95, m.p99)
            + "; decoded p50 \(way.decodedBytesP50) bytes, max \(way.decodedBytesMax), total \(megabytes(way.decodedBytesTotal))"
            + (way.failed > 0 ? "; \(way.failed) failed" : "")
    }

    static func megabytes(_ bytes: Int) -> String {
        String(format: "%.1f MB", Double(bytes) / 1_000_000)
    }

    /// The probe screen's progress line.
    static func progressText(_ progress: Progress) -> String {
        switch progress.stage {
        case .listing:
            return "Posters: reading the movie libraries…"
        case .fetching(let concurrency, let warm, let size):
            return "Posters: \(warm ? "warm" : "cold"), \(concurrency) at a time, \(size.text): "
                + "\(progress.done) of \(progress.total)… (Back stops)"
        case .decoding:
            return "Posters: decoding \(progress.done) of \(progress.total)… (Back stops)"
        }
    }

    /// The probe screen's line when a run ends.
    static func summaryText(_ report: Report) -> String {
        let cold = report.passes.first { $0.temperature == "cold" }
        let coldText = cold.map { String(format: "cold p50 %.0f ms", $0.responseMilliseconds.p50) } ?? ""
        return "Posters: \(report.itemsWithPoster) posters, \(report.passes.count) passes, \(coldText), "
            + String(format: "%.0f s in all. Saved to images.json.", report.wallSeconds)
    }
}
#endif
