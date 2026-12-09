#if MMTVL_DEV || DEBUG
import CoreGraphics

/// M17 step 4.4: which rows of a probe list show. The probe's lists (the classes and files, the tools, the Decision
/// Check's table, the playback menu, the verdict sheet) had grown past the bottom of the TV's 1920 × 1080 canvas.
/// A list that fits its screen's `capacity` shows whole; a longer one shows `capacity - 1` rows around the focus and a
/// line above and below them saying how many rows are hidden there (the two lines take one row's height, so the panel
/// is the same height either way). The window is worked out from the focus alone, like the probe's old column.
nonisolated struct PlexProbeRowWindow: Equatable {
    /// The rows shown.
    let range: Range<Int>
    let hiddenAbove: Int
    let hiddenBelow: Int
    /// Whether the two "more" lines show (the list is longer than its capacity).
    let showsHints: Bool

    /// `focused` outside the rows (the Decision Check's table before 4.4 passed -1) counts as the nearest row.
    static func make(count: Int, focused: Int, capacity: Int) -> Self {
        guard count > 0 else { return Self(range: 0..<0, hiddenAbove: 0, hiddenBelow: 0, showsHints: false) }
        let capacity = max(capacity, 2)
        guard count > capacity else {
            return Self(range: 0..<count, hiddenAbove: 0, hiddenBelow: 0, showsHints: false)
        }
        let visible = capacity - 1
        let focus = min(max(focused, 0), count - 1)
        let first = min(max(focus - visible / 2, 0), count - visible)
        return Self(range: first..<(first + visible), hiddenAbove: first, hiddenBelow: count - first - visible,
                    showsHints: true)
    }

    /// "3 more", or "" when none are hidden above.
    var aboveText: String { hiddenAbove > 0 ? "\(hiddenAbove) more" : "" }
    /// "12 more", or "" when none are hidden below.
    var belowText: String { hiddenBelow > 0 ? "\(hiddenBelow) more" : "" }
}

/// M17 step 4.4: how many rows each probe screen's list holds on the 1920 × 1080 canvas, from the Theme tokens.
/// A row is `liveMenuRowHeight` (72) plus `settingsRowSpacing` (8) between rows, so a panel of n rows is
/// 2 × `menuPanelPadding` (64) + 80 n − 8 high. Text heights are SF's at Theme's sizes (48 → 58, 30 → 36, 22 → 27).
/// `PlexProbeLayoutTests` lays each screen out at its fullest and checks it ends inside the canvas.
enum PlexProbeLayout {
    static let rowPitch = Theme.liveMenuRowHeight + Theme.settingsRowSpacing
    /// One "more" line: two of them with their spacing take one row pitch (2 × 32 + 2 × 8 = 80).
    static let hintHeight = (Theme.liveMenuRowHeight - Theme.settingsRowSpacing) / 2
    /// The padding under every probe screen.
    static let bottomMargin = Theme.menuPanelPadding
    /// Step 4.4 fix round: every screen's last line ends at least this far above the canvas's bottom (TV overscan).
    static let minimumClearance: CGFloat = 40

    /// The list screen (classes and files, the tools, the Decision Check's table): the list starts under the title
    /// (58), the status (up to 2 lines, 54) and their spacing (2 × 16) at 104 + 144 = 248, and the hint line (16 + 27)
    /// and the bottom margin (40, as the other screens leave) follow it: 1080 − 248 − 83 = 749 left, 8 rows (696).
    static let listCapacity = 8
    /// The verdict sheet: title (58), the file's line (27) and their spacing: the list starts at 104 + 117 = 221;
    /// 1080 − 221 − 75 = 784 left, 9 rows (776).
    static let verdictCapacity = 9
    /// The playback menu: the list starts at 104; under it the seek test's panel (8 + 64 + 54 = 126), the hint line
    /// (8 + 27) and the bottom margin (32): 1080 − 104 − 193 = 783 left, 9 rows (776).
    static let menuCapacity = 9

    /// A list panel's height with `rows` row slots (the hint lines count as one).
    static func panelHeight(rows: Int) -> CGFloat {
        2 * Theme.menuPanelPadding + CGFloat(rows) * rowPitch - Theme.settingsRowSpacing
    }
}
#endif
