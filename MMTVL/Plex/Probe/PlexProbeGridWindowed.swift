#if MMTVL_DEV || DEBUG
import SwiftUI

/// M17 step 3.2, L21 (B): MMTVL's own pattern (`GuideView`'s rows, M7n L4). Only a buffer of rows is built (a page
/// above the top row and two below), each at its row's place and keyed by its row number, and the whole stack moves
/// by the top row with `Theme`'s focus animation, so a scroll slides the rows instead of swapping what fixed slots
/// show. The row above the top row shows partly, as in a tvOS grid.
struct PlexProbeGridWindowed: View {
    let model: PlexProbeGridModel

    private typealias Grid = PlexProbeImages.Grid
    private typealias Layout = PlexProbeGridLayout

    /// A page above the top row and two below, within the rows.
    static func bufferedRows(topRow: Int, rows: Int) -> ClosedRange<Int> {
        guard rows > 0 else { return 0...0 }
        return max(topRow - 1 - Layout.rowsBelowTop, 0)...min(topRow + 2 * Layout.rowsBelowTop, rows - 1)
    }

    var body: some View {
        let buffered = Self.bufferedRows(topRow: model.topRow, rows: model.rows)
        ZStack(alignment: .topLeading) {
            ForEach(Array(buffered), id: \.self) { row in
                HStack(spacing: Grid.columnSpacing) {
                    ForEach(row * Grid.columns..<min((row + 1) * Grid.columns, model.itemCount), id: \.self) { index in
                        PlexProbePosterCell(slot: model.posters.slot(index), isFocused: index == model.focusedIndex)
                    }
                }
                .frame(width: Layout.rowWidth, height: Grid.cellHeight, alignment: .leading)
                .offset(y: CGFloat(row) * Layout.rowPitch)
            }
        }
        .offset(y: -CGFloat(model.topRow) * Layout.rowPitch)
        .animation(Theme.focusAnimation, value: model.topRow)
        .frame(width: Layout.rowWidth, height: Grid.cellHeight, alignment: .topLeading)
        .padding(.top, Layout.topInset)
        .frame(width: Theme.canvasSize.width, height: Theme.canvasSize.height, alignment: .top)
    }
}
#endif
