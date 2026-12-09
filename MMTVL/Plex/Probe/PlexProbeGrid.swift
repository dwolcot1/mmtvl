#if MMTVL_DEV || DEBUG
import CoreGraphics
import Darwin
import Foundation
import Observation
import SwiftUI

/// M17 step 3.2 (L21, Q45): the three grid contenders, on the same data. What they share lives here: the layout
/// (`PlexProbeImages.Grid`: 7 columns on the canvas), the focus and scroll (`PlexProbeGridModel`), the window of
/// decoded posters (`PlexProbePosterWindow`, margins of 1, 2 or 4 rows), the script, and the record in
/// `probe/grids.jsonl`. The grids themselves only draw: `PlexProbeGridLazy`, `PlexProbeGridWindowed`,
/// `PlexProbeGridCollection`. Posters are step 3.1's grid-size files (`ProbePosters/posters.json`), repeated to
/// `itemCount` items. Logs and records hold numbers only.
enum PlexProbeGridKind: String, CaseIterable, Codable, Sendable {
    /// (A) SwiftUI `LazyVGrid` in a `ScrollView`, scrolled with `scrollTo`.
    case lazy
    /// (B) MMTVL's own pattern: a window of buffered rows moved by an offset (`GuideView`'s).
    case windowed
    /// (C) `NSCollectionView`, layer-backed items.
    case collection

    var title: String {
        switch self {
        case .lazy: "Grid A: LazyVGrid"
        case .windowed: "Grid B: Windowed Rows"
        case .collection: "Grid C: NSCollectionView"
        }
    }
}

/// The grids' geometry on the 1920 × 1080 canvas, in canvas points.
enum PlexProbeGridLayout {
    typealias Grid = PlexProbeImages.Grid
    static let itemCount = 5_000
    static let topInset: CGFloat = 150
    static var rowPitch: CGFloat { Grid.cellHeight + Grid.rowSpacing }
    static var columnPitch: CGFloat { Grid.cellWidth + Grid.columnSpacing }
    static var rowWidth: CGFloat { CGFloat(Grid.columns) * Grid.cellWidth + CGFloat(Grid.columns - 1) * Grid.columnSpacing }
    static var sideInset: CGFloat { (Theme.canvasSize.width - rowWidth) / 2 }
    /// Rows shown below `topRow` (the last partly), plus the one above it, partly.
    static let rowsBelowTop = 3
    static let cornerRadius: CGFloat = 12
    static let margins = [1, 2, 4]

    static func rowCount(items: Int) -> Int { (items + Grid.columns - 1) / Grid.columns }

    /// The row at the top keeps the focused row second, as tvOS's grids do (the first row stays first).
    static func topRow(focusedRow: Int, rows: Int) -> Int {
        min(max(focusedRow - 1, 0), max(rows - 2, 0))
    }

    /// Rows any part of which is on screen.
    static func visibleRows(topRow: Int, rows: Int) -> ClosedRange<Int> {
        guard rows > 0 else { return 0...0 }
        return max(topRow - 1, 0)...min(topRow + rowsBelowTop - 1, rows - 1)
    }

    /// The visible rows plus `margin` rows each side.
    static func decodedRows(topRow: Int, rows: Int, margin: Int) -> ClosedRange<Int> {
        let visible = visibleRows(topRow: topRow, rows: rows)
        return max(visible.lowerBound - margin, 0)...min(visible.upperBound + margin, max(rows - 1, 0))
    }

    static func indices(_ rows: ClosedRange<Int>, items: Int) -> Range<Int> {
        let lower = min(rows.lowerBound * Grid.columns, items)
        return lower..<min((rows.upperBound + 1) * Grid.columns, items)
    }
}

/// One poster's decoded bitmap, observed by its cell only.
@Observable
final class PlexProbePosterSlot {
    var image: CGImage?
}

/// The decoded-bitmap window every grid uses: posters of the wanted rows are decoded off the main actor
/// (`PlexProbeImages.thumbnail` at the grid's pixel size), at most `maxConcurrentDecodes` at once, nearest the focus
/// first; posters outside are dropped. Also counts blank cells: a visible cell without its poster, once per time it's
/// seen blank.
@Observable
final class PlexProbePosterWindow {
    static let maxConcurrentDecodes = 4

