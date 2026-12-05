import Foundation

/// Which app this is: production MMTVL, or MMTVL Dev (M17 L2, D65), built from the `Staging`
/// configuration with the `MMTVL_DEV` compile condition. The only place that knows; production's
/// values are the ones MMTVL always used.
nonisolated enum AppVariant {
    #if MMTVL_DEV
    static let isDev = true
    #else
    static let isDev = false
    #endif

    static let productionBundleID = "dev.mmtvl.launcher"
    static let devBundleID = "dev.mmtvl.launcher.dev"

    /// "MMTVL" | "MMTVL Dev": the window title, DIAL's friendly name.
    static let displayName = displayName(isDev: isDev)
    /// The folder in `~/Library/Application Support`: "MMTVL" | "MMTVL Dev".
    static let supportFolderName = supportFolderName(isDev: isDev)
    /// The Keychain service of every account.
    static let keychainService = keychainService(isDev: isDev)
    /// The folder in `~/Library/Caches` (channel logos).
    static let cacheFolderName = cacheFolderName(isDev: isDev)
    /// The other variant's bundle id.
    static let otherBundleID = otherBundleID(isDev: isDev)

    static func displayName(isDev: Bool) -> String {
        isDev ? "MMTVL Dev" : "MMTVL"
    }

    static func supportFolderName(isDev: Bool) -> String {
        isDev ? "MMTVL Dev" : "MMTVL"
    }

    static func keychainService(isDev: Bool) -> String {
        isDev ? devBundleID : productionBundleID
    }

    static func cacheFolderName(isDev: Bool) -> String {
        isDev ? devBundleID : productionBundleID
    }

    static func bundleID(isDev: Bool) -> String {
        isDev ? devBundleID : productionBundleID
    }

    static func otherBundleID(isDev: Bool) -> String {
        bundleID(isDev: !isDev)
    }
}
