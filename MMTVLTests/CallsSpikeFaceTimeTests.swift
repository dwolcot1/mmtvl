#if DEBUG
import CoreGraphics
import Foundation
import Testing
@testable import MMTVL

/// M16 step 4 spike (deleted with the spike in step 7): the pure pieces only; nothing opens FaceTime or calls AX.
struct CallsSpikeFaceTimeTests {
    // MARK: handle → URL

    @Test func phoneNumbersKeepDigitsAndALeadingPlus() {
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: "+1 (555) 010-0199")?.absoluteString
            == "facetime://+15550100199")
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: "555.010.0199")?.absoluteString == "facetime://5550100199")
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: "1+555") == nil)
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: "12") == nil)
    }

    @Test func addressesArePercentEncodedButKeepTheAt() {
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: " someone@example.com ")?.absoluteString
            == "facetime://someone@example.com")
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: "a/b?c#d@example.com")?.absoluteString
            == "facetime://a%2Fb%3Fc%23d@example.com")
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: "a@b@example.com") == nil)
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: "@example.com") == nil)
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: "some one@example.com") == nil)
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: "a\u{0}@example.com") == nil)
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: String(repeating: "a", count: 190) + "@example.com") == nil)
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: 5_550_100_199) == nil)
    }

    @Test func colonAndSlashArePercentEncoded() {
        #expect(CallsSpikeFaceTimeSteps.faceTimeURL(handle: "a@b:80/x")?.absoluteString == "facetime://a@b%3A80%2Fx")
    }

    @Test func plainFormDropsTheSlashes() {
        typealias S = CallsSpikeFaceTimeSteps
        #expect(S.faceTimeURL(handle: "+1 555 010 0199", form: "plain")?.absoluteString == "facetime:+15550100199")
        #expect(S.faceTimeURL(handle: "a@b:80/x", form: "plain")?.absoluteString == "facetime:a@b%3A80%2Fx")
        #expect(S.faceTimeURL(handle: "a@example.com", form: "slashes")?.absoluteString == "facetime://a@example.com")
        #expect(S.faceTimeURL(handle: "a@example.com", form: "audio") == nil)
        #expect(S.faceTimeURL(handle: "a@example.com", form: 1) == nil)
        #expect(S.faceTimeURL(handle: "12", form: "plain") == nil)
    }

    // MARK: setvalue

    @Test func setValueText() {
        typealias S = CallsSpikeFaceTimeSteps
        #expect(S.setValueText("someone@example.com") == "someone@example.com")
        #expect(S.setValueText(String(repeating: "a", count: 200)) != nil)
        #expect(S.setValueText(String(repeating: "a", count: 201)) == nil)
        #expect(S.setValueText("") == nil)
        #expect(S.setValueText("a\nb") == nil)
        #expect(S.setValueText("a\tb") == nil)
        #expect(S.setValueText("a\u{7F}") == nil)
        #expect(S.setValueText(42) == nil)
    }

    @Test func setValueOptions() {
        typealias S = CallsSpikeFaceTimeSteps
        #expect(S.setValueOptions(["value": "x"]) == .init(value: "x", method: .ax, confirm: false, pressReturn: false))
        #expect(S.setValueOptions(["value": "x", "confirm": true])?.confirm == true)
        #expect(S.setValueOptions(["value": "x", "method": "keys", "return": true])
            == .init(value: "x", method: .keys, confirm: false, pressReturn: true))
        #expect(S.setValueOptions(["value": "x", "method": "paste"]) == nil)
        #expect(S.setValueOptions(["value": "x", "confirm": 1]) == nil)
        #expect(S.setValueOptions(["value": "x", "return": true]) == nil)
        #expect(S.setValueOptions(["value": "x", "method": "keys", "confirm": true]) == nil)
        #expect(S.setValueOptions(["method": "ax"]) == nil)
        #expect(S.kinds.contains("setvalue"))
    }

    @Test func roleAloneIsAQuery() {
        let query = AXMatchQuery.from(step: ["role": "AXTextField", "value": "x"])
        #expect(query == AXMatchQuery(role: "AXTextField"))
        #expect(query?.matches(AXNodeInfo(role: "AXTextField")) == true)
        #expect(query?.matches(AXNodeInfo(role: "AXButton")) == false)
    }

    // MARK: security review M1, Q1, L-1

    @Test func folderMustBeMineAndClosed() throws {
        let base = FileManager.default.temporaryDirectory.appending(path: "callsSpikeFolderCheck-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: base) }
        let path = base.path(percentEncoded: false)
        #expect(chmod(path, 0o777) == 0)
        #expect(CallsSpikeFolderCheck.privateFolder(path) == nil)
        #expect(chmod(path, 0o750) == 0)
        #expect(CallsSpikeFolderCheck.privateFolder(path) == nil)
        #expect(chmod(path, 0o700) == 0)
        #expect(CallsSpikeFolderCheck.privateFolder(path) != nil)
        // Through a symlink (as /tmp → /private/tmp): the resolved folder is checked.
        let link = base.path(percentEncoded: false) + "-link"
        #expect(symlink(path, link) == 0)
        defer { unlink(link) }
        #expect(CallsSpikeFolderCheck.privateFolder(link)?.lastPathComponent == base.lastPathComponent)
        #expect(CallsSpikeFolderCheck.privateFolder("relative/folder") == nil)
        #expect(CallsSpikeFolderCheck.privateFolder(path + "/missing") == nil)
        // A file isn't a folder.
        let file = path + "/f.json"
        #expect(FileManager.default.createFile(atPath: file, contents: Data("{}".utf8),
                                               attributes: [.posixPermissions: 0o600]))
        #expect(CallsSpikeFolderCheck.privateFolder(file) == nil)
    }

    @Test func fileOwnerPredicate() throws {
        var info = stat()
        #expect(stat(FileManager.default.temporaryDirectory.path(percentEncoded: false), &info) == 0)
        #expect(CallsSpikeFolderCheck.isOwnedByMe(info))
        info.st_uid = getuid() &+ 1
        #expect(!CallsSpikeFolderCheck.isOwnedByMe(info))
        info.st_uid = 0
        #expect(CallsSpikeFolderCheck.isOwnedByMe(info) == (getuid() == 0))
    }

    @Test func textOnlyForAllowListedApps() {
        #expect(CallsSpikeFaceTimeSteps.allowsText(bundleID: "com.apple.FaceTime"))
        #expect(CallsSpikeFaceTimeSteps.allowsText(bundleID: "com.apple.notificationcenterui"))
        #expect(!CallsSpikeFaceTimeSteps.allowsText(bundleID: "com.apple.finder"))
        #expect(!CallsSpikeFaceTimeSteps.allowsText(bundleID: nil))
        #expect(CallsSpikeFaceTimeSteps.textAllowList == CallsSpikeFaceTimeSteps.pressAllowList)
    }

    @Test func identifierIsALengthOutsideTheAllowList() throws {
        let info = AXNodeInfo(role: "AXButton", identifier: "private-id", roleDescription: "button")
        let hidden = AXTreeFormat.json(info: info, path: [0], depth: 0, stoppedAtDepth: false, childrenCapped: false,
                                       includeText: false, includeIdentifier: false)
        let data = try JSONSerialization.data(withJSONObject: hidden)
        #expect(!String(decoding: data, as: UTF8.self).contains("private-id"))
        #expect(hidden["identifierLength"] as? Int == 10)
        #expect(hidden["roleDescription"] as? String == "button")
        let shown = AXTreeFormat.json(info: info, path: [0], depth: 0, stoppedAtDepth: false, childrenCapped: false,
                                      includeText: false)
        #expect(shown["identifier"] as? String == "private-id")
        #expect(shown["identifierLength"] == nil)
    }

    @Test func commandNames() {
        #expect(CallsSpikeFaceTimeSteps.isCommandName("cmd-01-open.json"))
        #expect(!CallsSpikeFaceTimeSteps.isCommandName("cmd-.json"))
        #expect(!CallsSpikeFaceTimeSteps.isCommandName("cmd-a/b.json"))
        #expect(!CallsSpikeFaceTimeSteps.isCommandName("result-1.json"))
    }

    @Test func pressAllowListIsFixed() {
        #expect(CallsSpikeFaceTimeSteps.pressAllowList.contains("com.apple.FaceTime"))
        #expect(!CallsSpikeFaceTimeSteps.pressAllowList.contains("com.apple.Safari"))
    }

    // MARK: paths, limits, queries

    @Test func paths() {
        #expect(AXTreeFormat.parsePath("0.3.1") == [0, 3, 1])
        #expect(AXTreeFormat.parsePath("7") == [7])
        #expect(AXTreeFormat.parsePath("0..1") == nil)
        #expect(AXTreeFormat.parsePath("-1") == nil)
        #expect(AXTreeFormat.parsePath("12345") == nil)
        #expect(AXTreeFormat.parsePath(3) == nil)
        #expect(AXTreeFormat.pathString([0, 3, 1]) == "0.3.1")
    }

    @Test func limitsAreClamped() {
        #expect(AXTreeLimits.from(depth: nil, maxNodes: nil) == AXTreeLimits(depth: 12, nodes: 3000))
        #expect(AXTreeLimits.from(depth: 99, maxNodes: 99_999) == AXTreeLimits(depth: 25, nodes: 3000))
        #expect(AXTreeLimits.from(depth: 0, maxNodes: 0) == AXTreeLimits(depth: 1, nodes: 1))
    }

    @Test func queries() {
        #expect(AXMatchQuery.from(step: ["identifier": "end"]) == AXMatchQuery(identifier: "end"))
        #expect(AXMatchQuery.from(step: ["identifier": "end", "role": "AXButton"]) == nil)
        #expect(AXMatchQuery.from(step: ["descriptionPrefix": "End"]) == nil)
        #expect(AXMatchQuery.from(step: ["role": ""]) == nil)
        let query = AXMatchQuery.from(step: ["role": "AXButton", "descriptionPrefix": "End"])
        var button = AXNodeInfo(role: "AXButton")
        button.texts["AXDescription"] = .string("End call")
        #expect(query?.matches(button) == true)
        button.texts["AXDescription"] = .string("Mute")
        #expect(query?.matches(button) == false)
    }

    // MARK: walking and formatting

    @MainActor
    final class FakeSource: AXTreeSource {
        /// Node id → children ids; info's role is the id.
        let tree: [String: [String]]
        var budgetLeft: Int
        init(_ tree: [String: [String]], budget: Int = .max) {
            self.tree = tree
            budgetLeft = budget
        }

        func info(of element: String) -> AXNodeInfo {
            budgetLeft -= 1
            var info = AXNodeInfo(role: element)
            info.childCount = tree[element]?.count ?? 0
            info.texts["AXTitle"] = .string("secret \(element)")
            return info
        }

        func children(of element: String, limit: Int) -> [String] { Array((tree[element] ?? []).prefix(limit)) }
        var isOverBudget: Bool { budgetLeft <= 0 }
    }

    @MainActor @Test func walksDepthFirstWithPaths() {
        let source = FakeSource(["w0": ["a", "b"], "a": ["a0"], "w1": ["c"]])
        let walk = AXTreeWalk<String>.walk(roots: ["w0", "w1"], source: source,
                                           limits: AXTreeLimits(depth: 12, nodes: 100))
        #expect(walk.nodes.map(\.element) == ["w0", "a", "a0", "b", "w1", "c"])
        #expect(walk.nodes.map { AXTreeFormat.pathString($0.path) } == ["0", "0.0", "0.0.0", "0.1", "1", "1.0"])
        #expect(walk.truncated == nil)
    }

    @MainActor @Test func stopsAtDepthNodesAndTime() {
        let tree = ["w0": ["a"], "a": ["b"], "b": ["c"]]
        let shallow = AXTreeWalk<String>.walk(roots: ["w0"], source: FakeSource(tree),
                                              limits: AXTreeLimits(depth: 1, nodes: 100))
        #expect(shallow.nodes.map(\.element) == ["w0", "a"])
        #expect(shallow.nodes.last?.stoppedAtDepth == true)
        let few = AXTreeWalk<String>.walk(roots: ["w0"], source: FakeSource(tree),
                                          limits: AXTreeLimits(depth: 12, nodes: 2))
        #expect(few.nodes.count == 2 && few.truncated == .nodes)
        let slow = AXTreeWalk<String>.walk(roots: ["w0"], source: FakeSource(tree, budget: 2),
                                           limits: AXTreeLimits(depth: 12, nodes: 100))
        #expect(slow.nodes.count == 2 && slow.truncated == .time)
    }

    @Test func textIsALengthUnlessAsked() throws {
        var info = AXNodeInfo(role: "AXButton", identifier: "end", frame: CGRect(x: 1, y: 2, width: 3, height: 4))
        info.texts["AXTitle"] = .string("Someone's name")
        info.texts["AXValue"] = .number(3)
        let hidden = AXTreeFormat.json(info: info, path: [0, 1], depth: 1, stoppedAtDepth: false,
                                       childrenCapped: false, includeText: false)
        let hiddenData = try JSONSerialization.data(withJSONObject: hidden)
        #expect(!String(decoding: hiddenData, as: UTF8.self).contains("Someone"))
        let title = (hidden["texts"] as? [String: Any])?["AXTitle"] as? [String: Any]
        #expect(title?["length"] as? Int == 14)
        #expect(hidden["path"] as? String == "0.1")
        let shown = AXTreeFormat.json(info: info, path: [0, 1], depth: 1, stoppedAtDepth: false,
                                      childrenCapped: false, includeText: true)
        let shownData = try JSONSerialization.data(withJSONObject: shown)
        #expect(String(decoding: shownData, as: UTF8.self).contains("Someone"))
    }
}
#endif