    @ObservationIgnored let files: [String]
    @ObservationIgnored let folder: URL
    @ObservationIgnored let maxPixelSize: Int
    @ObservationIgnored let itemCount: Int
    /// Decoded posters held now.
    private(set) var held = 0
    @ObservationIgnored private(set) var peakHeld = 0
    @ObservationIgnored private(set) var blankCells = 0
    /// Step 3.2's collection grid: a poster arrived or left.
    @ObservationIgnored var onChange: ((Int) -> Void)?

    @ObservationIgnored private var slots: [Int: PlexProbePosterSlot] = [:]
    @ObservationIgnored private var wanted: Range<Int> = 0..<0
    @ObservationIgnored private var queue: [Int] = []
    @ObservationIgnored private var loading: Set<Int> = []
    @ObservationIgnored private var blankSeen: Set<Int> = []
    @ObservationIgnored private var closed = false
    /// Step 4.2a: names that aren't the cache's (`PlexProbeImages.isCacheFileName`), dropped here, never joined to a path.
    @ObservationIgnored let skippedNames: Int
    /// Step 4.2a: files found not to be JPEG, never decoded (each counted once).
    @ObservationIgnored private var notJPEGFiles: Set<String> = []

    /// Posters skipped: a bad name or not JPEG.
    var skippedPosters: Int { skippedNames + notJPEGFiles.count }

    init(files: [String], folder: URL, maxPixelSize: Int, itemCount: Int = PlexProbeGridLayout.itemCount) {
        let usable = files.filter(PlexProbeImages.isCacheFileName)
        self.files = usable
        self.skippedNames = files.count - usable.count
        self.folder = folder
        self.maxPixelSize = maxPixelSize
        self.itemCount = usable.isEmpty ? 0 : itemCount
    }

    func slot(_ index: Int) -> PlexProbePosterSlot {
        if let slot = slots[index] { return slot }
        let slot = PlexProbePosterSlot()
        slots[index] = slot
        return slot
    }

    func image(_ index: Int) -> CGImage? { slots[index]?.image }

    /// The library repeated: item `index` shows `files[index % files.count]`.
    func file(_ index: Int) -> URL? {
        files.isEmpty ? nil : folder.appending(path: files[index % files.count])
    }

    /// Keeps `range` decoded (dropping the rest), nearest `focus` first.
    func setWanted(_ range: Range<Int>, focus: Int) {
        guard !closed else { return }
        let range = range.clamped(to: 0..<itemCount)
        for index in wanted where !range.contains(index) {
            if let slot = slots[index], slot.image != nil {
                slot.image = nil
                held -= 1
                onChange?(index)
            }
            blankSeen.remove(index)
        }
        wanted = range
        queue = range.filter { slots[$0]?.image == nil && !loading.contains($0) }
            .sorted { abs($0 - focus) < abs($1 - focus) }
        pump()
    }

    /// Every index in `range` holds its poster.
    func isLoaded(_ range: Range<Int>) -> Bool {
        range.clamped(to: 0..<itemCount).allSatisfy { slots[$0]?.image != nil }
    }

    /// Once per display frame during a script: visible cells without a poster, each counted once until it arrives.
    func sampleBlanks(_ visible: Range<Int>) {
        for index in visible.clamped(to: 0..<itemCount) where slots[index]?.image == nil {
            if blankSeen.insert(index).inserted { blankCells += 1 }
        }
    }

    func resetCounters() {
        blankCells = 0
        blankSeen = []
        peakHeld = held
    }

    /// Drops every poster (the grid closed).
    func close() {
        closed = true
        queue = []
        for slot in slots.values { slot.image = nil }
        slots = [:]
        held = 0
    }

