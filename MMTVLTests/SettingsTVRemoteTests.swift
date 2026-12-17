import Foundation
import Testing
@testable import MMTVL

/// M23 step 9: Settings → Remote & Input → TV Remote, and learning a TV remote button.
struct SettingsTVRemoteTests {
    private static func enabled(_ on: Bool) -> AppSettings {
        var settings = AppSettings()
        settings.tvRemoteEnabled = on
        return settings
    }

    @Test func theTVRemoteRowShowsOnRemoteAndInput() {
        let (model, _) = makeSettingsModel()
        model.open(.remoteInput)
        let ids = model.actionRowIDs
        #expect(ids.firstIndex(of: "tvRemote") == ids.firstIndex(of: "siriRemote")! + 1)
        let row = model.row(id: "tvRemote")
        #expect(row?.title == "TV Remote")
        #expect(row?.action == .push(.tvRemote))
        #expect(row?.showsDisclosure == true)
        // Off by default (D69).
        #expect(row?.value == "Off")

        let (on, _) = makeSettingsModel(settings: Self.enabled(true))
        on.open(.remoteInput)
        #expect(on.row(id: "tvRemote")?.value == "On")
    }

    @Test func offShowsOnlyTheToggle() {
        let (model, recorder) = makeSettingsModel()
        model.open(.tvRemote)
        #expect(model.pageTitle == "TV Remote")
        #expect(model.focusableRowIDs == ["tvRemote.enabled"])
        let toggle = model.row(id: "tvRemote.enabled")
        #expect(toggle?.title == "Use TV Remote")
        #expect(toggle?.value == "Off")
        #expect(toggle?.action == .toggle(.tvRemoteEnabled))
        #expect(toggle?.description == "Use the TV's own remote for the arrows, Select, Back and Play/Pause, over HDMI-CEC. "
            + "HDMI-CEC must be on in the TV's settings.")
        #expect(model.sections.first?.footer == "MMTVL only listens: it shares the Mac's HDMI-CEC with macOS.")

        // Turning it on saves at once and shows the status rows.
        model.activate(rowID: "tvRemote.enabled")
        #expect(recorder.appliedSettings.last?.tvRemoteEnabled == true)
        #expect(model.row(id: "tvRemote.enabled")?.value == "On")
        #expect(model.focusableRowIDs == ["tvRemote.enabled", "tvRemote.status", "tvRemote.lastButton"])
        // And off again.
        model.activate(rowID: "tvRemote.enabled")
        #expect(recorder.appliedSettings.last?.tvRemoteEnabled == false)
        #expect(model.focusableRowIDs == ["tvRemote.enabled"])
    }

    @Test func onShowsStatusAndLastButton() {
        let (model, recorder) = makeSettingsModel(settings: Self.enabled(true))
        model.open(.tvRemote)
        let expected: [(CECRemoteStatus, String)] = [
            (.listening, "Listening"), (.notAvailable, "HDMI-CEC Not Available"), (.noDisplay, "No HDMI Display"),
        ]
        for (status, text) in expected {
            recorder.tvRemote.status = status
            model.refreshStatus()
            #expect(model.row(id: "tvRemote.status")?.value == text)
            #expect(model.row(id: "tvRemote.status")?.action == nil)
        }

        let lastButton = model.row(id: "tvRemote.lastButton")
        #expect(lastButton?.value == "None Yet")
        #expect(lastButton?.detail == nil)
        #expect(lastButton?.action == nil)
        #expect(lastButton?.description
            == "Press a button on the TV's remote. If nothing shows here, the TV isn't sending its buttons to the Mac.")

        let ages: [(UInt8, TimeInterval, String, String)] = [
            (0x01, 0.4, "Up", "just now"), (0x71, 12.6, "Blue", "12 s ago"), (0x52, 185, "Key 0x52", "3 min ago"),
        ]
        for (code, age, name, when) in ages {
            recorder.tvRemote.lastKeyCode = code
            recorder.tvRemote.lastKeyAge = age
            model.refreshStatus()
            #expect(model.row(id: "tvRemote.lastButton")?.value == name)
            #expect(model.row(id: "tvRemote.lastButton")?.detail == when)
        }
    }

    /// A key arriving while the page shows: the app's `scheduleSettingsRefresh(.tvRemote)` reaches the rows.
    @Test func aPartialRefreshUpdatesTheRows() {
        let (model, recorder) = makeSettingsModel(settings: Self.enabled(true))
        model.open(.tvRemote)
        recorder.tvRemote = TVRemoteSettingsStatus(status: .listening, lastKeyCode: 0x0D, lastKeyAge: 0)
        model.refreshStatus(.tvRemote)
        #expect(model.row(id: "tvRemote.status")?.value == "Listening")
        #expect(model.row(id: "tvRemote.lastButton")?.value == "Back")
        #expect(model.row(id: "tvRemote.lastButton")?.detail == "just now")
    }

    @Test func aLearnedCECButtonIsConfirmedByName() throws {
        let (model, recorder) = makeSettingsModel()
        var now = Date(timeIntervalSince1970: 1_000_000)
        model.now = { now }
        model.perform(.push(.remoteButtons))
        model.perform(.push(.remoteCommand(.home)))
        model.perform(.startLearning(.home))
        #expect(model.row(id: "learn.prompt")?.detail == "On a remote, a keyboard or a game controller. Waits 10 seconds.")
        let handler = try #require(recorder.learningHandler)
        let blue = InputBinding.Trigger.cec(code: 0x71)
        handler(blue)
        #expect(model.page == .confirmLearn(.home, blue))
        #expect(model.pageTitle == "Use TV Remote Blue for Home?")
        now += 1
        model.press(.select)
        #expect(recorder.appliedBindings.last?.binding(matching: blue)?.command == .home)
        // The command page lists it by name, with its kind.
        #expect(model.page == .remoteCommand(.home))
        let row = model.sections.flatMap(\.rows).first { $0.title == "TV Remote Blue" }
        #expect(row?.detail?.hasPrefix("TV Remote") == true)
    }

    @Test func aCECBindingRowHasNoWorksInOtherAppsRow() {
        let (model, _) = makeSettingsModel()
        model.open(.remoteButtons)
        model.perform(.push(.remoteBinding(.home, .cec(code: 0x09))))
        #expect(model.row(id: "binding.global") == nil)
        #expect(model.row(id: "binding.remove")?.action == .removeBinding(.cec(code: 0x09)))
    }
}
