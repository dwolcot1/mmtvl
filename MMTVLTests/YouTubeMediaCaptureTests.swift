import Testing
import WebKit
@testable import MMTVL

/// M16 step 1 security review (medium 1): the YouTube view denies every camera and microphone request, without a
/// prompt, whatever the origin, frame or capture type.
struct YouTubeMediaCaptureTests {
    static let origins: [(scheme: String, host: String)] = [
        ("https", "www.youtube.com"),
        ("https", "accounts.google.com"),
        ("https", "meet.google.com"),
        ("https", "googleads.g.doubleclick.net"),
        ("http", "www.youtube.com"),
        ("https", "evil.example"),
        ("file", ""),
        ("", ""),
    ]

    @Test(arguments: [WKMediaCaptureType.camera, .microphone, .cameraAndMicrophone], [true, false])
    func everyRequestIsDenied(type: WKMediaCaptureType, isMainFrame: Bool) {
        for origin in Self.origins {
            #expect(YouTubeConfig.mediaCaptureDecision(scheme: origin.scheme, host: origin.host,
                                                       isMainFrame: isMainFrame, type: type) == .deny)
        }
    }
}