    private func pump() {
        while loading.count < Self.maxConcurrentDecodes, !queue.isEmpty {
            let index = queue.removeFirst()
            guard let url = file(index), slots[index]?.image == nil, !loading.contains(index) else { continue }
            loading.insert(index)
            let maxPixelSize = maxPixelSize
            Task { [weak self] in
                let outcome = await Self.decode(url, maxPixelSize: maxPixelSize)
                if case .notJPEG = outcome { self?.notJPEGFiles.insert(url.lastPathComponent) }
                self?.finish(index, outcome.image)
            }
        }
    }

    nonisolated private enum Decoded: Sendable {
        case image(CGImage)
        case notJPEG
        case failed

        var image: CGImage? { if case .image(let image) = self { image } else { nil } }
    }

    private func finish(_ index: Int, _ image: CGImage?) {
        loading.remove(index)
        guard !closed else { return }
        if wanted.contains(index), let image, slot(index).image == nil {
            slot(index).image = image
            held += 1
            peakHeld = max(peakHeld, held)
            blankSeen.remove(index)
            onChange?(index)
        }
        pump()
    }

    /// JPEG only (step 4.2a): anything else is never decoded.
    @concurrent nonisolated private static func decode(_ url: URL, maxPixelSize: Int) async -> Decoded {
        guard let data = try? Data(contentsOf: url) else { return .failed }
        guard PlexProbeImages.isJPEG(data) else { return .notJPEG }
        return PlexProbeImages.thumbnail(data, maxPixelSize: maxPixelSize).map(Decoded.image) ?? .failed
    }
}

