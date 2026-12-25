/// Projects run events into text: written to `output` as they happen, and
/// kept for `rendered()`.
public actor PlainTextTestReporter:
    TestEventSink
{
    private let projector: PlainTextTestProjector
    private let output: (any TestTextOutput)?
    private var outputLines: [String] = []

    public init(
        projector: PlainTextTestProjector,
        output: (any TestTextOutput)? = nil
    ) {
        self.projector = projector
        self.output = output
    }

    public init(
        mode: PlainTextTestProjectionMode = .standard,
        output: (any TestTextOutput)? = nil
    ) {
        self.init(
            projector: .init(mode: mode),
            output: output
        )
    }

    public init(
        verbose: Bool,
        output: (any TestTextOutput)? = nil
    ) {
        self.init(
            mode: verbose ? .verbose : .standard,
            output: output
        )
    }

    public func receive(
        _ event: TestExecutionEvent
    ) async {
        let lines = projector.project(event)

        guard !lines.isEmpty else {
            return
        }

        outputLines += lines

        if let output {
            await output.write(lines.joined(separator: "\n") + "\n")
        }
    }

    public func lines() -> [String] {
        outputLines
    }

    public func rendered() -> String {
        outputLines.joined(separator: "\n")
    }
}
