#if MMTVL_DEV || DEBUG
import SwiftUI

/// M17 step 3.2, L21 (A): SwiftUI's own lazy grid. A `LazyVGrid` of 7 fixed columns in a `ScrollView`, moved with
/// `ScrollViewReader.scrollTo` (the top row's first poster at the top, with `Theme`'s focus animation) whenever the
/// model's top row changes. Cells observe their own poster slot (`PlexProbePosterWindow`), so a poster arriving
/// redraws one cell. Scrolling by hand is off: the remote drives it.
struct PlexProbeGridLazy: View {
    let model: PlexProbeGridModel

    private typealias Grid = PlexProbeImages.Grid
    private typealias Layout = PlexProbeGridLayout

    var body: some View {
        let columns = Array(repeating: GridItem(.fixed(Grid.cellWidth), spacing: Grid.columnSpacing),
                            count: Grid.columns)
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(columns: columns, spacing: Grid.rowSpacing) {
                    ForEach(0..<model.itemCount, id: \.self) { index in
                        PlexProbePosterCell(slot: model.posters.slot(index), isFocused: index == model.focusedIndex)
                            .id(index)
                    }
                }
                .padding(.bottom, Theme.canvasSize.height)
            }
            .scrollDisabled(true)
            .scrollClipDisabled()
            .onChange(of: model.topRow) { _, row in
                withAnimation(Theme.focusAnimation) {
                    proxy.scrollTo(row * Grid.columns, anchor: .top)
                }
            }
        }
        .frame(width: Layout.rowWidth, height: Theme.canvasSize.height - Layout.topInset)
        .padding(.top, Layout.topInset)
        .frame(width: Theme.canvasSize.width, height: Theme.canvasSize.height, alignment: .top)
    }
}
#endif
