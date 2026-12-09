#if MMTVL_DEV || DEBUG
import AppKit
import Foundation
import Testing
@testable import MMTVL

/// A frame meter that reports what it's told; calls `onFrame` `framesAtStart` times when started.
final class StubFrameMeter: PlexProbeFrameMetering {
    var framesAtStart = 3
    var summary = PlexProbeFrameMeter.summary(intervals: [16.7, 16.7, 33.5, 16.7], displayInterval: 16.7)
    private(set) var started = 0
    private(set) var stopped = 0

    func start(onFrame: @escaping () -> Void) {
        started += 1
        for _ in 0..<framesAtStart { onFrame() }
    }

    func stop() -> PlexProbeFrameMeter.Summary {
        stopped += 1
        return summary
    }
}

/// M17 step 3.2: the grids' shared logic (layout, focus, the decoded window, the script, the record), with small real
/// JPEGs in a temporary folder and a stub frame meter. The grids' drawing is checked on screen (not here).
struct PlexProbeGridTests {
    private typealias L = PlexProbeGridLayout

    /// A folder with `count` posters and step 3.1's `posters.json`.
    private func posterFolder(count: Int = 3) throws -> (URL, PlexProbeImages.Manifest) {
        let folder = FileManager.default.temporaryDirectory.appending(path: "PlexProbeGridTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let files = (0..<count).map { Self.cacheName($0) }
        for file in files { try PlexProbeImagesTests.jpeg.write(to: folder.appending(path: file)) }
        let size = PlexProbeImages.PixelSize(width: 20, height: 30)
        try PlexProbeImages.writeManifest(files, size: size, folder: folder)
        return (folder, PlexProbeImages.Manifest(size: size, files: files))
    }

    /// A name in the poster cache's shape (step 4.2a: 64 lower-case hex characters, `.jpg`).
    nonisolated static func cacheName(_ n: Int) -> String { String(format: "%064x", n) + ".jpg" }

    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<500 where !condition() { try? await Task.sleep(for: .milliseconds(10)) }
    }

    // MARK: Layout

    @Test func layoutKeepsTheFocusedRowSecondAndDecodesTheMarginEachSide() {
        #expect(L.rowCount(items: 5_000) == 715)
        #expect(L.topRow(focusedRow: 0, rows: 715) == 0)
        #expect(L.topRow(focusedRow: 1, rows: 715) == 0)
        #expect(L.topRow(focusedRow: 5, rows: 715) == 4)
        #expect(L.topRow(focusedRow: 714, rows: 715) == 713)
        #expect(L.visibleRows(topRow: 0, rows: 715) == 0...2)
        #expect(L.visibleRows(topRow: 4, rows: 715) == 3...6)
        #expect(L.decodedRows(topRow: 4, rows: 715, margin: 2) == 1...8)
        #expect(L.decodedRows(topRow: 0, rows: 715, margin: 4) == 0...6)
        #expect(L.decodedRows(topRow: 713, rows: 715, margin: 1) == 711...714)
        #expect(L.indices(2...3, items: 5_000) == 14..<28)
        #expect(L.indices(714...714, items: 5_000) == 4998..<5000)
        #expect(L.margins == [1, 2, 4])
        // 7 columns centred on the canvas.
        #expect(L.sideInset * 2 + L.rowWidth == Theme.canvasSize.width)
    }

    @Test func windowedGridBuildsAPageAboveAndTwoBelow() {
        #expect(PlexProbeGridWindowed.bufferedRows(topRow: 0, rows: 715) == 0...6)
        #expect(PlexProbeGridWindowed.bufferedRows(topRow: 10, rows: 715) == 6...16)
        #expect(PlexProbeGridWindowed.bufferedRows(topRow: 713, rows: 715) == 709...714)
    }

    // MARK: Frame numbers

    @Test func frameSummaryCountsLongFramesAgainstTheDisplaysInterval() {
        let summary = PlexProbeFrameMeter.summary(intervals: [16.7, 16.7, 16.7, 30, 40], displayInterval: 16.67)
        #expect(summary.frames == 5)
        #expect(summary.over150Percent == 2)
        #expect(summary.over200Percent == 1)
        #expect(summary.longestMilliseconds == 40)
        #expect(summary.p50 == 16.7)
        #expect(summary.displayIntervalMilliseconds == 16.67)
        #expect(PlexProbeFrameMeter.summary(intervals: [], displayInterval: 16.7).frames == 0)
    }

