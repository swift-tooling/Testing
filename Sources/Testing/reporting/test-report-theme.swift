/// What a reporter adds to the plain layout: colour, comparisons, and the
/// source line. The plain theme adds nothing.
public struct TestReportTheme: Sendable {
    public enum Role: Sendable, Hashable, CaseIterable {
        case title
        case passed
        case failed
        case skipped
        /// Locations, durations, step names: there to be found, not read first.
        case detail
        case removed
        case added
    }

    public var style: @Sendable (Role, String) -> String
    /// The lines that show how two values differ; `nil` prints both values.
    public var difference: @Sendable (_ expected: String, _ actual: String) -> [String]?
    /// The source line at a location.
    public var source: @Sendable (TestSourceLocation) -> String?
    /// Paths under this directory are shown relative to it.
    public var root: String?

    public init(
        style: @escaping @Sendable (Role, String) -> String = { $1 },
        difference: @escaping @Sendable (_ expected: String, _ actual: String) -> [String]? = { _, _ in nil },
        source: @escaping @Sendable (TestSourceLocation) -> String? = { _ in nil },
        root: String? = nil
    ) {
        self.style = style
        self.difference = difference
        self.source = source
        self.root = root
    }

    public static let plain = Self()
}
