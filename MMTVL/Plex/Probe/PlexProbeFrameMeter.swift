#if MMTVL_DEV || DEBUG
import AppKit
import Darwin
import QuartzCore

/// What the grid's script needs from a frame meter (tests give a stub).
protocol PlexProbeFrameMetering: AnyObject {
    /// Starts measuring; `onFrame` runs once per display frame, on the main actor.
    func start(onFrame: @escaping () -> Void)
    /// Stops and returns the frames seen since `start`.
    func stop() -> PlexProbeFrameMeter.Summary
}

/// M17 step 3.2 (L21): frame intervals while a grid scrolls, from a display link on the screen MMTVL is on
/// (`NSScreen.displayLink`, macOS 14). Each callback's `timestamp` is the display frame it belongs to; a main thread
/// that misses frames shows up as an interval of two or more refreshes. What the render server does after the main
/// thread (a slow composite) isn't seen here.
final class PlexProbeFrameMeter: NSObject, PlexProbeFrameMetering {
    nonisolated struct Summary: Codable, Equatable, Sendable {
        var frames: Int
        /// The display's refresh interval.
        var displayIntervalMilliseconds: Double
        var p50: Double
        var p95: Double
        var p99: Double
        /// Intervals over 1.5× and over 2× the display's.
        var over150Percent: Int
        var over200Percent: Int
        var longestMilliseconds: Double

        static let empty = Summary(frames: 0, displayIntervalMilliseconds: 0, p50: 0, p95: 0, p99: 0, over150Percent: 0,
                                   over200Percent: 0, longestMilliseconds: 0)
    }

    /// The numbers from the frame intervals (ms) and the display's interval (ms).
    nonisolated static func summary(intervals: [Double], displayInterval: Double) -> Summary {
        guard !intervals.isEmpty else {
            var empty = Summary.empty
            empty.displayIntervalMilliseconds = round1(displayInterval)
            return empty
        }
        let sorted = intervals.sorted()
        return Summary(frames: intervals.count, displayIntervalMilliseconds: round1(displayInterval),
                       p50: round1(PlexProbeImages.percentile(sorted, 50)),
                       p95: round1(PlexProbeImages.percentile(sorted, 95)),
                       p99: round1(PlexProbeImages.percentile(sorted, 99)),
                       over150Percent: intervals.filter { $0 > displayInterval * 1.5 }.count,
                       over200Percent: intervals.filter { $0 > displayInterval * 2 }.count,
                       longestMilliseconds: round1(sorted.last ?? 0))
    }

    nonisolated private static func round1(_ value: Double) -> Double { (value * 100).rounded() / 100 }

    private var link: CADisplayLink?
    private var onFrame: (() -> Void)?
    private var lastTimestamp: CFTimeInterval?
    private var intervals: [Double] = []
    private var displayInterval: Double = 0
    private let screen: () -> NSScreen?

    /// `screen`: the screen to follow (the app gives the window's).
    init(screen: @escaping () -> NSScreen? = { NSScreen.main }) {
        self.screen = screen
    }

    func start(onFrame: @escaping () -> Void) {
        _ = stop()
        self.onFrame = onFrame
        intervals = []
        intervals.reserveCapacity(4096)
        lastTimestamp = nil
        guard let screen = screen() else { return }
        let link = screen.displayLink(target: self, selector: #selector(tick(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() -> Summary {
        link?.invalidate()
        link = nil
        onFrame = nil
        let summary = Self.summary(intervals: intervals, displayInterval: displayInterval)
        intervals = []
        return summary
    }

    @objc private func tick(_ link: CADisplayLink) {
        let refresh = link.targetTimestamp - link.timestamp
        if refresh > 0 { displayInterval = refresh * 1000 }
        if let lastTimestamp { intervals.append((link.timestamp - lastTimestamp) * 1000) }
        lastTimestamp = link.timestamp
        onFrame?()
    }

    /// `task_info`'s `phys_footprint` (what Activity Monitor shows as Memory); 0 if it can't be read.
    nonisolated static func physFootprint() -> UInt64 {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? info.phys_footprint : 0
    }
}
#endif
