#if DEBUG
import CoreGraphics
import Foundation

/// M16 step 4 spike (throwaway, Debug only; deleted in step 7): the pure half of the first `AXTree`. It walks a
/// tree through an `AXTreeSource` (the live one is `CallsSpikeAXLive`; tests use a fake), within depth, node and
/// time limits, and turns nodes into JSON-ready dictionaries. Text attributes (title, description, value, help,
/// placeholder) are kept in memory for matching and become lengths in the output unless `includeText` is set; L2:
/// none of it is ever logged.

/// One text-like attribute's value.
nonisolated enum AXTextValue: Equatable, Sendable {
    case string(String)
    case number(Double)
    case bool(Bool)
    /// Something else (an AXValue, an element, an array): only its kind.
    case other(String)

    /// `{"length": n}` for a string, else `{"type": …}`; with `includeText` the value itself too.
    func json(includeText: Bool) -> [String: Any] {
        switch self {
        case .string(let text):
            var out: [String: Any] = ["type": "string", "length": text.count]
            if includeText { out["text"] = text }
            return out
        case .number(let number):
            var out: [String: Any] = ["type": "number"]
            if includeText { out["number"] = number }
            return out
        case .bool(let flag):
            var out: [String: Any] = ["type": "bool"]
            if includeText { out["bool"] = flag }
            return out
        case .other(let kind):
            return ["type": kind]
        }
    }

    var string: String? {
        if case .string(let text) = self { return text }
        return nil
    }
}

/// What the spike reads of one AX element.
nonisolated struct AXNodeInfo: Equatable, Sendable {
    /// The text-like attributes, in the order they're written.
    static let textAttributes = ["AXTitle", "AXDescription", "AXValue", "AXHelp", "AXPlaceholderValue"]

    var role: String?
    var subrole: String?
    var identifier: String?
    var roleDescription: String?
    var enabled: Bool?
    var focused: Bool?
    var frame: CGRect?
    var actions: [String] = []
    /// All children the element reports, even past the cap the walk fetches.
    var childCount = 0
    /// By attribute name (`textAttributes`); missing = no value.
    var texts: [String: AXTextValue] = [:]
    /// Windows only: `AXFullScreen`.
    var fullScreen: Bool?

    var title: String? { texts["AXTitle"]?.string }
    var axDescription: String? { texts["AXDescription"]?.string }
}

/// The live tree or a test's fake.
@MainActor
protocol AXTreeSource {
    associatedtype Element
    func info(of element: Element) -> AXNodeInfo
    /// At most `limit` children, in order.
    func children(of element: Element, limit: Int) -> [Element]
    /// True once the walk has used its time.
    var isOverBudget: Bool { get }
}

nonisolated struct AXTreeLimits: Equatable, Sendable {
    static let defaultDepth = 12
    static let maxDepth = 25
    static let maxNodes = 3000
    static let maxChildrenPerNode = 500

    /// A node at this depth (a window is 0) isn't walked into.
    var depth: Int
    var nodes: Int

    /// From a step: `"depth"` (default 12, 1…25) and `"maxNodes"` (default and at most 3000).
    static func from(depth: Any?, maxNodes: Any?) -> AXTreeLimits {
        let depth = (depth as? NSNumber)?.intValue ?? defaultDepth
        let nodes = (maxNodes as? NSNumber)?.intValue ?? Self.maxNodes
        return AXTreeLimits(depth: min(max(depth, 1), Self.maxDepth), nodes: min(max(nodes, 1), Self.maxNodes))
    }
}

nonisolated enum AXTreeTruncation: String, Sendable {
    case nodes, time
}

struct AXTreeWalk<Element> {
    struct Node {
        /// Index path: the window's index in the app's AXWindows, then each child's index.
        var path: [Int]
        var depth: Int
        var info: AXNodeInfo
        var element: Element
        /// Children exist but weren't walked (the depth limit).
        var stoppedAtDepth: Bool
        /// More children than `AXTreeLimits.maxChildrenPerNode`.
        var childrenCapped: Bool
    }

    var nodes: [Node] = []
    var truncated: AXTreeTruncation?

