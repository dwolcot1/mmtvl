import Foundation
import Testing
@testable import MMTVL

/// M24 L3: an update's feed notes are untrusted text, even though the feed is signed.
struct ReleaseNotesFeedTests {
    private func items(_ text: String?, format: String? = "plain-text") -> [String]? {
        ReleaseNotes.fromFeed(version: "1.6.0", text: text, format: format)?.items
    }

    @Test func plainTextLinesBecomeItems() {
        let notes = ReleaseNotes.fromFeed(version: "1.6.0", text: "First note.\nSecond note.\r\nThird note.\rFourth.",
                                          format: "plain-text")
        #expect(notes == ReleaseNotes(version: "1.6.0",
                                      items: ["First note.", "Second note.", "Third note.", "Fourth."]))
    }

    @Test func unicodeLineAndParagraphSeparatorsSplitLines() {
        #expect(items("One.\u{2028}Two.\u{2029}Three.") == ["One.", "Two.", "Three."])
        #expect(items("\u{2028}\u{2029}  Only.\u{2028}") == ["Only."])
        let many = (1...9).map { "Note \($0)." }.joined(separator: "\u{2028}")
        #expect(items(many) == (1...6).map { "Note \($0)." })
        let mixed = "A.\u{2029}B.\nC.\u{2028}D.\r\nE.\u{2029}F.\u{2028}G."
        #expect(items(mixed) == ["A.", "B.", "C.", "D.", "E.", "F."])
    }

    @Test func formatMustBePlainText() {
        #expect(items("A note.", format: nil) == nil)
        #expect(items("A note.", format: "html") == nil)
        #expect(items("A note.", format: "markdown") == nil)
        #expect(items("A note.", format: "") == nil)
        #expect(items("A note.", format: "Plain-Text") == ["A note."])
        #expect(items("A note.", format: "PLAIN-TEXT") == ["A note."])
    }

    @Test func blankLinesAndWhitespaceDropped() {
        #expect(items("\n\n   First.   \n\t\n \r\n  Second.\n\n") == ["First.", "Second."])
        // The appcast's own indentation before the closing tag doesn't become an item.
        #expect(items("First.\nSecond.\n            ") == ["First.", "Second."])
    }

    @Test func controlAndBidiCharactersRemoved() {
        #expect(items("Safe\u{202E}txt.exe") == ["Safetxt.exe"])
        #expect(items("Bell\u{0007} here") == ["Bell here"])
        #expect(items("Zero\u{200B}width") == ["Zerowidth"])
        #expect(items("\u{202E}\u{200B}\u{0007}") == nil)
        #expect(items("\u{FEFF}Lead\u{2066}ing\u{2069}.") == ["Leading."])
    }

    @Test func longLineCutAt140() {
        let long = String(repeating: "a", count: 200)
        #expect(items(long) == [String(repeating: "a", count: 140)])
        let exact = String(repeating: "b", count: 140)
        #expect(items(exact) == [exact])
        // Counted in characters, not UTF-16 units.
        let emoji = String(repeating: "\u{1F600}", count: 150)
        #expect(items(emoji)?.first?.count == 140)
    }

    /// Security review low 2: combining marks counted as one character can't carry a line past the scalar cap.
    @Test func combiningMarkFloodIsCapped() {
        #expect(ReleaseNotes.maxItemScalars == 560)
        // One cluster of 2000 scalars: too long to keep whole, so the line is dropped.
        let flood = "a" + String(repeating: "\u{0301}", count: 1999)
        #expect((items(flood)?.first?.unicodeScalars.count ?? 0) <= ReleaseNotes.maxItemScalars)
        #expect(items(flood) == nil)
        // Many clusters of 5 scalars each: cut on a cluster boundary, no cluster split.
        let cluster = "e" + String(repeating: "\u{0301}", count: 4)
        let marked = String(repeating: cluster, count: 130)
        let kept = items(marked)?.first
        #expect(kept != nil)
        #expect((kept?.unicodeScalars.count ?? .max) <= ReleaseNotes.maxItemScalars)
        #expect(kept == String(repeating: cluster, count: ReleaseNotes.maxItemScalars / 5))
        // A normal line of 140 characters and 140 scalars is unchanged; so is 140 accented letters (280 scalars).
        let plain = String(repeating: "Note. ", count: 30)
        #expect(items(plain) == [String(plain.prefix(140))])
        let accented = String(repeating: "e\u{0301}", count: 140)
        #expect(items(accented) == [accented])
    }

    @Test func atMostSixItems() {
        let text = (1...9).map { "Note \($0)." }.joined(separator: "\n")
        #expect(items(text) == (1...6).map { "Note \($0)." })
    }

    @Test func readsOnlyTheFirst2000Units() {
        // One 1990-unit line, then a line that crosses unit 2000: only its first units are read.
        let first = String(repeating: "x", count: 1990)
        let text = first + "\n" + "abcdefghijklmnop" + "\nNever read."
        let result = items(text)
        #expect(result?.count == 2)
        #expect(result?[0] == String(repeating: "x", count: 140))
        #expect(result?[1] == "abcdefghi")
        // A scalar of two UTF-16 units that would cross the cap is left out whole.
        let surrogate = String(repeating: "y", count: 1999) + "\u{1F600}"
        #expect(items(surrogate)?.first == String(repeating: "y", count: 140))
        let past = String(repeating: "\n", count: 2000) + "Late."
        #expect(items(past) == nil)
    }

    @Test func emptyOrNilIsNil() {
        #expect(items(nil) == nil)
        #expect(items("") == nil)
        #expect(items("   \n\r\n\t ") == nil)
    }

    @Test func markdownAndHTMLStayLiteral() {
        #expect(items("**x** <b>y</b>") == ["**x** <b>y</b>"])
        #expect(items("[link](https://example.com) &amp;") == ["[link](https://example.com) &amp;"])
    }

    @Test func versionIsKept() {
        #expect(ReleaseNotes.fromFeed(version: "2.0.1", text: "A.", format: "plain-text")?.version == "2.0.1")
    }
}
