import Testing

enum RunnerTests {
    private struct Broken: Error {}

    private static func run(
        _ selection: TestSelection = .init(),
        failFast: Bool = false,
        @TestNodeBuilder _ children: () -> [TestNode]
    ) async -> TestRunResult {
        await TestRunner.run(
            TestSuite("root", children: children),
            configuration: .init(selection: selection, failFast: failFast)
        )
    }

    static let suite = TestSuite("runner") {
        Test("an-empty-selection-fails") {
            let result = await run(.init(tags: ["typo"])) { Test("a", tags: ["real"]) { try Expect.true(true) } }
            try Expect.isEmpty(result.results)
            try Expect.true(result.isFailure, "nothing ran, so nothing passed")
        }

        Test("an-unknown-name-fails-beside-a-known-one") {
            let result = await run(.init(names: ["a", "b"])) { Test("a") { try Expect.true(true) } }
            try Expect.equal(result.failureCount, 0)
            try Expect.equal(result.unknownNames, ["b"])
            try Expect.true(result.isFailure)
        }

        Test("names-select-tests-and-suites") {
            let suite = TestSuite("root") {
                TestSuite("inner") {
                    Test("a") { try Expect.true(true) }
                    Test("b") { try Expect.true(true) }
                }
                Test("c") { try Expect.true(true) }
            }
            for (name, expected) in [
                ("a", ["inner/a"]), ("inner/b", ["inner/b"]), ("inner", ["inner/a", "inner/b"]),
                ("root/c", ["c"]), ("all", ["inner/a", "inner/b", "c"]),
            ] {
                let accepted = suite.descriptors.filter(TestSelection(names: [name]).accepts).map(\.name)
                try Expect.equal(accepted, expected, name)
            }
        }

        Test("tags-narrow-each-other") {
            let suite = TestSuite("root", tags: ["all"]) {
                Test("a", tags: ["fast", "io"]) { try Expect.true(true) }
                Test("b", tags: ["fast"]) { try Expect.true(true) }
                Test("c", tags: ["io"]) { try Expect.true(true) }
            }
            let both = TestSelection(tags: ["fast"], alsoTags: ["io"])
            try Expect.equal(suite.descriptors.filter(both.accepts).map(\.name), ["a"])
            try Expect.count(suite.descriptors.filter(TestSelection(tags: ["all"]).accepts), 3, "a suite's tags reach its tests")
        }

        Test("tests-that-share-a-name-both-run") {
            let result = await run {
                Test("same") { try Expect.true(true) }
                Test("same") { throw Broken() }
            }
            try Expect.equal(result.results.map(\.outcome), [.passed, .failed])
        }

        Test("outcomes") {
            let result = await run {
                Test("known") { throw Broken() }.expectedFailure("a bug")
                Test("fixed", expectedFailure: "a bug") { try Expect.true(true) }
                Test("skips") { throw TestFlowSkip("not here") }
                TestSuite("closed", skip: "maintenance") { Test("child") { throw Broken() } }
            }
            try Expect.equal(result.results.map(\.outcome), [.expected_failure, .unexpected_pass, .skipped, .skipped])
            try Expect.contains(result.results[3].diagnostics, .field("reason", "maintenance"))
        }

        Test("fail-fast-stops-after-the-first-failure") {
            let result = await run(failFast: true) {
                TestSuite("inner") { Test("first") { throw Broken() } }
                Test("second") { try Expect.true(true) }
            }
            try Expect.equal(result.results.map(\.test.id), ["first"])
        }

        Test("steps-in-a-plain-body-fail-the-test") {
            let result = await run {
                Test("dropped") {
                    TestPendingSteps.current?.made("lost")
                    TestPendingSteps.current?.made("kept")
                    TestPendingSteps.current?.adopted(1)
                }
            }
            try Expect.equal(result.results[0].issues.map(\.kind), [.infrastructure])
            try Expect.contains(result.results[0].issues[0].message, "lost")
        }

        Test("events-arrive-in-order") {
            let log = EventLog()
            _ = await TestRunner.run(
                TestSuite("root") {
                    Test("a") { context in
                        await context.record(.message("note"))
                        await context.record(TestMetric("items", value: 1, unit: .count))
                        await context.expect(false, "an issue")
                    }
                },
                sink: TestCompositeEventSink(NullTestEventSink(), log)
            )
            try Expect.equal(
                await log.names,
                ["run_started", "suite_started", "test_started", "diagnostic", "metric", "issue", "test_finished", "suite_finished", "run_finished"]
            )
        }

        Test("returned-diagnostics-are-kept") {
            @Sendable func note() async throws -> [TestDiagnostic] { [.field("n", "1")] }
            let result = await run {
                Test("a") { return [.field("n", "1")] }
                Test("b") { try Expect.true(true); return [.field("n", "1")] }
                Test("c") { try await note() }
            }
            try Expect.equal(result.results.map(\.diagnostics), Array(repeating: [.field("n", "1")], count: 3))
        }

        Test("cases-and-properties-know-their-line") {
            let line = #line + 1
            let cases = TestCases("cases", values: [1]) { _, _ in }
            try Expect.equal(cases.suite.descriptors.map(\.sourceLocation.line), [UInt(line)])

            let property = TestProperty("property", iterations: 1, seed: 42) { _, _ in throw Broken() }
            let failed = await TestRunner.run(property.suite)
            try Expect.true(failed.results[0].diagnostics.contains { if case .field("property_seed", _) = $0 { true } else { false } })
        }
    }
}

actor EventLog: TestEventSink {
    private(set) var names: [String] = []

    func receive(
        _ event: TestExecutionEvent
    ) async {
        let name = switch event {
        case .run_started: "run_started"
        case .suite_started: "suite_started"
        case .test_started: "test_started"
        case .issue_recorded: "issue"
        case .diagnostic_recorded: "diagnostic"
        case .metric_recorded: "metric"
        case .step_recorded: "step"
        case .test_finished: "test_finished"
        case .suite_finished: "suite_finished"
        case .run_finished: "run_finished"
        }
        names.append(name)
    }
}
