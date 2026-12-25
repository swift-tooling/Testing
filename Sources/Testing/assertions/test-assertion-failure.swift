import Foundation

/// What a failed `Expect` throws. The label says what should hold; the values
/// stay raw, and a reporter decides how to compare them. `expected` is set only
/// where it is a value `actual` can be compared with; a rule goes in the message.
public struct TestFlowAssertionFailure:
    Error,
    Sendable,
    LocalizedError,
    CustomStringConvertible,
    TestDiagnosticProviding
{
    public var label: String?
    public var message: String
    public var actual: String?
    public var expected: String?
    public var diagnostics: [TestDiagnostic]
    public var sourceLocation: TestSourceLocation?

    public init(
        label: String? = nil,
        message: String,
        actual: String? = nil,
        expected: String? = nil,
        diagnostics: [TestDiagnostic] = [],
        sourceLocation: TestSourceLocation? = nil
    ) {
        self.label = label
        self.message = message
        self.actual = actual
        self.expected = expected
        self.diagnostics = diagnostics
        self.sourceLocation = sourceLocation
    }

    /// The label and the message in one line.
    public var summary: String {
        label.map { "\($0): \(message)" } ?? message
    }

    public var errorDescription: String? {
        description
    }

    public var testDiagnostics: [TestDiagnostic] {
        var out: [TestDiagnostic] = [.message(summary)]

        if let sourceLocation {
            out.append(.field("source", sourceLocation.description))
        }
        if let expected {
            out.append(.field("expected", expected))
        }
        if let actual {
            out.append(.field("actual", actual))
        }

        return out + diagnostics
    }

    public var description: String {
        testDiagnostics
            .map(\.description)
            .joined(separator: "\n")
    }
}
