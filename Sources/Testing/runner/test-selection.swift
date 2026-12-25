/// Which tests a run takes. Every part narrows the choice; an empty part
/// doesn't.
public struct TestSelection: Sendable, Hashable {
    /// Tests or suites by name: the id, the reported name, or the full path.
    public var names: [String]
    /// Any of these tags.
    public var tags: Set<String>
    /// Also any of these tags: a second, independent narrowing (`--changed`).
    public var alsoTags: Set<String>
    public var skipTags: Set<String>
    /// Any of these texts in the name, title or tags.
    public var match: [String]

    public init(
        names: [String] = [],
        tags: [String] = [],
        alsoTags: [String] = [],
        skipTags: [String] = [],
        match: [String] = []
    ) {
        self.names = names == ["all"] ? [] : names
        self.tags = Set(tags)
        self.alsoTags = Set(alsoTags)
        self.skipTags = Set(skipTags)
        self.match = match
    }

    public func accepts(
        _ test: TestDescriptor
    ) -> Bool {
        (names.isEmpty || names.contains { Self.names($0, test) })
            && (tags.isEmpty || !test.tags.isDisjoint(with: tags))
            && (alsoTags.isEmpty || !test.tags.isDisjoint(with: alsoTags))
            && test.tags.isDisjoint(with: skipTags)
            && (match.isEmpty || matches(test))
    }

    /// The asked-for names that belong to none of `tests`.
    public func unknownNames(
        in tests: [TestDescriptor]
    ) -> [String] {
        names.filter { name in
            !tests.contains { Self.names(name, $0) }
        }
    }
}

private extension TestSelection {
    static func names(
        _ name: String,
        _ test: TestDescriptor
    ) -> Bool {
        name == test.id
            || name == test.name
            || name == test.path
            || test.name.hasPrefix(name + "/")
            || test.path.hasPrefix(name + "/")
    }

    func matches(
        _ test: TestDescriptor
    ) -> Bool {
        let texts = ([test.path, test.displayName] + test.tags).map { $0.lowercased() }

        return match.contains { query in
            let query = query.lowercased()
            return texts.contains { $0.contains(query) }
        }
    }
}
