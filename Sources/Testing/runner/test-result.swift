import Foundation
import Atomos

public struct TestDescriptor:
    Sendable,
    Hashable
{
    public let id: String
    public let path: String
    public let displayName: String
    public let tags: Set<String>
    public let sourceLocation: TestSourceLocation

    public init(
        id: String,
        path: String,
        displayName: String,
        tags: Set<String>,
        sourceLocation: TestSourceLocation
    ) {
        self.id = id
        self.path = path
        self.displayName = displayName
        self.tags = tags
        self.sourceLocation = sourceLocation
    }

    /// The path without the root suite: what a report shows and a selection takes.
    public var name: String {
        guard let slash = path.firstIndex(of: "/") else { return path }
        return String(path[path.index(after: slash)...])
    }
}

public struct TestResult:
    Sendable,
    Hashable
{
    public let test: TestDescriptor
    public let outcome: TestOutcome
    public let startedAt: Date
    public let endedAt: Date
    public let duration: MonotonicClock.Duration
    public let issues: [TestIssue]
    public let diagnostics: [TestDiagnostic]
    public let metrics: [TestMetric]
    public let steps: [TestFlowActionResult]

    public init(
        test: TestDescriptor,
        outcome: TestOutcome,
        startedAt: Date,
        endedAt: Date,
        duration: MonotonicClock.Duration? = nil,
        issues: [TestIssue] = [],
        diagnostics: [TestDiagnostic] = [],
        metrics: [TestMetric] = [],
        steps: [TestFlowActionResult] = []
    ) {
        self.test = test
        self.outcome = outcome
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.duration = duration
            ?? .init(
                seconds: endedAt.timeIntervalSince(
                    startedAt
                )
            )
        self.issues = issues
        self.diagnostics = diagnostics
        self.metrics = metrics
        self.steps = steps
    }

    public var wallClockDuration: TimeInterval {
        endedAt.timeIntervalSince(startedAt)
    }

    public var isFailure: Bool {
        outcome.isFailure
    }
}

public struct TestRunResult:
    Sendable,
    Hashable
{
    public let title: String
    public let startedAt: Date
    public let endedAt: Date
    public let duration: MonotonicClock.Duration
    public let results: [TestResult]
    /// Asked for by name, but no test or suite is called that.
    public let unknownNames: [String]

    public init(
        title: String,
        startedAt: Date,
        endedAt: Date,
        duration: MonotonicClock.Duration? = nil,
        results: [TestResult],
        unknownNames: [String] = []
    ) {
        self.title = title
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.duration = duration
            ?? .init(
                seconds: endedAt.timeIntervalSince(
                    startedAt
                )
            )
        self.results = results
        self.unknownNames = unknownNames
    }

    public var wallClockDuration: TimeInterval {
        endedAt.timeIntervalSince(startedAt)
    }

    public var failureCount: Int {
        results.count(where: \.isFailure)
    }

    public var passedCount: Int {
        results.count {
            $0.outcome == .passed
                || $0.outcome == .expected_failure
        }
    }

    public var skippedCount: Int {
        results.count {
            $0.outcome == .skipped
        }
    }

    /// A run that tested nothing, or not everything it was asked for, has
    /// failed too.
    public var isFailure: Bool {
        failureCount > 0 || results.isEmpty || !unknownNames.isEmpty
    }
}
