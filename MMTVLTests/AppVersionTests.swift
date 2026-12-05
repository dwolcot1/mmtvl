import Foundation
import Testing
@testable import MMTVL

/// M17 L5: MMTVL Dev's version label names the branch and commit; production's is unchanged.
struct AppVersionTests {
    private let info: [String: Any] = [
        "CFBundleShortVersionString": "1.4.1",
        "CFBundleVersion": "53",
        "MMTVLBuildBranch": "m17-dev-variant",
        "MMTVLBuildCommit": "0123456789abcdef0123456789abcdef01234567",
    ]

    @Test func devLabelNamesBranchAndCommit() {
        let version = AppVersion(info: info, isDev: true)
        #expect(version.branch == "m17-dev-variant")
        #expect(version.shortCommit == "0123456")
        #expect(version.label == "Version 1.4.1 Build 53 · Dev · m17-dev-variant @ 0123456")
    }

    @Test func devLabelWithoutBuildInfoSaysDev() {
        // A build made by hand: Xcode fills the Info.plist keys with empty strings, or they're missing.
        var empty = info
        empty["MMTVLBuildBranch"] = ""
        empty["MMTVLBuildCommit"] = ""
        #expect(AppVersion(info: empty, isDev: true).label == "Version 1.4.1 Build 53 · Dev")
        let missing = info.filter { !$0.key.hasPrefix("MMTVLBuild") }
        #expect(AppVersion(info: missing, isDev: true).label == "Version 1.4.1 Build 53 · Dev")
        var branchOnly = info
        branchOnly["MMTVLBuildCommit"] = ""
        #expect(AppVersion(info: branchOnly, isDev: true).label == "Version 1.4.1 Build 53 · Dev")
    }

    @Test func productionLabelIsUnchanged() {
        // Production ignores the Dev keys, even when they're present.
        #expect(AppVersion(info: info, isDev: false).label == "Version 1.4.1 Build 53")
        // The test host is production's variant.
        #expect(AppVersion(info: info).label == "Version 1.4.1 Build 53")
        #expect(AppVersion(version: "1.4.0", build: "51").label == "Version 1.4.0 Build 51")
        #expect(AppVersion(info: [:]).label == "Version ? Build ?")
    }
}
