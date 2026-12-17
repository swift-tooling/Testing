/// Which flows a change touches: each rule says which source paths a set of
/// tags covers, so a run can pick its flows from the files that changed
/// (`TestFlowCLI`'s `--changed`).
///
/// Paths are prefixes relative to the suite's source root
/// (`TestFlowRegistry.sourceRoot`): `Sources/Artifacts/` covers everything
/// under that folder, `Package.swift` that one file. A path outside the root
/// is written with `../` and counts only where a rule names it.
public struct TestFlowCoverage: Sendable, Hashable {
    public var paths: [String]
    public var tags: [String]
    /// A change here runs every flow (the manifest, shared routes).
    public var everything: Bool

    public init(
        _ paths: [String],
        tags: [String]
    ) {
        self.paths = paths
        self.tags = tags
        self.everything = false
    }

    /// A change under any of `paths` runs every flow.
    public static func everything(
        _ paths: [String]
    ) -> Self {
        var rule = Self(paths, tags: [])
        rule.everything = true
        return rule
    }

    public func covers(
        _ path: String
    ) -> Bool {
        paths.contains { prefix in
            path == prefix || path.hasPrefix(prefix.hasSuffix("/") ? prefix : prefix + "/")
        }
    }
}

/// What a set of changed paths asks to run.
public enum TestFlowChangeSelection: Sendable, Hashable {
    /// Nothing under the root changed.
    case nothing
    /// The flows with any of these tags; `reasons` says which path brought which tags.
    case tags(Set<String>, reasons: [TestFlowChangeReason])
    /// Every flow, because of `path` (no rule covers it, or its rule says so).
    case everything(because: String)
}

public struct TestFlowChangeReason: Sendable, Hashable {
    public let path: String
    public let tags: [String]

    public init(
        path: String,
        tags: [String]
    ) {
        self.path = path
        self.tags = tags
    }
}

public extension TestFlowCoverage {
    /// The flows `changed` (paths relative to the source root) asks for.
    /// Fails safe: a changed path under the root that no rule covers runs
    /// every flow, and so does a suite without rules. Paths outside the root
    /// (`../…`) count only where a rule names them.
    static func select(
        changed: [String],
        rules: [TestFlowCoverage]
    ) -> TestFlowChangeSelection {
        let changed = Array(Set(changed)).sorted()
        guard !changed.isEmpty else { return .nothing }
        guard !rules.isEmpty else { return .everything(because: "the suite declares no coverage") }

        var tags = Set<String>()
        var reasons: [TestFlowChangeReason] = []
        for path in changed {
            let matching = rules.filter { $0.covers(path) }
            if matching.contains(where: \.everything) {
                return .everything(because: path)
            }
            if matching.isEmpty {
                if path.hasPrefix("../") { continue }
                return .everything(because: path)
            }
            let found = Array(Set(matching.flatMap(\.tags))).sorted()
            tags.formUnion(found)
            reasons.append(.init(path: path, tags: found))
        }
        return tags.isEmpty ? .nothing : .tags(tags, reasons: reasons)
    }
}
