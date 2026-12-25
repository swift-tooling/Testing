import Atomos

public enum PlainTextTestProjectionMode:
    Sendable,
    Hashable
{
    /// Failures and the summary.
    case quiet
    /// Every test on a line, details where one failed.
    case standard
    /// Every test as it starts, with its steps, diagnostics and metrics.
    case verbose
}

/// Turns run events into report lines, one test at a time, so a report can
/// be written while the run goes on.
public struct PlainTextTestProjector: Sendable {
    public var mode: PlainTextTestProjectionMode
    public var nameWidth: Int
    public var theme: TestReportTheme

    private static let indent = "       "

    public init(
        mode: PlainTextTestProjectionMode = .standard,
        nameWidth: Int = 32,
        theme: TestReportTheme = .plain
    ) {
        self.mode = mode
        self.nameWidth = max(1, nameWidth)
        self.theme = theme
    }

    public func project(
        _ event: TestExecutionEvent
    ) -> [String] {
        switch event {
        case .run_started(let title, let totalTests):
            let count = "\(totalTests) \(totalTests == 1 ? "test" : "tests")"
            return ["\(theme.style(.title, title)) · \(count)", ""]

        case .test_started(let test) where mode == .verbose:
            return [theme.style(.detail, "RUN    \(test.name)")]

        case .test_finished(let result):
            return lines(for: result)

        case .run_finished(let result):
            return summary(of: result)

        case .suite_started,
             .suite_finished,
             .test_started,
             .step_recorded,
             .issue_recorded,
             .diagnostic_recorded,
             .metric_recorded:
            return []
        }
    }
}

// MARK: - A test

private extension PlainTextTestProjector {
    func lines(
        for result: TestResult
    ) -> [String] {
        if mode == .quiet, !result.isFailure {
            return []
        }

        let name = padded(result.test.name, to: nameWidth)
        let duration = theme.style(.detail, Self.duration(result.duration.nanoseconds))
        var head = "\(theme.style(role(result.outcome), padded(label(result.outcome), to: 5)))  \(name)  \(duration)"

        let verbose = mode == .verbose
        guard verbose || result.isFailure else {
            if let reason = reason(result) {
                head += "  \(reason)"
            }
            return [head]
        }

        var details: [String] = []

        if verbose {
            if result.test.displayName != result.test.id {
                details.append(result.test.displayName)
            }
            if !result.test.tags.isEmpty {
                details.append(theme.style(.detail, "tags: \(result.test.tags.sorted().joined(separator: ", "))"))
            }
            details += result.steps.map(line(for:))
        }

        if result.outcome == .unexpected_pass {
            details.append("passed, but is marked as an expected failure")
        }

        for (index, issue) in result.issues.enumerated() {
            if index > 0 || !details.isEmpty {
                details.append("")
            }
            details += lines(for: issue)
        }

        details += result.diagnostics.flatMap(lines(for:))
        details += result.metrics.map(line(for:))

        // A blank line closes a block, so the next test stands apart.
        return [head] + details.map(indented) + (details.isEmpty ? [] : [""])
    }

    func lines(
        for issue: TestIssue
    ) -> [String] {
        var lines: [String] = []

        if let step = issue.step {
            lines.append(theme.style(.detail, "in step “\(step)”"))
        }

        lines += Self.split(issue.message).map { theme.style(.failed, $0) }
        lines.append(theme.style(.detail, "at \(place(issue.sourceLocation))"))

        if let source = theme.source(issue.sourceLocation) {
            lines.append(theme.style(.detail, "  \(source)"))
        }

        lines += comparison(expected: issue.expected, actual: issue.actual)
        lines += issue.diagnostics.flatMap(self.lines(for:))
        return lines
    }

    func comparison(
        expected: String?,
        actual: String?
    ) -> [String] {
        if let expected, let actual,
           let difference = theme.difference(expected, actual) {
            return difference.map(styledDifference)
        }

        // Values that differ only in what doesn't show are printed escaped.
        let escaped = expected != actual
            && expected?.split(whereSeparator: \.isWhitespace) == actual?.split(whereSeparator: \.isWhitespace)

        return value("expected:", expected, escaped: escaped)
            + value("actual:  ", actual, escaped: escaped)
    }

    func value(
        _ name: String,
        _ value: String?,
        escaped: Bool
    ) -> [String] {
        guard let value else {
            return []
        }

        let lines = Self.split(escaped ? value.debugDescription : value)
        guard lines.count > 1 else {
            return ["\(name) \(lines[0])"]
        }
        return [name] + lines.map { "    \($0)" }
    }

    func line(
        for step: TestFlowActionResult
    ) -> String {
        let nanoseconds = Int64((step.duration * 1_000_000_000).rounded())
        let status = theme.style(step.isFailure ? .failed : .detail, padded(step.status.label, to: 7))
        return "\(status) \(step.name)  \(theme.style(.detail, Self.duration(nanoseconds)))"
    }

    func reason(
        _ result: TestResult
    ) -> String? {
        for case .field(let name, let value) in result.diagnostics
        where name == "reason" || name == "expected_failure" {
            return value
        }
        return nil
    }

    func place(
        _ location: TestSourceLocation
    ) -> String {
        var path = location.filePath
        if let root = theme.root, path.hasPrefix(root + "/") {
            path.removeFirst(root.count + 1)
        }
        return "\(path):\(location.line)"
    }

    func role(
        _ outcome: TestOutcome
    ) -> TestReportTheme.Role {
        switch outcome {
        case .passed: .passed
        case .failed, .unexpected_pass, .interrupted: .failed
        case .skipped, .expected_failure: .skipped
        }
    }

