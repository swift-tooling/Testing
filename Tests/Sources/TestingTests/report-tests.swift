import Foundation
import Testing

enum ReportTests {
    private static func test(
        _ name: String
    ) -> TestDescriptor {
        .init(id: name, path: "root/\(name)", displayName: name, tags: [], sourceLocation: location)
    }

    private static let location = TestSourceLocation(fileID: "M/a.swift", filePath: "/work/Tests/a.swift", line: 7, column: 3)

    private static func result(
        _ name: String,
        _ outcome: TestOutcome,
        issues: [TestIssue] = [],
        diagnostics: [TestDiagnostic] = [],
        metrics: [TestMetric] = []
    ) -> TestResult {
        .init(
            test: test(name), outcome: outcome, startedAt: .init(timeIntervalSince1970: 0), endedAt: .init(timeIntervalSince1970: 0),
            duration: .init(nanoseconds: 1_236_000), issues: issues, diagnostics: diagnostics, metrics: metrics
        )
    }

    private static func issue(
        _ expected: String?,
        _ actual: String?,
        step: String? = nil
    ) -> TestIssue {
        .init(kind: .expectation, message: "sum: values were not equal", sourceLocation: location, actual: actual, expected: expected, step: step)
    }

    private static func projector(
        _ mode: PlainTextTestProjectionMode = .standard
    ) -> PlainTextTestProjector {
        .init(mode: mode, nameWidth: 6, theme: .init(root: "/work"))
    }

    static let suite = TestSuite("report") {
        Test("a-passing-test-is-one-line") {
            try Expect.equal(
                projector().project(.test_finished(result("a", .passed, diagnostics: [.message("kept for -v")]))),
                ["PASS   a       1.24ms"]
            )
        }

        Test("a-skipped-test-says-why") {
            try Expect.equal(
                projector().project(.test_finished(result("a", .skipped, diagnostics: [.field("reason", "no network")]))),
                ["SKIP   a       1.24ms  no network"]
            )
        }

        Test("a-failure-shows-where-and-what") {
            try Expect.equal(
                projector().project(.test_finished(result("a", .failed, issues: [issue("2", "3", step: "adds")]))),
                [
                    "FAIL   a       1.24ms",
                    "       in step “adds”",
                    "       sum: values were not equal",
                    "       at Tests/a.swift:7",
                    "       expected: 2",
                    "       actual:   3",
                    "",
                ]
            )
        }

        Test("values-of-several-lines-are-indented") {
            let lines = projector().project(.test_finished(result("a", .failed, issues: [issue("x\ny", "x\nz")])))
            try Expect.containsOrdered(lines, ["       expected:", "           x", "           y", "       actual:  ", "           x", "           z"])
        }

        Test("a-difference-in-spaces-is-visible") {
            let lines = projector().project(.test_finished(result("a", .failed, issues: [issue("x", "x ")])))
            try Expect.containsOrdered(lines, ["       expected: \"x\"", "       actual:   \"x \""])
        }

        Test("a-diff-keeps-its-indentation") {
            let long = "+    " + String(repeating: "word  ", count: 40)
            let lines = projector().project(.test_finished(result("a", .failed, diagnostics: [.diff("", long)])))
            try Expect.contains(lines, "           " + long)
        }

        Test("tables-are-aligned") {
            let table = TestFlowTable(columns: ["id", "name"], rows: [["1", "a"], ["200"]])
            let lines = projector().project(.test_finished(result("a", .failed, diagnostics: [.table("t", table)])))
            try Expect.containsOrdered(lines, ["           id  | name", "           ----+-----", "           1   | a   ", "           200"])
        }

        Test("quiet-leaves-out-what-passed") {
            try Expect.isEmpty(projector(.quiet).project(.test_finished(result("a", .passed))))
            try Expect.notEmpty(projector(.quiet).project(.test_finished(result("a", .failed))))
        }

        Test("verbose-names-a-test-before-it-runs") {
            try Expect.equal(projector(.verbose).project(.test_started(test("a"))), ["RUN    a"])
        }

        Test("the-summary-counts-what-there-is") {
            func summary(_ results: [TestResult], unknown: [String] = []) -> [String] {
                projector().project(.run_finished(.init(
                    title: "T", startedAt: .init(), endedAt: .init(), duration: .init(nanoseconds: 2_000_000_000),
                    results: results, unknownNames: unknown
                )))
            }
            try Expect.equal(summary([result("a", .failed), result("b", .skipped), result("c", .passed)]), ["", "1 failed · 1 passed · 1 skipped · 2s"])
            try Expect.equal(summary([]), ["", "no tests ran · 2s"])
            try Expect.contains(summary([result("a", .passed)], unknown: ["b"]), "No test or suite is called “b”.")
        }

        Test("a-run-is-written-as-it-goes") {
            let output = BufferedTestTextOutput()
            _ = await TestRunner.run(
                TestSuite("root", title: "Root") {
                    Test("a") { try Expect.true(true) }
                    Test("b") {
                        let sofar = await output.rendered()
                        try Expect.contains(sofar, "Root · 2 tests")
                        try Expect.contains(sofar, "PASS   a")
                    }
                },
                sink: PlainTextTestReporter(output: output)
            )
            try Expect.contains(await output.rendered(), "2 passed")
        }
    }
}
