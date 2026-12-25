/// An option of a test executable, besides the ones every run takes.
public struct TestOption: Sendable, Hashable {
    public enum Value: Sendable, Hashable {
        case none
        /// `--name <value>` or `--name=<value>`.
        case required(String)
        /// `--name`, or `--name=<value>`: the word after it is never taken.
        case optional(String)
    }

    public let name: String
    public let short: String?
    public let value: Value
    public let help: String

    public init(
        _ name: String,
        short: String? = nil,
        value: Value = .none,
        help: String
    ) {
        self.name = name
        self.short = short
        self.value = value
        self.help = help
    }
}

public struct TestUsageError: Error, Sendable, Hashable, CustomStringConvertible {
    public let description: String

    public init(
        _ description: String
    ) {
        self.description = description
    }
}

/// The command line of a test executable: test names, the options every run
/// takes, and the ones the executable declares.
public struct TestArguments: Sendable, Hashable {
    public private(set) var names: [String] = []
    private var given: [String: [String]] = [:]

    public init() {}

    public init(
        parsing arguments: [String],
        options extra: [TestOption] = []
    ) throws {
        let options = Self.options + extra
        var rest = arguments[...]

        while let word = rest.popFirst() {
            guard word.hasPrefix("-"), word != "-" else {
                names.append(word)
                continue
            }

            let parts = word.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
            guard let option = options.first(where: { $0.name == parts[0] || $0.short == parts[0] }) else {
                let near = TestSuggestion.nearest(to: parts[0], in: options.map(\.name))
                throw TestUsageError("Unknown option \(parts[0])." + (near.map { " Did you mean \($0)?" } ?? " Run it with help for the options."))
            }

            let inline = parts.count > 1 ? parts[1] : nil

            switch option.value {
            case .none:
                guard inline == nil else {
                    throw TestUsageError("\(option.name) takes no value.")
                }
                given[option.name, default: []].append("")

            case .optional:
                given[option.name, default: []].append(inline ?? "")

            case .required(let placeholder):
                guard let value = inline ?? rest.first, !value.isEmpty,
                      inline != nil || !value.hasPrefix("-") else {
                    throw TestUsageError("\(option.name) needs a value: \(option.name) <\(placeholder)>.")
                }
                if inline == nil { rest.removeFirst() }
                given[option.name, default: []].append(value)
            }
        }
    }

    public func has(
        _ option: String
    ) -> Bool {
        given[option] != nil
    }

    public func value(
        _ option: String
    ) -> String? {
        given[option]?.last
    }

    public func values(
        _ option: String
    ) -> [String] {
        given[option] ?? []
    }
}

public extension TestArguments {
    static let options: [TestOption] = [
        .init("--help", short: "-h", help: "show this (or the word help)"),
        .init("--list", short: "-l", help: "list the tests a run would take"),
        .init("--tag", short: "-t", value: .required("tag"), help: "only tests with this tag (repeat for any of several)"),
        .init("--skip-tag", value: .required("tag"), help: "leave out tests with this tag"),
        .init("--match", value: .required("text"), help: "only tests with this in their name, title or tags"),
        .init("--fail-fast", help: "stop at the first failure"),
        .init("--verbose", short: "-v", help: "each test as it starts, with steps, diagnostics and metrics"),
        .init("--quiet", short: "-q", help: "only failures and the summary"),
        .init("--failures", help: "the same as --quiet"),
        .init("--plain", help: "no colour"),
    ]

    /// `help` alone too: `sbm test -- --help` shows sbm's own.
    var showHelp: Bool { has("--help") || names == ["help"] }
    var listOnly: Bool { has("--list") }
    var plain: Bool { has("--plain") }

    var mode: PlainTextTestProjectionMode {
        if has("--verbose") { return .verbose }
        return has("--quiet") || has("--failures") ? .quiet : .standard
    }

    var configuration: TestRunConfiguration {
        .init(
            selection: .init(
                names: names,
                tags: values("--tag"),
                skipTags: values("--skip-tag"),
                match: values("--match")
            ),
            failFast: has("--fail-fast")
        )
    }
}

public enum TestSuggestion {
    /// The candidate closest to `word`, where one is close enough to be a typo.
    public static func nearest(
        to word: String,
        in candidates: [String]
    ) -> String? {
        candidates
            .map { ($0, distance(word, $0)) }
            .filter { $0.1 <= max(word.count < 4 ? 1 : 2, word.count / 3) }
            .min { $0.1 < $1.1 }?
            .0
    }

    private static func distance(
        _ left: String,
        _ right: String
    ) -> Int {
        let right = Array(right)
        var previous = Array(0...right.count)

        for (row, character) in left.enumerated() {
            var current = [row + 1]
            for column in right.indices {
                current.append(
                    min(
                        previous[column + 1] + 1,
                        current[column] + 1,
                        previous[column] + (character == right[column] ? 0 : 1)
                    )
                )
            }
            previous = current
        }

        return previous[right.count]
    }
}
