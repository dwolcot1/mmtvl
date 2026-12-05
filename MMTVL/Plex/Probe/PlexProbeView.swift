#if MMTVL_DEV || DEBUG
import SwiftUI

/// M17 step 2.2: the probe's overlays on the 1920 × 1080 canvas (`LauncherRootView` scales it and puts the probe's
/// video view under it at window size). The list: classes on the left, their files on the right (title, resolution,
/// codecs). Over video: a banner panel while a file starts or after it failed. Titles show here only, never in a log.
struct PlexProbeView: View {
    let model: PlexProbeModel

    var body: some View {
        ZStack(alignment: .topLeading) {
            if model.playback == .none {
                list
            } else {
                playbackBanner
            }
        }
        .frame(width: Theme.canvasSize.width, height: Theme.canvasSize.height, alignment: .topLeading)
    }

    // MARK: List

    private var list: some View {
        VStack(alignment: .leading, spacing: Theme.menuTitleSpacing) {
            Text("Plex Probe")
                .font(Theme.settingsTitleFont)
                .foregroundStyle(Theme.primaryText)
            Text(statusLine)
                .font(Theme.settingsDetailFont)
                .foregroundStyle(Theme.secondaryText)
                .lineLimit(2)
            if model.phase == .ready {
                HStack(alignment: .top, spacing: Theme.settingsColumnGap) {
                    column(rows: model.classes.map { ($0.mediaClass.title, $0.summary) },
                           focused: model.classIndex, isActive: model.column == .classes)
                    column(rows: model.files.map { (Self.title(of: $0), Self.facts(of: $0)) },
                           focused: model.fileIndex, isActive: model.column == .files)
                }
                Text("Select: play · Play/Pause: play from 40 % · Back: leave")
                    .font(Theme.settingsHintFont)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .padding(.horizontal, Theme.settingsSideMargin)
        .padding(.vertical, Theme.settingsBandHeight)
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
            if let notice = model.notice { return notice }
            guard let report = model.report else { return "" }
            return "\(report.itemsScanned) items in \(report.sectionsScanned) libraries · "
                + "\(report.classes.count - report.noneClasses.count) of \(report.classes.count) classes found"
        }
    }

    /// A window of `PlexProbeModel.visibleRows` rows around the focus.
    private func column(rows: [(title: String, detail: String)], focused: Int, isActive: Bool) -> some View {
        let count = PlexProbeModel.visibleRows
        let first = min(max(focused - count / 2, 0), max(rows.count - count, 0))
        let window = Array(rows.enumerated()).dropFirst(first).prefix(count)
        return VStack(alignment: .leading, spacing: Theme.settingsRowSpacing) {
            if rows.isEmpty {
                Text("None in the library")
                    .font(Theme.settingsRowFont)
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.horizontal, Theme.menuRowPadding)
                    .frame(height: Theme.liveMenuRowHeight)
            }
            ForEach(Array(window), id: \.offset) { index, row in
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
        }
        .padding(Theme.menuPanelPadding)
        .frame(width: Theme.settingsColumnWidth, alignment: .topLeading)
        .glassPanel()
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
                        .lineLimit(2)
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
}
#endif
