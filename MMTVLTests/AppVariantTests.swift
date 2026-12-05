import Foundation
import Testing
@testable import MMTVL

/// M17 L2: production's names are today's; Dev's differ in every one.
struct AppVariantTests {
    @Test func productionValuesAreUnchanged() {
        #expect(AppVariant.isDev == false)
        #expect(AppVariant.displayName == "MMTVL")
        #expect(AppVariant.supportFolderName == "MMTVL")
        #expect(AppVariant.keychainService == "dev.mmtvl.launcher")
        #expect(AppVariant.cacheFolderName == "dev.mmtvl.launcher")
        #expect(Keychain.service == "dev.mmtvl.launcher")
        #expect(LaunchItemStore.defaultDirectory.path(percentEncoded: false)
            .hasSuffix("Application Support/MMTVL/"))
        let logos = ChannelLogoCache.defaultDirectory?.path(percentEncoded: false) ?? ""
        #expect(logos.hasSuffix("Caches/dev.mmtvl.launcher/ChannelLogos/"))
    }

    @Test func devValuesDifferEverywhere() {
        let pairs: [(String, String)] = [
            (AppVariant.displayName(isDev: true), AppVariant.displayName(isDev: false)),
            (AppVariant.supportFolderName(isDev: true), AppVariant.supportFolderName(isDev: false)),
            (AppVariant.keychainService(isDev: true), AppVariant.keychainService(isDev: false)),
            (AppVariant.cacheFolderName(isDev: true), AppVariant.cacheFolderName(isDev: false)),
            (AppVariant.otherBundleID(isDev: true), AppVariant.otherBundleID(isDev: false)),
        ]
        for (dev, production) in pairs {
            #expect(dev != production)
        }
        #expect(AppVariant.displayName(isDev: true) == "MMTVL Dev")
        #expect(AppVariant.supportFolderName(isDev: true) == "MMTVL Dev")
        #expect(AppVariant.keychainService(isDev: true) == "dev.mmtvl.launcher.dev")
        #expect(AppVariant.cacheFolderName(isDev: true) == "dev.mmtvl.launcher.dev")
    }

    @Test func otherBundleIDIsTheOtherOne() {
        #expect(AppVariant.otherBundleID(isDev: false) == "dev.mmtvl.launcher.dev")
        #expect(AppVariant.otherBundleID(isDev: true) == "dev.mmtvl.launcher")
        #expect(AppVariant.otherBundleID == "dev.mmtvl.launcher.dev")
        #expect(AppVariant.otherBundleID != Bundle.main.bundleIdentifier)
    }
}
