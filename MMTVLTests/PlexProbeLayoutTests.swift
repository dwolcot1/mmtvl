#if MMTVL_DEV || DEBUG
import AppKit
import SwiftUI
import Testing
@testable import MMTVL

/// M17 step 4.4: the probe's lists fit the TV's 1920 × 1080 canvas. `PlexProbeRowWindow`'s window keeps the focused row
/// in view, and every probe screen, laid out at its fullest, ends inside the canvas.
@MainActor
struct PlexProbeLayoutTests {
    private typealias F = PlexProbeFixtures
    private typealias W = PlexProbeRowWindow

    // MARK: The window

    @Test func rowsThatFitShowWhole() {
        for capacity in 2...12 {
            for count in 0...capacity {
                for focused in -1...max(count, 0) {
                    let window = W.make(count: count, focused: focused, capacity: capacity)
                    #expect(window.range == 0..<count)
                    #expect(!window.showsHints && window.hiddenAbove == 0 && window.hiddenBelow == 0)
                    #expect(window.aboveText.isEmpty && window.belowText.isEmpty)
                }
            }
        }
    }

    @Test func theFocusedRowIsAlwaysShown() {
        for capacity in 2...12 {
            for count in (capacity + 1)...60 {
                for focused in 0..<count {
                    let window = W.make(count: count, focused: focused, capacity: capacity)
                    #expect(window.range.contains(focused), "count \(count) focus \(focused) capacity \(capacity)")
                    // One row's height for the two "more" lines: the panel is as high as `capacity` rows.
                    #expect(window.range.count == capacity - 1)
                    #expect(window.range.lowerBound >= 0 && window.range.upperBound <= count)
                    #expect(window.showsHints)
                    #expect(window.hiddenAbove == window.range.lowerBound)
                    #expect(window.hiddenAbove + window.range.count + window.hiddenBelow == count)
                }
            }
        }
    }

    @Test func theHintsAtTheTopMiddleAndBottom() {
        // 16 rows (the playback menu), 9 slots: 8 rows shown.
        let top = W.make(count: 16, focused: 0, capacity: 9)
        #expect(top.range == 0..<8)
        #expect(top.aboveText == "" && top.belowText == "8 more")
        let middle = W.make(count: 16, focused: 8, capacity: 9)
        #expect(middle.range == 4..<12)
        #expect(middle.aboveText == "4 more" && middle.belowText == "4 more")
        let bottom = W.make(count: 16, focused: 15, capacity: 9)
        #expect(bottom.range == 8..<16)
        #expect(bottom.aboveText == "8 more" && bottom.belowText == "")
        // A focus outside the rows counts as the nearest row.
        #expect(W.make(count: 16, focused: -1, capacity: 9) == top)
        #expect(W.make(count: 16, focused: 99, capacity: 9) == bottom)
        #expect(W.make(count: 0, focused: 0, capacity: 9).range.isEmpty)
    }

