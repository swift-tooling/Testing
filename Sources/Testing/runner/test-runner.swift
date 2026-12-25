import Foundation
import Atomos

public enum TestRunner {
    public static func run(
        _ suite: TestSuite,
        configuration: TestRunConfiguration = .default,
        sink: any TestEventSink = NullTestEventSink()
    ) async -> TestRunResult {
        let clock = MonotonicClock()
        let monotonicStartedAt = clock.now
        let startedAt = Date()
        let tests = suite.descriptors
        let selected = tests.filter(configuration.selection.accepts)

        await sink.receive(
            .run_started(
                title: suite.title,
                totalTests: selected.count
            )
        )

        var run = Run(
            configuration: configuration,
            sink: sink,
            selectedPaths: Set(selected.map(\.path))
        )
        await run.suite(
            suite,
            parentPath: "",
            inheritedTags: [],
            inheritedSkipReason: nil
        )

        let result = TestRunResult(
            title: suite.title,
            startedAt: startedAt,
            endedAt: Date(),
            duration: monotonicStartedAt.duration(
                to: clock.now
            ),
            results: run.results,
            unknownNames: configuration.selection.unknownNames(in: tests)
        )

        await sink.receive(
            .run_finished(result)
        )

        return result
    }
}

private extension TestRunner {
    struct Run {
        let configuration: TestRunConfiguration
        let sink: any TestEventSink
        let selectedPaths: Set<String>

        var results: [TestResult] = []
        var stopped = false

        init(
            configuration: TestRunConfiguration,
            sink: any TestEventSink,
            selectedPaths: Set<String>
        ) {
            self.configuration = configuration
            self.sink = sink
            self.selectedPaths = selectedPaths
        }

        mutating func suite(
            _ suite: TestSuite,
            parentPath: String,
            inheritedTags: Set<String>,
            inheritedSkipReason: String?
        ) async {
            let path = parentPath + suite.id
            let tags = inheritedTags.union(suite.tags)
            let skipReason = inheritedSkipReason ?? suite.skipReason

            guard selectedPaths.contains(where: { $0.hasPrefix(path + "/") }) else {
                return
            }

            let descriptor = TestSuiteDescriptor(
                id: suite.id,
                path: path,
                title: suite.title,
                tags: tags
            )
            let before = results.count

            await sink.receive(
                .suite_started(descriptor)
            )

            for node in suite.children where !stopped {
                switch node {
                case .test(let test):
                    let descriptor = test.descriptor(
                        suitePath: path,
                        inheritedTags: tags
                    )

                    // The descriptor, not only its path: two tests can share a path.
                    guard configuration.selection.accepts(descriptor) else {
                        continue
                    }

                    let result = await TestRunner.run(
                        test,
                        as: descriptor,
                        skipReason: skipReason ?? test.skipReason,
                        sink: sink
                    )
                    results.append(result)
                    stopped = configuration.failFast && result.isFailure

                case .suite(let nested):
                    await self.suite(
                        nested,
                        parentPath: path + "/",
                        inheritedTags: tags,
                        inheritedSkipReason: skipReason
                    )
                }
            }

            await sink.receive(
                .suite_finished(
                    descriptor,
                    resultCount: results.count - before
                )
            )
        }
    }

    static func run(
        _ test: Test,
        as descriptor: TestDescriptor,
        skipReason: String?,
        sink: any TestEventSink
    ) async -> TestResult {
        await sink.receive(
            .test_started(descriptor)
        )

        let clock = MonotonicClock()
        let monotonicStartedAt = clock.now
        let startedAt = Date()
        let recorder = TestRecorder()
        let context = TestContext(
            recorder: recorder,
            test: descriptor,
            sink: sink
        )

        var outcome: TestOutcome = .passed
        var generatedDiagnostics: [TestDiagnostic] = []

        if let skipReason {
            outcome = .skipped
            generatedDiagnostics = [.field("reason", skipReason)]
        } else {
            let pending = TestPendingSteps()

            do {
                try await TestPendingSteps.$current.withValue(pending) {
                    try await test.operation(context)
                }
            } catch let skip as TestFlowSkip {
                outcome = .skipped
                generatedDiagnostics = skip.testDiagnostics
            } catch {
                await context.record(
                    TestIssue(error, fallback: test.sourceLocation)
                )
            }

            if !pending.unrun.isEmpty {
                await context.record(
                    TestIssue(
                        kind: .infrastructure,
                        message: "steps were written in a plain test body and never ran: \(pending.unrun.joined(separator: ", "))",
                        sourceLocation: test.sourceLocation
                    )
                )
            }
        }

        let recording = await recorder.snapshot()

        // A test that recorded an issue before it was skipped has failed.
        if !recording.issues.isEmpty {
            outcome = .failed
        }

        if let expectedFailure = test.expectedFailure,
           outcome == .failed || outcome == .passed {
            outcome = outcome == .failed ? .expected_failure : .unexpected_pass
            generatedDiagnostics.append(
                .field("expected_failure", expectedFailure)
            )
        }

        for diagnostic in generatedDiagnostics {
            await sink.receive(
                .diagnostic_recorded(
                    diagnostic,
                    test: descriptor
                )
            )
        }

        let result = TestResult(
            test: descriptor,
            outcome: outcome,
            startedAt: startedAt,
            endedAt: Date(),
            duration: monotonicStartedAt.duration(
                to: clock.now
            ),
            issues: recording.issues,
            diagnostics: recording.diagnostics
                + generatedDiagnostics,
            metrics: recording.metrics,
            steps: recording.steps
        )

        await sink.receive(
            .test_finished(result)
        )

        return result
    }
}
