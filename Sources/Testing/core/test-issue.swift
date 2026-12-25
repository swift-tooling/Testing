public enum TestIssueKind:
    String,
    Sendable,
    Hashable,
    CaseIterable
{
    case expectation
    case requirement
    case error
    case timeout
    case infrastructure
}

/// One thing that went wrong in a test. `step` names the step it happened in.
public struct TestIssue:
    Sendable,
    Hashable,
    CustomStringConvertible
{
    public let kind: TestIssueKind
    public let message: String
    public let sourceLocation: TestSourceLocation
    public let actual: String?
    public let expected: String?
    public let diagnostics: [TestDiagnostic]
    public let step: String?

    public init(
        kind: TestIssueKind,
        message: String,
        sourceLocation: TestSourceLocation,
        actual: String? = nil,
        expected: String? = nil,
        diagnostics: [TestDiagnostic] = [],
        step: String? = nil
    ) {
        self.kind = kind
        self.message = message
        self.sourceLocation = sourceLocation
        self.actual = actual
        self.expected = expected
        self.diagnostics = diagnostics
        self.step = step
    }

    public var description: String {
        var lines = [
            "\(kind.rawValue): \(message)",
            "at \(sourceLocation.description)",
        ]

        if let expected {
            lines.append(
                "expected: \(expected)"
            )
        }

        if let actual {
            lines.append(
                "actual: \(actual)"
            )
        }

        lines.append(
            contentsOf: diagnostics.map(\.description)
        )

        return lines.joined(
            separator: "\n"
        )
    }
}

public extension TestIssue {
    /// What a thrown error says went wrong; `fallback` where the error
    /// doesn't know its own location.
    init(
        _ error: any Error,
        fallback: TestSourceLocation,
        step: String? = nil
    ) {
        switch error {
        case let requirement as TestRequirementFailure:
            let issue = requirement.issue
            self.init(
                kind: issue.kind,
                message: issue.message,
                sourceLocation: issue.sourceLocation,
                actual: issue.actual,
                expected: issue.expected,
                diagnostics: issue.diagnostics,
                step: step ?? issue.step
            )

        case let assertion as TestFlowAssertionFailure:
            self.init(
                kind: .expectation,
                message: assertion.summary,
                sourceLocation: assertion.sourceLocation ?? fallback,
                actual: assertion.actual,
                expected: assertion.expected,
                diagnostics: assertion.diagnostics,
                step: step
            )

        case let providing as any TestDiagnosticProviding:
            self.init(
                kind: .error,
                message: "threw \(type(of: error))",
                sourceLocation: fallback,
                diagnostics: providing.testDiagnostics,
                step: step
            )

        default:
            self.init(
                kind: .error,
                message: "threw \(String(reflecting: type(of: error))): \(error)",
                sourceLocation: fallback,
                step: step
            )
        }
    }
}
