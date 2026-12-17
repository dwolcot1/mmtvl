import Foundation
import os

/// M23 (L10): the TV sent Standby on HDMI-CEC (turned off with its own remote), heard by the TV remote's listener
/// (`CECRemoteInput.onTVStandby`). `ReceiverPowerWatch`'s two rules, with its constants: a Standby within
/// `ownPowerOffWindow` of MMTVL's own Power-off is that Power-off's (its Standby to all), and `onTurnedOff` runs at most
/// once in `turnedOffInterval`, so a device on the bus forging Standby frames (any HDMI device can, about 11 a second)
/// can't keep pulling the screen home. Only while Use TV Remote is on, since nothing listens otherwise. Main actor.
final class TVStandbyWatch {
    private static let logger = Logger(subsystem: "dev.mmtvl.launcher", category: "CEC")

    var onTurnedOff: () -> Void = {}

    private var ownPowerOffAt: TimeInterval?
    private var lastTurnedOffAt: TimeInterval?
    private let now: () -> TimeInterval

    init(now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.now = now
    }

    /// MMTVL's Power-off started (`PowerController.onPowerOff`).
    func noteOwnPowerOff() {
        ownPowerOffAt = now()
    }

    /// The TV sent Standby.
    func standbySeen() {
        let time = now()
        if let ownPowerOffAt, time - ownPowerOffAt < ReceiverPowerWatch.ownPowerOffWindow {
            Self.logger.debug("TV standby: right after MMTVL's own Power-off; ignored")
            return
        }
        if let lastTurnedOffAt, time - lastTurnedOffAt < ReceiverPowerWatch.turnedOffInterval {
            Self.logger.debug("TV standby: again within 60 s; not going home again")
            return
        }
        lastTurnedOffAt = time
        Self.logger.notice("TV turned off with its own remote; stopping playback and going home")
        onTurnedOff()
    }
}
