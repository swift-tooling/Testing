import Foundation

public protocol TestTextOutput: Sendable {
    func write(
        _ text: String
    ) async
}

public struct ClosureTestTextOutput:
    TestTextOutput,
    Sendable
{
    private let operation:
        @Sendable (String) async -> Void

    public init(
        _ operation:
            @escaping @Sendable (String) async -> Void
    ) {
        self.operation = operation
    }

    public func write(
        _ text: String
    ) async {
        await operation(
            text
        )
    }
}

public actor BufferedTestTextOutput:
    TestTextOutput
{
    private var chunks: [String]

    public init() {
        self.chunks = []
    }

    public func write(
        _ text: String
    ) async {
        chunks.append(
            text
        )
    }

    public func snapshot() -> [String] {
        chunks
    }

    public func rendered() -> String {
        chunks.joined()
    }

    public func reset() {
        chunks.removeAll(
            keepingCapacity: true
        )
    }
}

/// Standard output, flushed on every write: a crash or a kill keeps what the
/// run had said.
public struct StandardTestTextOutput:
    TestTextOutput,
    Sendable
{
    public init() {}

    public func write(
        _ text: String
    ) async {
        print(text, terminator: "")
        fflush(nil)
    }
}
