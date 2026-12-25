import Foundation

/// The entry point of a test executable. Packages outside TestFlows' own
/// dependency graph use `TestFlowCLI` instead, which adds colour, diffs,
/// JSON, snapshots and `--failed-last`.
public enum TestCLI {
    public static func run(
        _ suites: TestSuite...,
        options: [TestOption] = [],
        arguments: [String] = CommandLine.arguments
    ) async -> Never {
        await run(options: options, arguments: arguments) { _ in suites }
    }

    /// For suites that depend on the executable's own options.
    public static func run(
        options: [TestOption] = [],
        arguments: [String] = CommandLine.arguments,
        suites: (TestArguments) async throws -> [TestSuite]
    ) async -> Never {
        let status = await execute(
            options: options,
            arguments: arguments,
            output: StandardTestTextOutput(),
            suites: suites
        )
        exit(status)
    }

    /// The run without the exit: `0` passed, `1` failed, `2` a wrong command line.
    @_spi(Testing) public static func execute(
        options: [TestOption] = [],
        arguments: [String],
        output: any TestTextOutput,
        suites: (TestArguments) async throws -> [TestSuite]
    ) async -> Int32 {
        do {
            let parsed = try TestArguments(
                parsing: Array(arguments.dropFirst()),
                options: options
            )
            let suite = combined(try await suites(parsed))
            let configuration = parsed.configuration

            if parsed.showHelp {
                await output.write(help(suite, options: TestArguments.options + options))
                return 0
            }

            try check(configuration.selection, in: suite)

            if parsed.listOnly {
                await output.write(list(suite, selection: configuration.selection))
                return 0
            }

            let result = await TestRunner.run(
                suite,
                configuration: configuration,
                sink: PlainTextTestReporter(
                    projector: .init(
                        mode: parsed.mode,
                        nameWidth: nameWidth(suite, selection: configuration.selection),
                        theme: .init(root: root())
                    ),
                    output: output
                )
            )

            if let rerun = rerun(result) {
                await output.write(rerun + "\n")
            }
            return result.isFailure ? 1 : 0
        } catch {
            await output.write("\(error)\n")
            return error is TestUsageError ? 2 : 1
        }
    }
}

// What TestFlows' command line shares.

public extension TestCLI {
    /// One suite as it is; several under one root named after the executable.
    static func combined(
        _ suites: [TestSuite]
    ) -> TestSuite {
        suites.count == 1
            ? suites[0]
            : TestSuite(product, children: suites.map(TestNode.suite))
    }

    static var product: String {
        CommandLine.arguments.first
            .map { URL(fileURLWithPath: $0).lastPathComponent }
            ?? "tests"
    }

    /// How this executable was started: `sbm test` says so in
    /// `TESTFLOWS_COMMAND`, since what it runs isn't what was typed.
    static var command: String {
        ProcessInfo.processInfo.environment["TESTFLOWS_COMMAND"]
            ?? CommandLine.arguments.first
            ?? product
    }

    /// The directory to show paths relative to: the caller's, which
    /// `sbm test` passes in `TESTFLOWS_ROOT`.
    static func root() -> String {
        ProcessInfo.processInfo.environment["TESTFLOWS_ROOT"]
            ?? FileManager.default.currentDirectoryPath
    }

    /// A misspelt name stops before anything runs.
    static func check(
        _ selection: TestSelection,
        in suite: TestSuite
    ) throws {
        let tests = suite.descriptors
        let unknown = selection.unknownNames(in: tests)
        guard !unknown.isEmpty else { return }

        // Suites too: every leading part of a name selects.
        let names = Set(tests.flatMap { test in
            let parts = test.name.split(separator: "/")
            return (1...max(1, parts.count)).map { parts.prefix($0).joined(separator: "/") }
        }).sorted()
        throw TestUsageError(
            unknown.map { name in
                "No test or suite is called “\(name)”."
                    + (TestSuggestion.nearest(to: name, in: names).map { " Did you mean \($0)?" } ?? " See --list.")
            }.joined(separator: "\n")
        )
    }

    static func nameWidth(
        _ suite: TestSuite,
        selection: TestSelection
    ) -> Int {
        let widest = suite.descriptors
            .filter(selection.accepts)
            .map(\.name.count)
            .max() ?? 0
        return min(48, max(12, widest))
    }

    static func list(
        _ suite: TestSuite,
        selection: TestSelection
    ) -> String {
        suite.descriptors
            .filter(selection.accepts)
            .map { $0.name + "\n" }
            .joined()
    }

    /// The command that runs only what failed.
    static func rerun(
        _ result: TestRunResult
    ) -> String? {
        let failed = result.results.filter(\.isFailure).map(\.test.name)
        guard !failed.isEmpty, failed.count < result.results.count, failed.count <= 5 else {
            return nil
        }
        return "rerun: \(command) \(failed.map(quoted).joined(separator: " "))"
    }

    static func help(
        _ suite: TestSuite,
        options: [TestOption]
    ) -> String {
        let rows = options.map { option -> (String, String) in
            let value = switch option.value {
            case .none: ""
            case .required(let name): " <\(name)>"
            case .optional(let name): "[=<\(name)>]"
            }
            return ((option.short.map { "\($0), " } ?? "") + option.name + value, option.help)
        }
        let width = rows.map(\.0.count).max() ?? 0
        let tests = suite.descriptors

        return """
            \(suite.title)

            usage: \(command) [options] [test or suite ...]

            \(rows.map { "    " + $0.0.padding(toLength: width, withPad: " ", startingAt: 0) + "  " + $0.1 }.joined(separator: "\n"))

            \(tests.count) tests, listed by --list. Tags: \(Set(tests.flatMap(\.tags)).sorted().joined(separator: ", "))

            """
    }

    private static func quoted(
        _ name: String
    ) -> String {
        name.allSatisfy { $0.isLetter || $0.isNumber || "-_./:".contains($0) }
            ? name
            : "'" + name.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
