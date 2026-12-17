import Testing
@testable import MMTVL

/// M24 (D70, U-A, L12): the update popup's and the What's New panel's rows, focus, titles and outcomes.
struct UpdatePromptTests {
    static let notes = ReleaseNotes(version: "1.6.0", items: ["First note.", "Second note."])
    static let update = AvailableUpdate(version: "1.6.0", build: "62", notes: notes)
    static let bareUpdate = AvailableUpdate(version: "1.6.0", build: "62")

    static func prompt(_ kind: UpdatePrompt.Kind, installed: String = "1.5.0") -> UpdatePrompt {
        UpdatePrompt(kind, installedVersion: installed)
    }

    // MARK: Rows and focus

    @Test func rowsPerKind() {
        #expect(Self.prompt(.update(Self.update)).items.map(\.action) == [.whatsNew, .updateNow, .later])
        #expect(Self.prompt(.update(Self.update)).items.map(\.title) == ["What's New", "Update Now", "Later"])
        #expect(Self.prompt(.updateNotes(Self.update, Self.notes)).items.map(\.action) == [.updateNow, .later])
        #expect(Self.prompt(.afterUpdate(Self.notes)).items.map(\.action) == [.ok])
        #expect(Self.prompt(.afterUpdate(Self.notes)).items.map(\.title) == ["OK"])
        #expect(Self.prompt(.installed(Self.notes)).items.map(\.action) == [.ok])
    }

    @Test func noWhatsNewRowWithoutNotesAndLaterFocused() {
        let prompt = Self.prompt(.update(Self.bareUpdate))
        #expect(prompt.items.map(\.action) == [.updateNow, .later])
        #expect(prompt.focusedItem.action == .later)

        // Notes with no lines count as none.
        let empty = AvailableUpdate(version: "1.6.0", build: "62",
                                    notes: ReleaseNotes(version: "1.6.0", items: []))
        let emptyPrompt = Self.prompt(.update(empty))
        #expect(emptyPrompt.items.map(\.action) == [.updateNow, .later])
        #expect(emptyPrompt.focusedItem.action == .later)
    }

    @Test func whatsNewFocusedWithNotes() {
        #expect(Self.prompt(.update(Self.update)).focusedItem.action == .whatsNew)
    }

    @Test func neverFocusesUpdateNowByDefault() {
        for kind: UpdatePrompt.Kind in [.update(Self.update), .update(Self.bareUpdate),
                                        .updateNotes(Self.update, Self.notes)] {
            #expect(Self.prompt(kind).focusedItem.action != .updateNow)
        }
        #expect(Self.prompt(.updateNotes(Self.update, Self.notes)).focusedItem.action == .later)
        #expect(Self.prompt(.afterUpdate(Self.notes)).focusedItem.action == .ok)
        #expect(Self.prompt(.installed(Self.notes)).focusedItem.action == .ok)
    }