/// One scripted run (`probe/grids.jsonl`, one line each).
nonisolated struct PlexProbeGridRecord: Codable, Equatable, Sendable {
    var version = 1
    var date: Date
    var grid: PlexProbeGridKind
    /// Rows decoded each side of the visible ones.
    var margin: Int
    var items: Int
    var columns: Int
    /// The posters' pixel size (step 3.1's grid size).
    var posterSize: PlexProbeImages.PixelSize
    var frames: Int
    var displayIntervalMilliseconds: Double
    var frameIntervalMilliseconds: PlexProbeImages.Percentiles
    var framesOver150Percent: Int
    var framesOver200Percent: Int
    var longestFrameMilliseconds: Double
    var peakPhysFootprintBytes: UInt64
    var startPhysFootprintBytes: UInt64
    var decodedPostersPeak: Int
    var decodedPostersAtEnd: Int
    var blankCellsSeen: Int
    /// Step 4.2a: posters never decoded, their name not the cache's or their file not JPEG.
    var postersSkipped = 0
    var downPresses: Int
    var pagePresses: Int
    var seconds: Double
    /// False: stopped with Back before the end.
    var completed: Bool

    static let fileName = "grids.jsonl"

    static var defaultURL: URL {
        PlexProbeResults.defaultURL.deletingLastPathComponent().appending(path: fileName)
    }

    /// One line, newline included (`PlexProbeResults`' encoder: sorted keys, ISO 8601 dates).
    func line() throws -> Data {
        var data = try PlexProbeResults.encoder().encode(self)
        data.append(0x0A)
        return data
    }

    /// Appends to `url` like `PlexProbeResults.Store`: folder 0700, file 0600, `O_APPEND | O_NOFOLLOW`, one write.
    func append(to url: URL) throws {
        let data = try line()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        let fd = open(url.path, O_WRONLY | O_APPEND | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard fd >= 0 else { throw PlexProbeResults.StoreError.open(errno) }
        defer { close(fd) }
        let written = data.withUnsafeBytes { buffer in write(fd, buffer.baseAddress, buffer.count) }
        guard written == data.count else { throw PlexProbeResults.StoreError.write(written < 0 ? errno : EIO) }
    }

    /// "Grid lazy, margin 2: 1203 frames at 16.7 ms; p50 16.7 / p95 17.1 / p99 33.4 ms; 3 over 1.5×, 1 over 2×,
    /// longest 50.1 ms; peak 412 MB; 84 posters held at most; 0 blank cells".
    var logLine: String {
        let f = frameIntervalMilliseconds
        return "Probe grid \(grid.rawValue), margin \(margin)\(completed ? "" : " (stopped)"): \(frames) frames at "
            + String(format: "%.2f ms; p50 %.2f / p95 %.2f / p99 %.2f ms; ", displayIntervalMilliseconds, f.p50, f.p95, f.p99)
            + "\(framesOver150Percent) over 1.5×, \(framesOver200Percent) over 2×, "
            + String(format: "longest %.1f ms; ", longestFrameMilliseconds)
            + "peak \(PlexProbeImages.megabytes(Int(peakPhysFootprintBytes))); \(decodedPostersPeak) posters held at most; "
            + "\(blankCellsSeen) blank cells" + (postersSkipped > 0 ? "; \(postersSkipped) posters skipped" : "")
    }
}

/// M17 step 3.2: one grid's state. The arrows move the focus, Channel Up/Down page (the rows shown), Menu cycles the
/// margin, Play/Pause runs the script (from the top: Down at the remote's repeat rate for `downDuration`, then Channel
/// Down for `pageDuration`), Back stops the script, else closes the grid.
@Observable
final class PlexProbeGridModel {
    enum Script: Equatable {
        case idle
        /// Back at the top, waiting for the first rows' posters.
        case settling
        case running(downs: Int, pages: Int)
        case finished(String)
    }

    struct Environment {
        var makeMeter: () -> any PlexProbeFrameMetering = { PlexProbeFrameMeter() }
        var save: (PlexProbeGridRecord) throws -> Void = { _ in }
        var memory: () -> UInt64 = { PlexProbeFrameMeter.physFootprint() }
        var now: () -> Date = { Date() }
        /// `ControllerInput`'s and the Siri Remote's repeat interval.
        var repeatInterval: Duration = .milliseconds(120)
        var downDuration: Duration = .seconds(30)
        var pageDuration: Duration = .seconds(10)
        /// The script waits at most this for the first rows' posters.
        var settleTimeout: Duration = .seconds(3)
    }

    let kind: PlexProbeGridKind
    let posters: PlexProbePosterWindow
    let posterSize: PlexProbeImages.PixelSize
    let itemCount: Int
    let rows: Int
    private(set) var focusedIndex = 0
    private(set) var topRow = 0
    private(set) var margin = PlexProbeGridLayout.margins[0]
    private(set) var script: Script = .idle

    @ObservationIgnored private let environment: Environment
    @ObservationIgnored private(set) var scriptTask: Task<Void, Never>?
    @ObservationIgnored private var meter: (any PlexProbeFrameMetering)?
    @ObservationIgnored private var peakMemory: UInt64 = 0

    init(kind: PlexProbeGridKind, posters: PlexProbePosterWindow, posterSize: PlexProbeImages.PixelSize,
         environment: Environment = Environment()) {
        self.kind = kind
        self.posters = posters
        self.posterSize = posterSize
        self.environment = environment
        itemCount = posters.itemCount
        rows = PlexProbeGridLayout.rowCount(items: posters.itemCount)
        updateWindow()
    }

    var focusedRow: Int { focusedIndex / PlexProbeImages.Grid.columns }
    var isScripting: Bool { scriptTask != nil }

    var visibleIndices: Range<Int> {
        PlexProbeGridLayout.indices(PlexProbeGridLayout.visibleRows(topRow: topRow, rows: rows), items: itemCount)
    }

    var decodedIndices: Range<Int> {
        PlexProbeGridLayout.indices(PlexProbeGridLayout.decodedRows(topRow: topRow, rows: rows, margin: margin),
                                    items: itemCount)
    }

    func handle(_ command: RemoteCommand) -> PlexProbeOutcome {
        if isScripting {
            if command == .back { stopScript() }
            return .handled
        }
        let columns = PlexProbeImages.Grid.columns
        switch command {
        case .up: move(by: -columns)
        case .down: move(by: columns)
        case .left: if focusedIndex % columns > 0 { move(by: -1) }
        case .right: if focusedIndex % columns < columns - 1 { move(by: 1) }
        case .channelUp: move(by: -columns * PlexProbeGridLayout.rowsBelowTop)
        case .channelDown: move(by: columns * PlexProbeGridLayout.rowsBelowTop)
        case .menu:
            let margins = PlexProbeGridLayout.margins
            margin = margins[((margins.firstIndex(of: margin) ?? 0) + 1) % margins.count]
            PlexProbeLog.logger.notice("Probe grid \(self.kind.rawValue, privacy: .public): margin \(self.margin) rows")
            updateWindow()
        case .playPause: startScript()
        case .back: return .leave
        default: break
        }
        return .handled
    }

    /// Moves by `delta` items, clamped (a row move past the last row lands on the last item).
    func move(by delta: Int) {
        guard itemCount > 0 else { return }
        let target = min(max(focusedIndex + delta, 0), itemCount - 1)
        guard target != focusedIndex else { return }
        focusedIndex = target
        topRow = PlexProbeGridLayout.topRow(focusedRow: focusedRow, rows: rows)
        updateWindow()
    }

    private func updateWindow() {
        posters.setWanted(decodedIndices, focus: focusedIndex)
    }

    /// Back, Home or leaving the probe.
    func close() {
        if isScripting { stopScript() }
        posters.close()
    }

    // MARK: The script

    private func startScript() {
        guard scriptTask == nil, itemCount > 0 else { return }
        focusedIndex = 0
        topRow = 0
        updateWindow()
        script = .settling
        let environment = environment
        PlexProbeLog.logger.notice("Probe grid \(self.kind.rawValue, privacy: .public): script started (margin \(self.margin))")
        scriptTask = Task { [weak self] in
            let clock = ContinuousClock()
            let settleEnd = clock.now + environment.settleTimeout
            while clock.now < settleEnd, let self, !Task.isCancelled, !posters.isLoaded(decodedIndices) {
                try? await Task.sleep(for: .milliseconds(20))
            }
            guard let self, !Task.isCancelled else { return }
            await run(clock: clock, environment: environment)
        }
    }

    private func run(clock: ContinuousClock, environment: Environment) async {
        let started = clock.now
        let date = environment.now()
        posters.resetCounters()
        let startMemory = environment.memory()
        peakMemory = startMemory
        let meter = environment.makeMeter()
        self.meter = meter
        meter.start { [weak self] in self?.frame() }
        var downs = 0
        var pages = 0
        script = .running(downs: 0, pages: 0)
        var next = clock.now
        for (command, duration) in [(RemoteCommand.down, environment.downDuration),
                                    (RemoteCommand.channelDown, environment.pageDuration)] {
            let end = clock.now + duration
            while clock.now < end {
                guard !Task.isCancelled else { break }
                if command == .down {
                    move(by: PlexProbeImages.Grid.columns)
                    downs += 1
                } else {
                    move(by: PlexProbeImages.Grid.columns * PlexProbeGridLayout.rowsBelowTop)
                    pages += 1
                }
                script = .running(downs: downs, pages: pages)
                next += environment.repeatInterval
                if next < clock.now { next = clock.now }
                try? await clock.sleep(until: next)
            }
        }
        finishScript(completed: !Task.isCancelled, date: date, startMemory: startMemory, downs: downs, pages: pages,
                     seconds: Self.seconds(clock.now - started))
    }

    private func frame() {
        posters.sampleBlanks(visibleIndices)
        peakMemory = max(peakMemory, environment.memory())
    }

    private func stopScript() {
        // `run` sees the cancellation, records the run as stopped and clears the task.
        scriptTask?.cancel()
        if script == .settling {
            scriptTask = nil
            script = .finished("Script stopped before it began.")
        }
    }

    private func finishScript(completed: Bool, date: Date, startMemory: UInt64, downs: Int, pages: Int,
                              seconds: Double) {
        let summary = meter?.stop() ?? .empty
        meter = nil
        scriptTask = nil
        let record = PlexProbeGridRecord(
            date: date, grid: kind, margin: margin, items: itemCount, columns: PlexProbeImages.Grid.columns,
            posterSize: posterSize, frames: summary.frames, displayIntervalMilliseconds: summary.displayIntervalMilliseconds,
            frameIntervalMilliseconds: PlexProbeImages.Percentiles(p50: summary.p50, p95: summary.p95, p99: summary.p99),
            framesOver150Percent: summary.over150Percent, framesOver200Percent: summary.over200Percent,
            longestFrameMilliseconds: summary.longestMilliseconds, peakPhysFootprintBytes: peakMemory,
            startPhysFootprintBytes: startMemory, decodedPostersPeak: posters.peakHeld,
            decodedPostersAtEnd: posters.held, blankCellsSeen: posters.blankCells,
            postersSkipped: posters.skippedPosters, downPresses: downs,
            pagePresses: pages, seconds: (seconds * 10).rounded() / 10, completed: completed)
        PlexProbeLog.logger.notice("\(record.logLine, privacy: .public)")
        do {
            try environment.save(record)
            script = .finished(Self.summaryText(record) + " Saved to grids.jsonl.")
        } catch {
            PlexProbeLog.logger.error("Probe grid: saving the record failed: \(String(describing: error), privacy: .public)")
            script = .finished(Self.summaryText(record) + " Couldn't save it (see the log).")
        }
    }

    static func summaryText(_ record: PlexProbeGridRecord) -> String {
        "\(record.completed ? "Script done" : "Script stopped"): \(record.frames) frames, "
            + String(format: "p99 %.1f ms, ", record.frameIntervalMilliseconds.p99)
            + "\(record.framesOver200Percent) over 2×, \(record.blankCellsSeen) blank cells, "
            + "peak \(PlexProbeImages.megabytes(Int(record.peakPhysFootprintBytes)))."
    }

    private static func seconds(_ duration: Duration) -> Double {
        let (s, attoseconds) = duration.components
        return Double(s) + Double(attoseconds) / 1e18
    }
}

extension PlexProbeImages.Percentiles {
    init(p50: Double, p95: Double, p99: Double) {
        self.init([])
        self.p50 = p50
        self.p95 = p95
        self.p99 = p99
    }
}

/// A poster cell for the SwiftUI grids: the poster, or a plain tile while it decodes; the focused one scales up with
/// `Theme`'s focus animation.
struct PlexProbePosterCell: View {
    let slot: PlexProbePosterSlot
    let isFocused: Bool

    var body: some View {
        ZStack {
            Theme.tileFill
            if let image = slot.image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            }
        }
        .frame(width: PlexProbeImages.Grid.cellWidth, height: PlexProbeImages.Grid.cellHeight)
        .clipShape(RoundedRectangle(cornerRadius: PlexProbeGridLayout.cornerRadius))
        .scaleEffect(isFocused ? Theme.focusScale : 1)
        .shadow(color: .black.opacity(isFocused ? 0.5 : 0), radius: 20, y: 10)
        .zIndex(isFocused ? 1 : 0)
        .animation(Theme.focusAnimation, value: isFocused)
    }
}

