#if DEBUG
import AppKit
import os

/// M16 phase 0 (throwaway, Debug only; deleted in step 7): `-callsSpike <name>` together with `-windowed YES`
/// opens a spike window on the dev Mac. Step 1 is `meet` (Google sign-in and a Meet link call); steps 2 and 3 add
/// their names to `start`. L2: the log says hosts, counts, sizes and states only, never a URL, path, query,
/// meeting code, account, page title or text.
enum CallsSpike {
    static let logger = Logger(subsystem: "dev.mmtvl.launcher", category: "Calls")

    private static var controller: CallsSpikeWindowController?
    private static var keepAwakeTimer: Timer?

    /// Called once at the end of launch. Without `-callsSpike` it does nothing.
    static func startIfAsked(inputRouter: InputRouter, router: AppRouter) {
        guard let name = UserDefaults.standard.string(forKey: "callsSpike"), !name.isEmpty else { return }
        guard AppEnvironment.windowedMode else {
            logger.notice("Spike: -callsSpike needs -windowed YES; not started")
            return
        }
        let controller: CallsSpikeWindowController
        switch name {
        case "meet":
            controller = CallsSpikeWindowController(spikeName: "meet", startURL: CallsSpikeConfig.meetStartURL)
        default:
            logger.notice("Spike: unknown -callsSpike name; not started")
            return
        }
        self.controller = controller

        // Keys typed in the spike window go to the window (text fields, Google's page), not to the launcher's
        // bindings (Return would Select a home tile, Delete would be Back).
        let previous = inputRouter.handler
        inputRouter.handler = { [weak controller] command, isRepeat in
            if controller?.window?.isKeyWindow == true { return false }
            return previous?(command, isRepeat) ?? false
        }
        // The home screen behind would dim and start the screen saver during a long call.
        keepAwakeTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
            MainActor.assumeIsolated {
                guard self.controller?.window?.isVisible == true else { return }
                router.noteActivity()
            }
        }

        // After the launcher window has shown.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            controller.showAndLoad()
        }
        logger.notice("Spike: started meet")
    }
}
#endif
