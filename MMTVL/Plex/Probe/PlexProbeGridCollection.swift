#if MMTVL_DEV || DEBUG
import AppKit
import QuartzCore
import SwiftUI

/// M17 step 3.2, L21 (C): AppKit's grid. An `NSCollectionView` (flow layout, 7 columns, layer-backed items whose
/// poster is a sublayer's `contents`) in an `NSScrollView`. It sits outside the scaled canvas, at window size (like the
/// probe's video view, `AppRouter.screenBody`), so `scale` turns canvas points into window points. The focus scales
/// the item's poster layer (`Theme.focusScale`, 0.3 s); the top row moves the clip view's origin, animated. Posters
/// come from the shared `PlexProbePosterWindow`; one arriving updates its item if it's on screen.
struct PlexProbeGridCollection: NSViewRepresentable {
    let model: PlexProbeGridModel
    /// Passed in (rather than read in `updateNSView`) so a change redraws this view.
    let focusedIndex: Int
    let topRow: Int
    let scale: CGFloat

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = PassiveScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = false
        scroll.hasHorizontalScroller = false
        scroll.verticalScrollElasticity = .none
        scroll.contentView.wantsLayer = true
        let collection = PassiveCollectionView()
        collection.wantsLayer = true
        collection.backgroundColors = [.clear]
        collection.isSelectable = false
        collection.collectionViewLayout = NSCollectionViewFlowLayout()
        collection.register(PosterItem.self, forItemWithIdentifier: PosterItem.identifier)
        collection.dataSource = context.coordinator
        collection.autoresizingMask = [.width]
        scroll.documentView = collection
        context.coordinator.attach(scroll: scroll, collection: collection)
        context.coordinator.update(focusedIndex: focusedIndex, topRow: topRow, scale: scale)
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.update(focusedIndex: focusedIndex, topRow: topRow, scale: scale)
    }

    static func dismantleNSView(_ scroll: NSScrollView, coordinator: Coordinator) {
        coordinator.detach()
    }

    /// QA m3: the remote alone scrolls it; a mouse wheel or trackpad would leave the focused row off screen.
    final class PassiveScrollView: NSScrollView {
        override func scrollWheel(with event: NSEvent) {}
    }

    /// Never takes the keyboard: MMTVL's input goes through `InputRouter`.
    final class PassiveCollectionView: NSCollectionView {
        override var acceptsFirstResponder: Bool { false }
        /// QA m3: wheel events stop here too, whatever passes them on.
        override func scrollWheel(with event: NSEvent) {}
    }

    final class Coordinator: NSObject, NSCollectionViewDataSource {
        private let model: PlexProbeGridModel
        private weak var scroll: NSScrollView?
        private weak var collection: NSCollectionView?
        private var focusedIndex = -1
        private var topRow = -1
        private var scale: CGFloat = 0

        init(model: PlexProbeGridModel) {
            self.model = model
        }

        func attach(scroll: NSScrollView, collection: NSCollectionView) {
            self.scroll = scroll
            self.collection = collection
            model.posters.onChange = { [weak self] index in self?.posterChanged(index) }
        }

        func detach() {
            model.posters.onChange = nil
        }

        func update(focusedIndex: Int, topRow: Int, scale: CGFloat) {
            guard let collection, let scroll else { return }
            if scale != self.scale, scale > 0 {
                self.scale = scale
                layout(collection, scale: scale)
                collection.reloadData()
                self.focusedIndex = focusedIndex
                self.topRow = topRow
                scrollTo(topRow, scroll: scroll, animated: false)
                return
            }
            if focusedIndex != self.focusedIndex {
                item(self.focusedIndex)?.setFocused(false, animated: true)
                item(focusedIndex)?.setFocused(true, animated: true)
                self.focusedIndex = focusedIndex
            }
            if topRow != self.topRow {
                self.topRow = topRow
                scrollTo(topRow, scroll: scroll, animated: true)
            }
        }

        private func layout(_ collection: NSCollectionView, scale: CGFloat) {
            typealias Grid = PlexProbeImages.Grid
            typealias Layout = PlexProbeGridLayout
            guard let flow = collection.collectionViewLayout as? NSCollectionViewFlowLayout else { return }
            flow.itemSize = NSSize(width: Grid.cellWidth * scale, height: Grid.cellHeight * scale)
            flow.minimumInteritemSpacing = Grid.columnSpacing * scale
            flow.minimumLineSpacing = Grid.rowSpacing * scale
            // Room at the end so the last rows can come to the top, like the SwiftUI grids.
            flow.sectionInset = NSEdgeInsets(top: Layout.topInset * scale, left: Layout.sideInset * scale,
                                             bottom: Theme.canvasSize.height * scale, right: Layout.sideInset * scale)
            flow.invalidateLayout()
        }

        private func scrollTo(_ row: Int, scroll: NSScrollView, animated: Bool) {
            let origin = NSPoint(x: 0, y: CGFloat(row) * PlexProbeGridLayout.rowPitch * scale)
            if animated {
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.3
                    context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                    scroll.contentView.animator().setBoundsOrigin(origin)
                }
            } else {
                scroll.contentView.setBoundsOrigin(origin)
            }
            scroll.reflectScrolledClipView(scroll.contentView)
        }

        private func item(_ index: Int) -> PosterItem? {
            guard index >= 0, index < model.itemCount else { return nil }
            return collection?.item(at: IndexPath(item: index, section: 0)) as? PosterItem
        }

        private func posterChanged(_ index: Int) {
            item(index)?.setImage(model.posters.image(index))
        }

        func numberOfSections(in collectionView: NSCollectionView) -> Int { 1 }

        func collectionView(_ collectionView: NSCollectionView, numberOfItemsInSection section: Int) -> Int {
            model.itemCount
        }

        func collectionView(_ collectionView: NSCollectionView,
                            itemForRepresentedObjectAt indexPath: IndexPath) -> NSCollectionViewItem {
            let item = collectionView.makeItem(withIdentifier: PosterItem.identifier, for: indexPath)
            if let poster = item as? PosterItem {
                poster.cornerRadius = PlexProbeGridLayout.cornerRadius * scale
                poster.setImage(model.posters.image(indexPath.item))
                poster.setFocused(indexPath.item == focusedIndex, animated: false)
            }
            return item
        }
    }

    /// A layer-backed item: a rounded poster layer (the tile colour until the poster arrives).
    final class PosterItem: NSCollectionViewItem {
        static let identifier = NSUserInterfaceItemIdentifier("PlexProbePoster")
        private let poster = CALayer()
        var cornerRadius: CGFloat = 12 {
            didSet { poster.cornerRadius = cornerRadius }
        }

        override func loadView() {
            let view = NSView()
            view.wantsLayer = true
            view.layer?.masksToBounds = false
            poster.masksToBounds = true
            poster.contentsGravity = .resizeAspectFill
            poster.backgroundColor = NSColor.white.withAlphaComponent(0.12).cgColor
            poster.actions = ["contents": NSNull(), "bounds": NSNull(), "position": NSNull()]
            view.layer?.addSublayer(poster)
            self.view = view
        }

        override func viewDidLayout() {
            super.viewDidLayout()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            poster.bounds = view.bounds
            poster.position = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
            CATransaction.commit()
        }

        func setImage(_ image: CGImage?) {
            poster.contents = image
        }

        func setFocused(_ focused: Bool, animated: Bool) {
            view.layer?.zPosition = focused ? 1 : 0
            CATransaction.begin()
            CATransaction.setDisableActions(!animated)
            CATransaction.setAnimationDuration(0.3)
            CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeOut))
            let scale = focused ? Theme.focusScale : 1
            poster.transform = CATransform3DMakeScale(scale, scale, 1)
            CATransaction.commit()
        }

        override func prepareForReuse() {
            super.prepareForReuse()
            poster.contents = nil
            setFocused(false, animated: false)
        }
    }
}
#endif
