#if MMTVL_DEV || DEBUG
import SwiftUI

/// M17 step 2.2: the probe's overlays on the 1920 × 1080 canvas (`LauncherRootView` scales it and puts the probe's
/// video view under it at window size). The list: classes on the left, their files on the right (title, resolution,
/// codecs). Over video: a banner panel while a file starts or after it failed. Titles show here only, never in a log.
struct PlexProbeView: View {
    let model: PlexProbeModel

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let grid = model.grid {
                gridView(grid)
            } else if model.overlay == .verdict {
                verdictSheet
            } else if model.playback == .none {
                list
            } else {
                playbackBanner
                playbackOverlays
            }
        }
        .frame(width: Theme.canvasSize.width, height: Theme.canvasSize.height, alignment: .topLeading)
    }

    // MARK: List

    var list: some View {
        VStack(alignment: .leading, spacing: Theme.menuTitleSpacing) {
            Text("Plex Probe")
                .font(Theme.settingsTitleFont)
                .foregroundStyle(Theme.primaryText)
            Text(statusLine)
                .font(Theme.settingsDetailFont)
                .foregroundStyle(Theme.secondaryText)
                .lineLimit(2)
            if model.phase == .ready {
                if let rows = model.decisionCheckRows {
                    // Step 4.1a: the Decision Check's table, variant → status (4.1b: and the decision's codes).
                    // Step 4.4: Up/Down move through it (it can be longer than the screen holds).
                    column(rows: rows.map { ($0.variant, Self.rowText($0)) }, focused: model.decisionCheckIndex,
                           isActive: false, capacity: PlexProbeLayout.listCapacity)
                    Text("Codes: general · transcode · direct play · ✓ can transcode · Up/Down: scroll · Back: close")
                        .font(Theme.settingsHintFont)
                        .foregroundStyle(Theme.secondaryText)
                } else if model.toolsOpen {
                    // Step 3.1: the list's Menu.
                    column(rows: model.tools.map(toolRow), focused: model.toolIndex, isActive: true,
                           capacity: PlexProbeLayout.listCapacity)
                    Text("Select: run · Back: close")
                        .font(Theme.settingsHintFont)
                        .foregroundStyle(Theme.secondaryText)
                } else {
                    HStack(alignment: .top, spacing: Theme.settingsColumnGap) {
                        column(rows: model.classes.map { ($0.mediaClass.title, $0.summary) },
                               focused: model.classIndex, isActive: model.column == .classes,
                               capacity: PlexProbeLayout.listCapacity)
                        column(rows: model.files.map { (Self.title(of: $0), Self.facts(of: $0)) },
                               focused: model.fileIndex, isActive: model.column == .files,
                               capacity: PlexProbeLayout.listCapacity)
                    }
                    Text(model.isRunningPosters || model.isRunningDecisionCheck ? "Back: stop"
                         : "Select: play · Play/Pause: play from 40 % · Menu: tools · Back: leave")
                        .font(Theme.settingsHintFont)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
        .padding(.horizontal, Theme.settingsSideMargin)
        .padding(.top, Theme.settingsBandHeight)
        .padding(.bottom, PlexProbeLayout.bottomMargin)
    }

    private var statusLine: String {
        switch model.phase {
        case .idle, .connecting: return "Connecting to the server…"
        case .scanning(let progress):
            return progress.phase == .listing
                ? "Reading the libraries (\(progress.done) of \(progress.total))…"
                : "Reading stream details (\(progress.done) of \(progress.total))…"
        case .failed(let text): return text
        case .ready:
            if let progress = model.posterProgress { return PlexProbeImages.progressText(progress) }
            if model.isRunningDecisionCheck {
                return "Decision Check: asking the server \(PlexProbeDecisionVariant.checkOrder.count) ways… (Back stops)"
            }
            if let notice = model.notice { return notice }
            guard let report = model.report else { return "" }
            return "\(report.itemsScanned) items in \(report.sectionsScanned) libraries · "
                + "\(report.classes.count - report.noneClasses.count) of \(report.classes.count) classes found"
        }
    }

    /// Step 4.4: the rows of `PlexProbeRowWindow` (all of them when they fit `capacity`, else a window around the
    /// focus with a "more" line above and below it). The panel's height is `PlexProbeLayout.panelHeight` of the rows
    /// shown, or of `capacity` when windowed.
    func column(rows: [(title: String, detail: String)], focused: Int, isActive: Bool, capacity: Int) -> some View {
        let window = PlexProbeRowWindow.make(count: rows.count, focused: focused, capacity: capacity)
        return VStack(alignment: .leading, spacing: Theme.settingsRowSpacing) {
            if rows.isEmpty {
                Text("None in the library")
                    .font(Theme.settingsRowFont)
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.horizontal, Theme.menuRowPadding)
                    .frame(height: Theme.liveMenuRowHeight)
            }
            if window.showsHints { moreLine(window.aboveText, symbol: "chevron.up") }
            ForEach(Array(window.range), id: \.self) { index in
                let row = rows[index]
                let isFocused = index == focused
                let isBright = isFocused && isActive
                HStack(spacing: Theme.menuRowPadding) {
                    Text(row.title)
                        .font(Theme.settingsRowFont)
                        .foregroundStyle(isBright ? Theme.focusedRowText : Theme.primaryText)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Text(row.detail)
                        .font(Theme.settingsDetailFont)
                        .foregroundStyle(isBright ? Theme.focusedRowSecondaryText : Theme.secondaryText)
                        .lineLimit(1)
                }
                .padding(.horizontal, Theme.menuRowPadding)
                .frame(height: Theme.liveMenuRowHeight)
                .background(isBright ? Theme.focusedRowFill
                                : isFocused ? Theme.settingsSelectedRowFill : Theme.settingsRowCapsuleFill,
                            in: RoundedRectangle(cornerRadius: Theme.liveMenuRowCornerRadius))
            }
            if window.showsHints { moreLine(window.belowText, symbol: "chevron.down") }
        }
        .padding(Theme.menuPanelPadding)
        .frame(width: Theme.settingsColumnWidth, alignment: .topLeading)
        .glassPanel()
    }

    /// Step 4.4: "⌃ 3 more" above or below a windowed list; an empty line of the same height when none are hidden there.
    private func moreLine(_ text: String, symbol: String) -> some View {
        HStack(spacing: Theme.settingsRowSpacing) {
            if !text.isEmpty {
                Image(systemName: symbol)
                Text(text)
            }
        }
        .font(Theme.settingsHintFont)
        .foregroundStyle(Theme.secondaryText)
        .padding(.horizontal, Theme.menuRowPadding)
        .frame(maxWidth: .infinity, minHeight: PlexProbeLayout.hintHeight, maxHeight: PlexProbeLayout.hintHeight,
               alignment: .leading)
    }

    private func toolRow(_ tool: PlexProbeModel.Tool) -> (title: String, detail: String) {
        switch tool {
        case .posters: ("Posters", "the largest movie library, up to \(PlexProbeImages.maxItems) items")
        case .grid(let kind): (kind.title, "\(PlexProbeGridLayout.itemCount) posters")
        case .decisionCheck: ("Decision Check", "\(PlexProbeDecisionVariant.checkOrder.count) ways to ask, on the focused file")
        }
    }

    /// Step 4.1b: a row's status ("no answer" for 0), then its decision's code numbers (general · transcode · direct
    /// play, "–" for one missing), and ✓ only when the codes say the server can transcode.
    static func rowText(_ row: PlexProbeDecisionCheck.Row) -> String {
        guard row.status != 0 else { return "no answer" }
        var text = "\(row.status)"
        if row.generalCode != nil || row.transcodeCode != nil || row.directPlayCode != nil {
            let codes = [row.generalCode, row.transcodeCode, row.directPlayCode].map { $0.map(String.init) ?? "–" }
            text += " · " + codes.joined(separator: " · ")
        }
        return row.canTranscode ? text + " ✓" : text
    }

    /// Step 3.2: the grid (the collection grid is drawn by `AppRouter` under the canvas) and its header.
    @ViewBuilder
    private func gridView(_ grid: PlexProbeGridModel) -> some View {
        ZStack(alignment: .top) {
            switch grid.kind {
            case .lazy: PlexProbeGridLazy(model: grid)
            case .windowed: PlexProbeGridWindowed(model: grid)
            case .collection: EmptyView()
            }
            PlexProbeGridHeader(model: grid)
        }
        .frame(width: Theme.canvasSize.width, height: Theme.canvasSize.height, alignment: .top)
    }

    static func title(of entry: PlexProbeCatalog.Entry) -> String {
        let title = entry.item.displayTitle
        return entry.item.media.count > 1 ? "\(title) (version \(entry.mediaIndex + 1))" : title
    }

    /// "4K · HEVC · TrueHD 8 ch · 72 Mb/s".
    static func facts(of entry: PlexProbeCatalog.Entry) -> String {
        let media = entry.media
        var parts: [String] = []
        if let resolution = media.videoResolution {
            parts.append(Int(resolution) != nil ? "\(resolution)p" : resolution.uppercased())
        }
        if let video = media.videoCodec { parts.append(video.uppercased()) }
        if let audio = media.audioCodec {
            parts.append(media.audioChannels.map { "\(audio.uppercased()) \($0) ch" } ?? audio.uppercased())
        }
        if let bitrate = media.bitrate { parts.append("\(bitrate / 1000) Mb/s") }
        return parts.joined(separator: " · ")
    }

    // MARK: Playback

    @ViewBuilder
    private var playbackBanner: some View {
        switch model.playback {
        case .starting, .failed:
            VStack(alignment: .leading, spacing: Theme.settingsRowSpacing) {
                Text(model.playingEntry.map(Self.title(of:)) ?? "")
                    .font(Theme.settingsRowFont)
                    .foregroundStyle(Theme.primaryText)
                    .lineLimit(1)
                if let entry = model.playingEntry {
                    Text(Self.facts(of: entry))
                        .font(Theme.settingsDetailFont)
                        .foregroundStyle(Theme.secondaryText)
                }
                if let decision = model.decisionText {
                    Text("Server: \(decision)")
                        .font(Theme.settingsDetailFont)
                        .foregroundStyle(Theme.secondaryText)
                        .lineLimit(4)
                }
                if case .failed(let text) = model.playback {
                    Text(text)
                        .font(Theme.settingsDetailFont)
                        .foregroundStyle(Theme.primaryText)
                        .lineLimit(3)
                    Text("Back: the list")
                        .font(Theme.settingsHintFont)
                        .foregroundStyle(Theme.secondaryText)
                } else {
                    Text("Loading…")
                        .font(Theme.settingsDetailFont)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .padding(Theme.menuPanelPadding)
            .frame(width: Theme.settingsColumnWidth, alignment: .leading)
            .glassPanel(role: .banner)
            .padding(.horizontal, Theme.settingsSideMargin)
            .padding(.vertical, Theme.settingsBandHeight)
        case .playing, .none:
            EmptyView()
        }
    }

    // MARK: Step 2.3: stats, menu, verdict

    @ViewBuilder
    var playbackOverlays: some View {
        if model.playback == .playing {
            HStack(alignment: .top, spacing: Theme.settingsColumnGap) {
                if model.overlay == .stats {
                    panel(title: "Stats", lines: Self.statsLines(model.snapshot, firstFrame: model.record?.firstFrameMilliseconds,
                                                                 decision: model.decisionText, paused: model.isPaused,
                                                                 server: model.serverView, playlist: model.playlistShape,
                                                                 audioOutput: model.audioOutput))
                }
                Spacer(minLength: 0)
                if model.overlay == .menu {
                    VStack(alignment: .leading, spacing: Theme.settingsRowSpacing) {
                        column(rows: model.menuItems.map(menuRow), focused: model.menuIndex, isActive: true,
                               capacity: PlexProbeLayout.menuCapacity)
                        if let status = seekStatus {
                            Text(status)
                                .font(Theme.settingsDetailFont)
                                .foregroundStyle(Theme.primaryText)
                                .lineLimit(2)
                                .padding(Theme.menuPanelPadding)
                                .frame(width: Theme.settingsColumnWidth, alignment: .leading)
                                .glassPanel(role: .banner)
                        }
                        Text("Left/Right: change · Select: apply · Back: close")
                            .font(Theme.settingsHintFont)
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
            }
            .padding(.horizontal, Theme.settingsSideMargin)
            .padding(.top, Theme.settingsBandHeight)
            .padding(.bottom, PlexProbeLayout.bottomMargin)
            if let message = model.message {
                VStack {
                    Spacer(minLength: 0)
                    Text(message)
                        .font(Theme.settingsDetailFont)
                        .foregroundStyle(Theme.primaryText)
                        .padding(Theme.menuPanelPadding)
                        .glassPanel(role: .banner)
                }
                .frame(width: Theme.canvasSize.width, height: Theme.canvasSize.height - Theme.settingsBandHeight)
            }
        }
    }

    private var seekStatus: String? {
        switch model.seekTest {
        case .running(let done, let total): "Seek test: \(done) of \(total)… (Back stops it)"
        case .finished(let summary): summary
        case nil: nil
        }
    }

    func panel(title: String, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: Theme.settingsRowSpacing) {
            Text(title)
                .font(Theme.settingsRowFont)
                .foregroundStyle(Theme.primaryText)
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(Theme.settingsDetailFont)
                    .foregroundStyle(Theme.secondaryText)
                    .lineLimit(1)
            }
        }
        .padding(Theme.menuPanelPadding)
        .frame(width: Theme.settingsColumnWidth, alignment: .leading)
        .glassPanel(role: .banner)
    }

    private func menuRow(_ item: PlexProbeModel.MenuItem) -> (title: String, detail: String) {
        switch item {
        case .option(let index):
            let option = model.options[index]
            return (option.title, option.value)
        case .audioTrack:
            return ("Audio Track", model.audioTrackText ?? model.snapshot?.properties["aid"] ?? "–")
        case .subtitleTrack:
            return ("Subtitles", model.subtitleTrackText ?? model.snapshot?.properties["sid"] ?? "–")
        case .displayMode:
            guard model.displayChoices.indices.contains(model.displayPick) else { return ("Display Mode", "Not available") }
            let pick = model.displayChoices[model.displayPick]
            let text = "\(pick.sizeText) \(pick.rateText)"
            return ("Display Mode", pick == model.displayCurrent ? text : "\(text) · Select")
        case .seekTest:
            return ("Seek Test", "\(PlexProbeModel.seekTestFractions.count) seeks")
        case .speakerWalk:
            return ("Speaker Walk", PlexProbeSpeakerWalk.rowDetail)
        case .transcode(let request):
            return (request.title, "HLS")
        }
    }

    var verdictSheet: some View {
        VStack(alignment: .leading, spacing: Theme.menuTitleSpacing) {
            Text("How did it play?")
                .font(Theme.settingsTitleFont)
                .foregroundStyle(Theme.primaryText)
            Text(model.record?.title ?? "")
                .font(Theme.settingsDetailFont)
                .foregroundStyle(Theme.secondaryText)
                .lineLimit(1)
            column(rows: model.verdictItems.map(verdictRow), focused: model.verdictIndex, isActive: true,
                   capacity: PlexProbeLayout.verdictCapacity)
            Text("Select: choose · Back: skip (the result is saved without a verdict)")
                .font(Theme.settingsHintFont)
                .foregroundStyle(Theme.secondaryText)
        }
        .padding(.horizontal, Theme.settingsSideMargin)
        .padding(.top, Theme.settingsBandHeight)
        .padding(.bottom, PlexProbeLayout.bottomMargin)
    }

    private func verdictRow(_ item: PlexProbeModel.VerdictItem) -> (title: String, detail: String) {
        switch item {
        case .good: ("Good", "")
        case .tag(let tag): (tag.title, model.verdictTags.contains(tag) ? "✓" : "")
        case .saveProblem: ("Save as Problem", model.verdictTags.isEmpty ? "no tags" : "\(model.verdictTags.count) tags")
        }
    }

    /// L19's facts, one line each. Numbers, codecs and colour names only.
    /// Step 4.1c: then the stalls, seek waits, cache lead and (transcodes) the server's view and the playlist's shape.
    /// Step 4.4: the Audio out line ends with the output device (`PlexProbeAudioOutput.panelText`).
    static func statsLines(_ snapshot: PlexProbeSnapshot?, firstFrame: Int?, decision: String?, paused: Bool,
                           server: PlexProbeMeasures.ServerView? = nil,
                           playlist: PlexProbeMeasures.PlaylistShape? = nil,
                           audioOutput: PlexProbeAudioOutput? = nil) -> [String] {
        guard let snapshot else { return ["Reading mpv…"] }
        let p = snapshot.properties
        func join(_ parts: [String?]) -> String { parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ") }
        func size(_ prefix: String) -> String? {
            guard let w = p["\(prefix)/w"], let h = p["\(prefix)/h"] else { return nil }
            return "\(w)×\(h)"
        }
        func video(_ prefix: String) -> String {
            join([size(prefix), p["\(prefix)/pixelformat"], p["\(prefix)/primaries"], p["\(prefix)/gamma"],
                  p["\(prefix)/sig-peak"].map { "peak \($0)" }])
        }
        func audio(_ prefix: String) -> String {
            join([p["\(prefix)/format"], p["\(prefix)/channel-count"].map { "\($0) ch" }, p["\(prefix)/hr-channels"],
                  p["\(prefix)/samplerate"].map { "\($0) Hz" }])
        }
        func fps(_ name: String) -> String? { snapshot.double(name).map { String(format: "%.3f", $0) } }
        func clock(_ seconds: Double?) -> String {
            guard let seconds, seconds.isFinite else { return "–" }
            let total = Int(seconds)
            return String(format: "%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60)
        }
        let render = snapshot.render
        return [
            "Decoder: " + join([p["hwdec-current"], p["video-format"]]),
            "Video in: " + video("video-params"),
            "Video out: " + video("video-out-params"),
            "Renderer: " + join([snapshot.drawnRenderer.map { snapshot.renderer == $0 ? $0 : "\(snapshot.renderer) → \($0)" }
                                    ?? snapshot.renderer, p["tone-mapping"].map { "tone-mapping \($0)" },
                                 p["target-peak"].map { "target-peak \($0)" }]),
            "Audio in: " + join([p["audio-codec-name"], audio("audio-params")]),
            "Audio out: " + join([p["current-ao"], audio("audio-out-params"),
                                  p["audio-spdif"].flatMap { $0.isEmpty ? nil : "spdif \($0)" },
                                  audioOutput?.panelText]),  // Step 4.4: the device the sound went to.
            "Rates: " + join([fps("container-fps").map { "file \($0)" }, fps("estimated-vf-fps").map { "filtered \($0)" },
                              fps("display-fps").map { "display \($0)" }, p["avsync"].map { "avsync \($0)" }]),
            "Dropped \(p["frame-drop-count"] ?? "?") · decoder \(p["decoder-frame-drop-count"] ?? "?") · delayed "
                + "\(p["vo-delayed-frame-count"] ?? "?") · mistimed \(p["mistimed-frame-count"] ?? "?")",
            String(format: "Draws %d · slow %d · longest render %.1f ms · longest gap %.1f ms", render.draws,
                   render.slowDraws, render.longestRenderMilliseconds, render.longestDrawGapMilliseconds),
            "Position \(clock(snapshot.double("time-pos"))) / \(clock(snapshot.double("duration")))"
                + (paused ? " · paused" : "") + (firstFrame.map { " · first frame \($0) ms" } ?? ""),
        ] + PlexProbeMeasures.lines(snapshot.measures, server: server, playlist: playlist)
            + (decision.map { ["Server: \($0)"] } ?? [])
    }
}
#endif