    @Test func eachScreensCapacityFitsTheCanvasByTheTokens() {
        // The arithmetic in `PlexProbeLayout`'s comments: where each list starts, what follows it.
        let canvas = Theme.canvasSize.height
        #expect(Theme.settingsBandHeight + 144 + PlexProbeLayout.panelHeight(rows: PlexProbeLayout.listCapacity) + 43
                + PlexProbeLayout.minimumClearance <= canvas)
        #expect(Theme.settingsBandHeight + 117 + PlexProbeLayout.panelHeight(rows: PlexProbeLayout.verdictCapacity) + 75
                <= canvas)
        #expect(Theme.settingsBandHeight + PlexProbeLayout.panelHeight(rows: PlexProbeLayout.menuCapacity) + 193 <= canvas)
        #expect(2 * PlexProbeLayout.hintHeight + 2 * Theme.settingsRowSpacing == PlexProbeLayout.rowPitch)
        #expect(PlexProbeModel.visibleRows == PlexProbeLayout.listCapacity - 1)
    }

    // MARK: Laid out

    private func height(_ view: some View) -> CGFloat {
        let host = NSHostingView(rootView: view.frame(width: Theme.canvasSize.width, alignment: .topLeading))
        return host.fittingSize.height
    }

    /// Step 4.4 fix round: where a screen's last line ends (its laid-out height less its bottom padding).
    private func bottom(_ view: some View) -> CGFloat { height(view) - PlexProbeLayout.bottomMargin }

    /// Every screen leaves `minimumClearance` (40) under its last line, for TVs that overscan.
    private var limit: CGFloat { Theme.canvasSize.height - PlexProbeLayout.minimumClearance }

    /// A second status line (the status wraps at most to two): the list screen's worst case.
    private static let secondStatusLine: CGFloat = 27

    private func makeModel() -> (PlexProbeModel, StubProbePlayer) {
        let player = StubProbePlayer()
        let server = F.fakeServer()
        server.on("GET \(F.host)/video/:/transcode/universal/decision", json: """
            {"MediaContainer":{"generalDecisionCode":1000,"generalDecisionText":"Direct play OK.",
              "directPlayDecisionCode":1000,"Metadata":[{"Media":[{"Part":[{"decision":"directplay"}]}]}]}}
            """)
        let model = PlexProbeModel(environment: PlexProbeModel.Environment(
            server: { (F.server, F.token) }, client: F.client, network: server.network, makePlayer: { player },
            displayModes: StubDisplayModes(), statsInterval: .seconds(3600)))
        return (model, player)
    }

    @Test func theListScreensFit() async {
        let (model, _) = makeModel()
        model.open()
        await model.loadTask?.value
        #expect(model.classes.count > PlexProbeLayout.listCapacity, "the classes column is windowed")
        for _ in 0..<model.classes.count { _ = model.handle(.down) }
        let classes = bottom(PlexProbeView(model: model).list)
        #expect(classes + Self.secondStatusLine <= limit, "classes column: \(classes)")
        _ = model.handle(.menu)
        #expect(model.toolsOpen)
        let tools = bottom(PlexProbeView(model: model).list)
        #expect(tools + Self.secondStatusLine <= limit, "tools: \(tools)")
        // The Decision Check's table (10 rows) has the list screen's layout; laid out on its own here.
        let rows = (0..<10).map { ("variant-\($0)", "200 · 1000 · 1000 · – ✓") }
        let table = height(VStack { PlexProbeView(model: model).column(rows: rows, focused: 9, isActive: false,
                                                                       capacity: PlexProbeLayout.listCapacity) })
        #expect(table == PlexProbeLayout.panelHeight(rows: PlexProbeLayout.listCapacity), "table: \(table)")
    }

    @Test func thePlaybackMenuStatsAndVerdictFit() async {
        let (model, player) = makeModel()
        model.open()
        await model.loadTask?.value
        let index = model.classes.firstIndex { !$0.isNone }!
        for _ in 0..<index { _ = model.handle(.down) }
        _ = model.handle(.right)
        _ = model.handle(.select)
        await model.playTask?.value
        player.onEvent?(.playing(milliseconds: 420))
        #expect(model.playback == .playing)
        // The menu at its last row, with the seek test's panel under it.
        _ = model.handle(.menu)
        player.seekAnswer = nil
        let seek = model.menuItems.firstIndex(of: .seekTest)!
        for _ in 0..<seek { _ = model.handle(.down) }
        _ = model.handle(.select)
        if case .running = model.seekTest {} else { Issue.record("expected the seek test to run") }
        let menu = bottom(PlexProbeView(model: model).playbackOverlays)
        #expect(menu <= limit, "menu: \(menu)")
        _ = model.handle(.back)
        // The stats panel at its fullest: 17 lines.
        let lines = (0..<17).map { "Line \($0): 3840×2160 · yuv420p10 · bt.2020 · pq · peak 10.0" }
        let stats = height(VStack { PlexProbeView(model: model).panel(title: "Stats", lines: lines) }
            .padding(.top, Theme.settingsBandHeight))
        #expect(stats <= limit, "stats: \(stats)")
        // The verdict sheet (11 rows).
        _ = model.handle(.back)
        _ = model.handle(.back)
        #expect(model.overlay == .verdict)
        #expect(model.verdictItems.count > PlexProbeLayout.verdictCapacity)
        for _ in 0..<model.verdictItems.count { _ = model.handle(.down) }
        let verdict = bottom(PlexProbeView(model: model).verdictSheet)
        #expect(verdict <= limit, "verdict: \(verdict)")
    }
}
#endif