    @Test func upAndDownMoveClamped() {
        var prompt = Self.prompt(.update(Self.update))
        #expect(prompt.handle(.up) == UpdatePrompt.Outcome.none)
        #expect(prompt.focusedIndex == 0)
        for _ in 0..<10 { #expect(prompt.handle(.down) == UpdatePrompt.Outcome.none) }
        #expect(prompt.focusedItem.action == .later)
        _ = prompt.handle(.up)
        #expect(prompt.focusedItem.action == .updateNow)

        var single = Self.prompt(.afterUpdate(Self.notes))
        _ = single.handle(.down)
        _ = single.handle(.up)
        #expect(single.focusedIndex == 0)
    }

    // MARK: Outcomes

    @Test func selectChoosesTheFocusedItem() {
        var prompt = Self.prompt(.update(Self.update))
        var chosen: [UpdatePrompt.Outcome] = []
        for _ in 0..<3 {
            chosen.append(prompt.handle(.select))
            _ = prompt.handle(.down)
        }
        #expect(chosen == [.choose(.whatsNew), .choose(.updateNow), .choose(.later)])

        var after = Self.prompt(.afterUpdate(Self.notes))
        #expect(after.handle(.select) == .choose(.ok))
    }

    @Test func backAndMenuCloseOrGoBack() {
        for kind: UpdatePrompt.Kind in [.update(Self.update), .update(Self.bareUpdate), .afterUpdate(Self.notes),
                                        .installed(Self.notes)] {
            var prompt = Self.prompt(kind)
            #expect(prompt.handle(.back) == .close)
            #expect(prompt.handle(.menu) == .close)
        }
        var notes = Self.prompt(.updateNotes(Self.update, Self.notes))
        #expect(notes.handle(.back) == .back)
        #expect(notes.handle(.menu) == .back)
    }

    @Test func otherCommandsDoNothing() {
        var prompt = Self.prompt(.update(Self.update))
        for command in [RemoteCommand.left, .right, .playPause, .fastForward, .rewind, .channelUp, .channelDown,
                        .volumeUp, .volumeDown, .mute, .power, .powerMenu, .home] {
            #expect(prompt.handle(command) == UpdatePrompt.Outcome.none)
        }
        #expect(prompt.focusedIndex == 0)
    }

    @Test func chooseIndexFocusesAndChooses() {
        var prompt = Self.prompt(.update(Self.update))
        #expect(prompt.choose(index: 1) == .choose(.updateNow))
        #expect(prompt.focusedIndex == 1)
        #expect(prompt.choose(index: 2) == .choose(.later))
        #expect(prompt.choose(index: 3) == UpdatePrompt.Outcome.none)
        #expect(prompt.choose(index: -1) == UpdatePrompt.Outcome.none)
        #expect(prompt.focusedIndex == 2)
    }

    @Test func focusIndexMovesFocusInRange() {
        var prompt = Self.prompt(.update(Self.update))
        prompt.focus(index: 1)
        #expect(prompt.focusedItem.action == .updateNow)
        prompt.focus(index: 7)
        prompt.focus(index: -1)
        #expect(prompt.focusedIndex == 1)
    }

    // MARK: Titles and notes

    @Test func titlesAndSubtitles() {
        let update = Self.prompt(.update(Self.update))
        #expect(update.title == "Update Available")
        #expect(update.subtitle == "MMTVL 1.6.0")
        #expect(update.notes.isEmpty)

        let notes = Self.prompt(.updateNotes(Self.update, Self.notes))
        #expect(notes.title == "What's New in MMTVL 1.6.0")
        #expect(notes.subtitle == nil)
        #expect(notes.notes == ["First note.", "Second note."])

        for kind: UpdatePrompt.Kind in [.afterUpdate(Self.notes), .installed(Self.notes)] {
            let prompt = Self.prompt(kind, installed: "1.6.0")
            #expect(prompt.title == "What's New in MMTVL 1.6.0")
            #expect(prompt.subtitle == nil)
            #expect(prompt.notes == ["First note.", "Second note."])
        }
    }

    @Test func buildInSubtitleWhenTheVersionIsInstalled() {
        let prompt = Self.prompt(.update(AvailableUpdate(version: "1.5.0", build: "62")), installed: "1.5.0")
        #expect(prompt.subtitle == "MMTVL 1.5.0 (Build 62)")
    }

    @Test func feedTextStaysLiteral() {
        // The version comes from the signed feed unfiltered (step 2's review): kept as the characters it is.
        let odd = AvailableUpdate(version: "**1.6** <b>x</b>", build: "62",
                                  notes: ReleaseNotes(version: "**1.6** <b>x</b>", items: ["**x** <b>y</b>"]))
        #expect(Self.prompt(.update(odd)).subtitle == "MMTVL **1.6** <b>x</b>")
        let notes = Self.prompt(.updateNotes(odd, odd.notes!))
        #expect(notes.title == "What's New in MMTVL **1.6** <b>x</b>")
        #expect(notes.notes == ["**x** <b>y</b>"])
    }
}
