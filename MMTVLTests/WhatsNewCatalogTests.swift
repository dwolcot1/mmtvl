import Foundation
import Testing
@testable import MMTVL

/// M24 L1, L2: the bundled `whats-new.json` and its catalog.
struct WhatsNewCatalogTests {
    private var bundled: WhatsNewCatalog { WhatsNewCatalog.bundled() }

    /// Numeric, component by component; a missing component is 0 (the test's own, so it doesn't lean on step 3).
    private func components(_ version: String) -> [Int] {
        version.split(separator: ".").map { Int($0) ?? 0 }
    }

    private func isNewer(_ lhs: String, than rhs: String) -> Bool {
        let a = components(lhs), b = components(rhs)
        for index in 0..<max(a.count, b.count) {
            let x = index < a.count ? a[index] : 0
            let y = index < b.count ? b[index] : 0
            if x != y { return x > y }
        }
        return false
    }

    @Test func bundledFileDecodes() throws {
        let url = try #require(Bundle.main.url(forResource: "whats-new", withExtension: "json"))
        let data = try Data(contentsOf: url)
        let catalog = try JSONDecoder().decode(WhatsNewCatalog.self, from: data)
        #expect(!catalog.releases.isEmpty)
        #expect(catalog == bundled)
    }

    /// Fails on purpose when a version bump forgets its notes: add the entry in the Version commit.
    @Test func bundledNotesCoverTheInstalledVersion() {
        let installed = AppVersion.current.version
        #expect(bundled.notes(for: installed) != nil, "whats-new.json has no entry for \(installed)")
    }

    @Test func everyBundledItemIsPlain() {
        for release in bundled.releases {
            #expect((1...ReleaseNotes.maxItems).contains(release.items.count), "\(release.version)")
            for item in release.items {
                #expect((1...ReleaseNotes.maxItemLength).contains(item.count), "\(release.version): \(item)")
                #expect(ReleaseNotes.isPlain(item), "\(release.version): \(item)")
            }
        }
    }

    @Test func versionsAreUniqueNewestFirst() {
        let versions = bundled.releases.map(\.version)
        #expect(Set(versions).count == versions.count)
        for version in versions {
            #expect(!version.isEmpty && version.allSatisfy { $0.isASCII && ($0.isNumber || $0 == ".") }, "\(version)")
        }
        for (newer, older) in zip(versions, versions.dropFirst()) {
            #expect(isNewer(newer, than: older), "\(newer) should come before \(older)")
        }
    }

    @Test func lookupByVersion() {
        let catalog = WhatsNewCatalog(releases: [
            ReleaseNotes(version: "1.6.0", items: ["Six."]),
            ReleaseNotes(version: "1.5.0", items: ["Five."]),
        ])
        #expect(catalog.notes(for: "1.6.0")?.items == ["Six."])
        #expect(catalog.notes(for: "1.5.0")?.items == ["Five."])
        #expect(catalog.notes(for: "1.5") == nil)
        #expect(catalog.notes(for: "1.4.0") == nil)
        #expect(bundled.notes(for: "1.5.0")?.items == [
            "Added support for the TV's own remote over HDMI-CEC.",
            "MMTVL's Live TV is now also available as a Roku app.",
            "Security: repeated wrong PINs now lock for longer each time.",
        ])
    }

    @Test func badFileIsEmptyCatalog() {
        #expect(WhatsNewCatalog.decoded(from: Data("not json".utf8)) == .empty)
        #expect(WhatsNewCatalog.decoded(from: Data(#"{"releases": [{"version": 1}]}"#.utf8)) == .empty)
        #expect(WhatsNewCatalog.decoded(from: Data()) == .empty)
        // A bundle without the file (the test bundle) is an empty catalog too.
        #expect(WhatsNewCatalog.bundled(Bundle(for: BundleMarker.self)) == .empty)
    }

    @Test func plainCharacterClass() {
        #expect(ReleaseNotes.isPlain(#"Fixed 3 things (and 50% more): "a/b" + c-d; ok? yes! #1"#))
        #expect(ReleaseNotes.isPlain("It's here."))
        #expect(!ReleaseNotes.isPlain(""))
        for bad in ["a < b", "a > b", "a & b", "Café", "Go → home", "Tab\there", "Line\nbreak", "x_y", "a*b", "[x]"] {
            #expect(!ReleaseNotes.isPlain(bad), "\(bad)")
        }
    }
}

private final class BundleMarker {}
