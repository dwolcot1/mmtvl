import SwiftUI

/// M24 (D70, L12): the update popup and the What's New panel, a sibling of `PowerMenuView` and `TileMenuView`: a
/// centered glass panel on the 1920×1080 canvas (D29) with the title, an optional subtitle, the notes as a plain
/// bulleted list (no scrolling: six notes of 140 characters wrap to two lines each), the menus' rows (a lock on
/// Update Now while a PIN is set) and the hint. `LauncherRootView` dims the window behind it.
///
/// Every string from the model can come from the signed feed and is untrusted (L3): the title, subtitle and notes
/// are drawn with `Text(verbatim:)` only, never as Markdown, a `LocalizedStringKey` or an `AttributedString`.
struct UpdatePromptView: View {
    static let closeHint = "Select: choose · Back: close"
    static let backHint = "Select: choose · Back: back"
    static let bullet = "•"

    let prompt: UpdatePrompt
    let hasPIN: Bool
    var onHover: (Int) -> Void = { _ in }
    var onChoose: (Int) -> Void = { _ in }

    var body: some View {
        ZStack {
            VStack(alignment: .leading, spacing: Theme.settingsRowSpacing) {
                header
                if !prompt.notes.isEmpty {
                    notes
                        .padding(.bottom, Theme.updatePromptSectionSpacing - Theme.settingsRowSpacing)
                }
                ForEach(Array(prompt.items.enumerated()), id: \.element.id) { index, item in
                    row(item, isFocused: index == prompt.focusedIndex)
                        .contentShape(Rectangle())
                        .onHover { inside in if inside { onHover(index) } }
                        .onTapGesture { onChoose(index) }
                }
                Text(verbatim: hint)
                    .font(Theme.settingsHintFont)
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.top, Theme.menuTitleSpacing)
            }
            .padding(Theme.menuPanelPadding)
            .frame(width: panelWidth, alignment: .leading)
            .glassPanel()
        }
        .frame(width: Theme.canvasSize.width, height: Theme.canvasSize.height)
    }

    /// The update popup without notes is a menu like the power menu; with notes the panel is wider (two lines a note).
    private var panelWidth: CGFloat {
        prompt.notes.isEmpty ? Theme.liveMenuWidth : Theme.updatePromptWidth
    }

    private var hint: String {
        if case .updateNotes = prompt.kind { return Self.backHint }
        return Self.closeHint
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.settingsRowSpacing) {
            Text(verbatim: prompt.title)
                .font(Theme.liveMenuTitleFont)
                .foregroundStyle(Theme.primaryText)
                .lineLimit(1)
            if let subtitle = prompt.subtitle {
                Text(verbatim: subtitle)
                    .font(Theme.updatePromptSubtitleFont)
                    .foregroundStyle(Theme.secondaryText)
                    .lineLimit(1)
            }
        }
        .padding(.bottom, prompt.notes.isEmpty && prompt.subtitle != nil
                 ? Theme.updatePromptSectionSpacing - Theme.settingsRowSpacing
                 : Theme.menuTitleSpacing)
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: Theme.updatePromptNoteSpacing) {
            ForEach(Array(prompt.notes.enumerated()), id: \.offset) { _, note in
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text(verbatim: Self.bullet)
                        .foregroundStyle(Theme.secondaryText)
                        .frame(width: Theme.updatePromptBulletWidth, alignment: .leading)
                    Text(verbatim: note)
                        .foregroundStyle(Theme.primaryText)
                        .lineSpacing(Theme.updatePromptNoteLineSpacing)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(Theme.updatePromptNoteFont)
            }
        }
        .padding(.horizontal, Theme.menuRowPadding)
    }

    private func row(_ item: UpdatePrompt.Item, isFocused: Bool) -> some View {
        HStack(spacing: Theme.menuRowPadding) {
            Text(verbatim: item.title)
                .font(Theme.settingsRowFont)
                .foregroundStyle(isFocused ? Theme.focusedRowText : Theme.primaryText)
                .lineLimit(1)
            Spacer(minLength: 0)
            if hasPIN && item.action == .updateNow {
                Image(systemName: "lock.fill")
                    .font(Theme.settingsDetailFont)
                    .foregroundStyle(isFocused ? Theme.focusedRowSecondaryText : Theme.secondaryText)
            }
        }
        .padding(.horizontal, Theme.menuRowPadding)
        .frame(height: Theme.liveMenuRowHeight)
        .background(isFocused ? Theme.focusedRowFill : Color.clear,
                    in: RoundedRectangle(cornerRadius: Theme.liveMenuRowCornerRadius))
    }
}
