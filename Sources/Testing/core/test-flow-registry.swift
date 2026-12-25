public protocol TestFlowRegistry: Sendable {
    static var title: String { get }
    static var flows: [Test] { get }
    static var profiles: [TestFlowProfile] { get }
    static var defaultProfile: String? { get }
    /// Which source paths each tag covers, for runs chosen by what changed.
    static var coverage: [TestFlowCoverage] { get }
    /// The directory `coverage`'s paths are relative to (absolute); `nil`
    /// is the working directory.
    static var sourceRoot: String? { get }
}

public extension TestFlowRegistry {
    static var profiles: [TestFlowProfile] {
        []
    }

    static var defaultProfile: String? {
        nil
    }

    static var coverage: [TestFlowCoverage] {
        []
    }

    static var sourceRoot: String? {
        nil
    }
}

public extension TestFlowRegistry {
    static var testSuite: TestSuite {
        TestSuite(
            String(describing: Self.self),
            title: title,
            tests: flows
        )
    }
}