/// The header over every grid: which grid, the margin, posters held, the script's state, the keys.
struct PlexProbeGridHeader: View {
    let model: PlexProbeGridModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.settingsRowSpacing) {
            Text(model.kind.title)
                .font(Theme.settingsRowFont)
                .foregroundStyle(Theme.primaryText)
            Text(statusLine)
                .font(Theme.settingsDetailFont)
                .foregroundStyle(Theme.secondaryText)
                .lineLimit(1)
        }
        .padding(.horizontal, PlexProbeGridLayout.sideInset)
        .padding(.top, 24)
        .frame(width: Theme.canvasSize.width, height: PlexProbeGridLayout.topInset - 20, alignment: .topLeading)
        .background(LinearGradient(colors: [.black, .black.opacity(0.85), .clear], startPoint: .top, endPoint: .bottom))
    }

    private var statusLine: String {
        let place = "Item \(model.focusedIndex + 1) of \(model.itemCount) · margin \(model.margin) "
            + "row\(model.margin == 1 ? "" : "s") · \(model.posters.held) posters decoded"
        switch model.script {
        case .idle:
            return place + " · Play/Pause: script · Menu: margin · Back: close"
        case .settling:
            return place + " · Script: waiting for the first posters… (Back stops)"
        case .running(let downs, let pages):
            return place + " · Script: \(downs) Down, \(pages) Channel Down… (Back stops)"
        case .finished(let text):
            return text
        }
    }
}
#endif