    func label(
        _ outcome: TestOutcome
    ) -> String {
        switch outcome {
        case .passed: "PASS"
        case .failed: "FAIL"
        case .skipped: "SKIP"
        case .expected_failure: "XFAIL"
        case .unexpected_pass: "XPASS"
        case .interrupted: "INT"
        }
    }
}

// MARK: - The summary

private extension PlainTextTestProjector {
    func summary(
        of run: TestRunResult
    ) -> [String] {
        let counts: [(TestOutcome, String)] = [
            (.failed, "failed"),
            (.unexpected_pass, "unexpectedly passed"),
            (.interrupted, "interrupted"),
            (.passed, "passed"),
            (.expected_failure, "expected failures"),
            (.skipped, "skipped"),
        ]
        var parts = counts.compactMap { outcome, name -> String? in
            let count = run.results.count { $0.outcome == outcome }
            return count > 0 ? "\(count) \(name)" : nil
        }

        if run.results.isEmpty {
            parts.append("no tests ran")
        }

        let line = parts.joined(separator: " · ")
        let duration = theme.style(.detail, Self.duration(run.duration.nanoseconds))
        var lines = run.unknownNames.map {
            theme.style(.failed, "No test or suite is called “\($0)”.")
        }
        lines.append("\(theme.style(run.isFailure ? .failed : .passed, line)) · \(duration)")

        // After a detail block there is already a blank line.
        return run.results.last?.isFailure == true ? lines : [""] + lines
    }
}

// MARK: - Diagnostics and metrics

private extension PlainTextTestProjector {
    func lines(
        for diagnostic: TestDiagnostic
    ) -> [String] {
        switch diagnostic {
        case .message(let value):
            return Self.split(value)

        case .field(let name, let value):
            let lines = Self.split(value)
            return lines.count > 1
                ? block("\(name):", lines)
                : ["\(name): \(value)"]

        case .section(let title, let values):
            return block(title, values.flatMap(Self.split))

        case .event(let value):
            return ["event: \(value)"]

        case .diff(let title, let value):
            return block(title, Self.split(value).map(styledDifference))

        case .table(let title, let table):
            return block(title, rows(of: table))

        case .timeline(let title, let entries):
            let width = entries.map(\.time.count).max() ?? 0
            return block(title, entries.map { entry in
                [padded(entry.time, to: width), entry.name, entry.detail]
                    .compactMap { $0 }
                    .joined(separator: "  ")
            })

        case .metric(let metric):
            return ["\(metric.name): \(metric.value)\(metric.unit.map { " \($0)" } ?? "")"]

        case .command(let command):
            var lines = ["command: \(command.command)"]
            if let exitCode = command.exitCode {
                lines.append("exit code: \(exitCode)")
            }
            if !command.stdout.isEmpty {
                lines += block("stdout:", Self.split(command.stdout))
            }
            if !command.stderr.isEmpty {
                lines += block("stderr:", Self.split(command.stderr))
            }
            return lines

        case .security(let finding):
            return Self.split(finding.description)
        }
    }

    func block(
        _ title: String,
        _ lines: [String]
    ) -> [String] {
        (title.isEmpty ? [] : [title]) + lines.map { "    \($0)" }
    }

    func rows(
        of table: TestFlowTable
    ) -> [String] {
        let rows = (table.columns.isEmpty ? [] : [table.columns]) + table.rows
        let columns = rows.map(\.count).max() ?? 0
        let widths = (0..<columns).map { column in
            rows.map { column < $0.count ? $0[column].count : 0 }.max() ?? 0
        }
        var lines = rows.map { row in
            row.enumerated()
                .map { padded($1, to: widths[$0]) }
                .joined(separator: " | ")
        }

        if !table.columns.isEmpty {
            lines.insert(
                widths.map { String(repeating: "-", count: $0) }.joined(separator: "-+-"),
                at: 1
            )
        }
        return lines
    }

    func styledDifference(
        _ line: String
    ) -> String {
        if line.hasPrefix("+") { return theme.style(.added, line) }
        if line.hasPrefix("-") { return theme.style(.removed, line) }
        return line
    }

    func line(
        for metric: TestMetric
    ) -> String {
        switch metric.unit {
        case .nanoseconds:
            "\(metric.name): \(Self.duration(Int64(metric.value.rounded())))"
        case .seconds:
            "\(metric.name): \(Self.scalar(metric.value))s"
        case .count, .bytes, .ratio, .custom:
            "\(metric.name): \(Self.scalar(metric.value)) \(metric.unit)"
        }
    }
}

// MARK: - Text

private extension PlainTextTestProjector {
    func indented(
        _ line: String
    ) -> String {
        line.isEmpty ? "" : Self.indent + line
    }

    func padded(
        _ value: String,
        to width: Int
    ) -> String {
        value + String(repeating: " ", count: max(0, width - value.count))
    }

    static func split(
        _ value: String
    ) -> [String] {
        value
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)
    }

    /// Three digits at most: `84us`, `1.24ms`, `12.4s`.
    static func duration(
        _ nanoseconds: Int64
    ) -> String {
        let value = Double(nanoseconds)
        let (scaled, unit) = switch abs(value) {
        case ..<1_000: (value, "ns")
        case ..<1_000_000: (value / 1_000, "us")
        case ..<1_000_000_000: (value / 1_000_000, "ms")
        default: (value / 1_000_000_000, "s")
        }
        let places = switch abs(scaled) {
        case ..<10: 100.0
        case ..<100: 10.0
        default: 1.0
        }
        return "\(scalar((scaled * places).rounded() / places))\(unit)"
    }

    static func scalar(
        _ value: Double
    ) -> String {
        let rounded = (value * 1_000).rounded() / 1_000
        return Int64(exactly: rounded).map(String.init) ?? String(rounded)
    }
}