    /// Depth first, in order, from `roots` (paths `[0]`, `[1]`, …).
    static func walk<Source: AXTreeSource>(roots: [Element], source: Source, limits: AXTreeLimits) -> AXTreeWalk
    where Source.Element == Element {
        var walk = AXTreeWalk()
        var stack: [(element: Element, path: [Int])] = roots.enumerated().reversed().map { ($0.element, [$0.offset]) }
        while let item = stack.popLast() {
            let (element, path) = item
            if walk.nodes.count >= limits.nodes {
                walk.truncated = .nodes
                break
            }
            if source.isOverBudget {
                walk.truncated = .time
                break
            }
            let info = source.info(of: element)
            let depth = path.count - 1
            let descend = depth < limits.depth && info.childCount > 0
            if descend {
                let children = source.children(of: element, limit: AXTreeLimits.maxChildrenPerNode)
                for (index, child) in children.enumerated().reversed() {
                    stack.append((child, path + [index]))
                }
            }
            walk.nodes.append(Node(path: path, depth: depth, info: info, element: element,
                                   stoppedAtDepth: !descend && info.childCount > 0,
                                   childrenCapped: descend && info.childCount > AXTreeLimits.maxChildrenPerNode))
        }
        return walk
    }
}

nonisolated enum AXTreeFormat {
    static func pathString(_ path: [Int]) -> String {
        path.map(String.init).joined(separator: ".")
    }

    /// "0.3.1" → [0, 3, 1]; nil unless 1…26 parts of 0…9999 digits each.
    static func parsePath(_ value: Any?) -> [Int]? {
        guard let text = value as? String, !text.isEmpty, text.count <= 26 * 5 else { return nil }
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...(AXTreeLimits.maxDepth + 1)).contains(parts.count) else { return nil }
        var path: [Int] = []
        for part in parts {
            guard (1...4).contains(part.count), part.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let index = Int(part) else { return nil }
            path.append(index)
        }
        return path
    }

    static func frame(_ rect: CGRect?) -> Any {
        guard let rect else { return NSNull() }
        return ["x": Double(rect.minX), "y": Double(rect.minY), "w": Double(rect.width), "h": Double(rect.height)]
    }

    /// One node for the dump file. Texts are lengths (and kinds) unless `includeText`. Without `includeIdentifier`
    /// (a target outside the text allow-list, security review L-1) `AXIdentifier` is only `identifierLength`.
    static func json(info: AXNodeInfo, path: [Int], depth: Int, stoppedAtDepth: Bool, childrenCapped: Bool,
                     includeText: Bool, includeIdentifier: Bool = true) -> [String: Any] {
        var out: [String: Any] = [
            "path": pathString(path),
            "depth": depth,
            "role": info.role ?? NSNull(),
            "subrole": info.subrole ?? NSNull(),
            "identifier": includeIdentifier ? (info.identifier ?? NSNull()) : NSNull(),
            "roleDescription": info.roleDescription ?? NSNull(),
            "enabled": info.enabled ?? NSNull(),
            "focused": info.focused ?? NSNull(),
            "frame": frame(info.frame),
            "actions": info.actions,
            "childCount": info.childCount,
        ]
        var texts: [String: Any] = [:]
        for attribute in AXNodeInfo.textAttributes {
            if let value = info.texts[attribute] { texts[attribute] = value.json(includeText: includeText) }
        }
        out["texts"] = texts
        if !includeIdentifier, let identifier = info.identifier { out["identifierLength"] = identifier.count }
        if let fullScreen = info.fullScreen { out["fullScreen"] = fullScreen }
        if stoppedAtDepth { out["stoppedAtDepth"] = true }
        if childrenCapped { out["childrenCapped"] = true }
        return out
    }
}

/// How a `press` step picks its element (not by path).
nonisolated struct AXMatchQuery: Equatable, Sendable {
    var identifier: String?
    var role: String?
    var descriptionPrefix: String?
    var titlePrefix: String?

    /// `"identifier"` alone, or `"role"` with an optional `"descriptionPrefix"` and/or `"titlePrefix"`; each a
    /// non-empty string of at most 200 characters. Nil otherwise.
    static func from(step: [String: Any]) -> AXMatchQuery? {
        func text(_ key: String) -> String?? {
            guard let value = step[key] else { return .some(nil) }
            guard let string = value as? String, !string.isEmpty, string.count <= 200 else { return nil }
            return .some(string)
        }
        guard let identifier = text("identifier"), let role = text("role"),
              let descriptionPrefix = text("descriptionPrefix"), let titlePrefix = text("titlePrefix") else { return nil }
        if let identifier {
            guard role == nil, descriptionPrefix == nil, titlePrefix == nil else { return nil }
            return AXMatchQuery(identifier: identifier)
        }
        guard let role else { return nil }
        return AXMatchQuery(role: role, descriptionPrefix: descriptionPrefix, titlePrefix: titlePrefix)
    }

    func matches(_ info: AXNodeInfo) -> Bool {
        if let identifier { return info.identifier == identifier }
        guard let role, info.role == role else { return false }
        if let descriptionPrefix, info.axDescription?.hasPrefix(descriptionPrefix) != true { return false }
        if let titlePrefix, info.title?.hasPrefix(titlePrefix) != true { return false }
        return true
    }
}
#endif
