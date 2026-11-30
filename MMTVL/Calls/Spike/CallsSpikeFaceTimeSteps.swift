#if DEBUG
import Foundation

/// M16 step 4 spike (throwaway, Debug only; deleted in step 7): the pure pieces of the `facetime` spike's command
/// runner (`CallsSpikeFaceTimeRunner`): step kinds and outcomes, the handle → `facetime://` URL, the press allow-list.
nonisolated enum CallsSpikeFaceTimeSteps {
    static let faceTimeBundleID = "com.apple.FaceTime"

    /// `press` acts only in these apps: FaceTime, and the system call-alert owners step 5 may need.
    static let pressAllowList: Set<String> = [
        faceTimeBundleID, "com.apple.notificationcenterui", "com.apple.UserNotificationCenter",
    ]

    /// Security review Q1: `axdump` writes texts (`"text": true`) and identifiers only for these apps; elsewhere
    /// lengths only. Starts equal to the press allow-list; step 5 may add the call alert's owner.
    static let textAllowList: Set<String> = pressAllowList

    /// Whether a dump of `bundleID` may hold texts and identifiers.
    static func allowsText(bundleID: String?) -> Bool {
        guard let bundleID else { return false }
        return textAllowList.contains(bundleID) || pressAllowList.contains(bundleID)
    }

    static let kinds = ["open", "windows", "axdump", "press", "fullscreen", "state", "quit", "wait"]
    static let outcomes = ["ok", "notFound", "ambiguous", "failed", "refused", "badStep", "notRunning",
                           "notTrusted", "noDumpDir"]

    static let maxFileSize = 64 * 1024
    static let maxSteps = 100
    static let maxWait = 30_000
    static let maxHandleLength = 200

    /// `cmd-[A-Za-z0-9._-]{1,100}.json`, as in `CallsSpikeCommandRunner`.
    static func isCommandName(_ name: String) -> Bool {
        guard name.hasPrefix("cmd-"), name.hasSuffix(".json") else { return false }
        let middle = name.dropFirst(4).dropLast(5)
        return (1...100).contains(middle.count)
            && middle.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "._-".contains($0)) }
    }

    static func milliseconds(_ value: Any?, default fallback: Int) -> Int {
        min(max((value as? NSNumber)?.intValue ?? fallback, 0), maxWait)
    }

    private static let phoneCharacters = Set("0123456789+ ()-.")
    /// Everything else in an address is percent-encoded.
    private static let addressAllowed = CharacterSet(charactersIn:
        "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._+")

    /// `facetime://<handle>` (video only). A phone number (digits, an optional leading `+`, and spaces, brackets,
    /// dashes or dots, which are dropped; 3…20 digits) or an Apple ID address (exactly one `@`, something on both
    /// sides, no spaces or controls; everything but ASCII letters, digits and `-._+` percent-encoded, the `@` kept
    /// as Apple's own examples write it). At most 200 characters. Nil otherwise. Never logged.
    static func faceTimeURL(handle value: Any?) -> URL? {
        guard let raw = value as? String else { return nil }
        let handle = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !handle.isEmpty, handle.count <= maxHandleLength else { return nil }
        if handle.allSatisfy(phoneCharacters.contains) {
            let digits = handle.filter(\.isNumber)
            guard (3...20).contains(digits.count) else { return nil }
            let plus = handle.firstIndex(of: "+")
            guard plus == nil || (plus == handle.startIndex && handle.filter({ $0 == "+" }).count == 1) else {
                return nil
            }
            return URL(string: "facetime://" + (plus == nil ? "" : "+") + digits)
        }
        let parts = handle.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty,
              !handle.contains(where: { $0.isWhitespace || $0.unicodeScalars.contains(where: \.properties.isDefaultIgnorableCodePoint) }),
              !handle.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }),
              let user = parts[0].addingPercentEncoding(withAllowedCharacters: addressAllowed),
              let domain = parts[1].addingPercentEncoding(withAllowedCharacters: addressAllowed) else { return nil }
        return URL(string: "facetime://" + user + "@" + domain)
    }
}
#endif
