import Foundation

/// The app's version and build from Info.plist (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`). M7c L28: every test
/// build gets the next build number (`scripts/test-build.sh`), so the installed build can be told apart.
/// M17 L5: MMTVL Dev also names the branch and commit it was built from (`MMTVLBuildBranch`, `MMTVLBuildCommit`,
/// filled by `Config/Dev-Info.plist` from build settings the release script passes; empty in a build made by hand).
nonisolated struct AppVersion: Equatable, Sendable {
    var version: String
    var build: String
    var isDev: Bool
    var branch: String
    var commit: String

    static let branchKey = "MMTVLBuildBranch"
    static let commitKey = "MMTVLBuildCommit"

    static let current = AppVersion(info: Bundle.main.infoDictionary ?? [:])

    init(version: String, build: String, isDev: Bool = false, branch: String = "", commit: String = "") {
        self.version = version
        self.build = build
        self.isDev = isDev
        self.branch = branch
        self.commit = commit
    }

    init(info: [String: Any], isDev: Bool = AppVariant.isDev) {
        version = info["CFBundleShortVersionString"] as? String ?? "?"
        build = info["CFBundleVersion"] as? String ?? "?"
        self.isDev = isDev
        branch = (info[Self.branchKey] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        commit = (info[Self.commitKey] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The commit's first 7 characters ("" without build info).
    var shortCommit: String { String(commit.prefix(7)) }

    /// "Version 1.1.0 Build 2" (the home screen, under the clock). MMTVL Dev adds
    /// " · Dev · <branch> @ <7-char commit>", or " · Dev" alone when either is missing.
    var label: String {
        let base = "Version \(version) Build \(build)"
        guard isDev else { return base }
        guard !branch.isEmpty, !commit.isEmpty else { return "\(base) · Dev" }
        return "\(base) · Dev · \(branch) @ \(shortCommit)"
    }
}