    @Test func physFootprintIsRead() {
        #expect(PlexProbeFrameMeter.physFootprint() > 0)
    }

    // MARK: The decoded window

    @Test func theWindowDecodesWhatIsWantedAndDropsTheRest() async throws {
        let (folder, manifest) = try posterFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let window = PlexProbePosterWindow(files: manifest.files, folder: folder, maxPixelSize: 30, itemCount: 100)
        #expect(window.file(4)?.lastPathComponent == Self.cacheName(1))
        var changes: [Int] = []
        window.onChange = { changes.append($0) }
        window.setWanted(0..<10, focus: 0)
        await waitUntil { window.isLoaded(0..<10) }
        #expect(window.isLoaded(0..<10))
        #expect(window.held == 10)
        #expect(window.image(3)?.width == 20)
        window.setWanted(5..<15, focus: 10)
        await waitUntil { window.isLoaded(5..<15) }
        #expect(window.held == 10)
        #expect(window.peakHeld == 10)
        #expect(window.image(0) == nil)
        #expect(Set(changes).isSuperset(of: Set(0..<15)))
        window.close()
        #expect(window.held == 0)
        #expect(window.image(7) == nil)
    }

    @Test func blankCellsAreCountedOncePerTimeSeenBlank() async throws {
        let (folder, manifest) = try posterFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let window = PlexProbePosterWindow(files: manifest.files, folder: folder, maxPixelSize: 30, itemCount: 100)
        window.sampleBlanks(0..<7)
        window.sampleBlanks(0..<7)
        #expect(window.blankCells == 7)
        window.setWanted(0..<7, focus: 0)
        await waitUntil { window.isLoaded(0..<7) }
        window.sampleBlanks(0..<7)
        #expect(window.blankCells == 7)
        // Dropped, then seen blank again: counted again.
        window.setWanted(50..<57, focus: 50)
        window.sampleBlanks(0..<7)
        #expect(window.blankCells == 14)
        window.resetCounters()
        #expect(window.blankCells == 0)
        window.close()
    }

    /// Step 4.2a: a name that isn't the cache's is dropped before it's joined to the folder; a file that isn't JPEG
    /// is never decoded. Each is counted.
    @Test func theWindowSkipsBadNamesAndFilesThatArentJPEG() async throws {
        let (folder, manifest) = try posterFolder(count: 2)
        defer { try? FileManager.default.removeItem(at: folder) }
        let png = Self.cacheName(99)
        try PlexProbeImagesTests.png.write(to: folder.appending(path: png))
        let files = manifest.files + [png, "../outside.jpg", "poster.jpg", String(repeating: "A", count: 64) + ".jpg"]
        let window = PlexProbePosterWindow(files: files, folder: folder, maxPixelSize: 30, itemCount: 3)
        #expect(window.files == manifest.files + [png])
        #expect(window.skippedNames == 3)
        window.setWanted(0..<3, focus: 0)
        await waitUntil { window.isLoaded(0..<2) && window.skippedPosters == 4 }
        #expect(window.image(0) != nil && window.image(1) != nil)
        #expect(window.image(2) == nil)
        #expect(window.skippedPosters == 4)
        window.close()
    }

    // MARK: The model

    private func makeGrid(_ folder: URL, _ manifest: PlexProbeImages.Manifest, meter: StubFrameMeter = StubFrameMeter(),
                          saved: @escaping (PlexProbeGridRecord) -> Void = { _ in },
                          down: Duration = .milliseconds(60), page: Duration = .milliseconds(30)) -> PlexProbeGridModel {
        let window = PlexProbePosterWindow(files: manifest.files, folder: folder, maxPixelSize: 30)
        var environment = PlexProbeGridModel.Environment()
        environment.makeMeter = { meter }
        environment.save = { saved($0) }
        environment.memory = { 123_456_789 }
        environment.now = { Date(timeIntervalSince1970: 1_800_000_000) }
        environment.repeatInterval = .milliseconds(5)
        environment.downDuration = down
        environment.pageDuration = page
        environment.settleTimeout = .seconds(2)
        return PlexProbeGridModel(kind: .windowed, posters: window, posterSize: manifest.size, environment: environment)
    }

