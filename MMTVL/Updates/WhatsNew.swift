import Foundation
import os

/// M24 (D70): the notes for one marketing version, from the bundled `whats-new.json` or an update's feed.
nonisolated struct ReleaseNotes: Equatable, Sendable, Codable {
    var version: String
    var items: [String]

    static let maxItems = 6
    static let maxItemLength = 140
    /// The most Unicode scalars a feed line keeps (140 × 4), so a flood of combining marks can't hide inside the
    /// `maxItemLength` character count. Cut on a character boundary; a single longer cluster leaves the line empty.
    static let maxItemScalars = 560
    static let maxFeedUnits = 2000

    /// The characters a bundled item may hold (L2); `scripts/make-appcast.sh` and `release-checks.zsh` use the same
    /// class: `A–Z a–z 0–9`, space and `. , ; : ' " ( ) / + % ! ? # -`.
    private static let plainCharacters: Set<Unicode.Scalar> = {
        var set = Set<Unicode.Scalar>()
        for range in [("A", "Z"), ("a", "z"), ("0", "9")] {
            for value in Unicode.Scalar(range.0)!.value...Unicode.Scalar(range.1)!.value {
                set.insert(Unicode.Scalar(value)!)
            }
        }
        set.formUnion(" .,;:'\"()/+%!?#-".unicodeScalars)
        return set
    }()

    /// L2: what a bundled item may hold (the scripts use the same class). Non-empty, and every character in the class.
    /// The length limit (`maxItemLength`) is checked separately.
    static func isPlain(_ item: String) -> Bool {
        !item.isEmpty && item.unicodeScalars.allSatisfy { plainCharacters.contains($0) }
    }

    /// L3. nil unless `format` is "plain-text" (any case) and at least one line survives. The text is untrusted even
    /// though the feed is signed: only its first `maxFeedUnits` UTF-16 units are read, it is split on `\n`, `\r\n`,
    /// `\r` and the Unicode line and paragraph separators (U+2028, U+2029, which would otherwise break a line on
    /// screen and get past `maxItems`), control and format characters (Unicode Cc and Cf, bidi overrides among them) are removed, each line
    /// is trimmed and cut to `maxItemLength` characters and `maxItemScalars` scalars, empty lines are dropped, and at most `maxItems` are kept.
    static func fromFeed(version: String, text: String?, format: String?) -> ReleaseNotes? {
        guard let format, format.lowercased() == "plain-text", let text, !text.isEmpty else { return nil }

        var lines: [String] = []
        var line = String.UnicodeScalarView()
        var units = 0
        func endLine() {
            let trimmed = String(line).trimmingCharacters(in: .whitespacesAndNewlines)
            line = String.UnicodeScalarView()
            guard !trimmed.isEmpty else { return }
            var kept = ""
            var scalars = 0
            for character in trimmed.prefix(maxItemLength) {
                scalars += character.unicodeScalars.count
                guard scalars <= maxItemScalars else { break }
                kept.append(character)
            }
            let cut = kept.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cut.isEmpty { lines.append(cut) }
        }
        for scalar in text.unicodeScalars {
            units += scalar.utf16.count
            guard units <= maxFeedUnits, lines.count < maxItems else { break }
            if scalar == "\n" || scalar == "\r" || scalar == "\u{2028}" || scalar == "\u{2029}" {
                endLine()
                continue
            }
            switch scalar.properties.generalCategory {
            case .control, .format: continue
            default: line.append(scalar)
            }
        }
        if lines.count < maxItems { endLine() }

        guard !lines.isEmpty else { return nil }
        return ReleaseNotes(version: version, items: Array(lines.prefix(maxItems)))
    }
}

/// M24 L1: the bundled `whats-new.json`, newest first, one entry per marketing version. The same file is read out of
/// the release zip by `scripts/make-appcast.sh`, so the feed says exactly what the shipped app says.
nonisolated struct WhatsNewCatalog: Equatable, Sendable, Codable {
    var releases: [ReleaseNotes]

    static let fileName = "whats-new.json"
    static let empty = WhatsNewCatalog(releases: [])

    private static let logger = Logger(subsystem: "dev.mmtvl.launcher", category: "Updater")

    /// The bundled file; a missing or bad file is an empty catalog and one logged error (category Updater).
    static func bundled(_ bundle: Bundle = .main) -> WhatsNewCatalog {
        let name = (fileName as NSString).deletingPathExtension
        let ext = (fileName as NSString).pathExtension
        guard let url = bundle.url(forResource: name, withExtension: ext) else {
            logger.error("What's New: the notes file is missing")
            return .empty
        }
        guard let data = try? Data(contentsOf: url) else {
            logger.error("What's New: the notes file couldn't be read")
            return .empty
        }
        return decoded(from: data)
    }

    /// Decodes a catalog; anything that doesn't decode is an empty catalog and one logged error.
    static func decoded(from data: Data) -> WhatsNewCatalog {
        do {
            return try JSONDecoder().decode(WhatsNewCatalog.self, from: data)
        } catch {
            logger.error("What's New: the notes file couldn't be decoded")
            return .empty
        }
    }

    /// The first entry whose version equals `version` exactly.
    func notes(for version: String) -> ReleaseNotes? {
        releases.first { $0.version == version }
    }
}
