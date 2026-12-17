import Foundation
import Testing
@testable import MMTVL

/// M23 step 7: the TV remote's wiring in `AppDelegate`: nothing listens while `tvRemoteEnabled` is off (D69, security
/// review), and its keys for other apps go through the kiosk gate (L9) while the Siri Remote's don't.
struct TVRemoteWiringTests {
    private static func makeInput(_ listener: FakeCECListener) -> CECRemoteInput {
        let external = ExternalRouter(isLauncherInFront: { true }, dispatch: { _, _, _ in },
                                      canPostEvents: { true }, postExternal: { _ in })
        return CECRemoteInput(inputRouter: InputRouter(bindings: .defaults), externalRouter: external,
                              listener: listener)
    }

    @Test func offAtLaunchNeverStartsListening() {
        let listener = FakeCECListener()
        let input = Self.makeInput(listener)
        AppDelegate.applyTVRemoteSetting(input, wasEnabled: nil, isEnabled: false)
        // Other settings change; the TV remote stays off.
        AppDelegate.applyTVRemoteSetting(input, wasEnabled: false, isEnabled: false)
        #expect(listener.starts == 0)
        #expect(listener.stops == 0)
        #expect(!listener.isListening)
        #expect(input.status == .off)
    }

    @Test func onAtLaunchStartsOnce() {
        let listener = FakeCECListener()
        let input = Self.makeInput(listener)
        AppDelegate.applyTVRemoteSetting(input, wasEnabled: nil, isEnabled: true)
        AppDelegate.applyTVRemoteSetting(input, wasEnabled: true, isEnabled: true)
        #expect(listener.starts == 1)
        #expect(listener.isListening)
        input.stop()
    }

    @Test func turningItOnAndOffStartsAndStops() {
        let listener = FakeCECListener()
        let input = Self.makeInput(listener)
        AppDelegate.applyTVRemoteSetting(input, wasEnabled: nil, isEnabled: false)
        AppDelegate.applyTVRemoteSetting(input, wasEnabled: false, isEnabled: true)
        #expect(listener.starts == 1)
        #expect(listener.isListening)
        AppDelegate.applyTVRemoteSetting(input, wasEnabled: true, isEnabled: false)
        #expect(listener.stops == 1)
        #expect(!listener.isListening)
        #expect(input.status == .off)
        #expect(listener.starts == 1)
    }

    @Test func gatedPosterPostsOnlyWhenTheGateAllows() {
        var posted: [ExternalKey] = []
        var gate = KioskGuard.PointerGate.blocked(bundleID: "com.example.other")
        let post = AppDelegate.externalPoster(gated: true, gate: { gate }, post: { posted.append($0) })
        post(.key(126))
        #expect(posted.isEmpty)
        gate = .allowed
        post(.key(125))
        #expect(posted == [.key(125)])
    }

    @Test func ungatedPosterNeverAsksTheGate() {
        var posted: [ExternalKey] = []
        var gateAsked = 0
        let post = AppDelegate.externalPoster(gated: false,
                                              gate: {
                                                  gateAsked += 1
                                                  return .blocked(bundleID: "com.example.other")
                                              },
                                              post: { posted.append($0) })
        post(.key(126))
        #expect(posted == [.key(126)])
        #expect(gateAsked == 0)
    }

    /// The gated router as `CECRemoteInput` gets it: another app in front that the kiosk guard refuses gets nothing.
    @Test func gatedRouterPostsNothingWhenTheGateRefuses() {
        var posted: [ExternalKey] = []
        let router = ExternalRouter(isLauncherInFront: { false }, dispatch: { _, _, _ in }, canPostEvents: { true },
                                    postExternal: AppDelegate.externalPoster(
                                        gated: true, gate: { .blocked(bundleID: "com.example.other") },
                                        post: { posted.append($0) }))
        router.route(.up)
        #expect(posted.isEmpty)
    }
}