    @Test func arrowsPagesAndMenuMoveTheFocusAndTheMargin() throws {
        let (folder, manifest) = try posterFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let grid = makeGrid(folder, manifest)
        #expect(grid.itemCount == L.itemCount)
        #expect(grid.handle(.left) == .handled)
        #expect(grid.focusedIndex == 0)
        _ = grid.handle(.right)
        #expect(grid.focusedIndex == 1)
        _ = grid.handle(.down)
        #expect(grid.focusedIndex == 8)
        #expect(grid.topRow == 0)
        _ = grid.handle(.down)
        #expect(grid.topRow == 1)
        _ = grid.handle(.channelDown)
        #expect(grid.focusedIndex == 15 + 21)
        #expect(grid.topRow == 4)
        _ = grid.handle(.channelUp)
        #expect(grid.focusedIndex == 15)
        _ = grid.handle(.channelUp)
        #expect(grid.focusedIndex == 0)
        for _ in 0..<6 { _ = grid.handle(.right) }
        #expect(grid.focusedIndex == 6)
        #expect(grid.decodedIndices == 0..<28)
        _ = grid.handle(.menu)
        #expect(grid.margin == 2)
        #expect(grid.decodedIndices == 0..<35)
        _ = grid.handle(.menu)
        #expect(grid.margin == 4)
        _ = grid.handle(.menu)
        #expect(grid.margin == 1)
        #expect(grid.handle(.back) == .leave)
        grid.close()
    }

    @Test func theScriptRunsFromTheTopAndLeavesARecord() async throws {
        let (folder, manifest) = try posterFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let meter = StubFrameMeter()
        var records: [PlexProbeGridRecord] = []
        let grid = makeGrid(folder, manifest, meter: meter, saved: { records.append($0) })
        _ = grid.handle(.down)
        _ = grid.handle(.playPause)
        #expect(grid.isScripting)
        #expect(grid.focusedIndex == 0)
        // Other keys do nothing while it runs.
        _ = grid.handle(.menu)
        #expect(grid.margin == 1)
        await grid.scriptTask?.value
        #expect(!grid.isScripting)
        let record = try #require(records.first)
        #expect(records.count == 1)
        #expect(record.completed)
        #expect(record.grid == .windowed)
        #expect(record.margin == 1)
        #expect(record.items == L.itemCount)
        #expect(record.columns == 7)
        #expect(record.posterSize == manifest.size)
        #expect(record.frames == 4)
        #expect(record.framesOver150Percent == 1)
        #expect(record.peakPhysFootprintBytes == 123_456_789)
        #expect(record.downPresses > 0)
        #expect(record.pagePresses > 0)
        #expect(record.decodedPostersPeak > 0)
        #expect(grid.focusedIndex == min(7 * record.downPresses + 21 * record.pagePresses, L.itemCount - 1))
        #expect(meter.started == 1 && meter.stopped == 1)
        if case .finished(let text) = grid.script {
            #expect(text.hasPrefix("Script done"))
            #expect(text.hasSuffix("Saved to grids.jsonl."))
        } else {
            Issue.record("the script didn't finish")
        }
        grid.close()
    }

    @Test func backStopsTheScriptAndTheRecordSaysSo() async throws {
        let (folder, manifest) = try posterFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        var records: [PlexProbeGridRecord] = []
        let grid = makeGrid(folder, manifest, saved: { records.append($0) }, down: .seconds(30), page: .seconds(10))
        _ = grid.handle(.playPause)
        let task = try #require(grid.scriptTask)
        await waitUntil { if case .running = grid.script { true } else { false } }
        #expect(grid.handle(.back) == .handled)
        await task.value
        #expect(!grid.isScripting)
        #expect(records.count == 1)
        #expect(records.first?.completed == false)
        // Back again closes the grid.
        #expect(grid.handle(.back) == .leave)
        grid.close()
    }

    // MARK: Grid C (QA m3)

