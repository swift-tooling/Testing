public struct Test:
    Sendable,
    Identifiable
{
    public let id: String
    public let title: String?
    public let tags: Set<String>
    public let skipReason: String?
    public let expectedFailure: String?
    public let sourceLocation: TestSourceLocation

    let operation: @Sendable (TestContext) async throws -> Void

    // Disfavoured, so a list of steps picks TestFlows' step form over a plain
    // body that would drop them.
    @_disfavoredOverload
    public init(
        _ id: String,
        title: String? = nil,
        tags: Set<String> = [],
        skip: String? = nil,
        expectedFailure: String? = nil,
        sourceLocation: TestSourceLocation? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column,
        operation: @escaping @Sendable (TestContext) async throws -> Void
    ) {
        self.id = id
        self.title = title
        self.tags = tags
        self.skipReason = skip
        self.expectedFailure = expectedFailure
        self.sourceLocation = sourceLocation ?? TestSourceLocation(
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )
        self.operation = operation
    }

    @_disfavoredOverload
    public init(
        _ id: String,
        title: String? = nil,
        tags: Set<String> = [],
        skip: String? = nil,
        expectedFailure: String? = nil,
        sourceLocation: TestSourceLocation? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column,
        operation: @escaping @Sendable () async throws -> Void
    ) {
        self.init(
            id,
            title: title,
            tags: tags,
            skip: skip,
            expectedFailure: expectedFailure,
            sourceLocation: sourceLocation,
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        ) { (_: TestContext) async throws -> Void in
            try await operation()
        }
    }

    public var displayName: String {
        title ?? id
    }
}

public extension Test {
    /// A test that returns diagnostics to keep with its result (shown with
    /// `--verbose`, or when it fails).
    ///
    /// The closure is optional only to rank this form last: a body that returns
    /// nothing fits both, and has to pick the plain one.
    @_disfavoredOverload
    init(
        _ id: String,
        title: String? = nil,
        tags: Set<String> = [],
        skip: String? = nil,
        expectedFailure: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column,
        operation: (@Sendable () async throws -> [TestDiagnostic])?
    ) {
        self.init(
            id,
            title: title,
            tags: tags,
            skip: skip,
            expectedFailure: expectedFailure,
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        ) { (context: TestContext) async throws -> Void in
            await context.record(contentsOf: try await operation?() ?? [])
        }
    }
}