    @Test func gridCIgnoresTheScrollWheel() throws {
        let scroll = PlexProbeGridCollection.PassiveScrollView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        scroll.documentView = NSView(frame: NSRect(x: 0, y: 0, width: 100, height: 2_000))
        let cgEvent = try #require(CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: -300,
                                           wheel2: 0, wheel3: 0))
        let event = try #require(NSEvent(cgEvent: cgEvent))
        let before = scroll.contentView.bounds.origin
        scroll.scrollWheel(with: event)
        PlexProbeGridCollection.PassiveCollectionView().scrollWheel(with: event)
        #expect(scroll.contentView.bounds.origin == before)
    }

    // MARK: The record

    @Test func aRecordIsOneLineOfNumbersAppendedPrivately() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "PlexProbeGridTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "probe").appending(path: PlexProbeGridRecord.fileName)
        let record = PlexProbeGridRecord(
            date: Date(timeIntervalSince1970: 1_800_000_000), grid: .collection, margin: 2, items: 5_000, columns: 7,
            posterSize: PlexProbeImages.PixelSize(width: 432, height: 648), frames: 1800, displayIntervalMilliseconds: 16.67,
            frameIntervalMilliseconds: PlexProbeImages.Percentiles(p50: 16.7, p95: 17, p99: 33.4), framesOver150Percent: 4,
            framesOver200Percent: 1, longestFrameMilliseconds: 50.1, peakPhysFootprintBytes: 400_000_000,
            startPhysFootprintBytes: 300_000_000, decodedPostersPeak: 84, decodedPostersAtEnd: 70, blankCellsSeen: 0,
            downPresses: 250, pagePresses: 83, seconds: 41.2, completed: true)
        try record.append(to: url)
        try record.append(to: url)
        let data = try Data(contentsOf: url)
        let lines = data.split(separator: 0x0A)
        #expect(lines.count == 2)
        let decoded = try PlexProbeResults.decoder().decode(PlexProbeGridRecord.self, from: Data(lines[0]))
        #expect(decoded == record)
        let text = String(decoding: lines[0], as: UTF8.self)
        for key in ["grid", "margin", "frames", "displayIntervalMilliseconds", "frameIntervalMilliseconds", "p50", "p95",
                    "p99", "framesOver150Percent", "framesOver200Percent", "longestFrameMilliseconds",
                    "peakPhysFootprintBytes", "decodedPostersPeak", "blankCellsSeen"] {
            #expect(text.contains("\"\(key)\""), "grids.jsonl lacks \(key)")
        }
        let mode = try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? Int
        #expect(mode == 0o600)
        #expect(record.logLine.contains("Probe grid collection, margin 2: 1800 frames"))
        #expect(record.logLine.contains("1 over 2×"))
    }

    // MARK: The probe screen

    @Test func theMenuOffersTheGridsAndAGridNeedsPosters() async throws {
        let (folder, _) = try posterFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        func makeModel(folder: URL?) -> PlexProbeModel {
            var gridEnvironment = PlexProbeGridModel.Environment()
            gridEnvironment.makeMeter = { StubFrameMeter() }
            return PlexProbeModel(environment: PlexProbeModel.Environment(
                server: { (PlexProbeFixtures.server, PlexProbeFixtures.token) }, client: PlexProbeFixtures.client,
                network: PlexProbeImagesTests.server().network, makePlayer: { StubProbePlayer() },
                posterStorage: PlexProbeImages.Storage(folder: folder, resultsURL: folder ?? FileManager.default.temporaryDirectory),
                grid: gridEnvironment))
        }
        // No posters on disk: a notice, no grid.
        let empty = makeModel(folder: folder.appending(path: "missing"))
        empty.open()
        await empty.loadTask?.value
        _ = empty.handle(.menu)
        #expect(empty.tools == [.posters, .grid(.lazy), .grid(.windowed), .grid(.collection), .decisionCheck])
        _ = empty.handle(.down)
        _ = empty.handle(.select)
        #expect(empty.grid == nil)
        #expect(empty.notice == "No posters on disk: run Posters first.")

        let model = makeModel(folder: folder)
        model.open()
        await model.loadTask?.value
        _ = model.handle(.menu)
        _ = model.handle(.down)
        _ = model.handle(.down)
        _ = model.handle(.select)
        let grid = try #require(model.grid)
        #expect(grid.kind == .windowed)
        #expect(!model.toolsOpen)
        // The grid has the keys.
        _ = model.handle(.down)
        #expect(grid.focusedIndex == 7)
        // Back closes the grid, not the probe.
        #expect(model.handle(.back) == .handled)
        #expect(model.grid == nil)
        // Leaving the probe closes an open grid.
        _ = model.handle(.menu)
        _ = model.handle(.down)
        _ = model.handle(.select)
        #expect(model.grid?.kind == .lazy)
        model.close()
        #expect(model.grid == nil)
    }
}
#endif
